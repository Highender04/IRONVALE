-- Match presentation (client only): the pregame versus screen and the post-battle victory stage.
-- Reads the match snapshot and never changes match state; START NOW sends the same request as the match panel.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Lighting=game:GetService("Lighting")
local Debris=game:GetService("Debris")
local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent.RTSInterfaceTheme90)
local UI=require(script.Parent.IronvaleUI)
local Modes=require(script.Parent.RTSMatchModes86)
local MapNames=require(script.Parent.RTSMapNames216)
local C=Theme.C
local player=Players.LocalPlayer
local Stage={}

local TEAM={Color3.fromRGB(58,120,220),Color3.fromRGB(206,58,48)}
local function teamColor(t)return TEAM[t]or Color3.fromRGB(150,150,150)end
local function make(class,parent,p)local x=Instance.new(class);for k,v in p do x[k]=v end;x.Parent=parent;return x end
local function tw(o,t,goal,style,dir)local x=Tween:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quart,dir or Enum.EasingDirection.Out),goal);x:Play();return x end
local function perkName(id)
 local ok,name=pcall(function()return require(script.Parent.Constants).King.Perks[id].Name end)
 return ok and name or nil
end

-- ---------------------------------------------------------------- versus screen
local vs
local function sides(state)
 local mine;for _,p in state.Participants or{}do if p.UserId==player.UserId then mine=p end end
 local myTeam=mine and mine.Team or 1
 local left,right={},{}
 for _,p in state.Participants or{}do
  local pl=Players:GetPlayerByUserId(p.UserId)
  local w,l=pl and pl:GetAttribute("RTS_Wins")or 0,pl and pl:GetAttribute("RTS_Losses")or 0
  table.insert(p.Team==myTeam and left or right,{UserId=p.UserId,Name=p.Name or"Commander",
   Title=string.format("Level %d · %s",pl and pl:GetAttribute("RTS_Level")or 1,pl and pl:GetAttribute("RTS_CommanderTitle")or"Commander"),
   Stats=string.format("%d wins · %d losses%s",w,l,w+l>0 and string.format(" · %d%% won",math.floor(w/(w+l)*100+.5))or""),
   Perk=perkName(p.Perk)})
 end
 local ok,size=pcall(Modes.teamSize,state.Mode);size=ok and size or 1
 local bots=state.BotCount or 0
 for _,t in {left,right}do
  while #t<size and bots>0 do bots-=1;t[#t+1]={Bot=true,Name="AI Commander",Title=(state.Difficulty or"Normal").." difficulty",Stats="Computer opponent"}end
 end
 return left,right,myTeam
end
local function commander(parent,info,right,color,order)
 local f=make("Frame",parent,{Name="Commander",LayoutOrder=order,Size=UDim2.fromOffset(460,116),BackgroundColor3=C.Ink,BackgroundTransparency=.2,BorderSizePixel=0})
 make("UICorner",f,{CornerRadius=UDim.new(0,12)})
 make("UIStroke",f,{Color=color,Transparency=.15,Thickness=2})
 local pic=make("ImageLabel",f,{Name="Portrait",Size=UDim2.fromOffset(100,100),Position=right and UDim2.new(1,-108,0,8)or UDim2.fromOffset(8,8),BackgroundColor3=color,BackgroundTransparency=.3,BorderSizePixel=0})
 make("UICorner",pic,{CornerRadius=UDim.new(0,10)})
 if info.UserId then
  task.spawn(function()
   local ok,url=pcall(function()return Players:GetUserThumbnailAsync(info.UserId,Enum.ThumbnailType.AvatarBust,Enum.ThumbnailSize.Size180x180)end)
   if ok and pic.Parent then pic.Image=url end
  end)
 else local icon=UI.icon(pic,"Castle",64);icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5)end
 local x=right and 16 or 122
 local function line(name,text,y,h,size,color,font)
  return make("TextLabel",f,{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.new(1,-138,0,h),BackgroundTransparency=1,Font=font or Theme.Strong,
   TextSize=size,TextColor3=color,TextXAlignment=right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
 end
 line("Name",info.Name,8,32,26,C.Bright,Theme.Heading)
 line("Title",info.Title,42,20,15,C.Gold)
 line("Stats",info.Stats,64,20,15,C.Text)
 return line("Status","",88,20,14,C.Muted)
end
local function close()
 if not vs then return end
 local g=vs.Gui;vs.Conn:Disconnect();vs=nil
 tw(g.Shade,.25,{BackgroundTransparency=1});for _,x in g.Shade:GetDescendants()do if x:IsA("GuiObject")then x.Visible=false end end
 Debris:AddItem(g,.3)
end
local function build(state)
 local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="RTSVersus",DisplayOrder=60,IgnoreGuiInset=true,ResetOnSpawn=false})
 gui:SetAttribute("RTS_PreserveTypography",true)
 local left,right,myTeam=sides(state)
 local mine,theirs=teamColor(myTeam),teamColor(myTeam==1 and 2 or 1)
 local shade=make("Frame",gui,{Name="Shade",Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BorderSizePixel=0})
 for i,c in {mine,theirs}do -- each side washed in its team colour, fading into the middle
  local half=make("Frame",shade,{Name=i==1 and"Ours"or"Theirs",Position=UDim2.fromScale(i==1 and 0 or .5,0),Size=UDim2.fromScale(.5,1),BackgroundColor3=c,BorderSizePixel=0})
  make("UIGradient",half,{Rotation=i==1 and 0 or 180,Transparency=NumberSequence.new(.45,1)})
 end
 local board=make("Frame",shade,{Name="Board",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(1280,720),BackgroundTransparency=1})
 local fit=make("UIScale",board,{})
 make("TextLabel",board,{Name="Mode",Text=string.upper(state.DisplayMode or state.Mode or"Battle"),Position=UDim2.fromOffset(0,40),Size=UDim2.new(1,0,0,24),BackgroundTransparency=1,Font=Theme.Strong,TextSize=18,TextColor3=C.Gold})
 make("TextLabel",board,{Name="Map",Text=MapNames.display(state.SelectedMap)or"",Position=UDim2.fromOffset(0,66),Size=UDim2.new(1,0,0,52),BackgroundTransparency=1,Font=Theme.Heading,TextSize=44,TextColor3=C.Bright})
 local mark=make("TextLabel",board,{Name="Versus",Text="VS",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(240,160),BackgroundTransparency=1,Font=Theme.Heading,TextSize=128,TextColor3=C.Gold,TextStrokeColor3=C.Edge,TextStrokeTransparency=0})
 local markScale=make("UIScale",mark,{Scale=2.2})
 local statuses={}
 for i,list in {left,right}do
  local col=make("Frame",board,{Name=i==1 and"OurSide"or"TheirSide",AnchorPoint=Vector2.new(i==1 and 0 or 1,.5),Position=UDim2.new(i-1,i==1 and 40 or -40,.52,0),Size=UDim2.fromOffset(460,400),BackgroundTransparency=1})
  make("UIListLayout",col,{Padding=UDim.new(0,14),VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder})
  for n,info in list do statuses[info.UserId or("bot"..i..n)]={Label=commander(col,info,i==2,i==1 and mine or theirs,n),Info=info}end
  local home=col.Position
  col.Position=home+UDim2.fromOffset(i==1 and -700 or 700,0) -- slide in from the screen edges
  tw(col,.5,{Position=home},Enum.EasingStyle.Back)
 end
 tw(markScale,.45,{Scale=1},Enum.EasingStyle.Back)
 local status=make("TextLabel",board,{Name="Status",Text="",Position=UDim2.new(0,0,1,-112),Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,Font=Theme.Strong,TextSize=22,TextColor3=C.Text})
 local start=make("TextButton",board,{Name="StartNow",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,1,-74),Size=UDim2.fromOffset(240,52),Text="START NOW",Font=Theme.Strong,TextSize=22,TextColor3=C.Ink,BackgroundColor3=C.Gold,BorderSizePixel=0,AutoButtonColor=true,Visible=false})
 make("UICorner",start,{CornerRadius=UDim.new(0,12)})
 start.Activated:Connect(function()
  local remote=game.ReplicatedStorage.RTS.Events:FindFirstChild("MatchAction")
  if remote then remote:FireServer("StartNow")end;start.Text="Starting…"
 end)
 local v={Gui=gui,Key=tostring(state.Round),Statuses=statuses,Status=status,Start=start}
 v.Conn=Run.RenderStepped:Connect(function()
  fit.Scale=math.min(gui.AbsoluteSize.X/1280,gui.AbsoluteSize.Y/720)
  local s=v.State;if not s then return end
  if s.LoadingStage=="Countdown"then
   status.Text="The battle begins in "..math.max(0,math.ceil((s.Deadline or 0)-workspace:GetServerTimeNow()))
  else
   local loaded=0;for _,p in s.Participants or{}do if p.Loaded then loaded+=1 end end
   status.Text=(s.BattlePrepared and"Waiting for players"or"Preparing the battlefield").." · "..loaded.."/"..#(s.Participants or{}).." ready"
  end
 end)
 return v
end
function Stage.versus(state)
 if typeof(state)~="table"or not state.Participant or state.Phase~="Countdown"then close();return end
 if vs and vs.Key~=tostring(state.Round)then close()end
 vs=vs or build(state);vs.State=state
 local loaded={};for _,p in state.Participants or{}do loaded[p.UserId]=p.Loaded end
 for id,s in vs.Statuses do
  local ready=s.Info.Bot or loaded[id]
  s.Label.Text=(s.Info.Perk and s.Info.Perk.." · "or"")..(ready and"READY ✓"or"Loading…")
  s.Label.TextColor3=ready and C.Green or C.Muted
 end
 local mine;for _,p in state.Participants or{}do if p.UserId==player.UserId then mine=p end end
 vs.Start.Visible=state.BattlePrepared==true and state.RequiredPlayers==1 and state.LoadingStage~="Countdown"and not(mine and mine.Loaded)
end

-- ---------------------------------------------------------------- victory stage
local ORIGIN=Vector3.new(0,1400,0) -- far above every map, built on the client only
local function part(parent,size,cf,color,props)
 local p=make("Part",parent,{Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,Size=size,CFrame=cf,Color=color,Material=Enum.Material.SmoothPlastic,TopSurface=Enum.SurfaceType.Smooth,BottomSurface=Enum.SurfaceType.Smooth})
 for k,v in props or{}do p[k]=v end;return p
end
local function castle(folder,at,banner,flames)
 local stone,dark,char=Color3.fromRGB(122,116,108),Color3.fromRGB(96,90,84),Color3.fromRGB(46,40,36)
 local function block(size,off,c,rot)return part(folder,size,CFrame.new(at+off)*(rot or CFrame.identity),c)end
 local function burn(p,size)
  make("Fire",p,{Size=size,Heat=18,Color=Color3.fromRGB(255,130,40),SecondaryColor=Color3.fromRGB(255,50,10)})
  flames[#flames+1]=make("PointLight",p,{Color=Color3.fromRGB(255,140,60),Range=40,Brightness=3,Shadows=false})
 end
 block(Vector3.new(30,46,26),Vector3.new(0,23,14),dark) -- keep
 burn(block(Vector3.new(30,2,26),Vector3.new(0,47,14),char),25)
 make("Smoke",block(Vector3.new(4,1,4),Vector3.new(0,50,14),char),{Size=40,RiseVelocity=10,Opacity=.3,Color=Color3.fromRGB(40,36,34)})
 block(Vector3.new(66,22,5),Vector3.new(0,11,-18),stone) -- front wall
 for x=-30,30,10 do if x~=0 then block(Vector3.new(5,4,5),Vector3.new(x,24,-18),stone)end end
 block(Vector3.new(14,16,1),Vector3.new(0,8,-20.7),Color3.fromRGB(28,22,18)) -- gate
 for _,s in {-1,1}do block(Vector3.new(5,22,40),Vector3.new(s*34,11,0),stone)end
 for i,pos in {Vector3.new(-36,0,-19),Vector3.new(36,0,-19),Vector3.new(-36,0,20),Vector3.new(36,0,20)}do
  local h=i==2 and 20 or 36 -- one front tower is broken
  block(Vector3.new(13,h,13),pos+Vector3.new(0,h/2,0),i%2==0 and dark or stone)
  local top=block(Vector3.new(14,2,14),pos+Vector3.new(0,h+1,0),char)
  if i~=2 then for _,o in {Vector3.new(-5,3,-5),Vector3.new(5,3,-5),Vector3.new(-5,3,5),Vector3.new(5,3,5)}do block(Vector3.new(3,4,3),pos+Vector3.new(0,h,0)+o,stone)end end
  burn(top,i==2 and 22 or 16)
  if i<=2 then make("Smoke",top,{Size=26,RiseVelocity=8,Opacity=.25,Color=Color3.fromRGB(50,46,44)})end
 end
 for k=1,7 do -- rubble below the broken tower
  block(Vector3.new(3+k%3*2,2+k%2*2,3+k%2*2),Vector3.new(36+(k*7%13)-6,1.5,-26-(k*5%7)),k%2==0 and dark or stone,CFrame.Angles(k*.7,k*1.3,k*.4))
 end
 for _,x in {-15,15}do -- the loser's banners, one already torn loose
  block(Vector3.new(7,13,.4),Vector3.new(x,13,-20.8),banner,x>0 and CFrame.Angles(0,0,.35)or nil)
 end
end
local function firework(folder,at)
 local hue=math.random()
 local rocket=part(folder,Vector3.new(.8,.8,.8),CFrame.new(at),Color3.fromHSV(hue,.5,1),{Material=Enum.Material.Neon,Shape=Enum.PartType.Ball})
 local a0=make("Attachment",rocket,{Position=Vector3.new(0,.4,0)});local a1=make("Attachment",rocket,{Position=Vector3.new(0,-.4,0)})
 make("Trail",rocket,{Attachment0=a0,Attachment1=a1,Lifetime=.5,LightEmission=1,Color=ColorSequence.new(Color3.fromHSV(hue,.4,1)),Transparency=NumberSequence.new(0,1),WidthScale=NumberSequence.new(1,0)})
 local apex=at+Vector3.new(math.random(-12,12),math.random(40,62),math.random(-8,8))
 tw(rocket,1.1,{CFrame=CFrame.new(apex)},Enum.EasingStyle.Quad)
 task.delay(1.1,function()
  if not rocket.Parent then return end
  rocket.Transparency=1
  local burst=make("ParticleEmitter",rocket,{Texture="rbxasset://textures/particles/sparkles_main.dds",Enabled=false,LightEmission=1,
   Color=ColorSequence.new(Color3.fromHSV(hue,.75,1),Color3.fromHSV((hue+.12)%1,.6,1)),Size=NumberSequence.new(1.6,0),
   Lifetime=NumberRange.new(1.2,1.9),Speed=NumberRange.new(26,44),SpreadAngle=Vector2.new(180,180),Drag=2.2,Acceleration=Vector3.new(0,-14,0)})
  burst:Emit(90)
  local flash=make("PointLight",rocket,{Color=Color3.fromHSV(hue,.5,1),Range=60,Brightness=6})
  tw(flash,1.2,{Brightness=0})
  Debris:AddItem(rocket,2.4)
 end)
end
local function joint(model,name)local m=model:FindFirstChild(name,true);return m and(m:IsA("Motor6D")or m:IsA("AnimationConstraint"))and m or nil end -- new avatar rigs use AnimationConstraints
local function avatar(info,folder)
 local model
 if info.UserId and info.UserId>0 then local ok,m=pcall(function()return Players:CreateHumanoidModelFromUserId(info.UserId)end);if ok then model=m end end
 if not model then -- bots: a plain commander in team colours
  local d=Instance.new("HumanoidDescription")
  local skin=Color3.fromRGB(234,184,146)
  d.HeadColor=skin;d.LeftArmColor=skin;d.RightArmColor=skin;d.TorsoColor=info.Color;d.LeftLegColor=Color3.fromRGB(60,54,50);d.RightLegColor=Color3.fromRGB(60,54,50)
  local ok,m=pcall(function()return Players:CreateHumanoidModelFromDescription(d,Enum.HumanoidRigType.R15)end);if ok then model=m end
 end
 if not model then return end
 model.Name=info.Name or"Commander"
 local hum=model:FindFirstChildOfClass("Humanoid");if hum then hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;hum.PlatformStand=true end
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then p.CanCollide=false;p.CanQuery=false;p.CanTouch=false end end
 for _,s in model:GetDescendants()do if s:IsA("Script")or s:IsA("LocalScript")or s:IsA("Animator")then s:Destroy()end end -- no Animator: it would reset the posed joints
 model.PrimaryPart=model:FindFirstChild("HumanoidRootPart");if model.PrimaryPart then model.PrimaryPart.Anchored=true end
 model.Parent=folder
 return model
end
local function tag(model,name,winner,color)
 local head=model:FindFirstChild("Head");if not head then return end
 local b=make("BillboardGui",head,{Size=UDim2.fromOffset(220,56),StudsOffset=Vector3.new(0,2.6,0),AlwaysOnTop=true,LightInfluence=0})
 make("TextLabel",b,{Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,Text=winner and"WINNER"or"",Font=Theme.Strong,TextSize=18,TextColor3=C.Gold,TextStrokeTransparency=.3})
 make("TextLabel",b,{Position=UDim2.fromOffset(0,22),Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,Text=name,Font=Theme.Strong,TextSize=22,TextColor3=winner and C.Bright or color:Lerp(C.Bright,.5),TextStrokeTransparency=.2})
end

function Stage.victory(state)
 if typeof(state)~="table"or state.Phase~="Results"or state.Winner==nil then return end
 local winTeam=state.Winner;local loseTeam=winTeam==1 and 2 or 1
 local winners,losers={},{}
 for _,r in state.Results or{}do
  local t=r.Team==winTeam and winners or losers
  if #t<3 then t[#t+1]={UserId=r.UserId,Name=r.Name or"Commander",Color=teamColor(r.Team)}end
 end
 if #winners==0 then winners[1]={Name="AI Commander",Color=teamColor(winTeam)}end
 if #losers==0 then losers[1]={Name="AI Commander",Color=teamColor(loseTeam)}end

 local pg=player:WaitForChild("PlayerGui")
 local hidden={}
 for _,g in pg:GetChildren()do if g:IsA("ScreenGui")and g.Enabled then g.Enabled=false;hidden[#hidden+1]=g end end
 player:SetAttribute("RTS_CutscenePlaying",true)
 local folder=make("Folder",workspace,{Name="RTSVictoryStage"})
 local O=ORIGIN
 part(folder,Vector3.new(2000,4,2000),CFrame.new(O-Vector3.new(0,2,0)),Color3.fromRGB(78,120,58))
 for i=1,6 do -- low hills hide the edge of the world
  part(folder,Vector3.new(260,90,260),CFrame.new(O+Vector3.new(-500+i*170,-30,420+(i%2)*120)),Color3.fromRGB(60+i*3,96,52),{Shape=Enum.PartType.Ball})
 end
 local flames={}
 castle(folder,O+Vector3.new(0,0,110),teamColor(loseTeam),flames)
 -- winners on a podium under a light, losers off to the side in the shade
 local podium=part(folder,Vector3.new(6+#winners*4.5,1.6,7),CFrame.new(O+Vector3.new(-3,.8,0)),Color3.fromRGB(150,142,130))
 part(folder,Vector3.new(.2,podium.Size.X+3,podium.Size.X+3),CFrame.new(O+Vector3.new(-3,1.65,0))*CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(255,228,160),{Shape=Enum.PartType.Cylinder,Material=Enum.Material.Neon,Transparency=.78})
 local lamp=part(folder,Vector3.new(1,1,1),CFrame.new(O+Vector3.new(-3,26,-3))*CFrame.Angles(-math.rad(80),0,0),Color3.new(),{Transparency=1})
 make("SpotLight",lamp,{Face=Enum.NormalId.Front,Angle=40,Range=40,Brightness=12,Color=Color3.fromRGB(255,236,190),Shadows=true})
 local cast={}
 local function place(list,winner)
  for i,info in list do
   local m=avatar(info,folder)
   if m then
    local x=winner and(-3+(i-(#list+1)/2)*4.5)or(8+(i-1)*4.2)
    local base=CFrame.new(O+Vector3.new(x,(winner and 1.6 or 0)+3,winner and 0 or 3))*CFrame.Angles(0,winner and 0 or .35,0) -- face the camera; losers turn towards the winners
    m:PivotTo(base)
    tag(m,info.Name,winner,info.Color)
    cast[#cast+1]={Model=m,Base=base,Winner=winner,Phase=i*.7,
     J={Neck=joint(m,"Neck"),Waist=joint(m,"Waist"),LS=joint(m,"LeftShoulder"),RS=joint(m,"RightShoulder"),LE=joint(m,"LeftElbow"),RE=joint(m,"RightElbow")}}
   end
  end
 end
 task.spawn(place,winners,true);task.spawn(place,losers,false) -- each avatar is a web request; build both lines at once

 local prevClock=Lighting.ClockTime;Lighting.ClockTime=17.7 -- a golden dusk so the fire and fireworks glow
 local grade=make("ColorCorrectionEffect",Lighting,{Name="RTSVictoryGrade",TintColor=Color3.fromRGB(255,222,196),Brightness=.06,Contrast=.12,Saturation=.12})
 local camera=workspace.CurrentCamera
 local prevType,prevCF,prevFov=camera.CameraType,camera.CFrame,camera.FieldOfView
 camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=50
 local wide=CFrame.lookAt(O+Vector3.new(-46,26,-70),O+Vector3.new(0,30,110))
 local near=CFrame.lookAt(O+Vector3.new(2,6.5,-22),O+Vector3.new(2,8,30))
 camera.CFrame=wide

 local won=player:GetAttribute("RTS_TeamId")==winTeam
 local gui=make("ScreenGui",pg,{Name="RTSVictoryStage",DisplayOrder=500,IgnoreGuiInset=true,ResetOnSpawn=false})
 gui:SetAttribute("RTS_PreserveTypography",true)
 local title=make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.06),Size=UDim2.new(1,0,0,110),BackgroundTransparency=1,
  Text=won and"VICTORY"or"DEFEAT",Font=Theme.Heading,TextSize=96,TextColor3=won and C.Gold or Color3.fromRGB(230,120,100),TextStrokeColor3=C.Edge,TextStrokeTransparency=0,TextTransparency=1})
 local titleScale=make("UIScale",title,{Scale=1.6})
 local sub=make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,.06,112),Size=UDim2.new(.8,0,0,30),BackgroundTransparency=1,
  Text=state.ResultReason or"",Font=Theme.Strong,TextSize=24,TextColor3=C.Bright,TextStrokeColor3=C.Edge,TextStrokeTransparency=.4,TextTransparency=1})
 local hint=make("TextButton",gui,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-28),Size=UDim2.fromOffset(240,44),BackgroundColor3=C.Ink,BackgroundTransparency=.35,
  Text="Continue",Font=Theme.Strong,TextSize=18,TextColor3=C.Bright,BorderSizePixel=0})
 make("UICorner",hint,{CornerRadius=UDim.new(0,12)})
 local done=false
 hint.Activated:Connect(function()done=true end)
 local key=UIS.InputBegan:Connect(function(i)if i.KeyCode==Enum.KeyCode.Escape or i.KeyCode==Enum.KeyCode.Space then done=true end end)

 local began=os.clock();local nextRocket=0;local moved=false
 local step=Run.RenderStepped:Connect(function()
  local t=os.clock()-began
  if t>nextRocket then nextRocket=t+.25+math.random()*.35;firework(folder,O+Vector3.new(math.random(-70,70),0,130+math.random(0,40)))end
  for _,f in flames do f.Brightness=2.4+math.noise(t*3,f.Range)*2.5 end
  if t>1.6 and not moved then moved=true;tw(camera,3.2,{CFrame=near},Enum.EasingStyle.Quad,Enum.EasingDirection.InOut)end
  if t>4.8 then camera.CFrame=near*CFrame.new(0,0,-math.min(t-4.8,6)*.25)end -- a slow push in while the title holds
  for _,c in cast do
   local j=c.J
   if c.Winner then -- jumping for joy, both fists up
    local s=t*6+c.Phase
    c.Model:PivotTo(c.Base+Vector3.new(0,math.abs(math.sin(s))*1.1,0))
    if j.RS then j.RS.Transform=CFrame.Angles(math.rad(165)+math.sin(s*2)*.15,0,-.35)end
    if j.LS then j.LS.Transform=CFrame.Angles(math.rad(165)+math.cos(s*2)*.15,0,.35)end
    if j.RE then j.RE.Transform=CFrame.Angles(.4,0,0)end
    if j.LE then j.LE.Transform=CFrame.Angles(.4,0,0)end
    if j.Neck then j.Neck.Transform=CFrame.Angles(.25,0,0)end
   else -- head hung, shoulders dropped
    local s=math.sin(t*1.1+c.Phase)*.04
    if j.Neck then j.Neck.Transform=CFrame.Angles(-.6,s,0)end
    if j.Waist then j.Waist.Transform=CFrame.Angles(-.28,0,s)end
    if j.RS then j.RS.Transform=CFrame.Angles(.12,0,.1)end
    if j.LS then j.LS.Transform=CFrame.Angles(.12,0,-.1)end
   end
  end
 end)
 task.delay(.9,function()
  tw(title,.5,{TextTransparency=0});tw(titleScale,.5,{Scale=1},Enum.EasingStyle.Back)
  task.wait(.4);tw(sub,.5,{TextTransparency=0})
 end)
 repeat task.wait(.1)until done or os.clock()-began>9 or player:GetAttribute("RTS_MatchPhase")~="Results"

 step:Disconnect();key:Disconnect();gui:Destroy();folder:Destroy();grade:Destroy()
 Lighting.ClockTime=prevClock
 camera.FieldOfView=prevFov;camera.CameraType=prevType==Enum.CameraType.Scriptable and Enum.CameraType.Custom or prevType
 if prevType==Enum.CameraType.Scriptable then camera.CFrame=prevCF end
 local ok,cam=pcall(function()return require(script.Parent.RTSCamera).Current end)
 if ok and cam then cam:restore();task.delay(.1,function()cam:establishView()end)end
 for _,g in hidden do if g.Parent then g.Enabled=true end end
 player:SetAttribute("RTS_CutscenePlaying",false)
end
return Stage
