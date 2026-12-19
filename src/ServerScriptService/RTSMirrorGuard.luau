-- Server half of the Mirror Guard (rules and numbers: ReplicatedStorage.RTS.RTSMirrorGuardDefinitions, final values in
-- Constants.MirrorGuard). RTSServer fireProjectile asks reflect() when a shot lands; nothing here trusts a client.
-- Guard state lives in attributes the world stream already sends to clients:
--   RTS_MirrorCrystals (crystals left; nil = full), RTS_MirrorRegenAt (server time of the next crystal),
--   RTS_MirrorFlashAt (server time of the last reflection: client flash, sound and shield raise).
local TweenService=game:GetService("TweenService")
local Rules=require(game:GetService("ReplicatedStorage").RTS.RTSMirrorGuardDefinitions)
local Mirror={}
Mirror.__index=Mirror
-- O: Constants, Spatial, Team(obj), Position(obj), Damage(target,amount,attacker,category), Effects (folder), Epoch()
function Mirror.new(O)
 local self=setmetatable({O=O,Guards=setmetatable({},{__mode="k"}),Stats={Reflections=0,Flashes=0,Blocked=0,Returned=0}},Mirror)
 task.spawn(function()
  while true do task.wait(.5);self:tick()end
 end)
 return self
end
local function now()return workspace:GetServerTimeNow()end
function Mirror:state(guard)
 local cfg=self.O.Constants.MirrorGuard
 local c,at=Rules.refill(guard:GetAttribute("RTS_MirrorCrystals"),guard:GetAttribute("RTS_MirrorRegenAt"),now(),cfg)
 guard:SetAttribute("RTS_MirrorCrystals",c);guard:SetAttribute("RTS_MirrorRegenAt",at)
 return c,at
end
-- spent mirrors refill on their own, so the crystals light up again on screen without a hit
function Mirror:tick()
 for guard in self.Guards do
  if not guard.Parent then self.Guards[guard]=nil
  else local c=self:state(guard);if c>=self.O.Constants.MirrorGuard.Crystals then self.Guards[guard]=nil end end
 end
end
local function alive(u)return u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 end
-- shooterKind: the attacker's unit or building type. Returns true when the shot was reflected (the caller then
-- deals no damage and draws no splash at the target).
function Mirror:reflect(attacker,shooterKind,target,damage,origin)
 local O=self.O;local cfg=O.Constants.MirrorGuard
 if not cfg or not cfg.Reflects[shooterKind]or not target or not target.Parent or damage<=0 then return false end
 if target:GetAttribute("RTS_ObjectType")~="Unit"then return false end
 local team=O.Team(target);if team<=0 or team==O.Team(attacker)then return false end
 local tpos=O.Position(target);local spos=attacker.Parent and O.Position(attacker)or origin
 if not tpos or not spos then return false end
 local guards={}
 for _,u in O.Spatial:query(tpos,cfg.ConeRange+1,"Unit")do
  if u:GetAttribute("RTS_UnitType")=="MirrorGuard"and O.Team(u)==team and alive(u)and u:GetAttribute("RTS_Garrisoned")~=true then
   local p=O.Position(u);if p then guards[#guards+1]={Position=p,Object=u}end
  end
 end
 if target:GetAttribute("RTS_UnitType")=="MirrorGuard"and alive(target)then guards[#guards+1]={Position=tpos,Object=target}end
 local pick=Rules.pick(guards,tpos,spos,cfg)
 if not pick then return false end
 local guard=pick.Object
 -- one crystal (one flash of the mirror) sends back ShotsPerCrystal shots' worth; a wizard bolt uses a whole flash
 local cost=math.min(cfg.Reflects[shooterKind],cfg.ShotsPerCrystal or 1)
 local left=guard:GetAttribute("RTS_MirrorShots")or 0
 if left<cost then
  local ok,c,at=Rules.spend(guard:GetAttribute("RTS_MirrorCrystals"),guard:GetAttribute("RTS_MirrorRegenAt"),now(),cfg)
  guard:SetAttribute("RTS_MirrorCrystals",c);guard:SetAttribute("RTS_MirrorRegenAt",at)
  if not ok then return false end
  left=cfg.ShotsPerCrystal or 1;self.Stats.Flashes+=1
 end
 guard:SetAttribute("RTS_MirrorShots",left-cost);guard:SetAttribute("RTS_MirrorFlashAt",now())
 self.Guards[guard]=true
 local back=damage*cfg.ReflectDamage
 self.Stats.Reflections+=1;self.Stats.Blocked+=damage;self.Stats.Returned+=back
 for k,v in self.Stats do script:SetAttribute(k,v)end -- running totals for sandbox balance runs (server only)
 guard:SetAttribute("RTS_MirrorReflected",(guard:GetAttribute("RTS_MirrorReflected")or 0)+back)
 -- the return shot: a cyan bolt from the shield to the shooter, dealt as direct damage credited to the guard
 local from=pick.Position+Vector3.new(0,2.6,0)
 local to=attacker.Parent and O.Position(attacker)
 if to then
  to+=Vector3.new(0,1.6,0)
  local bolt=Instance.new("Part");bolt.Name="MirrorBolt";bolt.Shape=Enum.PartType.Ball;bolt.Size=Vector3.one*.55
  bolt.Material=Enum.Material.Neon;bolt.Color=Color3.fromRGB(120,235,255)
  bolt.Anchored=true;bolt.CanCollide=false;bolt.CanTouch=false;bolt.CanQuery=false;bolt.CastShadow=false
  bolt.CFrame=CFrame.lookAt(from,to);bolt.Parent=O.Effects
  local travel=math.clamp((to-from).Magnitude/120,.08,.6)
  TweenService:Create(bolt,TweenInfo.new(travel,Enum.EasingStyle.Linear),{CFrame=CFrame.lookAt(to,to+(to-from).Unit)}):Play()
  local epoch=O.Epoch and O.Epoch()
  task.delay(travel,function()
   if bolt.Parent then bolt:Destroy()end
   if O.Epoch and O.Epoch()~=epoch then return end
   if attacker.Parent then O.Damage(attacker,back,guard.Parent and guard or nil,"Direct")end
  end)
 end
 return true
end
return Mirror
