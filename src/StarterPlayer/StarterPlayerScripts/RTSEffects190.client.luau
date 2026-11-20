-- Pass 190 (client): cosmetic walking / battle effects bought in the Robux store (player attribute RTS_Effect190).
-- Lobby: on the player's character. Battle: around that player's King. Purely visual.
local Players=game:GetService("Players")
local local_=Players.LocalPlayer
local SPARK="rbxasset://textures/particles/sparkles_main.dds"
local SMOKE="rbxasset://textures/particles/smoke_main.dds"
local FIRE="rbxasset://textures/particles/fire_main.dds"
local function cs(a,b)return ColorSequence.new(a,b or a)end
local function ns(...)local k={};local v={...};for i=1,#v,2 do k[#k+1]=NumberSequenceKeypoint.new(v[i],v[i+1])end;return NumberSequence.new(k)end
local rgb=Color3.fromRGB
local FX={
 EmberTrail={Trail=cs(rgb(255,170,60),rgb(200,40,20)),Tex=FIRE,Color=cs(rgb(255,180,70),rgb(255,60,20)),Size=ns(0,.35,1,0),Rate=14,Life={.6,1.1},Speed={1,2.5},Accel=Vector3.new(0,3,0),Light=1},
 FrostAura={Trail=cs(rgb(200,235,255),rgb(120,180,240)),Tex=SPARK,Color=cs(rgb(220,240,255)),Size=ns(0,.3,1,.15),Rate=16,Life={1,1.6},Speed={.5,1.2},Accel=Vector3.new(0,-.6,0),Light=.5,Orbit=true},
 RoyalSparkle={Trail=cs(rgb(255,225,130),rgb(220,160,40)),Tex=SPARK,Color=cs(rgb(255,230,140),rgb(255,180,60)),Size=ns(0,.35,.5,.45,1,0),Rate=18,Life={.8,1.4},Speed={.6,1.6},Accel=Vector3.new(0,1.2,0),Light=1},
 ShadowWisps={Trail=cs(rgb(150,100,220),rgb(40,20,70)),Tex=SMOKE,Color=cs(rgb(130,80,200),rgb(30,15,50)),Size=ns(0,.8,1,1.8),Rate=8,Life={1.2,2},Speed={.3,.8},Accel=Vector3.new(0,.6,0),Light=.2,Transp=ns(0,.55,1,1)},
}
local function clear(host)
 for _,c in host:GetChildren()do if c:GetAttribute("FX190")then c:Destroy()end end
end
local function attach(host,id,scale)
 clear(host)
 local d=FX[id];if not d then return end
 local a0=Instance.new("Attachment");a0.Name="FX190_A0";a0.Position=Vector3.new(0,-1.2*scale,0);a0:SetAttribute("FX190",true);a0.Parent=host
 local a1=Instance.new("Attachment");a1.Name="FX190_A1";a1.Position=Vector3.new(0,.6*scale,0);a1:SetAttribute("FX190",true);a1.Parent=host
 local t=Instance.new("Trail");t.Attachment0=a0;t.Attachment1=a1;t.Color=d.Trail;t.Lifetime=.45;t.LightEmission=.6;t.Transparency=ns(0,.25,1,1);t.FaceCamera=true
 t:SetAttribute("FX190",true);t.Parent=host
 local e=Instance.new("ParticleEmitter");e.Texture=d.Tex;e.Color=d.Color
 local sz={};for _,k in d.Size.Keypoints do sz[#sz+1]=NumberSequenceKeypoint.new(k.Time,k.Value*scale)end;e.Size=NumberSequence.new(sz)
 e.Rate=d.Rate;e.Lifetime=NumberRange.new(d.Life[1],d.Life[2]);e.Speed=NumberRange.new(d.Speed[1],d.Speed[2]);e.Acceleration=d.Accel
 e.SpreadAngle=Vector2.new(180,180);e.LightEmission=d.Light;e.Transparency=d.Transp or ns(0,.15,1,1)
 if d.Orbit then e.RotSpeed=NumberRange.new(-90,90)end
 e:SetAttribute("FX190",true);e.Parent=a0
 host:SetAttribute("FX190_Id",id)
end
local function enabled()return local_:GetAttribute("RTS_ReducedMotion")~=true end
local function king(userId)
 local f=workspace:FindFirstChild("RTSUnits");if not f then return end
 for _,m in f:GetChildren()do
  if m:GetAttribute("RTS_UnitType")=="King"and m:GetAttribute("RTS_OwnerUserId")==userId then return m end
 end
end
local function sweep()
 for _,p in Players:GetPlayers()do
  local id=p:GetAttribute("RTS_Effect190")
  if id=="NoEffect"or not enabled()then id=nil end
  local char=p.Character;local hrp=char and char:FindFirstChild("HumanoidRootPart")
  if hrp then if hrp:GetAttribute("FX190_Id")~=id then if id then attach(hrp,id,1)else clear(hrp);hrp:SetAttribute("FX190_Id",nil)end end end
  local k=king(p.UserId);local root=k and k.PrimaryPart
  if root then if root:GetAttribute("FX190_Id")~=id then if id then attach(root,id,1.2)else clear(root);root:SetAttribute("FX190_Id",nil)end end end
 end
end
while true do pcall(sweep);task.wait(1)end
