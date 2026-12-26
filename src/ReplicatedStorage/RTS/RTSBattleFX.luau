-- Battle feel pass: every impact reads in the first second (siege blasts, projectile landings, deaths, heavy-hit numbers).
-- Cosmetic and client-only. Budget for phones: one hidden anchor part with shared ParticleEmitters (no part per effect),
-- a particle token bucket, pooled lights and damage numbers, and a camera-distance cull. Low quality halves everything.
local Players=game:GetService("Players")
local FX={}
local CULL=200
local SQUARE="rbxasset://textures/particles/SquareParticle.png" -- square chunks match the stud-voxel art
local SMOKE="rbxasset://textures/particles/smoke_main.dds"
local CORE="rbxasset://textures/particles/explosion01_core_main.dds"
local RING="rbxasset://textures/particles/explosion01_shockwave_main.dds"
local SPARK="rbxasset://textures/particles/sparkles_main.dds"
local NS,CS,NR,V3=NumberSequence.new,ColorSequence.new,NumberRange.new,Vector3.new
local function seq(...)local k={};local a={...};for i=1,#a,2 do k[#k+1]=NumberSequenceKeypoint.new(a[i],a[i+1])end;return NS(k)end

local anchor,attach,emitters,lights,numbers,scorches
local tokens,tokenAt=0,os.clock()
local blastAt={} -- recent blast times, at most 4 big blasts per 0.5 s
local clashes={} -- {Pos,At} of recent first-contact clashes
local opts={}

local function low()return Players.LocalPlayer:GetAttribute("RTS_Quality")=="Low"end
local function near(pos)
 local cam=workspace.CurrentCamera
 return cam~=nil and(cam.CFrame.Position-pos).Magnitude<CULL
end
-- Particle budget: 360 particles/s (Low 140), bursts up to one second's worth.
local function spend(n)
 local rate=low()and 140 or 360
 local now=os.clock();tokens=math.min(rate,tokens+(now-tokenAt)*rate);tokenAt=now
 n=math.min(n,math.floor(tokens));tokens-=n;return n
end

local specs={
 Dust={Texture=SMOKE,Color=CS(Color3.fromRGB(184,162,130),Color3.fromRGB(150,130,104)),Transparency=seq(0,.5,.4,.68,1,1),Size=seq(0,1,1,3.2),
  Lifetime=NR(.5,.9),Speed=NR(5,11),SpreadAngle=Vector2.new(80,80),Drag=4,Acceleration=V3(0,2,0),RotSpeed=NR(-40,40),Rotation=NR(0,360)},
 Puff={Texture=SMOKE,Color=CS(Color3.fromRGB(196,178,150)),Transparency=seq(0,.45,1,1),Size=seq(0,.4,1,1.6),
  Lifetime=NR(.3,.45),Speed=NR(2,4),SpreadAngle=Vector2.new(70,70),Drag=5,Acceleration=V3(0,1.5,0)},
 Smoke={Texture=SMOKE,Color=CS(Color3.fromRGB(120,112,104),Color3.fromRGB(80,76,72)),Transparency=seq(0,.3,.5,.5,1,1),Size=seq(0,2,1,6.5),
  Lifetime=NR(1.1,1.6),Speed=NR(3,7),SpreadAngle=Vector2.new(50,50),Drag=2,Acceleration=V3(0,4,0),RotSpeed=NR(-25,25),Rotation=NR(0,360)},
 Core={Texture=CORE,Color=CS(Color3.fromRGB(255,240,190),Color3.fromRGB(255,140,60)),LightEmission=1,Transparency=seq(0,0,.6,.3,1,1),Size=seq(0,3,.3,7,1,8.5),
  Lifetime=NR(.22,.3),Speed=NR(0,.5),SpreadAngle=Vector2.new(10,10)},
 Embers={Texture=SPARK,Color=CS(Color3.fromRGB(255,230,150),Color3.fromRGB(255,110,40)),LightEmission=.8,Transparency=seq(0,0,1,1),Size=seq(0,.7,1,0),
  Lifetime=NR(.35,.7),Speed=NR(12,26),SpreadAngle=Vector2.new(70,70),Drag=3,Acceleration=V3(0,-25,0)},
 Sparks={Texture=SPARK,Color=CS(Color3.fromRGB(255,250,225),Color3.fromRGB(255,170,80)),LightEmission=.9,Transparency=seq(0,0,1,1),Size=seq(0,.9,1,0),
  Lifetime=NR(.14,.26),Speed=NR(9,16),SpreadAngle=Vector2.new(180,180),Drag=7},
 Earth={Texture=SQUARE,Color=CS(Color3.fromRGB(122,104,88)),Transparency=seq(0,0,.8,0,1,1),Size=NS(.55),
  Lifetime=NR(.7,1.1),Speed=NR(16,30),SpreadAngle=Vector2.new(38,38),Acceleration=V3(0,-75,0),RotSpeed=NR(-360,360),Rotation=NR(0,360)},
 Grass={Texture=SQUARE,Color=CS(Color3.fromRGB(88,138,64)),Transparency=seq(0,0,.8,0,1,1),Size=NS(.4),
  Lifetime=NR(.6,.9),Speed=NR(12,22),SpreadAngle=Vector2.new(45,45),Acceleration=V3(0,-75,0),RotSpeed=NR(-360,360),Rotation=NR(0,360)},
 Splinter={Texture=SQUARE,Color=CS(Color3.fromRGB(176,136,88)),Transparency=seq(0,0,.7,0,1,1),Size=NS(.22),
  Lifetime=NR(.3,.5),Speed=NR(6,11),SpreadAngle=Vector2.new(60,60),Acceleration=V3(0,-60,0),RotSpeed=NR(-500,500)},
 RingBig={Texture=RING,Color=CS(Color3.fromRGB(240,220,180)),Orientation=Enum.ParticleOrientation.VelocityPerpendicular,Transparency=seq(0,.15,1,1),
  Size=seq(0,1,1,13),Lifetime=NR(.38,.38),Speed=NR(.01,.01),SpreadAngle=Vector2.zero},
 RingSmall={Texture=RING,Color=CS(Color3.fromRGB(255,255,255)),Orientation=Enum.ParticleOrientation.VelocityPerpendicular,Transparency=seq(0,.3,1,1),
  Size=seq(0,.5,1,5),Lifetime=NR(.3,.3),Speed=NR(.01,.01),SpreadAngle=Vector2.zero},
}
local function init()
 if anchor and anchor.Parent then return end
 anchor=Instance.new("Part");anchor.Name="RTS_BattleFX";anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
 anchor.CastShadow=false;anchor.Transparency=1;anchor.Size=Vector3.one*.2
 attach=Instance.new("Attachment");attach.Parent=anchor
 emitters={}
 for name,spec in specs do
  local e=Instance.new("ParticleEmitter");e.Name=name;e.Rate=0;e.LockedToPart=false;e.EmissionDirection=Enum.NormalId.Top
  for k,v in spec do e[k]=v end;e.Parent=attach;emitters[name]=e
 end
 lights={}
 for i=1,3 do
  local p=Instance.new("Part");p.Name="RTS_BattleFXLight";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Transparency=1;p.Size=Vector3.one*.2
  local l=Instance.new("PointLight");l.Color=Color3.fromRGB(255,170,90);l.Range=22;l.Brightness=0;l.Shadows=false;l.Parent=p
  p.Parent=anchor;lights[i]={Part=p,Light=l,Until=0,Peak=0,Length=1}
 end
 numbers={};scorches={}
 anchor.Parent=workspace
end
-- Team chunks reuse one emitter per colour: changing an emitter's Color would recolour its live particles.
local function chunks(color)
 local key="Chunk"..color:ToHex()
 local e=emitters[key]
 if not e then
  e=emitters.Earth:Clone();e.Name=key;e.Color=CS(color);e.Size=NS(.6);e.Speed=NR(9,16);e.SpreadAngle=Vector2.new(60,60);e.Lifetime=NR(.55,.8);e.Parent=attach;emitters[key]=e
 end
 return e
end
local function emit(name,pos,n,dir)
 n=spend(math.max(1,math.floor(n*(low()and .5 or 1))))
 if n<=0 then return end
 local e=type(name)=="string"and emitters[name]or name
 -- EmissionDirection is Top, so point the anchor's up axis along dir.
 anchor.CFrame=dir and CFrame.lookAt(pos,pos+dir)*CFrame.Angles(-math.pi/2,0,0)or CFrame.new(pos)
 e:Emit(n)
end
local function flash(pos,brightness,range,seconds)
 if low()then return end
 for _,l in lights do
  if os.clock()>=l.Until then
   l.Part.CFrame=CFrame.new(pos+Vector3.new(0,3,0));l.Light.Range=range;l.Light.Brightness=brightness;l.Peak=brightness;l.Until=os.clock()+seconds;l.Length=seconds
   return
  end
 end
end

-- Burnt ground left by a siege blast: a soft dark smoke-texture decal that holds, then fades out over 4 s. Pooled (6, Low 3).
local function scorch(pos,radius)
 local slot
 for _,s in scorches do if not s.Active then slot=s;break end end
 if not slot then
  if #scorches>=(low()and 3 or 6)then
   for _,s in scorches do if not slot or s.Age>slot.Age then slot=s end end -- reuse the oldest
  else
   local p=Instance.new("Part");p.Name="RTS_Scorch";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Transparency=1
   local d=Instance.new("Decal");d.Face=Enum.NormalId.Top;d.Texture=SMOKE;d.Color3=Color3.fromRGB(34,26,20);d.Parent=p
   p.Parent=anchor;slot={Part=p,Decal=d};table.insert(scorches,slot)
  end
 end
 local w=math.clamp(radius*1.5,6,16)
 slot.Part.Size=Vector3.new(w,.05,w);slot.Part.CFrame=CFrame.new(pos+Vector3.new(0,.06,0))*CFrame.Angles(0,math.random()*math.pi*2,0)
 slot.Active=true;slot.Age=0;slot.Decal.Transparency=.15
end

function FX.init(o)opts=o or{};init()end

-- Siege splash (catapult stones): the server's splash radius sets the scale.
function FX.blast(pos,radius)
 init()
 if not near(pos)then return end
 local now=os.clock()
 for i=#blastAt,1,-1 do if now-blastAt[i]>.5 then table.remove(blastAt,i)end end
 if #blastAt>=4 then emit("Dust",pos,6);return end
 table.insert(blastAt,now)
 local k=math.clamp((radius or 7)/7,.7,1.6)
 emit("Core",pos+Vector3.new(0,1,0),2)
 emit("RingBig",pos+Vector3.new(0,.3,0),1)
 scorch(pos,radius or 7)
 emit("Earth",pos,14*k);emit("Grass",pos,8*k);emit("Dust",pos,6*k);emit("Smoke",pos+Vector3.new(0,1,0),3*k) -- light dust: units must stay readable
 flash(pos,1.8,12*k,.2) -- low and short: a strong light tints the whole army orange
 local cam=workspace.CurrentCamera
 if opts.Shake and cam then opts.Shake(math.clamp(.45*(1-(cam.CFrame.Position-pos).Magnitude/CULL),.06,.4))end
 if opts.Audio then opts.Audio:play("Blast",pos)end
end
-- Generic flat tactical marker (research procs) that used to be a flat neon disc.
function FX.pulse(pos)
 init()
 if not near(pos)then return end
 emit("RingSmall",pos+Vector3.new(0,.3,0),1)
 emit("Sparks",pos+Vector3.new(0,1,0),6)
end
-- Melee contact. Only the first contact of a front (no clash within 30 studs in the last 8 s) gets the big moment:
-- a dust ring, a spark spray, a shockwave, a short shake and a doubled clang. Later swings stay normal.
function FX.clash(pos)
 init()
 if not near(pos)then return end
 local now=os.clock()
 for i=#clashes,1,-1 do
  local c=clashes[i]
  if now-c.At>8 then table.remove(clashes,i)elseif(c.Pos-pos).Magnitude<30 then return end
 end
 table.insert(clashes,{Pos=pos,At=now})
 local ground=pos-Vector3.new(0,1.5,0)
 emit("RingBig",ground+Vector3.new(0,.3,0),1)
 emit("Dust",ground,12);emit("Sparks",pos,18);emit("Splinter",pos,8,Vector3.yAxis)
 flash(pos,1.2,10,.15)
 local cam=workspace.CurrentCamera
 if opts.Shake and cam then opts.Shake(math.clamp(.25*(1-(cam.CFrame.Position-pos).Magnitude/CULL),.04,.22))end
 if opts.Audio then opts.Audio:play("Clash",pos)end
end
-- A catapult or trebuchet released its stone: a dust kick at the arm.
function FX.launch(pos)
 init()
 if not near(pos)then return end
 emit("Dust",pos-Vector3.new(0,1,0),5);emit("Puff",pos,3)
end
-- A projectile finished its flight. kind from FX.kind; dir = its flight direction.
function FX.landing(kind,pos,dir)
 init()
 if not near(pos)then return end
 local back=dir and-dir
 if(kind=="Arrow"or kind=="Bolt")and opts.Audio then opts.Audio:play("ArrowHit",pos)end
 if kind=="Arrow"then emit("Puff",pos,2);emit("Splinter",pos,3,back)
 elseif kind=="Bolt"then emit("Puff",pos,4);emit("Splinter",pos,6,back);emit("Sparks",pos,4)
 elseif kind=="Ember"then emit("Embers",pos,6);emit("Puff",pos,2)
 elseif kind=="Magic"then if opts.Audio then opts.Audio:play("MagicHit",pos)end;emit("Core",pos,1);emit("Embers",pos,10);emit("RingSmall",pos,1);flash(pos,1.8,10,.18)
 elseif kind=="Powder"then emit("Smoke",pos,3);emit("Sparks",pos,5);flash(pos,1.5,9,.12)
 elseif kind=="Stone"then emit("Dust",pos,4);emit("Earth",pos,5)end
end
-- pass 227: a battering ram's iron cap hits. dir = the ram's facing; splinters fly back toward the crew.
function FX.ram(pos,dir)
 init()
 if not near(pos)then return end
 emit("Splinter",pos,12,dir and-dir);emit("Sparks",pos,10);emit("Dust",pos-Vector3.new(0,1,0),8);emit("Puff",pos,5)
 flash(pos,1.2,10,.12)
 local cam=workspace.CurrentCamera
 if opts.Shake and cam then opts.Shake(math.clamp(.3*(1-(cam.CFrame.Position-pos).Magnitude/CULL),.05,.28))end
 if opts.Audio then opts.Audio:play("RamHit",pos)end
end
-- A unit was hit. heavy: the hit took at least a fifth of its health.
function FX.hit(pos,heavy)
 init()
 if not near(pos)then return end
 emit("Sparks",pos,heavy and 14 or 7)
 emit("Puff",pos-Vector3.new(0,1.5,0),heavy and 4 or 1) -- a small dust kick on every hit, bigger on heavy ones
end
-- A unit fell: voxel chunks in its team colour fly up and away from the blow, with a dust puff at the feet.
function FX.death(pos,color,dir)
 init()
 if not near(pos)then return end
 emit(chunks(color),pos+Vector3.new(0,1,0),10,dir and(dir+Vector3.new(0,1.6,0)).Unit)
 emit("Dust",pos-Vector3.new(0,1.2,0),5)
 if opts.Audio then opts.Audio:play("Fall",pos)end
end
-- A castle lost a corner of its walls: blocks tumble off it, bounce once and are cleared away.
function FX.breach(pos,out,groundY,colours)
 init()
 if not near(pos)then return end
 emit("RingBig",Vector3.new(pos.X,groundY+.3,pos.Z),1);emit("Dust",pos,14);emit("Smoke",pos,6);emit("Earth",pos,14);flash(pos,1.6,18,.25)
 local cam=workspace.CurrentCamera
 if opts.Shake and cam then opts.Shake(math.clamp(.6*(1-(cam.CFrame.Position-pos).Magnitude/CULL),.1,.5))end
 if opts.Audio then opts.Audio:play("Collapse",pos)end
 if low()or Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true then return end
 local rnd=math.random;local blocks={};out=out.Unit
 for i=1,12 do
  local s=.8+rnd()*1.8
  local p=Instance.new("Part");p.Name="Masonry";p.Size=Vector3.new(s,s*.8,s);p.Color=colours[rnd(#colours)];p.Material=Enum.Material.SmoothPlastic
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Position=pos+Vector3.new(rnd()-.5,rnd()-.3,rnd()-.5)*4;p.Parent=workspace
  blocks[i]={Part=p,Vel=out*(5+rnd()*9)+Vector3.new((rnd()-.5)*8,6+rnd()*12,(rnd()-.5)*8),Spin=CFrame.Angles(rnd()*.16,rnd()*.16,rnd()*.16)}
 end
 task.spawn(function()
  local t0=os.clock()
  while os.clock()-t0<3.4 do
   local dt=math.min(task.wait(),.05)
   for _,c in blocks do if not c.Rest then
    c.Vel-=Vector3.new(0,55*dt,0);local at=c.Part.Position+c.Vel*dt;local floor=groundY+c.Part.Size.Y*.4
    if at.Y<=floor and c.Vel.Y<0 then
     at=Vector3.new(at.X,floor,at.Z)
     if c.Bounced then c.Rest=true else c.Bounced=true;c.Vel=Vector3.new(c.Vel.X*.5,-c.Vel.Y*.3,c.Vel.Z*.5);emit("Puff",at,2)end
    end
    c.Part.CFrame=CFrame.new(at)*c.Part.CFrame.Rotation*c.Spin
   end end
  end
  for _,c in blocks do c.Part:Destroy()end
 end)
end
-- Pass 214: a destroyed building collapses. The local replica (not a gameplay instance) tilts and sinks into the
-- ground in a cloud of dust and chunks of its own colour, then is removed. FX owns and destroys the model.
function FX.collapse(model)
 init()
 local ok,cf,size=pcall(model.GetBoundingBox,model)
 if not ok or not near(cf.Position)then model:Destroy();return end
 local base=cf.Position-Vector3.new(0,size.Y/2,0)
 local big,colour=0,Color3.fromRGB(150,140,128)
 for _,p in model:GetDescendants()do
  if p:IsA("BasePart")then
   p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
   local v=p.Size.X*p.Size.Y*p.Size.Z;if p.Transparency<.5 and v>big then big,colour=v,p.Color end
  elseif p:IsA("BillboardGui")or p:IsA("Highlight")then p:Destroy()end
 end
 local k=math.clamp(math.max(size.X,size.Z)/14,.8,2)
 emit("RingBig",base+Vector3.new(0,.3,0),1);scorch(base,6*k)
 emit("Dust",base,10*k);emit("Smoke",base+Vector3.new(0,2,0),5*k);emit(chunks(colour),base+Vector3.new(0,size.Y*.5,0),16*k)
 emit("Splinter",base+Vector3.new(0,size.Y*.3,0),10*k)
 flash(base,1.4,14*k,.25)
 local cam=workspace.CurrentCamera
 if opts.Shake and cam then opts.Shake(math.clamp(.5*(1-(cam.CFrame.Position-base).Magnitude/CULL),.08,.45))end
 if opts.Audio then opts.Audio:play("Collapse",base)end
 if low()or Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true then model:Destroy();return end
 local start=model:GetPivot();local tilt=(math.random()<.5 and-1 or 1)*math.rad(9);local t0=os.clock();local dusted=false
 task.spawn(function()
  while model.Parent do
   local a=math.clamp((os.clock()-t0)/1.5,0,1)
   model:PivotTo(CFrame.new(0,-size.Y*1.05*a*a,0)*start*CFrame.Angles(tilt*a,0,tilt*.5*a))
   if not dusted and a>.45 then dusted=true;emit("Dust",base,8*k);emit("Smoke",base+Vector3.new(0,1,0),4*k)end
   if a>=1 then break end
   task.wait()
  end
  model:Destroy()
 end)
end
-- Pass 214: construction finished: a dust ring at the base and a burst of golden sparks.
function FX.built(model)
 init()
 local ok,cf,size=pcall(model.GetBoundingBox,model)
 if not ok or not near(cf.Position)then return end
 local base=cf.Position-Vector3.new(0,size.Y/2,0)
 emit("RingBig",base+Vector3.new(0,.3,0),1);emit("Dust",base,8)
 emit("Embers",cf.Position+Vector3.new(0,size.Y/2,0),14)
end
-- Floating damage number for heavy hits; pooled, at most 8 at once (Low 4).
function FX.number(pos,text,color)
 init()
 if not near(pos)then return end
 local slot
 for _,n in numbers do if not n.Active then slot=n;break end end
 if not slot then
  if #numbers>=(low()and 4 or 8)then return end
  local p=Instance.new("Part");p.Name="RTS_DamageNumber";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Transparency=1;p.Size=Vector3.one*.2
  local bb=Instance.new("BillboardGui");bb.Size=UDim2.fromOffset(100,44);bb.AlwaysOnTop=true;bb.LightInfluence=0;bb.MaxDistance=CULL;bb.Parent=p
  local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.Font=Enum.Font.LuckiestGuy;t.TextScaled=true
  t.TextStrokeTransparency=0;t.TextStrokeColor3=Color3.fromRGB(28,18,10);t.Parent=bb
  local s=Instance.new("UIScale");s.Parent=t
  p.Parent=anchor;slot={Part=p,Gui=bb,Label=t,Scale=s};table.insert(numbers,slot)
 end
 slot.Active=true;slot.Age=0;slot.From=pos+Vector3.new(math.random()*1.2-.6,2.2,math.random()*1.2-.6)
 slot.Label.Text=text;slot.Label.TextColor3=color;slot.Part.CFrame=CFrame.new(slot.From);slot.Gui.Enabled=true
end
function FX.step(dt)
 if not anchor then return end
 local now=os.clock()
 for _,l in lights do
  if l.Light.Brightness>0 then l.Light.Brightness=now<l.Until and l.Peak*(l.Until-now)/l.Length or 0 end
 end
 for _,s in scorches do
  if s.Active then
   s.Age+=dt
   if s.Age>=5 then s.Active=false;s.Decal.Transparency=1;s.Part.CFrame=CFrame.new(0,-500,0)
   else s.Decal.Transparency=.15+.85*math.clamp((s.Age-1)/4,0,1)end
  end
 end
 for _,n in numbers do
  if n.Active then
   n.Age+=dt;local a=n.Age
   if a>=.9 then n.Active=false;n.Gui.Enabled=false
   else
    n.Scale.Scale=a<.12 and .6+a/.12*.65 or math.max(1,1.25-(a-.12)*2.5) -- pop to 1.25, settle at 1
    n.Part.CFrame=CFrame.new(n.From+Vector3.new(0,a*3,0))
    local fade=math.clamp((a-.55)/.35,0,1);n.Label.TextTransparency=fade;n.Label.TextStrokeTransparency=fade
   end
  end
 end
end
-- Classify a replicated projectile by shape and material (the packet carries no name). nil = not a projectile.
-- Mirrors the projectile parts made in RTSServer fireProjectile.
function FX.kind(data)
 local s,m=data.Size,data.Material
 if data.Spell119 or data.Ring or typeof(s)~="Vector3"then return nil end
 if data.Shape=="Ball"then
  if m=="Neon"then return"Magic"elseif m=="Metal"then return"Powder"elseif s.X>=1.2 then return"Stone"end
  return nil
 end
 if data.Shape=="Block"and s.Z>=1 and s.X<.5 then
  if m=="Neon"then return"Ember"end
  return s.Z>=3.5 and"Bolt"or"Arrow"
 end
 return nil
end
-- A flat neon cylinder is a tactical marker (RTSDevelopmentService:effect).
function FX.flatMarker(data)
 return data.Shape=="Cylinder"and data.Material=="Neon"and typeof(data.Size)=="Vector3"and data.Size.X<=.2 and not data.Ring and not data.Spell119
end
-- The splash marker colour used by RTSServer fireProjectile.
function FX.isSplash(color)
 return typeof(color)=="Color3"and math.abs(color.R*255-211)<2 and math.abs(color.G*255-149)<2 and math.abs(color.B*255-85)<2
end
-- Self-check for the classifier (runs once on require; cheap).
assert(FX.kind({Shape="Ball",Material="Slate",Size=Vector3.one*1.35})=="Stone"and FX.kind({Shape="Block",Material="Wood",Size=Vector3.new(.14,.14,2.6)})=="Arrow"
 and FX.kind({Shape="Block",Material="Metal",Size=Vector3.new(.31,.31,4.5)})=="Bolt"and FX.kind({Shape="Ball",Material="Neon",Size=Vector3.one*.8})=="Magic"
 and FX.kind({Shape="Cylinder",Material="Neon",Size=Vector3.new(.12,8,8)})==nil and FX.isSplash(Color3.fromRGB(211,149,85)),"RTSBattleFX classifier")
return FX
