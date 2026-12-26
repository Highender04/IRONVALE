-- Living battlefield (client only, cosmetic): wind in the trees, a biome sound bed, drifting particles
-- around the camera, birds that burst out of trees when troops march close, dust under marching troops.
-- Budgeted: work is limited to what is near the camera, updated at fixed low rates, and off on Low quality.
-- Never touches gameplay instances: only the local map copy's tree visuals and parts this module creates.
local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local Environment=require(script.Parent.RTSEnvironment134)
local Roles=require(script.Parent.RTSUnitArt).Roles
local A={};A.__index=A
local rgb=Color3.fromRGB
local V3=Vector3.new

-- Roblox sound library loops/one-shots (ProSoundEffects and other free Creator Store audio)
A.Beds={
 Default={Id=9119383684,Volume=.5},  -- morning birds, leaves
 Pine={Id=9119383684,Volume=.5},
 Coast={Id=9119383684,Volume=.4},
 Snow={Id=551546110,Volume=.35},     -- snowstorm wind
 Ash={Id=9112823197,Volume=.45},     -- lava rumble
 Desert={Id=9125485470,Volume=.45},  -- desert dusk, crickets
}
A.FlushSound=9113443901 -- bird flying away
-- loops that follow what the camera sees: armour on the march, hooves, rain
A.Loops={March={Id=9117651453,Volume=.3,Pitch=1},Hooves={Id=9114127875,Volume=.34,Pitch=1.15},Rain={Id=9118029218,Volume=.4,Pitch=1}}

local SPARK="rbxasset://textures/particles/sparkles_main.dds"
local SMOKE="rbxasset://textures/particles/smoke_main.dds"
-- one camera-following emitter per biome; rates are per second at High quality.
-- Sizes are tuned for the RTS camera (60-90 studs up): smaller sprites vanish at that height.
A.Air={
 Default={Texture=SPARK,Color=rgb(255,236,170),Rate=16,Size=.4,Life=7,Speed=.4,Drift=V3(.6,.08,.2),Light=.6,Fade=.35},
 Pine={Texture=SPARK,Color=rgb(255,236,170),Rate=16,Size=.4,Life=7,Speed=.4,Drift=V3(.6,.08,.2),Light=.6,Fade=.35},
 Coast={Texture=SPARK,Color=rgb(240,240,225),Rate=6,Size=.16,Life=7,Speed=.5,Drift=V3(1.2,.05,.4),Light=.4,Fade=.45},
 Snow={Texture=SPARK,Color=rgb(255,255,255),Rate=70,Size=.55,Life=9,Speed=3,Drift=V3(1.4,-2.2,.5),Light=0,Fade=.15,Fall=true},
 Ash={Texture=SPARK,Color=rgb(255,120,40),Rate=30,Size=.6,Life=6,Speed=3,Drift=V3(.5,1.6,.2),Light=1,Fade=.1,Rise=true},
 Desert={Texture=SMOKE,Color=rgb(214,190,150),Rate=4,Size=4,Life=8,Speed=1,Drift=V3(2.2,.1,.6),Light=0,Fade=.82},
}
A.Dust={Default=rgb(150,136,104),Pine=rgb(150,136,104),Coast=rgb(205,190,150),Snow=rgb(240,244,250),Ash=rgb(96,92,92),Desert=rgb(214,190,150)}

local function quality()return Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced"end
local function reduced()return Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true end
local function make(class,props,parent)local o=Instance.new(class);for k,v in props do o[k]=v end;o.Parent=parent;return o end
local function holder(name)
 return make("Part",{Name=name,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Transparency=1,Size=V3(1,1,1)},nil)
end

function A.new()
 local self=setmetatable({Time=0,Trees={},Flocks={},Tick=0,DustTick=0,Last={},Seen=setmetatable({},{__mode="k"})},A)
 self.Root=make("Folder",{Name="IronvaleAmbience200"},workspace)
 self.Air=holder("AmbientAir");self.Air.Size=V3(140,1,140);self.Air.Parent=self.Root
 self.AirFx=make("ParticleEmitter",{Name="Air",Enabled=false,LockedToPart=false},self.Air)
 self.DustPart=holder("MarchDust");self.DustPart.Parent=self.Root
 self.DustFx=make("ParticleEmitter",{Name="Dust",Enabled=false,Texture=SMOKE,Rate=0,Lifetime=NumberRange.new(.9,1.4),Speed=NumberRange.new(1.5,3),
  SpreadAngle=Vector2.new(70,70),Acceleration=V3(0,1.2,0),Drag=3,LightInfluence=1,
  Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.8),NumberSequenceKeypoint.new(1,2.6)}),
  Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)})},self.DustPart)
 self.Bed=make("Sound",{Name="Ironvale biome ambience",Looped=true,Volume=0},SoundService)
 self.Rain=holder("Rain");self.Rain.Size=V3(150,1,150);self.Rain.Parent=self.Root
 self.RainFx=make("ParticleEmitter",{Name="Rain",Enabled=false,LockedToPart=false,Texture=SPARK,Color=ColorSequence.new(rgb(200,214,228)),LightInfluence=.6,
  Orientation=Enum.ParticleOrientation.VelocityParallel,Squash=NumberSequence.new(2.4),Size=NumberSequence.new(.5),Transparency=NumberSequence.new(.45),
  EmissionDirection=Enum.NormalId.Bottom,SpreadAngle=Vector2.new(3,3),Speed=NumberRange.new(62,74),Lifetime=NumberRange.new(.62,.75)},self.Rain)
 self.Loops={}
 for name,l in A.Loops do self.Loops[name]={Goal=0,Sound=make("Sound",{Name="Ironvale "..name,SoundId="rbxassetid://"..l.Id,Looped=true,Volume=0,PlaybackSpeed=l.Pitch},SoundService)}end
 return self
end
-- Goal 0-1 per loop, faded so starting and stopping never clicks
function A:fadeLoops(dt,volume)
 for name,l in self.Loops do
  local s=l.Sound;s.Volume+=(l.Goal*A.Loops[name].Volume*volume-s.Volume)*math.min(1,dt*2.5)
  if s.Volume>.004 then if not s.IsPlaying then s:Play()end elseif s.IsPlaying then s:Stop()end
 end
end

local function isTree(m)
 local n=string.lower(m.Name)
 return n:find("tree")or n:find("pine")or n:find("oak")or n:find("birch")or n:find("bush")
end
-- Trees are collected per outermost tree model (stud art sits inside the original tree model).
function A:scanTrees()
 for _,tree in self.Trees do for _,p in tree.Parts do if p.Part.Parent then p.Part.CFrame=tree.Base*p.Offset end end end
 table.clear(self.Trees)
 local map=self.Map;if not map or not map.Parent then return end
 for _,d in map:GetDescendants()do
  if d:IsA("Model")and isTree(d)and not(d.Parent:IsA("Model")and isTree(d.Parent))then
   do
    -- sway the visible pieces around the base of the model's bounds
    local cf,size=d:GetBoundingBox()
    local base=CFrame.new(cf.Position-V3(0,size.Y/2,0))
    local parts={}
    local owned=false -- RTSStudAmbient189 already sways StudSway189 parts; moving them too makes both fight (jitter + drift)
    for _,p in d:GetDescendants()do
     if p:IsA("BasePart")and p:GetAttribute("StudSway189")then owned=true end
     if p:IsA("BasePart")and p.Transparency<1 then parts[#parts+1]={Part=p,Offset=base:ToObjectSpace(p.CFrame)}end
    end
    if not owned and #parts>0 and #parts<=6 then -- shortcut: skip many-part trees (cost), upgrade if a map uses voxel-built trees
     self.Trees[#self.Trees+1]={Base=base,Parts=parts,Phase=(base.Position.X*.13+base.Position.Z*.07)%6.28,Height=size.Y,Perch=math.random()<.35}
    end
   end
  end
 end
 self.Root:SetAttribute("Trees",#self.Trees)
end
-- Called whenever a new local map copy appears.
function A:bind(map)
 self.Map=map
 if not map then self:scanTrees();self:setBed(nil);return end
 self.Key=Environment.profileKey(map)
 self:scanTrees()
 -- the stud-art pass swaps tree visuals in shortly after the map loads
 for _,delay in {3,10}do task.delay(delay,function()if self.Map==map then self:scanTrees()end end)end
 local air=A.Air[self.Key]or A.Air.Default
 local fx=self.AirFx
 fx.Texture=air.Texture;fx.Color=ColorSequence.new(air.Color);fx.LightEmission=air.Light;fx.LightInfluence=1-air.Light
 fx.Lifetime=NumberRange.new(air.Life*.7,air.Life);fx.Speed=NumberRange.new(air.Speed*.5,air.Speed)
 fx.Acceleration=air.Drift;fx.SpreadAngle=Vector2.new(180,180)
 fx.EmissionDirection=air.Rise and Enum.NormalId.Top or Enum.NormalId.Bottom
 fx.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,air.Size*.6),NumberSequenceKeypoint.new(.5,air.Size),NumberSequenceKeypoint.new(1,air.Size*.4)})
 fx.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,air.Fade),NumberSequenceKeypoint.new(.8,air.Fade),NumberSequenceKeypoint.new(1,1)})
 fx.Rotation=NumberRange.new(0,360);fx.RotSpeed=NumberRange.new(-40,40)
 self.AirDef=air
 self.DustFx.Color=ColorSequence.new(A.Dust[self.Key]or A.Dust.Default)
 self:setBed(A.Beds[self.Key]or A.Beds.Default)
end

function A:setBed(bed)
 local id=bed and("rbxassetid://"..bed.Id)or""
 if self.Bed.SoundId~=id then self.Bed:Stop();self.Bed.SoundId=id end
 self.BedVolume=bed and bed.Volume or 0
end

-- Ground point the RTS camera is looking at.
local function focus(camera)
 local cf=camera.CFrame;local dir=cf.LookVector
 if dir.Y>-.05 then return cf.Position+dir*60 end
 local t=-cf.Position.Y/dir.Y
 return cf.Position+dir*math.min(t,400)
end

function A:flush(tree,camera)
 if #self.Flocks>=3 then return end
 local origin=tree.Base.Position+V3(0,tree.Height*.8,0)
 local away=(origin-camera.CFrame.Position)*V3(1,0,1);away=away.Magnitude>1 and away.Unit or V3(1,0,0)
 local flock={Born=self.Time,Birds={}}
 for i=1,math.random(4,7)do
  local body=make("Part",{Name="Bird",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Size=V3(.35,.25,.7),Color=rgb(38,34,32),Material=Enum.Material.SmoothPlastic},self.Root)
  local wings={}
  for s=-1,1,2 do wings[#wings+1]={Part=make("Part",{Name="Wing",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Size=V3(.9,.06,.45),Color=rgb(52,46,42),Material=Enum.Material.SmoothPlastic},self.Root),Side=s}end
  local spread=V3(math.random()-.5,0,math.random()-.5)*1.4
  flock.Birds[i]={Body=body,Wings=wings,Start=origin+spread*2,Dir=(away+spread*.6+V3(0,.55+math.random()*.3,0)).Unit,Speed=14+math.random()*6,Phase=math.random()*6}
 end
 local s=make("Sound",{SoundId="rbxassetid://"..A.FlushSound,Volume=.55*(Players.LocalPlayer:GetAttribute("RTS_SfxVolume")or .65),RollOffMaxDistance=260,RollOffMinDistance=20},self.Air)
 local a=make("Attachment",{WorldPosition=origin},workspace.Terrain);s.Parent=a;s:Play();task.delay(7,function()a:Destroy()end)
 self.Flocks[#self.Flocks+1]=flock
end

function A:step(dt,playing)
 self.Time+=dt
 local camera=workspace.CurrentCamera;if not camera or not self.Map or not self.Map.Parent then self.Bed.Volume=0;self.RainFx.Enabled=false;self:fadeLoops(dt,0);return end
 local q=quality();local low=q=="Low";local calm=reduced()
 -- sound bed fades in during matches only
 local target=playing and self.BedVolume*(Players.LocalPlayer:GetAttribute("RTS_SfxVolume")or .65)or 0
 self.Bed.Volume+= (target-self.Bed.Volume)*math.min(1,dt*.8)
 if self.Bed.Volume>.005 and not self.Bed.IsPlaying and self.Bed.SoundId~=""then self.Bed:Play()elseif self.Bed.Volume<=.005 and self.Bed.IsPlaying then self.Bed:Stop()end
 local f=focus(camera)
 local raining=playing and Environment.mood(self.Map)=="Rain"
 self.Loops.Rain.Goal=raining and 1 or 0
 if not playing then self.Loops.March.Goal=0;self.Loops.Hooves.Goal=0 end
 self:fadeLoops(dt,Players.LocalPlayer:GetAttribute("RTS_SfxVolume")or .65)
 self.RainFx.Enabled=raining and not low
 if raining then self.Rain.Position=f+V3(0,44,0);self.RainFx.Rate=(q=="High"and 420 or 220)*(calm and .5 or 1)end
 -- air particles: a box around what the camera sees
 local air=self.AirDef
 self.AirFx.Enabled=playing and not low and air~=nil
 if air then
  self.Air.Position=f+V3(0,air.Fall and 40 or(air.Rise and 1 or 6),0)
  self.AirFx.Rate=air.Rate*(q=="High"and 1 or .55)*(calm and .5 or 1)
 end
 -- birds already in flight
 for i=#self.Flocks,1,-1 do
  local fl=self.Flocks[i];local age=self.Time-fl.Born
  for _,b in fl.Birds do
   local pos=b.Start+b.Dir*b.Speed*age+V3(0,math.sin(age*3+b.Phase)*.6,0)
   local cf=CFrame.lookAt(pos,pos+b.Dir);b.Body.CFrame=cf
   local flap=math.sin(age*22+b.Phase)*.7
   for _,w in b.Wings do w.Part.CFrame=cf*CFrame.new(w.Side*.42,.05,0)*CFrame.Angles(0,0,w.Side*flap)end
  end
  if age>5 then for _,b in fl.Birds do b.Body:Destroy();for _,w in b.Wings do w.Part:Destroy()end end;table.remove(self.Flocks,i)end
 end
 if not playing then return end
 -- wind in the trees near the camera, 30 Hz
 self.Tick+=dt
 if self.Tick>=1/30 and not calm and not low then
  self.Tick=0
  local t=self.Time;local gust=.6+.4*math.sin(t*.23)*math.sin(t*.61+1.3)
  local range=q=="High"and 190 or 130
  for _,tree in self.Trees do
   local d=(tree.Base.Position-f).Magnitude
   if d<range then
    local a=math.rad(1.4)*gust*math.sin(t*1.25+tree.Phase)
    local b=math.rad(.8)*gust*math.sin(t*.9+tree.Phase*1.7)
    local rot=tree.Base*CFrame.Angles(b,0,a)
    for _,p in tree.Parts do p.Part.CFrame=rot*p.Offset end
    tree.Moved=true
   elseif tree.Moved then tree.Moved=false;for _,p in tree.Parts do p.Part.CFrame=tree.Base*p.Offset end end
  end
 end
 -- marching dust and startled birds, 2.5 Hz
 self.DustTick+=dt
 if self.DustTick>=.4 then
  local step=self.DustTick;self.DustTick=0
  local units=workspace:FindFirstChild("RTSUnits");if not units then return end
  local puffs=0;local near={};local feet,hooves=0,0
  for _,u in units:GetChildren()do
   local ok,pos=pcall(function()return u:GetPivot().Position end)
   if ok then
    local last=self.Last[u];self.Last[u]=pos
    if(pos-f).Magnitude<140 then
     near[#near+1]=pos
     local moving=last and(pos-last).Magnitude/step>5
     if moving and(pos-f).Magnitude<90 then
      local role=Roles[u:GetAttribute("RTS_UnitType")]
      if role and role.Mounted then hooves+=1 elseif not(role and role.Siege)then feet+=1 end
     end
     if moving and not low and puffs<24 then
      puffs+=1;self.DustPart.Position=pos-V3(0,2.4,0);self.DustFx:Emit(2)
     end
    end
   end
  end
  for u in self.Last do if not u.Parent then self.Last[u]=nil end end
  local zoom=math.clamp(1.3-(camera.CFrame.Position-f).Magnitude/150,.25,1)
  self.Loops.March.Goal=feet>=4 and math.min(1,feet/24)*zoom or 0 -- a lone scout stays quiet
  self.Loops.Hooves.Goal=hooves>0 and math.min(1,.25+hooves/12)*zoom or 0
  if low then return end
  for _,tree in self.Trees do
   if tree.Perch and self.Time-(tree.Flushed or -1e9)>75 and(tree.Base.Position-f).Magnitude<150 then
    for _,pos in near do
     if(pos-tree.Base.Position).Magnitude<14 then tree.Flushed=self.Time;self:flush(tree,camera);self.Root:SetAttribute("Flushes",(self.Root:GetAttribute("Flushes")or 0)+1);break end
    end
   end
  end
 end
end

function A:destroy()
 for _,tree in self.Trees do for _,p in tree.Parts do if p.Part.Parent then p.Part.CFrame=tree.Base*p.Offset end end end
 self.Root:Destroy();self.Bed:Destroy();for _,l in self.Loops do l.Sound:Destroy()end
end

-- self-check: every biome profile has a bed, air and dust entry
for key in Environment.Profiles do assert(A.Beds[key]and A.Air[key]and A.Dust[key],"RTSAmbience200: missing biome "..key)end
return A
