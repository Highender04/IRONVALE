-- Cosmetic activity for authorized client replicas. No remotes, income or collision changes.
local Materials=require(script.Parent.RTSMaterials)
local Players=game:GetService("Players")
local Life={}
Life.__index=Life
local wood=Color3.fromRGB(96,72,48)
local linen=Color3.fromRGB(199,187,152)
local handTools={HammerHandle=true,HammerHead=true,RepairHandle=true,RepairHead=true,ScoutSpear=true,SwordBlade=true,SwordGuard=true,ShortSword=true,SpearShaft=true,SpearTip=true,HalberdShaft=true,HalberdBlade=true,BowUpper=true,BowLower=true,BowString=true,LongbowUpper=true,LongbowLower=true,LongbowString=true,CrossbowStock=true,CrossbowArms=true,MountedBow=true,RaiderSpear=true,KnightSword=true,KingSword=true,KingSwordGuard=true}
local shields={KiteShield=true,TowerShield=true,RoundShield=true,KnightShield=true}
function Life.new(constants)
 local self=setmetatable({Constants=constants,Time=0,WorkTimer=0,WorkSites={},Water={},WaterTimer=0},Life)
 self.Art=require(script.Parent.RTSArtStyle)
 self.Ambience=require(script.Parent.RTSAmbience200).new() -- wind, sound bed, air particles, birds, dust
 self.MapAdded=workspace.ChildAdded:Connect(function(child)if child.Name=="RTSMap"then self:bindMap(child)end end)
 self:bindMap(workspace:FindFirstChild("RTSMap"))
 Players.LocalPlayer:GetAttributeChangedSignal("RTS_Quality"):Connect(function()
  local quality=Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced"
  local map=workspace:FindFirstChild("RTSMap");if map then Materials.quality(map,quality);Materials.shadows(map,quality)end
 end)
 return self
end
function Life:bindMap(map)
 if self.Fishing107 then self.Fishing107:destroy();self.Fishing107=nil end
 if self.MapConnection then self.MapConnection:Disconnect();self.MapConnection=nil end
 self.Water={}
 if self.Ambience then self.Ambience:bind(map)end
 if not map then return end
 self.Fishing107=require(script.Parent.RTSFishingView107).bind(map)
 Materials.quality(map,Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced")
 local function add(x)if x:IsA("Texture")and x.Name=="IronvaleWaterRipples"then self.Water[#self.Water+1]=x end end
 for _,x in map:GetDescendants()do add(x)end
 Materials.shadows(map,Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced")
 self.MapConnection=map.DescendantAdded:Connect(function(x)add(x);Materials.shadow(x,Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced")end)
end

local function part(r,name,size,cf,color,material)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.Wood
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;Materials.apply(p,"Prop");p.Parent=r.Model
 table.insert(r.Parts,p);r.Transparencies[p]=0;r.Collisions[p]=false
 return p
end
local function attachTo(p,body)
 p.Anchored=false;p.Massless=true
 local w=Instance.new("WeldConstraint");w.Part0=body;w.Part1=p;w.Parent=p
end
function Life:attach(r)
 local m=r.Model;local state={Flags={},Legs={},Scaffold={},Rotors={}}
 r.Life=state;r.UnitType=m:GetAttribute("RTS_UnitType")
 local identity=m:GetAttribute("RTS_NetworkId")or m.Name
 local seed=0;for i=1,#identity do seed+=string.byte(identity,i)*i end;state.Phase=seed*.137
 if r.Kind=="Unit" then
  if m:FindFirstChild("ArtRig28")then r.Mounted=m:FindFirstChild("HorseBody")~=nil;return end
  local torso=m:FindFirstChild("Torso");local right=m:FindFirstChild("Right Arm");local left=m:FindFirstChild("Left Arm")
  if r.UnitType=="Scout"then self.Art.mountScout(m)end
  r.Mounted=m:FindFirstChild("HorseBody")~=nil
  for _,p in ipairs(m:GetDescendants())do
   if p:IsA("BasePart")then
    if right and handTools[p.Name]or left and shields[p.Name]then
     local arm=handTools[p.Name]and right or left
     for _,w in ipairs(p:GetChildren())do if w:IsA("WeldConstraint")then w:Destroy()end end
     attachTo(p,arm)
    elseif torso and p.Name=="HorseLeg"then
     for _,w in ipairs(p:GetChildren())do if w:IsA("WeldConstraint")then w:Destroy()end end
     local hip=torso.CFrame:ToObjectSpace(p.CFrame*CFrame.new(0,p.Size.Y/2,0))
     local motor=Instance.new("Motor6D");motor.Name="HorseHip";motor.Part0=torso;motor.Part1=p;motor.C0=hip;motor.C1=CFrame.new(0,p.Size.Y/2,0);motor.Parent=torso
     table.insert(state.Legs,{Motor=motor,Sign=hip.X*hip.Z>0 and 1 or -1})
    end
   end
  end
  return
 end
 local kind=m:GetAttribute("RTS_BuildingType")or m.Name
 local def=self.Constants.Buildings[kind]
 local cf,size=m:GetBoundingBox()
 local base=CFrame.new(m:GetPivot().Position.X,cf.Position.Y-size.Y/2+.05,m:GetPivot().Position.Z)*m:GetPivot().Rotation
 state.Base=base
 if def and not def.Trap and kind~="LinkedWall" and kind~="WallTower" and kind~="Gatehouse"then
  local w,d=def.Size.X*.43,def.Size.Z*.43
  for _,x in ipairs({-w,w})do
   for _,z in ipairs({-d,d})do
    local p=part(r,"ConstructionUpright",Vector3.new(.24,5,.24),base*CFrame.new(x,2.5,z),wood)
    table.insert(state.Scaffold,p)
   end
   local p=part(r,"ConstructionPlatform",Vector3.new(.8,.2,d*2+.4),base*CFrame.new(x,2.8,0),linen)
   table.insert(state.Scaffold,p)
  end
 end
 if kind=="Market" then
  for i=1,6 do
   local p=part(r,"Produce",Vector3.new(.75,.65,.75),base*CFrame.new(i%3*4.5-4.5,3.5,1.3+(i>3 and .9 or 0)),i%2==0 and Color3.fromRGB(174,81,49)or Color3.fromRGB(173,148,66),Enum.Material.SmoothPlastic);p.Shape=Enum.PartType.Ball
  end
 elseif kind=="Stable" or kind=="StableYard"then
  part(r,"WaterTrough",Vector3.new(4,.85,1.7),base*CFrame.new(-3,.65,2.4),wood)
  local water=part(r,"TroughWater",Vector3.new(3.6,.08,1.3),base*CFrame.new(-3,1.12,2.4),Color3.fromRGB(90,126,132),Enum.Material.Glass);water.Transparency=.25;r.Transparencies[water]=.25
 elseif kind=="Barracks" or kind=="TrainingYard"then
  for n=-1,1 do
   part(r,"RackSpear",Vector3.new(.16,3.8,.16),base*CFrame.new(n*.7-3,2,3.8),wood)
   part(r,"RackSpearhead",Vector3.new(.3,.65,.3),base*CFrame.new(n*.7-3,4,3.8),Color3.fromRGB(148,151,146),Enum.Material.Metal)
  end
 end
 local hub=m:FindFirstChild("Hub",true)
 for _,p in ipairs(m:GetDescendants())do
  if p:IsA("BasePart")then
   if p.Name=="Banner" then table.insert(state.Flags,{Part=p,CF=p.CFrame})
   elseif hub and p.Name=="Sail" then table.insert(state.Rotors,{Part=p,Offset=hub.CFrame:ToObjectSpace(p.CFrame)})
   elseif p.Name=="Chimney" and not state.Smoke then
    local a=Instance.new("Attachment");a.Position=Vector3.new(0,p.Size.Y/2,0);a.Parent=p
    local smoke=Instance.new("ParticleEmitter");smoke.Name="HearthSmoke";smoke.Texture="rbxasset://textures/particles/smoke_main.dds";smoke.Color=ColorSequence.new(Color3.fromRGB(151,148,136))
    smoke.Rate=1;smoke.Lifetime=NumberRange.new(3,4);smoke.Speed=NumberRange.new(.8,1.4);smoke.SpreadAngle=Vector2.new(12,12);smoke.Acceleration=Vector3.new(.6,.25,0)
    smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,2.6)})
    smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.78),NumberSequenceKeypoint.new(1,1)});smoke.Enabled=false;smoke.Parent=a;state.Smoke=smoke
   end
  end
 end
 state.Hub=hub
end
function Life:beginFrame(objects,dt)
 self.Time+=dt;self.WorkTimer+=dt;self.WaterTimer+=dt
 self.Ambience:step(dt,Players.LocalPlayer:GetAttribute("RTS_MatchPhase")=="Playing")
 if self.WaterTimer>=.1 then
  self.WaterTimer=0
  if self.Fishing107 then self.Fishing107:render()end
  for _,texture in self.Water do
   if texture.Parent then texture.OffsetStudsU=(self.Time*.18)%math.max(1,texture.StudsPerTileU);texture.OffsetStudsV=(self.Time*.06)%math.max(1,texture.StudsPerTileV) end
  end
 end
 -- Construction motion is driven by each replica\'s explicit state; no unused world-wide site scan.
 self.WorkTimer=0
end
function Life:render(r,quality,camera,speed)
 local s=r.Life;if not s then return end
 local m=r.Model;local near=camera and (camera.CFrame.Position-m:GetPivot().Position).Magnitude<(quality=="High"and 230 or 150)
 local detailed=quality~="Low"and near
 if r.Kind=="Unit"then
  local work=m:GetAttribute("RTS_Repairing")==true
  if r.UnitType=="Builder"then work=work or m:GetAttribute("RTS_Constructing")==true end
  r.Working=work and speed<.5
  for _,leg in ipairs(s.Legs)do
   leg.Motor.Transform=detailed and CFrame.Angles(math.sin(r.WalkPhase*1.3)*math.min(.65,speed*.04)*leg.Sign,0,0)or CFrame.identity
  end
  return
 end
 local under=m:GetAttribute("RTS_UnderConstruction")==true
 for _,p in ipairs(s.Scaffold)do p.Transparency=under and .05 or 1 end
 if s.Smoke then s.Smoke.Enabled=detailed and not under end
 if not detailed or under then return end
 local t=self.Time+s.Phase
 for _,flag in ipairs(s.Flags)do flag.Part.CFrame=flag.CF*CFrame.Angles(0,math.sin(t*1.8)*.08,math.sin(t*1.3)*.025)end
 if s.Hub then
  for _,rotor in ipairs(s.Rotors)do rotor.Part.CFrame=s.Hub.CFrame*CFrame.Angles(self.Time*.38,0,0)*rotor.Offset end
 end
end
return Life
