-- King's Hill visuals (client only; the server owns the circle, the timer and the reward).
--  * FX.decorate(model): a stone ring with gold-capped pillars, a capture ring that fills with progress, two
--    counter-rotating rune rings, a floating spinning crown, a light pillar, waving banners and sparkles.
--    Rises out of the ground when it appears. Gold = free, blue = you hold it, red = an enemy, flicker = contested.
--  * FX.cutscene(info): a chest drops from the sky onto the circle, slams down, shakes, bursts open with confetti.
--    The winner gets the camera, letterbox bars and the big title; everyone else sees it in the world plus a banner.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local FX={}
local V3,CF,rad=Vector3.new,CFrame.new,math.rad
local GOLD,GOLD_HI=Color3.fromRGB(255,196,64),Color3.fromRGB(255,232,150)
-- map events: the theme colour comes from the server (one event per match, so a module-wide theme is enough)
local function theme(c)if typeof(c)=="Color3"then GOLD,GOLD_HI=c,c:Lerp(Color3.new(1,1,1),.45)end end
local MINE,ENEMY,STONE=Color3.fromRGB(90,170,255),Color3.fromRGB(255,80,70),Color3.fromRGB(78,74,80)
local SEG=36 -- capture ring segments
FX.Radius=14
FX.ChestScale=1.7

local function part(parent,props)
 local p=Instance.new("Part");p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Material=Enum.Material.SmoothPlastic
 for k,v in props do p[k]=v end
 p.Parent=parent
 return p
end
local function sfx(kind,pos,volume,pitch)
 local Audio=require(script.Parent.RTSAudio)
 local list=Audio.SFX[kind];local id=list and list[math.random(#list)]
 if not id then return end
 local a=Instance.new("Attachment");a.WorldPosition=pos;a.Parent=workspace.Terrain
 local s=Instance.new("Sound");s.SoundId=id;s.Volume=(volume or 1)*(Players.LocalPlayer:GetAttribute("RTS_SfxVolume")or .65)
 s.PlaybackSpeed=pitch or 1;s.RollOffMaxDistance=600;s.Parent=a;s:Play()
 Debris:AddItem(a,6)
end
local function ease(t)return 1-(1-t)^3 end
local function back(t)local c=1.70158;return 1+(c+1)*(t-1)^3+c*(t-1)^2 end -- overshoot pop

-- Shockwave: a flat neon ring that expands and fades.
local function shockwave(pos,color,size,time)
 local r=part(workspace,{Shape=Enum.PartType.Cylinder,Material=Enum.Material.Neon,Color=color,Transparency=.1,
  Size=V3(.25,2,2),CFrame=CF(pos+V3(0,.3,0))*CFrame.Angles(0,0,rad(90))})
 Tween:Create(r,TweenInfo.new(time or .7,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=V3(.25,size,size),Transparency=1}):Play()
 Debris:AddItem(r,(time or .7)+.1)
end
local function burst(pos,colors,count,speed,lifetime)
 local a=Instance.new("Attachment");a.WorldPosition=pos;a.Parent=workspace.Terrain
 local e=Instance.new("ParticleEmitter");e.Enabled=false
 e.Color=ColorSequence.new(colors[1],colors[2] or colors[1]);e.LightEmission=.6
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(1,.1)})
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.8,.1),NumberSequenceKeypoint.new(1,1)})
 e.Speed=NumberRange.new(speed*.6,speed);e.SpreadAngle=Vector2.new(180,180);e.Lifetime=NumberRange.new(lifetime*.6,lifetime)
 e.Acceleration=V3(0,-30,0);e.Drag=1.5;e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-300,300)
 e.Parent=a;e:Emit(count)
 Debris:AddItem(a,lifetime+.5)
end

-- The circle ----------------------------------------------------------------------------------------------------
-- hold=true: stays underground until handle.start() (the entrance cutscene starts it); otherwise rises at once.
function FX.decorate(model,hold)
 local disc=model:WaitForChild("Circle",5);if not disc then return end
 disc.LocalTransparencyModifier=1 -- the server's flat disc is the fallback; we draw our own
 local label=disc:FindFirstChild("Label");if label then label.Enabled=false end
 local centre=disc.Position-V3(0,.2,0)
 local R=FX.Radius
 theme(model:GetAttribute("RTS_EventColor"))
 local NAME=model:GetAttribute("RTS_EventTitle")or"KING'S HILL";local HOLD=model:GetAttribute("RTS_EventHold")or 15
 local HINT=string.format("Hold it %ds with your King: %s",HOLD,model:GetAttribute("RTS_EventReward")or"a Pet Chest")
 local root=Instance.new("Model");root.Name="RTSKingsHillFX";root.Parent=workspace
 local parts={} -- {Part, home CFrame} for the rise-up intro
 local function add(p)parts[#parts+1]={p,p.CFrame};return p end

 -- floor: dark inner disc, gold rim
 local floorPart=add(part(root,{Shape=Enum.PartType.Cylinder,Color=Color3.fromRGB(40,36,44),Material=Enum.Material.Slate,Size=V3(.3,R*2,R*2),CFrame=CF(centre+V3(0,.1,0))*CFrame.Angles(0,0,rad(90))}))
 add(part(root,{Shape=Enum.PartType.Cylinder,Color=GOLD,Material=Enum.Material.Neon,Transparency=.35,Size=V3(.2,R*2+1.2,R*2+1.2),CFrame=CF(centre+V3(0,.05,0))*CFrame.Angles(0,0,rad(90))}))
 -- capture ring: segments that light up with progress
 local segs={}
 for i=1,SEG do
  local a=(i-.5)/SEG*math.pi*2
  segs[i]=add(part(root,{Material=Enum.Material.Neon,Color=STONE,Size=V3(R*2*math.pi/SEG*.8,.35,1.3),
   CFrame=CF(centre+V3(math.sin(a)*(R-1),.35,math.cos(a)*(R-1)))*CFrame.Angles(0,a+math.pi/2,0)}))
 end
 -- pillars with gold caps on the rim
 local caps={}
 for i=1,8 do
  local a=i/8*math.pi*2
  local pos=centre+V3(math.sin(a)*(R+.6),0,math.cos(a)*(R+.6))
  add(part(root,{Color=STONE,Material=Enum.Material.Cobblestone,Size=V3(1.6,4,1.6),CFrame=CF(pos+V3(0,2,0))*CFrame.Angles(0,a,0)}))
  caps[i]=add(part(root,{Color=GOLD,Material=Enum.Material.Neon,Size=V3(1.1,.6,1.1),CFrame=CF(pos+V3(0,4.3,0))*CFrame.Angles(0,a,0)}))
 end
 -- banners on four tall poles
 local flags={}
 for i=1,4 do
  local a=i/4*math.pi*2+math.pi/4
  local pos=centre+V3(math.sin(a)*(R+2.4),0,math.cos(a)*(R+2.4))
  add(part(root,{Color=Color3.fromRGB(60,44,30),Material=Enum.Material.Wood,Size=V3(.4,11,.4),CFrame=CF(pos+V3(0,5.5,0))}))
  add(part(root,{Color=GOLD,Material=Enum.Material.Neon,Size=V3(.7,.7,.7),CFrame=CF(pos+V3(0,11.2,0))}))
  local f=add(part(root,{Color=GOLD,Material=Enum.Material.Fabric,Size=V3(.15,3.2,2.6),CFrame=CF(pos+V3(0,9,0))*CFrame.Angles(0,a,0)*CF(0,0,-1.5)}))
  flags[i]={Part=f,Hinge=CF(pos+V3(0,9,0))*CFrame.Angles(0,a,0),Phase=i}
 end
 -- two rune rings that spin in opposite directions
 local rings={}
 for r=1,2 do
  local ringR=r==1 and R*.62 or R*.42
  local n=r==1 and 28 or 20
  local list={}
  for i=1,n do
   local a=i/n*math.pi*2
   list[i]={Part=add(part(root,{Material=Enum.Material.Neon,Color=GOLD_HI,Transparency=.15,Size=V3(ringR*2*math.pi/n*(i%2==0 and .55 or .3),.18,.35),
    CFrame=CF(centre+V3(math.sin(a)*ringR,.32,math.cos(a)*ringR))*CFrame.Angles(0,a+math.pi/2,0)})),A=a}
  end
  rings[r]={List=list,R=ringR,Dir=r==1 and 1 or -1.6}
 end
 -- floating crown
 local crown={}
 local crownBase=centre+V3(0,11,0)
 local CS=1.8 -- crown scale
 for i=1,8 do
  local a=i/8*math.pi*2
  crown[#crown+1]={Part=part(root,{Material=Enum.Material.Neon,Color=GOLD,Size=V3(1.25,.8,.45)}),Off=CFrame.Angles(0,a,0)*CF(0,0,-1.5)}
  if i%2==0 then crown[#crown+1]={Part=part(root,{Material=Enum.Material.Neon,Color=GOLD_HI,Size=V3(.45,1.2,.45)}),Off=CFrame.Angles(0,a,0)*CF(0,.95,-1.5)*CFrame.Angles(0,0,rad(45))} end
  if i%2==1 then crown[#crown+1]={Part=part(root,{Material=Enum.Material.Neon,Color=Color3.fromRGB(220,60,90),Size=V3(.35,.35,.35)}),Off=CFrame.Angles(0,a,0)*CF(0,0,-1.75)} end
 end
 for _,c in crown do c.Part.Size*=CS;c.Off=c.Off-c.Off.Position+c.Off.Position*CS end
 local light=Instance.new("PointLight");light.Range=26;light.Brightness=2;light.Color=GOLD;light.Parent=crown[1].Part
 -- light pillar (beam) and rising sparkles
 local a0=Instance.new("Attachment");a0.WorldPosition=centre+V3(0,.4,0);a0.Parent=workspace.Terrain
 local a1=Instance.new("Attachment");a1.WorldPosition=centre+V3(0,70,0);a1.Parent=workspace.Terrain
 local beam=Instance.new("Beam");beam.Attachment0=a0;beam.Attachment1=a1;beam.FaceCamera=true;beam.LightEmission=1;beam.LightInfluence=0
 beam.Width0=9;beam.Width1=3;beam.Color=ColorSequence.new(GOLD)
 beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(.6,.8),NumberSequenceKeypoint.new(1,1)});beam.Parent=a0
 local sparkle=Instance.new("ParticleEmitter");sparkle.Rate=30;sparkle.Lifetime=NumberRange.new(2,3.5);sparkle.Speed=NumberRange.new(4,9)
 sparkle.SpreadAngle=Vector2.new(25,25);sparkle.EmissionDirection=Enum.NormalId.Top;sparkle.LightEmission=1;sparkle.Color=ColorSequence.new(GOLD_HI)
 sparkle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)});sparkle.Parent=a0
 -- glints drifting up off the whole floor (the floor cylinder lies on its side: local +X is world up)
 local glints=Instance.new("ParticleEmitter");glints.Rate=18;glints.Lifetime=NumberRange.new(1.5,2.5);glints.Speed=NumberRange.new(.8,2)
 glints.EmissionDirection=Enum.NormalId.Right;glints.LightEmission=1;glints.Color=ColorSequence.new(GOLD);glints.Size=NumberSequence.new(.25)
 glints.Parent=floorPart
 -- billboard: name, timer and a bar
 local board=Instance.new("BillboardGui");board.Size=UDim2.fromOffset(260,74);board.StudsOffsetWorldSpace=V3(0,15,0);board.AlwaysOnTop=true
 board.MaxDistance=700;board.Adornee=crown[1].Part;board.Parent=root
 local title=Instance.new("TextLabel");title.BackgroundTransparency=1;title.Size=UDim2.new(1,0,0,34);title.Font=Enum.Font.LuckiestGuy;title.TextScaled=true
 title.TextColor3=GOLD_HI;title.Text=NAME;title.Parent=board
 local ts=Instance.new("UIStroke");ts.Thickness=2.5;ts.Color=Color3.fromRGB(40,24,8);ts.Parent=title
 local sub=Instance.new("TextLabel");sub.BackgroundTransparency=1;sub.Position=UDim2.fromOffset(0,34);sub.Size=UDim2.new(1,0,0,18);sub.Font=Enum.Font.GothamBold
 sub.TextScaled=true;sub.TextColor3=Color3.new(1,1,1);sub.Text=HINT;sub.Parent=board
 local ss=Instance.new("UIStroke");ss.Thickness=1.5;ss.Parent=sub
 local bar=Instance.new("Frame");bar.Position=UDim2.new(.1,0,0,58);bar.Size=UDim2.new(.8,0,0,10);bar.BackgroundColor3=Color3.fromRGB(30,26,22);bar.Parent=board
 Instance.new("UICorner",bar).CornerRadius=UDim.new(1,0)
 local fill=Instance.new("Frame");fill.Size=UDim2.fromScale(0,1);fill.BackgroundColor3=GOLD;fill.Parent=bar
 Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)

 -- intro: everything rises out of the ground while the beam slams down and the crown falls from the sky
 local reduced=Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true
 local intro=reduced and 1 or 0
 local started=false
 local crownDrop=0 -- studs above its rest spot
 if not reduced then for _,e in parts do e[1].CFrame=e[2]-V3(0,6,0) end end
 local handle={Root=root,Centre=centre,CrownLand=1.7,Name=NAME,Hold=HOLD,Reward=model:GetAttribute("RTS_EventReward")or"a Pet Chest",Color=GOLD}
 function handle.start()
  if started then return end
  started=true
  beam.Enabled=true;sparkle.Enabled=true;glints.Enabled=true;board.Enabled=true
  shockwave(centre,GOLD,R*3.2,1)
  sfx("MagicHit",centre,1,.7)
 end
 if hold and not reduced then
  beam.Enabled=false;sparkle.Enabled=false;glints.Enabled=false;board.Enabled=false
  crownDrop=60
 else handle.start() end

 local clock=0
 local conn
 conn=Run.RenderStepped:Connect(function(dt)
  if not model.Parent then conn:Disconnect();root:Destroy();a0:Destroy();a1:Destroy();return end
  clock+=dt
  if not started then for _,c in crown do c.Part.CFrame=CF(crownBase+V3(0,crownDrop,0))*c.Off end;return end
  if crownDrop>0 then
   handle.DropT=(handle.DropT or 0)+dt
   local k=math.clamp(handle.DropT/handle.CrownLand,0,1)
   crownDrop=60*(1-k)^2.2
   if k>=1 then
    crownDrop=0
    shockwave(centre+V3(0,.5,0),GOLD_HI,R*2.2,.6)
    burst(crownBase,{GOLD_HI,GOLD},60,35,1.4)
    sfx("Blast",centre,.9,1.25)
   end
  end
  if intro<1 then
   intro=math.min(1,intro+dt/1.2)
   for i,e in parts do
    local t=math.clamp(intro*1.6-(i%9)*.06,0,1)
    e[1].CFrame=e[2]-V3(0,6*(1-back(t)),0)
   end
   beam.Width0=9+40*(1-ease(intro))
  end
  local holder=model:GetAttribute("RTS_HillHolder")or 0
  local progress=math.clamp(model:GetAttribute("RTS_HillProgress")or 0,0,1)
  local contested=model:GetAttribute("RTS_HillContested")==true
  local col=holder==Players.LocalPlayer.UserId and MINE or holder~=0 and ENEMY or GOLD
  if contested then col=(math.floor(clock*8)%2==0)and Color3.new(1,1,1)or ENEMY end
  -- capture ring fills clockwise; the leading segment pulses
  local lit=progress*SEG
  for i,s in segs do
   if i<=lit then s.Color=col;s.Transparency=0
   elseif i-1<lit then s.Color=col;s.Transparency=.5-.4*math.sin(clock*12)
   else s.Color=STONE;s.Transparency=.2 end
  end
  -- rune rings spin faster while someone is capturing
  local speed=holder~=0 and 2.2 or .6
  if intro>=1 then
   for _,ring in rings do
    for _,r in ring.List do
     local a=r.A+clock*.35*speed*ring.Dir
     r.Part.CFrame=CF(centre+V3(math.sin(a)*ring.R,.32+math.sin(clock*3+r.A*3)*.06,math.cos(a)*ring.R))*CFrame.Angles(0,a+math.pi/2,0)
     r.Part.Color=col:Lerp(GOLD_HI,.35)
    end
   end
   for _,f in flags do f.Part.CFrame=f.Hinge*CFrame.Angles(0,math.sin(clock*2.4+f.Phase)*.35,0)*CF(0,0,-1.5);f.Part.Color=col end
   for i,c in caps do c.Transparency=.15+.35*(.5+.5*math.sin(clock*3+i));c.Color=col end
  end
  -- crown: bob and spin; lifts higher and spins faster as the capture fills
  local cc=CF(crownBase+V3(0,crownDrop+math.sin(clock*1.8)*.6+progress*3,0))*CFrame.Angles(0,clock*(1+progress*4)+crownDrop*.25,0)*CFrame.Angles(rad(8)*math.sin(clock),0,0)
  for _,c in crown do c.Part.CFrame=cc*c.Off end
  light.Color=col;light.Brightness=2+progress*3+math.sin(clock*4)*.5
  beam.Color=ColorSequence.new(col);sparkle.Color=ColorSequence.new(col:Lerp(Color3.new(1,1,1),.4));glints.Color=ColorSequence.new(col)
  sparkle.Rate=30+progress*80
  local name=""
  if holder~=0 then local p=Players:GetPlayerByUserId(holder);name=p and p.DisplayName or"?" end
  sub.Text=contested and"CONTESTED!"or holder~=0 and string.format("%s  %d / %d",name,math.floor(progress*HOLD),HOLD)or HINT
  sub.TextColor3=contested and ENEMY or Color3.new(1,1,1)
  fill.Size=UDim2.fromScale(progress,1);fill.BackgroundColor3=col
 end)
 return handle
end

-- Entrance cutscene ---------------------------------------------------------------------------------------------
-- Plays once when a match starts with a King's Hill: cinema bars, the camera swoops in from high above, the beam
-- slams down, the circle rises, the crown falls from the sky, then the title. Skippable; reduced motion keeps the
-- camera still and shows the title only.
function FX.entrance(handle)
 local player=Players.LocalPlayer
 local cam=workspace.CurrentCamera
 local centre=handle.Centre
 local reduced=player:GetAttribute("RTS_ReducedMotion")==true
 local START,TITLE,BACK,END=.5,.5+handle.CrownLand+.2,4.4,5.1
 local gui=Instance.new("ScreenGui");gui.Name="RTSHillEntrance";gui.IgnoreGuiInset=true;gui.DisplayOrder=90;gui.ResetOnSpawn=false
 gui.Parent=player:WaitForChild("PlayerGui")
 local top=Instance.new("Frame");top.BackgroundColor3=Color3.new(0,0,0);top.BorderSizePixel=0;top.Size=UDim2.fromScale(1,0);top.Parent=gui
 local bot=top:Clone();bot.AnchorPoint=Vector2.new(0,1);bot.Position=UDim2.fromScale(0,1);bot.Parent=gui
 if not reduced then
  Tween:Create(top,TweenInfo.new(.45,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(1,.12)}):Play()
  Tween:Create(bot,TweenInfo.new(.45,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(1,.12)}):Play()
 end
 local flash=Instance.new("Frame");flash.BackgroundColor3=Color3.fromRGB(255,240,200);flash.BackgroundTransparency=1;flash.BorderSizePixel=0
 flash.Size=UDim2.fromScale(1,1);flash.ZIndex=5;flash.Parent=gui
 local kicker=Instance.new("TextLabel");kicker.BackgroundTransparency=1;kicker.AnchorPoint=Vector2.new(.5,.5);kicker.Position=UDim2.fromScale(.5,.2)
 kicker.Size=UDim2.fromScale(.5,.04);kicker.Font=Enum.Font.GothamBlack;kicker.TextScaled=true;kicker.TextColor3=GOLD;kicker.TextTransparency=1
 kicker.Text="THIS BATTLE";kicker.ZIndex=6;kicker.Parent=gui
 local title=Instance.new("TextLabel");title.BackgroundTransparency=1;title.AnchorPoint=Vector2.new(.5,.5);title.Position=UDim2.fromScale(.5,.29)
 title.Size=UDim2.fromScale(.8,.13);title.Font=Enum.Font.LuckiestGuy;title.TextScaled=true;title.TextColor3=Color3.new(1,1,1);title.ZIndex=6
 title.Text="A "..handle.Name.." APPEARS!";title.Parent=gui
 local st=Instance.new("UIStroke");st.Thickness=4;st.Color=Color3.fromRGB(50,26,6);st.Parent=title
 local grad=Instance.new("UIGradient");grad.Color=ColorSequence.new(GOLD_HI,GOLD);grad.Rotation=90;grad.Parent=title
 local scale=Instance.new("UIScale");scale.Scale=0;scale.Parent=title
 local sub=Instance.new("TextLabel");sub.BackgroundTransparency=1;sub.AnchorPoint=Vector2.new(.5,.5);sub.Position=UDim2.fromScale(.5,.39)
 sub.Size=UDim2.fromScale(.7,.045);sub.Font=Enum.Font.GothamBlack;sub.TextScaled=true;sub.TextColor3=Color3.new(1,1,1);sub.TextTransparency=1;sub.ZIndex=6
 sub.Text=string.format("Stand your King in the circle for %d seconds to win %s",handle.Hold,handle.Reward);sub.Parent=gui
 local ss=Instance.new("UIStroke");ss.Thickness=2.5;ss.Transparency=1;ss.Parent=sub
 local skip=Instance.new("TextButton");skip.AnchorPoint=Vector2.new(1,1);skip.Position=UDim2.new(1,-24,.88,-12);skip.Size=UDim2.fromOffset(110,34)
 skip.BackgroundColor3=Color3.fromRGB(20,16,12);skip.BackgroundTransparency=.3;skip.TextColor3=Color3.new(1,1,1);skip.Font=Enum.Font.GothamBold;skip.TextSize=14
 skip.Text="Skip >";skip.ZIndex=7;skip.Parent=gui;Instance.new("UICorner",skip).CornerRadius=UDim.new(0,8)

 local saved=cam.CFrame
 local t0=os.clock()
 local shake=0
 local function camAt(t)
  local k=ease(math.clamp(t/3.6,0,1))
  local a=rad(20)+k*rad(70)
  local dist=58-28*k
  local pos=centre+V3(math.sin(a)*dist,46-32*k,math.cos(a)*dist)
  local cf=CFrame.lookAt(pos,centre+V3(0,2+4*k,0))
  if shake>0 then cf*=CFrame.Angles((math.random()-.5)*shake*.07,(math.random()-.5)*shake*.07,0)end
  return cf
 end
 if not reduced then
  Run:BindToRenderStep("RTSHillEntrance",Enum.RenderPriority.Last.Value+50,function(dt) -- after the RTS camera
   local t=os.clock()-t0
   shake=math.max(0,shake-dt*2.5)
   local blend=ease(math.clamp(t/.8,0,1))*(1-ease(math.clamp((t-BACK)/(END-BACK),0,1)))
   cam.CFrame=saved:Lerp(camAt(t),blend)
  end)
 end
 local finished,begun,landed,titled=false,false,false,false
 local step
 local function finish()
  if finished then return end
  finished=true
  if step then step:Disconnect()end
  if not reduced then Run:UnbindFromRenderStep("RTSHillEntrance");cam.CFrame=saved end
  handle.start()
  for _,f in {top,bot}do Tween:Create(f,TweenInfo.new(.4),{Size=UDim2.fromScale(1,0)}):Play()end
  for _,o in {title,sub,kicker}do Tween:Create(o,TweenInfo.new(.35),{TextTransparency=1}):Play()end
  for _,o in {st,ss}do Tween:Create(o,TweenInfo.new(.35),{Transparency=1}):Play()end
  skip:Destroy();Debris:AddItem(gui,.6)
 end
 skip.Activated:Connect(finish)
 step=Run.RenderStepped:Connect(function()
  local t=os.clock()-t0
  if not begun and t>=START then
   begun=true;shake=1.2;handle.start()
   flash.BackgroundTransparency=.2;Tween:Create(flash,TweenInfo.new(.5),{BackgroundTransparency=1}):Play()
   burst(centre+V3(0,1,0),{Color3.fromRGB(140,120,100),Color3.fromRGB(90,80,70)},60,30,1.2) -- dust
   sfx("Blast",centre,1.1,.7)
   kicker.TextTransparency=0;kicker.Position=UDim2.fromScale(.5,.17)
   Tween:Create(kicker,TweenInfo.new(.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.fromScale(.5,.2)}):Play()
  end
  if not landed and t>=START+handle.CrownLand then landed=true;shake=.8 end
  if not titled and t>=TITLE then
   titled=true
   Tween:Create(scale,TweenInfo.new(.55,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
   title.Rotation=6;Tween:Create(title,TweenInfo.new(.6,Enum.EasingStyle.Elastic,Enum.EasingDirection.Out),{Rotation=0}):Play()
   task.delay(.3,function()if finished then return end
    Tween:Create(sub,TweenInfo.new(.3),{TextTransparency=0}):Play();Tween:Create(ss,TweenInfo.new(.3),{Transparency=0}):Play()end)
  end
  if titled then grad.Offset=Vector2.new(0,math.sin(t*4)*.25)end
  if t>=END then finish()end
 end)
end

-- The chest ----------------------------------------------------------------------------------------------------
local function buildChest()
 local m=Instance.new("Model");m.Name="RTSHillChest"
 local WOOD,DARK=Color3.fromRGB(122,74,38),Color3.fromRGB(80,46,22)
 local base=part(m,{Name="Base",Color=WOOD,Material=Enum.Material.WoodPlanks,Size=V3(4,2.4,2.8)})
 local body={{base,CF()}}
 local function on(p,off)body[#body+1]={p,off};return p end
 for _,x in {-1.75,1.75}do on(part(m,{Color=GOLD,Material=Enum.Material.Neon,Size=V3(.4,2.5,2.9)}),CF(x,0,0))end
 on(part(m,{Color=DARK,Material=Enum.Material.Wood,Size=V3(4.05,.35,2.85)}),CF(0,-1.05,0))
 local lock=on(part(m,{Color=GOLD,Material=Enum.Material.Neon,Size=V3(.7,.8,.25)}),CF(0,.6,-1.45))
 -- lid pieces, offsets measured from the hinge on the back top edge
 local lid={}
 local function onLid(p,off)lid[#lid+1]={p,off};return p end
 onLid(part(m,{Color=WOOD,Material=Enum.Material.WoodPlanks,Size=V3(4,.6,2.8)}),CF(0,.3,-1.4))
 onLid(part(m,{Color=WOOD,Material=Enum.Material.WoodPlanks,Size=V3(4,.5,2.2)}),CF(0,.85,-1.4))
 onLid(part(m,{Color=WOOD,Material=Enum.Material.WoodPlanks,Size=V3(4,.35,1.3)}),CF(0,1.25,-1.4))
 for _,x in {-1.75,1.75}do onLid(part(m,{Color=GOLD,Material=Enum.Material.Neon,Size=V3(.42,1.5,2.9)}),CF(x,.7,-1.4))end
 local glow=Instance.new("PointLight");glow.Range=18;glow.Brightness=0;glow.Color=GOLD_HI;glow.Parent=lock
 local S=FX.ChestScale
 for _,list in {body,lid}do for _,e in list do e[1].Size*=S;e[2]=e[2]-e[2].Position+e[2].Position*S end end
 m.PrimaryPart=base;m.Parent=workspace
 local chest={Model=m,Glow=glow}
 -- body at cf; the lid swings open around the back top edge by lidAngle degrees
 function chest.place(cf,lidAngle)
  for _,e in body do e[1].CFrame=cf*e[2]end
  local hinge=cf*CF(0,1.2*FX.ChestScale,1.4*FX.ChestScale)*CFrame.Angles(rad(lidAngle or 0),0,0)
  for _,e in lid do e[1].CFrame=hinge*e[2]end
 end
 return chest
end

-- Cutscene ------------------------------------------------------------------------------------------------------
-- info={Centre=Vector3, Winner=bool, Name=string, Chest=bool}
function FX.cutscene(info)
 local player=Players.LocalPlayer
 local pg=player:WaitForChild("PlayerGui")
 local cam=workspace.CurrentCamera
 local centre=info.Centre
 local winner=info.Winner==true
 theme(info.Color)
 local NAME=typeof(info.Title)=="string"and info.Title or"KING'S HILL"
 local reduced=player:GetAttribute("RTS_ReducedMotion")==true
 local chest=buildChest()
 local DROP,LAND,SHAKE,OPEN=.5,1.15,1.6,2.6
 local END=winner and 5.2 or 4.2

 -- screen layer: letterbox and big title for the winner, a banner for everyone else
 local gui=Instance.new("ScreenGui");gui.Name="RTSHillCutscene";gui.IgnoreGuiInset=true;gui.DisplayOrder=90;gui.ResetOnSpawn=false;gui.Parent=pg
 local top,bot
 if winner then
  top=Instance.new("Frame");top.BackgroundColor3=Color3.new(0,0,0);top.BorderSizePixel=0;top.Size=UDim2.fromScale(1,0);top.Parent=gui
  bot=top:Clone();bot.AnchorPoint=Vector2.new(0,1);bot.Position=UDim2.fromScale(0,1);bot.Parent=gui
  Tween:Create(top,TweenInfo.new(.45,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(1,.12)}):Play()
  Tween:Create(bot,TweenInfo.new(.45,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(1,.12)}):Play()
 end
 local flash=Instance.new("Frame");flash.BackgroundColor3=Color3.new(1,1,1);flash.BackgroundTransparency=1;flash.BorderSizePixel=0
 flash.Size=UDim2.fromScale(1,1);flash.ZIndex=5;flash.Parent=gui
 if not winner then flash.Visible=false end
 local title=Instance.new("TextLabel");title.BackgroundTransparency=1;title.AnchorPoint=Vector2.new(.5,.5);title.Position=UDim2.fromScale(.5,winner and .3 or .16)
 title.Size=UDim2.fromScale(.8,winner and .14 or .07);title.Font=Enum.Font.LuckiestGuy;title.TextScaled=true;title.TextColor3=Color3.new(1,1,1);title.ZIndex=6
 title.Text=winner and(NAME.." TAKEN!")or(tostring(info.Name).." took the "..NAME.."!");title.Parent=gui
 local st=Instance.new("UIStroke");st.Thickness=4;st.Color=Color3.fromRGB(50,26,6);st.Parent=title
 local grad=Instance.new("UIGradient");grad.Color=ColorSequence.new(GOLD_HI,GOLD);grad.Rotation=90;grad.Parent=title
 local titleScale=Instance.new("UIScale");titleScale.Scale=0;titleScale.Parent=title
 local sub=Instance.new("TextLabel");sub.BackgroundTransparency=1;sub.AnchorPoint=Vector2.new(.5,.5);sub.Position=UDim2.fromScale(.5,winner and .41 or .23)
 sub.Size=UDim2.fromScale(.6,.05);sub.Font=Enum.Font.GothamBlack;sub.TextScaled=true;sub.TextColor3=Color3.new(1,1,1);sub.TextTransparency=1;sub.ZIndex=6
 sub.Text=winner and(info.Chest~=false and(typeof(info.Gain)=="string"and info.Gain or"+1 PET CHEST  ·  open it in Pets")or"Glory to the crown!")or("They won "..(typeof(info.Reward)=="string"and info.Reward or"a Pet Chest"));sub.Parent=gui
 local ss=Instance.new("UIStroke");ss.Thickness=2.5;ss.Transparency=1;ss.Parent=sub
 local skip
 if winner then
  skip=Instance.new("TextButton");skip.AnchorPoint=Vector2.new(1,1);skip.Position=UDim2.new(1,-24,.88,-12);skip.Size=UDim2.fromOffset(110,34)
  skip.BackgroundColor3=Color3.fromRGB(20,16,12);skip.BackgroundTransparency=.3;skip.TextColor3=Color3.new(1,1,1);skip.Font=Enum.Font.GothamBold;skip.TextSize=14
  skip.Text="Skip >";skip.ZIndex=7;skip.Parent=gui;Instance.new("UICorner",skip).CornerRadius=UDim.new(0,8)
 end

 -- camera (winner only): ease in to an orbit around the circle, then ease back to where the player was
 local saved=cam.CFrame
 local t0=os.clock()
 local finished=false
 local shake=0
 local function camAt(t)
  local a=rad(35)+t*.28
  local dist=36-math.min(t,2.6)*3.5
  local pos=centre+V3(math.sin(a)*dist,17-math.min(t,2.6)*2,math.cos(a)*dist)
  local cf=CFrame.lookAt(pos,centre+V3(0,t>OPEN and 6 or 3,0))
  if shake>0 and not reduced then cf*=CFrame.Angles((math.random()-.5)*shake*.06,(math.random()-.5)*shake*.06,0) end
  return cf
 end
 if winner then
  Run:BindToRenderStep("RTSHillCutscene",Enum.RenderPriority.Last.Value+50,function(dt) -- after the RTS camera
   local t=os.clock()-t0
   shake=math.max(0,shake-dt*3)
   local blend=ease(math.clamp(t/.7,0,1))*(1-ease(math.clamp((t-(END-.7))/.7,0,1)))
   cam.CFrame=saved:Lerp(camAt(t),blend)
  end)
 end

 -- comet trail on the chest while it falls
 local ta=Instance.new("Attachment");ta.Position=V3(0,1.2,0);ta.Parent=chest.Model.PrimaryPart
 local tb=Instance.new("Attachment");tb.Position=V3(0,-1.2,0);tb.Parent=chest.Model.PrimaryPart
 local trail=Instance.new("Trail");trail.Attachment0=ta;trail.Attachment1=tb;trail.Lifetime=.35;trail.LightEmission=1
 trail.Color=ColorSequence.new(GOLD_HI,GOLD);trail.Transparency=NumberSequence.new(0,1);trail.Parent=chest.Model.PrimaryPart

 local rest=CF(centre+V3(0,1.35*FX.ChestScale,0))*CFrame.Angles(0,rad(25),0)
 local landed,opened,popped=false,false,false
 local step
 local function finish()
  if finished then return end
  finished=true
  if step then step:Disconnect()end
  if winner then Run:UnbindFromRenderStep("RTSHillCutscene")end
  for _,p in chest.Model:GetDescendants()do if p:IsA("BasePart")then Tween:Create(p,TweenInfo.new(.4),{Transparency=1,Size=p.Size*.2}):Play()end end
  Debris:AddItem(chest.Model,.5)
  for _,f in {top,bot}do if f then Tween:Create(f,TweenInfo.new(.4),{Size=UDim2.fromScale(1,0)}):Play()end end
  Tween:Create(title,TweenInfo.new(.35),{TextTransparency=1}):Play();Tween:Create(st,TweenInfo.new(.35),{Transparency=1}):Play()
  Tween:Create(sub,TweenInfo.new(.35),{TextTransparency=1}):Play();Tween:Create(ss,TweenInfo.new(.35),{Transparency=1}):Play()
  if skip then skip:Destroy()end
  Debris:AddItem(gui,.6)
 end
 if skip then skip.Activated:Connect(function()cam.CFrame=saved;finish()end)end

 step=Run.RenderStepped:Connect(function()
  local t=os.clock()-t0
  if t<DROP then
   chest.place(rest+V3(0,90,0),0)
  elseif t<LAND then -- falling, spinning, accelerating
   local k=(t-DROP)/(LAND-DROP)
   chest.place(rest*CFrame.Angles(0,(1-k)*rad(270),0)+V3(0,90*(1-k*k),0),0)
  elseif t<OPEN then
   if not landed then
    landed=true;trail.Enabled=false;shake=1
    shockwave(centre,GOLD,FX.Radius*3,.8);shockwave(centre,Color3.new(1,1,1),FX.Radius*1.6,.45)
    burst(centre+V3(0,.5,0),{Color3.fromRGB(140,120,100),Color3.fromRGB(90,80,70)},50,28,1.1) -- dust
    burst(centre+V3(0,1,0),{GOLD_HI,GOLD},40,40,1.2)
    sfx("Blast",centre,1.2,.85)
    flash.BackgroundTransparency=.35;Tween:Create(flash,TweenInfo.new(.35),{BackgroundTransparency=1}):Play()
   end
   -- squash on landing, then shakes that grow while it starts to glow
   local k=t-LAND
   local squash=k<.25 and 1-.25*math.sin(k/.25*math.pi)or 1
   local wiggle=t>SHAKE and math.sin((t-SHAKE)*28)*rad(4+(t-SHAKE)*9)or 0
   local hop=t>SHAKE and math.abs(math.sin((t-SHAKE)*14))*.35 or 0
   chest.place(rest*CF(0,-(1-squash)*1.2+hop,0)*CFrame.Angles(0,0,wiggle),0)
   chest.Glow.Brightness=math.max(0,t-SHAKE)*4
  else
   if not opened then
    opened=true;shake=.7
    burst(centre+V3(0,5,0),{Color3.fromRGB(255,80,120),Color3.fromRGB(90,200,255)},70,55,2.2) -- confetti
    burst(centre+V3(0,5,0),{GOLD_HI,Color3.fromRGB(140,255,140)},70,50,2.2)
    burst(centre+V3(0,5,0),{Color3.new(1,1,1),GOLD},40,70,1)
    shockwave(centre+V3(0,4,0),GOLD_HI,30,.6)
    sfx("MagicHit",centre,1.3,1.2)
    flash.BackgroundTransparency=.15;Tween:Create(flash,TweenInfo.new(.5),{BackgroundTransparency=1}):Play()
    -- god rays: thin neon blades fanning up out of the chest
    for i=1,7 do
     local base=CF(centre+V3(0,2.6*FX.ChestScale,0))*CFrame.Angles(0,i/7*math.pi*2,rad(-18+i*5))
     local ray=part(workspace,{Material=Enum.Material.Neon,Color=GOLD_HI,Transparency=.2,Size=V3(.5,.1,.5),CFrame=base})
     Tween:Create(ray,TweenInfo.new(.5,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=V3(.5,18,.5),CFrame=base*CF(0,9,0)}):Play()
     Tween:Create(ray,TweenInfo.new(1.4,Enum.EasingStyle.Quad,Enum.EasingDirection.In,0,false,1),{Transparency=1}):Play()
     Debris:AddItem(ray,2.6)
    end
   end
   chest.place(rest,110*back(math.clamp((t-OPEN)/.35,0,1)))
   chest.Glow.Brightness=6+math.sin(t*10)*1.5
   if not popped and t>OPEN+.15 then
    popped=true
    Tween:Create(titleScale,TweenInfo.new(.55,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
    title.Rotation=-8;Tween:Create(title,TweenInfo.new(.6,Enum.EasingStyle.Elastic,Enum.EasingDirection.Out),{Rotation=0}):Play()
    task.delay(.3,function()
     Tween:Create(sub,TweenInfo.new(.3),{TextTransparency=0}):Play();Tween:Create(ss,TweenInfo.new(.3),{Transparency=0}):Play()
    end)
   end
   if popped then grad.Offset=Vector2.new(0,math.sin(t*4)*.25)end
   if t>=END then finish()end
  end
 end)
end

return FX
