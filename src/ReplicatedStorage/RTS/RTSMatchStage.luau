-- Match presentation (client only): the pregame versus screen and the post-battle victory stage.
-- Reads the match snapshot and never changes match state; START NOW sends the same request as the match panel.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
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
-- Backdrop: the loser's castle burning at dusk, rendered in Blender (art/victory/ruined_castle.py + post.py), 2x2 tiles
-- because Roblox shrinks images past 1024. The avatars stand in a ViewportFrame whose camera matches the render's
-- (art/victory/out/camera.json), so they land on the painted podium.
local TILES={ -- by the losing team: its banners fly on the burning castle
 [1]={"rbxassetid://122286970239307","rbxassetid://106265083644415","rbxassetid://106014436025104","rbxassetid://129582731744014"},
 [2]={"rbxassetid://106641229548021","rbxassetid://138477380276998","rbxassetid://104655264919946","rbxassetid://98891173477153"},
}
local CAM=CFrame.lookAt(Vector3.new(0,7,228),Vector3.new(0,30,0));local FOV=50
local PODIUM=Vector3.new(-7,1.5,196)
local function project(p) -- world point -> scale position inside the 16:9 scene
 local r=CAM:PointToObjectSpace(p);local k=math.tan(math.rad(FOV/2))
 return UDim2.fromScale(.5+r.X/-r.Z/k/(16/9)/2,.5-r.Y/-r.Z/k/2)
end
local function joint(model,name)local m=model:FindFirstChild(name,true);return m and(m:IsA("Motor6D")or m:IsA("AnimationConstraint"))and m or nil end -- new avatar rigs use AnimationConstraints
local function avatar(info,parent)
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
 local hum=model:FindFirstChildOfClass("Humanoid");if hum then hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
 for _,s in model:GetDescendants()do if s:IsA("Script")or s:IsA("LocalScript")or s:IsA("Animator")then s:Destroy()end end -- no Animator: it would reset the posed joints
 model.PrimaryPart=model:FindFirstChild("HumanoidRootPart");if model.PrimaryPart then model.PrimaryPart.Anchored=true end
 pcall(function()model:ScaleTo(info.UserId and info.UserId>0 and 1.3 or .95)end) -- heroes a little larger than life; the blocky bot body is already wide
 model.Parent=parent
 return model
end
local function stand(model,at,yaw) -- feet on the ground at `at`, turned by yaw
 model:PivotTo(CFrame.new(at)*CFrame.Angles(0,yaw,0))
 local cf,size=model:GetBoundingBox()
 model:PivotTo(model:GetPivot()+Vector3.new(0,at.Y-(cf.Y-size.Y/2),0))
 return model:GetPivot()
end
local function burst(parent,at) -- a UI firework: dots fly out, fall a little and fade
 local hue=({.12,.9,.55,.33,.02})[math.random(1,5)]
 for i=1,26 do
  local a=i/26*math.pi*2+math.random()*.2;local r=.05+math.random()*.04
  local d=make("Frame",parent,{AnchorPoint=Vector2.new(.5,.5),Position=at,Size=UDim2.fromOffset(5,5),BackgroundColor3=Color3.fromHSV(hue,.45+math.random()*.3,1),BorderSizePixel=0,ZIndex=3})
  make("UICorner",d,{CornerRadius=UDim.new(1,0)})
  tw(d,1.3,{Position=at+UDim2.fromScale(math.cos(a)*r*.56,math.sin(a)*r+.03),BackgroundTransparency=1,Size=UDim2.fromOffset(2,2)},Enum.EasingStyle.Quart)
  Debris:AddItem(d,1.4)
 end
end
local function ember(parent) -- sparks rising off the burning keep
 local x=.44+math.random()*.2;local y=.2+math.random()*.25
 local d=make("Frame",parent,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromOffset(3,3),BackgroundColor3=Color3.fromRGB(255,170+math.random(0,60),60),BorderSizePixel=0,ZIndex=3})
 tw(d,1.6+math.random(),{Position=UDim2.fromScale(x+(math.random()-.3)*.06,y-.12-math.random()*.1),BackgroundTransparency=1},Enum.EasingStyle.Sine)
 Debris:AddItem(d,2.8)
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
 local won=player:GetAttribute("RTS_TeamId")==winTeam
 local gui=make("ScreenGui",pg,{Name="RTSVictoryStage",DisplayOrder=500,IgnoreGuiInset=true,ResetOnSpawn=false})
 gui:SetAttribute("RTS_PreserveTypography",true)
 make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BorderSizePixel=0})
 -- the scene keeps 16:9 and covers the screen, so the backdrop, avatars and tags stay lined up
 local scene=make("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1,ClipsDescendants=false})
 local zoom=make("UIScale",scene,{Scale=1})
 local function fit()local v=gui.AbsoluteSize;local w=math.max(v.X,v.Y*16/9);scene.Size=UDim2.fromOffset(w,w*9/16)end
 fit();local fitConn=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
 for i,id in TILES[loseTeam]or TILES[2]do
  make("ImageLabel",scene,{Image=id,Position=UDim2.fromScale((i-1)%2*.5,i>2 and .5 or 0),Size=UDim2.fromScale(.5,.5),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Stretch})
 end
 local glow=make("Frame",scene,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(255,120,40),BackgroundTransparency=.95,BorderSizePixel=0,ZIndex=2})
 make("UIGradient",glow,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(.6,.5),NumberSequenceKeypoint.new(1,1)})})
 local function view(bright)
  local vf=make("ViewportFrame",scene,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2,
   Ambient=bright and Color3.fromRGB(170,150,130)or Color3.fromRGB(90,90,110),LightColor=bright and Color3.fromRGB(255,232,190)or Color3.fromRGB(150,140,160),
   LightDirection=Vector3.new(.35,-.8,-.5),ImageColor3=bright and Color3.new(1,1,1)or Color3.fromRGB(175,170,190)})
  local cam=make("Camera",vf,{CFrame=CAM,FieldOfView=FOV});vf.CurrentCamera=cam
  return make("WorldModel",vf,{})
 end
 local winWorld,loseWorld=view(true),view(false)
 local cast={}
 local function place(list,winner)
  for i,info in list do
   local m=avatar(info,winner and winWorld or loseWorld)
   if m then
    local at=winner and PODIUM+Vector3.new((i-(#list+1)/2)*(#list>2 and 2.3 or 3.3),0,.4)or Vector3.new(6+(i-1)*3.6,0,184-(i-1)*2)
    local base=stand(m,at,winner and math.pi or math.pi-.6) -- winners face the camera, losers turn towards them
    local _,size=m:GetBoundingBox()
    local tag=make("Frame",scene,{AnchorPoint=Vector2.new(.5,1),Position=project(at+Vector3.new(0,size.Y+1.2,0)),Size=UDim2.fromOffset(220,50),BackgroundTransparency=1,ZIndex=4})
    make("TextLabel",tag,{Size=UDim2.new(1,0,0,20),BackgroundTransparency=1,Text=winner and"WINNER"or"",Font=Theme.Strong,TextSize=17,TextColor3=C.Gold,TextStrokeColor3=C.Edge,TextStrokeTransparency=.2})
    make("TextLabel",tag,{Position=UDim2.fromOffset(0,20),Size=UDim2.new(1,0,0,28),BackgroundTransparency=1,Text=info.Name,Font=Theme.Strong,TextSize=21,TextColor3=winner and C.Bright or info.Color:Lerp(C.Bright,.5),TextStrokeColor3=C.Edge,TextStrokeTransparency=.2})
    cast[#cast+1]={Model=m,Base=base,Winner=winner,Phase=i*.7,
     J={Neck=joint(m,"Neck"),Waist=joint(m,"Waist"),LS=joint(m,"LeftShoulder"),RS=joint(m,"RightShoulder"),LE=joint(m,"LeftElbow"),RE=joint(m,"RightElbow")}}
   end
  end
 end
 task.spawn(place,winners,true);task.spawn(place,losers,false) -- each avatar is a web request; build both lines at once

 local title=make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.05),Size=UDim2.new(1,0,0,110),BackgroundTransparency=1,
  Text=won and"VICTORY"or"DEFEAT",Font=Theme.Heading,TextSize=96,TextColor3=won and C.Gold or Color3.fromRGB(230,120,100),TextStrokeColor3=C.Edge,TextStrokeTransparency=0,TextTransparency=1,ZIndex=5})
 local titleScale=make("UIScale",title,{Scale=1.6})
 local sub=make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,.05,108),Size=UDim2.new(.8,0,0,30),BackgroundTransparency=1,
  Text=state.ResultReason or"",Font=Theme.Strong,TextSize=24,TextColor3=C.Bright,TextStrokeColor3=C.Edge,TextStrokeTransparency=.3,TextTransparency=1,ZIndex=5})
 local hint=make("TextButton",gui,{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-28),Size=UDim2.fromOffset(240,44),BackgroundColor3=C.Ink,BackgroundTransparency=.35,
  Text="Continue",Font=Theme.Strong,TextSize=18,TextColor3=C.Bright,BorderSizePixel=0,ZIndex=5})
 make("UICorner",hint,{CornerRadius=UDim.new(0,12)})
 local fade=make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BorderSizePixel=0,ZIndex=10})
 tw(fade,.7,{BackgroundTransparency=1})
 tw(zoom,10,{Scale=1.08},Enum.EasingStyle.Sine) -- a slow push in
 local done=false
 hint.Activated:Connect(function()done=true end)
 local key=UIS.InputBegan:Connect(function(i)if i.KeyCode==Enum.KeyCode.Escape or i.KeyCode==Enum.KeyCode.Space then done=true end end)

 local began=os.clock();local nextBurst,nextEmber=.4,0
 local step=Run.RenderStepped:Connect(function()
  local t=os.clock()-began
  if t>nextBurst then nextBurst=t+.35+math.random()*.5;burst(scene,UDim2.fromScale(.15+math.random()*.7,.06+math.random()*.22))end
  if t>nextEmber then nextEmber=t+.06;ember(scene)end
  glow.BackgroundTransparency=.9+math.noise(t*4,.3)*.06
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

 step:Disconnect();key:Disconnect();fitConn:Disconnect();gui:Destroy()
 for _,g in hidden do if g.Parent then g.Enabled=true end end
 player:SetAttribute("RTS_CutscenePlaying",false)
end
return Stage
