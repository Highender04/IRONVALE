-- Story cutscenes (client only): letterbox, chapter title card, camera flights over the live battlefield,
-- typed subtitles and a cinematic grade. Cutscene.play yields until the scene ends or is skipped.
-- Shots: Overview | Enemy | Home | Front | Ruins | Rise. Everything it creates is removed on exit.
local Players=game:GetService("Players")
local Tween=game:GetService("TweenService")
local Lighting=game:GetService("Lighting")
local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent.RTSInterfaceTheme90)
local Cutscene={}
Cutscene.ShotSeconds=5
Cutscene.TitleSeconds=3.2
Cutscene.GoalSeconds=2.6

local player=Players.LocalPlayer
local ROMAN={"I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV"}
local function castles()
 local mine,enemy
 for _,o in workspace:GetDescendants()do
  if o:IsA("Model")and o:GetAttribute("RTS_BuildingType")=="Castle"and(o:GetAttribute("RTS_Health")or 1)>0 then
   local owner=tonumber(o:GetAttribute("RTS_OwnerUserId"))
   if owner==player.UserId then mine=o:GetPivot().Position
   elseif o:GetAttribute("RTS_TeamId")~=player:GetAttribute("RTS_TeamId")and owner then enemy=enemy or o:GetPivot().Position end
  end
 end
 return mine,enemy
end
Cutscene.castles=castles -- pass 214: the match intro remembers both Castles for the finale
-- Two camera frames (from, to) for a shot. home/enemy are castle positions; enemy may be remembered from the intro.
local function frames(shot,home,enemy)
 home=home or enemy or Vector3.zero;enemy=enemy or home+Vector3.new(0,0,200)
 local mid=(home+enemy)/2;local dir=Vector3.new(enemy.X-home.X,0,enemy.Z-home.Z)
 dir=dir.Magnitude>1 and dir.Unit or Vector3.new(0,0,1)
 local side=dir:Cross(Vector3.yAxis)
 local span=math.max(120,(enemy-home).Magnitude)
 if shot=="Overview"then
  return CFrame.lookAt(mid-side*span*.55+Vector3.new(0,span*.75,0),mid),CFrame.lookAt(mid+side*span*.25+Vector3.new(0,span*.55,0),mid)
 elseif shot=="Enemy"then
  return CFrame.lookAt(enemy-dir*90+side*40+Vector3.new(0,75,0),enemy+Vector3.new(0,8,0)),CFrame.lookAt(enemy-dir*50-side*16+Vector3.new(0,42,0),enemy+Vector3.new(0,10,0))
 elseif shot=="Home"then
  return CFrame.lookAt(home+dir*90-side*36+Vector3.new(0,60,0),home+Vector3.new(0,8,0)),CFrame.lookAt(home+dir*42+side*18+Vector3.new(0,26,0),home+Vector3.new(0,12,0))
 elseif shot=="Front"then
  return CFrame.lookAt(mid-dir*40+Vector3.new(0,62,0),enemy+Vector3.new(0,10,0)),CFrame.lookAt(mid+dir*10+Vector3.new(0,48,0),enemy+Vector3.new(0,12,0))
 elseif shot=="Ruins"then
  local a=CFrame.Angles(0,math.rad(70),0)
  return CFrame.lookAt(enemy+side*55+Vector3.new(0,62,0),enemy),CFrame.lookAt(enemy+a:VectorToWorldSpace(side)*45+Vector3.new(0,44,0),enemy)
 else -- Rise: from your Castle up into the sky
  return CFrame.lookAt(home+dir*25+Vector3.new(0,10,0),home+Vector3.new(0,14,0)),CFrame.lookAt(home-dir*40+Vector3.new(0,span*.6,0),mid)
 end
end
local function make(class,parent,props)local x=Instance.new(class);for k,v in props do x[k]=v end;x.Parent=parent;return x end
local function tw(obj,t,goal,style)local x=Tween:Create(obj,TweenInfo.new(t,style or Enum.EasingStyle.Quad,Enum.EasingDirection.InOut),goal);x:Play();return x end

-- scene = {Number=3, Title="The Orc Vanguard", Kind="Intro"|"Outro", Shots={{Shot="Enemy",Text="..."},...}, Final=bool, Goal=string?}
-- pass 214: optional TitleSeconds / ShotSeconds (short match intro and finale) and Kicker on an Outro (e.g. "DEFEAT").
-- enemyMemory: an enemy Castle position remembered from the intro (the Castle is gone by the outro).
function Cutscene.play(scene,enemyMemory)
 local camera=workspace.CurrentCamera
 local pg=player:WaitForChild("PlayerGui")
 local skipped=false
 local hidden={}
 local function hideScreens()
  for _,g in pg:GetChildren()do if g:IsA("ScreenGui")and g.Enabled and g.Name~="RTSCutscene"then g.Enabled=false;if not table.find(hidden,g)then hidden[#hidden+1]=g end end end
 end
 hideScreens()
 player:SetAttribute("RTS_CutscenePlaying",true)
 local gui=make("ScreenGui",pg,{Name="RTSCutscene",DisplayOrder=500,IgnoreGuiInset=true,ResetOnSpawn=false})
 local top=make("Frame",gui,{BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,Size=UDim2.new(1,0,0,0)})
 local bottom=make("Frame",gui,{BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,0)})
 local fade=make("Frame",gui,{BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,Size=UDim2.fromScale(1,1),BackgroundTransparency=0,ZIndex=5})
 local sub=make("TextLabel",bottom,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.58),Size=UDim2.new(.8,0,.66,0),Font=Theme.Body,TextSize=26,TextColor3=Color3.fromRGB(245,236,214),TextWrapped=true,Text="",ZIndex=3})
 -- pass 212: who is speaking (RTSStoryCast), above the subtitle in their colour
 local speakerLabel=make("TextLabel",bottom,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.04),Size=UDim2.new(.8,0,.26,0),Font=Theme.Strong,TextScaled=true,TextColor3=Theme.C.Gold,Text="",ZIndex=3})
 make("UITextSizeConstraint",speakerLabel,{MaxTextSize=20,MinTextSize=11})
 local Cast=require(script.Parent.RTSStoryCast)
 local kicker=make("TextLabel",gui,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.40),Size=UDim2.new(1,0,0,30),Font=Theme.Strong,TextSize=22,TextColor3=Theme.C.Gold,TextTransparency=1,ZIndex=6,Text=""})
 local title=make("TextLabel",gui,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,0,0,90),Font=Theme.Heading,TextSize=72,TextColor3=Color3.fromRGB(250,240,214),TextTransparency=1,TextStrokeTransparency=1,TextStrokeColor3=Color3.new(0,0,0),ZIndex=6,Text=""})
 local rule=make("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.585),Size=UDim2.fromOffset(0,2),BackgroundColor3=Theme.C.Gold,BorderSizePixel=0,ZIndex=6})
 -- pass 213: a click or tap anywhere moves to the next line; the Skip button (or Escape) ends the whole scene
 local advanceArea=make("TextButton",gui,{Name="Advance",BackgroundTransparency=1,Text="",Size=UDim2.fromScale(1,1),ZIndex=4,AutoButtonColor=false})
 local skip=make("TextButton",gui,{Name="SkipCutscene",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-20,0,16),Size=UDim2.fromOffset(190,44),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.25,Font=Theme.Strong,TextSize=18,TextColor3=Color3.fromRGB(245,236,214),Text="Skip cutscene  ⏭",ZIndex=8,AutoButtonColor=true})
 make("UICorner",skip,{CornerRadius=UDim.new(0,10)});make("UIStroke",skip,{Color=Theme.C.Gold,Transparency=.35,Thickness=1.5})
 local hint=make("TextLabel",gui,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-24,1,-10),Size=UDim2.fromOffset(260,22),BackgroundTransparency=1,Font=Theme.Body,TextSize=14,TextXAlignment=Enum.TextXAlignment.Right,TextColor3=Color3.fromRGB(200,190,170),Text="Click or tap to continue",ZIndex=8})
 local advance=false
 advanceArea.Activated:Connect(function()advance=true end)
 -- interludes: the speaker's crest, large, beside the subtitle
 local portrait=make("Frame",gui,{Name="Portrait",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,40,.84,-12),Size=UDim2.fromOffset(120,120),Visible=false,ZIndex=6})
 make("UICorner",portrait,{CornerRadius=UDim.new(1,0)})
 local portraitRing=make("UIStroke",portrait,{Thickness=4})
 local portraitLetter=make("TextLabel",portrait,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Font=Theme.Heading,TextSize=64,TextColor3=Color3.new(1,1,1),Text="",ZIndex=7})
 local grade=make("ColorCorrectionEffect",Lighting,{Name="RTSCutsceneGrade",Contrast=.12,Saturation=-.08,TintColor=Color3.fromRGB(255,238,214),Brightness=.02})
 local dof=make("DepthOfFieldEffect",Lighting,{Name="RTSCutsceneFocus",FarIntensity=.35,FocusDistance=60,InFocusRadius=45,NearIntensity=.2})
 local bloom=make("BloomEffect",Lighting,{Name="RTSCutsceneBloom",Intensity=.6,Size=28,Threshold=1.6})
 local typing=0
 local function stop()skipped=true end
 skip.Activated:Connect(stop)
 local key=UIS.InputBegan:Connect(function(i,processed)
  if processed then return end
  if i.KeyCode==Enum.KeyCode.Escape then stop()elseif i.KeyCode==Enum.KeyCode.Space or i.KeyCode==Enum.KeyCode.Return then advance=true end
 end)
 local function waitFor(seconds)local t=os.clock()+seconds;while os.clock()<t and not skipped do hideScreens();task.wait()end end
 -- a line's wait: ends early on a click/tap (the first click finishes the typing, the second moves on)
 local function hold(seconds,text)
  advance=false;local t=os.clock()+seconds
  while os.clock()<t and not skipped do
   hideScreens();task.wait()
   if advance then advance=false
    if sub.MaxVisibleGraphemes~=-1 and sub.MaxVisibleGraphemes<#(text or"")then typing+=1;sub.MaxVisibleGraphemes=-1 else break end
   end
  end
 end
 local function say(text)
  typing+=1;local id=typing;sub.Text=text;sub.MaxVisibleGraphemes=0
  task.spawn(function()for i=1,#text do if typing~=id or skipped then return end;sub.MaxVisibleGraphemes=i;task.wait(.028)end end)
 end

 local home,enemy=castles();enemy=enemy or script.Parent:GetAttribute("RTS_StoryEnemyCastle")or enemyMemory
 if typeof(scene.Focus)=="Vector3"then enemy=scene.Focus end -- pass 214: the finale films whichever Castle fell
 -- outro only: the fallen enemy Castle burns (smoke, flames, embers, glow). Intros film the real Castle,
 -- which the server reveals for the length of the intro, so nothing burns before the battle has started.
 local beacon
 if enemy and scene.Kind=="Outro"then
  beacon=make("Part",workspace,{Name="RTSCutsceneBeacon",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,Transparency=1,Size=Vector3.new(16,2,16),CFrame=CFrame.new(enemy+Vector3.new(0,4,0))})
  make("Smoke",beacon,{Color=Color3.fromRGB(70,64,60),Opacity=.55,RiseVelocity=14,Size=14})
  make("Fire",beacon,{Heat=18,Size=16,Color=Color3.fromRGB(255,140,40),SecondaryColor=Color3.fromRGB(200,40,20)})
  make("PointLight",beacon,{Color=Color3.fromRGB(255,120,50),Brightness=1.6,Range=40})
  make("ParticleEmitter",beacon,{Texture="rbxasset://textures/particles/sparkles_main.dds",Color=ColorSequence.new(Color3.fromRGB(255,170,60),Color3.fromRGB(255,80,30)),Rate=40,Lifetime=NumberRange.new(2,4),Speed=NumberRange.new(10,22),SpreadAngle=Vector2.new(30,30),Size=NumberSequence.new(.6,0),LightEmission=1})
 end
 local prevType,prevCF,prevFov=camera.CameraType,camera.CFrame,camera.FieldOfView
 camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=50
 tw(top,.6,{Size=UDim2.new(1,0,.12,0)});tw(bottom,.6,{Size=UDim2.new(1,0,.16,0)})
 -- title card over black
 local outro=scene.Kind=="Outro"
 local interlude=scene.Kind=="Interlude"
 kicker.Text=interlude and"INTERLUDE"or outro and scene.Kicker or outro and(scene.Final and"THE WAR IS WON"or"VICTORY")or((scene.Boss and"BOSS BATTLE · "or"")..(scene.Kicker or("CHAPTER "..(ROMAN[scene.Number]or tostring(scene.Number)))))
 title.Text=outro and(scene.Final and"Hero of Ironvale"or scene.Title)or scene.Title
 title.Size=UDim2.new(1,0,0,90);title.TextSize=60
 tw(kicker,.7,{TextTransparency=0});tw(title,1.1,{TextTransparency=0,TextStrokeTransparency=.4,TextSize=72},Enum.EasingStyle.Quart)
 tw(rule,1.1,{Size=UDim2.fromOffset(320,2)},Enum.EasingStyle.Quart)
 pcall(function()local s=make("Sound",gui,{SoundId="rbxasset://sounds/swordslash.wav",Volume=.45});s:Play()end)
 waitFor((scene.TitleSeconds or Cutscene.TitleSeconds)-.8)
 tw(kicker,.6,{TextTransparency=1});tw(title,.6,{TextTransparency=1,TextStrokeTransparency=1});tw(rule,.6,{Size=UDim2.fromOffset(0,2)})
 -- interlude: a slow circle round your Castle at dusk while the cast talks, each line with its speaker's crest
 if interlude then
  local center=(home or Vector3.zero)+Vector3.new(0,10,0)
  local spin=make("NumberValue",gui,{Value=0})
  local conn=spin.Changed:Connect(function(a)camera.CFrame=CFrame.lookAt(center+Vector3.new(math.cos(a)*70,34,math.sin(a)*70),center)end)
  camera.CFrame=CFrame.lookAt(center+Vector3.new(70,34,0),center);camera.FieldOfView=46
  Tween:Create(spin,TweenInfo.new(80,Enum.EasingStyle.Linear),{Value=math.pi*1.2}):Play()
  grade.TintColor=Color3.fromRGB(255,214,180);grade.Brightness=-.06
  tw(fade,.6,{BackgroundTransparency=.25});sub.ZIndex=7;speakerLabel.ZIndex=7 -- dusk dims the field, not the words
  for _,line in scene.Lines do
   if skipped then break end
   local who=Cast.get(line[1])
   portrait.Visible=who~=nil
   if who then
    portrait.BackgroundColor3=who.Color:Lerp(Color3.new(0,0,0),.35);portraitRing.Color=who.Color
    portraitLetter.Text=require(script.Parent.RTSStoryDialogue).initial(who.Name)
    speakerLabel.Text=string.upper(who.Name.."  ·  "..who.Title);speakerLabel.TextColor3=who.Color
   end
   local text="“"..line[2].."”";say(text)
   hold(math.clamp(2.5+#line[2]*.045,4,10),text)
  end
  portrait.Visible=false;conn:Disconnect()
 end
 for index,shot in(not interlude and scene.Shots or{})do
  if skipped then break end
  local a,b=frames(shot.Shot,home,enemy)
  camera.CFrame=a
  tw(fade,.45,{BackgroundTransparency=1})
  local who=Cast.get(shot.Speaker)
  speakerLabel.Text=who and string.upper(who.Name.."  ·  "..who.Title)or"";speakerLabel.TextColor3=who and who.Color or Theme.C.Gold
  local text=who and("“"..(shot.Text or"").."”")or shot.Text or""
  say(text)
  -- slow dolly plus a gentle push-in (narrowing field of view) so every shot breathes
  camera.FieldOfView=52
  local shotSeconds=scene.ShotSeconds or Cutscene.ShotSeconds
  local move=Tween:Create(camera,TweenInfo.new(shotSeconds,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=b,FieldOfView=44});move:Play()
  hold(shotSeconds-.45,text)
  move:Cancel()
  if index<#scene.Shots and not skipped then tw(fade,.4,{BackgroundTransparency=0});waitFor(.42)end
 end
 -- intros end on the chapter goal over black, so the player knows what to do when control returns
 typing+=1
 tw(fade,.35,{BackgroundTransparency=0});task.wait(.38)
 -- pass 213: intros end on the goal and what is at stake; outros on what the win brought to your claim
 local card=scene.Goal or scene.Pledge
 if card and not skipped then
  sub.Text="";speakerLabel.Text="";hint.Visible=false
  kicker.Text=scene.Goal and"YOUR GOAL"or scene.Final and"YOURS AT LAST"or"PLEDGED TO YOUR CLAIM"
  title.Text=card;title.TextSize=40;title.Size=UDim2.new(.8,0,0,110);title.TextWrapped=true
  local stakes=scene.Goal and scene.Stakes and make("TextLabel",gui,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.63),Size=UDim2.new(.7,0,0,60),Font=Theme.Strong,TextSize=22,TextWrapped=true,TextColor3=Color3.fromRGB(236,120,96),TextTransparency=1,ZIndex=6,Text="IF YOU FAIL: "..string.upper(scene.Stakes)})
  tw(kicker,.5,{TextTransparency=0});tw(title,.6,{TextTransparency=0,TextStrokeTransparency=.5});tw(rule,.6,{Size=UDim2.fromOffset(220,2)})
  if stakes then tw(stakes,.6,{TextTransparency=0})end
  waitFor(Cutscene.GoalSeconds+(stakes and 1 or 0))
 end
 key:Disconnect();gui:Destroy();grade:Destroy();dof:Destroy();bloom:Destroy();if beacon then beacon:Destroy()end
 camera.FieldOfView=prevFov;camera.CameraType=prevType==Enum.CameraType.Scriptable and Enum.CameraType.Custom or prevType
 if prevType==Enum.CameraType.Scriptable then camera.CFrame=prevCF end
 local cam=require(script.Parent.RTSCamera).Current
 if cam then cam:restore();task.delay(.1,function()cam:establishView()end)end
 for _,g in hidden do if g.Parent then g.Enabled=true end end
 player:SetAttribute("RTS_CutscenePlaying",false)
 return enemy
end
-- Length of an unskipped scene, so the server can hold the bots during an intro.
function Cutscene.length(shotCount)
 return Cutscene.TitleSeconds+shotCount*(Cutscene.ShotSeconds+.42)+.4+Cutscene.GoalSeconds+1 -- +1: the stakes line
end
return Cutscene
