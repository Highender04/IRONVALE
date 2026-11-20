-- Avatar-only horizontal token bucket. Jump height is never used as a travel violation.
local Motion={};Motion.__index=Motion
local function finite(v)return v.X==v.X and v.Y==v.Y and v.Z==v.Z and math.abs(v.X)<100000 and math.abs(v.Y)<10000 and math.abs(v.Z)<100000 end
function Motion.new(o)return setmetatable({O=o,Samples=setmetatable({},{__mode="k"})},Motion)end
function Motion:forget(p)self.Samples[p]=nil end
function Motion:reset(p,cf)
 local cfg=self.O.Config;local speed=math.clamp(p:GetAttribute("RTS_AvatarWalkSpeed")or cfg.DefaultWalkSpeed,cfg.MinWalkSpeed,cfg.MaxWalkSpeed)
 self.Samples[p]={Position=cf.Position,Safe=cf,At=os.clock(),Budget=speed*(cfg.ValidationGrace or 1.25)+(cfg.ValidationBurst or 12),GraceUntil=os.clock()+1,Violations=0}
end
function Motion:step(p,character)
 if not self.O.Playing(p)then self:forget(p);return end
 local root=character and character:FindFirstChild("HumanoidRootPart");local h=character and character:FindFirstChildOfClass("Humanoid")
 if not root or not h or h.Health<=0 or root.Anchored then self:forget(p);return end
 local cfg=self.O.Config;local at=os.clock();local sample=self.Samples[p]
 if not sample then self:reset(p,root.CFrame);return end
 local dt=math.clamp(at-sample.At,0,cfg.MaxSampleGap or 4);sample.At=at
 local speed=math.clamp(p:GetAttribute("RTS_AvatarWalkSpeed")or cfg.DefaultWalkSpeed,cfg.MinWalkSpeed,cfg.MaxWalkSpeed)
 -- Keep a bounded packet-jitter reserve, including while airborne. Never refill it merely for jumping.
 local latency=0;local ok,ping=pcall(p.GetNetworkPing,p);if ok then latency=math.clamp(ping,0,.4)end
 local ceiling=speed*((cfg.ValidationGrace or 1.25)+latency*2)+(cfg.ValidationBurst or 12)
 local cap=math.max(ceiling,speed*dt*1.08)
 sample.Budget=math.min(cap,(sample.Budget or 0)+speed*dt*1.08+dt*2)
 local pos=root.Position;local ground=self.O.Ground();local below=false
 if ground and finite(pos)then
  local q=ground.CFrame:PointToObjectSpace(pos)
  below=math.abs(q.X)<ground.Size.X/2 and math.abs(q.Z)<ground.Size.Z/2 and q.Y<ground.Size.Y/2-6
 end
 local function recover(cf,reason)
  root.AssemblyLinearVelocity=Vector3.new(0,math.clamp(root.AssemblyLinearVelocity.Y,-80,80),0)
  root.AssemblyAngularVelocity=Vector3.zero;root.CFrame=cf
  sample.Position=root.Position;sample.Budget=ceiling;sample.Violations=0;sample.GraceUntil=at+.2
  p:SetAttribute("RTS_MovementCorrection",reason)
 end
 if not finite(pos)or below then
  recover(sample.Safe,"Recovered below-ground or invalid position");return
 end
 local distance=Vector2.new(pos.X-sample.Position.X,pos.Z-sample.Position.Z).Magnitude
 if at<(sample.GraceUntil or 0)then
  sample.Budget=ceiling;sample.Violations=0
 elseif distance>sample.Budget+1 then
  -- A lone delayed replication sample is not immediately rewound. Sustained excess is corrected.
  sample.Violations=(sample.Violations or 0)+1
  if sample.Violations>=(cfg.SustainedViolations or 3)then
   recover(CFrame.new(sample.Position)*root.CFrame.Rotation,"Sustained horizontal travel beyond the avatar speed budget")
  end
  return
 else
  sample.Budget=math.max(0,sample.Budget-distance);sample.Violations=0
 end
 sample.Position=pos
 if h.FloorMaterial~=Enum.Material.Air and math.abs(root.AssemblyLinearVelocity.Y)<8 then
  sample.GroundedSince=sample.GroundedSince or at
  if at-sample.GroundedSince>=(cfg.SafeGroundSeconds or .2)then sample.Safe=root.CFrame end
 else sample.GroundedSince=nil end
end
return Motion
