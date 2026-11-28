-- Match reservation -> teleport -> Ready. This view never starts or readies a match.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Teleport=game:GetService("TeleportService")
local UI=require(script.Parent.IronvaleUI)
local Modes=require(script.Parent.RTSMatchModes86)
local Rules=require(script.Parent.RTSMatchLoadingRules110)
local Loading={};Loading.__index=Loading
function Loading.new(o)
 local player=o.Player or Players.LocalPlayer
 local self=setmetatable({Player=player,Events=o.Events,Connections={},Queue=nil,Match=nil,Revision=-1,QueueRevision=0,Token=0,Clock=0,MotionAt=0},Loading)
 local gui=UI.make("ScreenGui",o.Parent or player:WaitForChild("PlayerGui"),{Name=o.Name or"RTSMatchLoading110",ResetOnSpawn=false,DisplayOrder=2000,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 pcall(function()gui.ScreenInsets=Enum.ScreenInsets.None end)
 self.Gui=gui
 gui:SetAttribute("RTS_PreserveTypography",true)
 local root=UI.make("Frame",gui,{Name="MatchLoading",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,Active=true});self.Root=root
 local navy=Color3.fromRGB(15,39,66)
 local gold=Color3.fromRGB(255,191,42)
 local ivory=Color3.fromRGB(255,240,200)
 local muted=Color3.fromRGB(153,185,220)
 local backdrop=UI.make("Frame",root,{Name="Backdrop",Size=UDim2.fromScale(1,1),BackgroundColor3=navy,BorderSizePixel=0,ZIndex=1})
 local content=UI.make("Frame",root,{Name="Content",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
  Size=UDim2.fromOffset(2052,1153),BackgroundColor3=navy,BorderSizePixel=0,ClipsDescendants=true,ZIndex=2})
 self.Content=content
 self.Fit=UI.make("UIScale",content,{Name="Fit",Scale=1})
 self.Fit.Scale=math.min(gui.AbsoluteSize.X/2052,gui.AbsoluteSize.Y/1153)
 -- Original approved artwork, split below Roblox's texture-size limit.
 -- No CanvasGroup: native text is not downsampled through an offscreen texture.
 self.Art=UI.make("Frame",content,{Name="ApprovedLoadingArtwork",Size=UDim2.fromScale(1,1),BackgroundColor3=navy,BorderSizePixel=0,ZIndex=1})
 self.ArtTiles={}
 for i,tile in {
  {Image="rbxassetid://120242079431599",X=0,Y=0,W=0.25,H=0.4995602462620932},
  {Image="rbxassetid://102392853402080",X=0.25,Y=0,W=0.25,H=0.4995602462620932},
  {Image="rbxassetid://71957086765531",X=0.5,Y=0,W=0.25,H=0.4995602462620932},
  {Image="rbxassetid://106716549391021",X=0.75,Y=0,W=0.25,H=0.4995602462620932},
  {Image="rbxassetid://95860003286093",X=0,Y=0.4995602462620932,W=0.25,H=0.5004397537379067},
  {Image="rbxassetid://84515448805879",X=0.25,Y=0.4995602462620932,W=0.25,H=0.5004397537379067},
  {Image="rbxassetid://96353720615136",X=0.5,Y=0.4995602462620932,W=0.25,H=0.5004397537379067},
  {Image="rbxassetid://102686962467888",X=0.75,Y=0.4995602462620932,W=0.25,H=0.5004397537379067},
 }do
  self.ArtTiles[i]=UI.make("ImageLabel",self.Art,{Name="ArtworkTile"..i,Image=tile.Image,Position=UDim2.fromScale(tile.X,tile.Y),Size=UDim2.fromScale(tile.W,tile.H),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=1,ScaleType=Enum.ScaleType.Stretch})
 end
 task.spawn(function()self.ArtReady=pcall(function()game.ContentProvider:PreloadAsync(self.ArtTiles)end)end)
 local panel=UI.make("Frame",content,{Name="LiveConnection",Position=UDim2.fromOffset(60,768),
  Size=UDim2.fromOffset(824,370),BackgroundColor3=navy,BorderSizePixel=0,ZIndex=2})
 for x=119,884,117 do
  UI.make("Frame",panel,{Name="GridColumn",Position=UDim2.fromOffset(x-60,0),Size=UDim2.new(0,1,1,0),
   BackgroundColor3=Color3.fromRGB(58,82,104),BackgroundTransparency=.65,BorderSizePixel=0,ZIndex=1})
 end
 for y=801,1138,60 do
  UI.make("Frame",panel,{Name="GridRow",Position=UDim2.fromOffset(0,y-768),Size=UDim2.new(1,0,0,1),
   BackgroundColor3=Color3.fromRGB(58,82,104),BackgroundTransparency=.65,BorderSizePixel=0,ZIndex=1})
 end
 local function label(name,text,x,y,width,height,size,color,font)
  return UI.make("TextLabel",panel,{Name=name,Text=text,Position=UDim2.fromOffset(x-60,y-768),Size=UDim2.fromOffset(width,height),
   BackgroundTransparency=1,BorderSizePixel=0,Font=font or Enum.Font.BuilderSansBold,TextSize=size,TextColor3=color or ivory,
   TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextWrapped=false,ZIndex=2})
 end
 self.Title=label("Title","Preparing the battlefield",88,775,790,54,44,ivory,Enum.Font.FredokaOne)
 self.Mode=label("Mode","",90,835,790,38,28,muted)
 local track=UI.make("Frame",panel,{Name="ConnectionProgress",Position=UDim2.fromOffset(30,124),
  Size=UDim2.fromOffset(645,52),BackgroundColor3=Color3.fromRGB(8,24,41),BorderSizePixel=0,ZIndex=2,ClipsDescendants=true})
 UI.make("UIStroke",track,{Color=Color3.fromRGB(84,119,154),Thickness=4,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 self.Sweep=UI.make("Frame",track,{Name="ConfirmedStages",Size=UDim2.fromScale(0,1),BackgroundColor3=gold,BorderSizePixel=0,ZIndex=2})
 for i=1,19 do
  UI.make("Frame",track,{Name="ProgressSegment",Position=UDim2.new(i/20,-2,0,0),Size=UDim2.new(0,4,1,0),
   BackgroundColor3=Color3.fromRGB(20,40,61),BorderSizePixel=0,ZIndex=3})
 end
 self.Percentage=label("ConfirmedProgress","0%",758,888,120,56,42,ivory,Enum.Font.FredokaOne)
 self.Steps={};self.StepNumbers={}
 for i,step in {"MATCH FOUND","JOINING","READY CHECK"}do
  local x=({90,385,594})[i]
  self.StepNumbers[i]=UI.make("TextLabel",panel,{Name="StepNumber"..i,Position=UDim2.fromOffset(x-60,220),Size=UDim2.fromOffset(32,32),
   BackgroundColor3=Color3.fromRGB(48,79,111),BorderSizePixel=0,Text=tostring(i),Font=Enum.Font.BuilderSansBold,TextSize=23,TextColor3=muted,ZIndex=2})
  self.Steps[i]=label("Step"..i,step,x+44,984,i==1 and 211 or 230,42,23,muted)
  if i<3 then
   local separator=i==1 and 340 or 550
   UI.make("Frame",panel,{Name="StepSeparator",Position=UDim2.fromOffset(separator-60,234),
    Size=UDim2.fromOffset(30,4),BackgroundColor3=Color3.fromRGB(48,79,111),BorderSizePixel=0,ZIndex=2})
  end
 end
 self.Detail=label("Status","Joining your match…",90,1035,790,33,22,muted,Enum.Font.BuilderSans)
 self.Note=label("Tip","Tip: Keep a Builder nearby to expand your kingdom.",90,1082,790,50,23,muted,Enum.Font.BuilderSans)
 self.Note.TextWrapped=true
 self.Back=UI.make("TextButton",root,{Name="LeaveLoading",AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-24,1,-24),
  Size=UDim2.fromOffset(184,44),Text="Back to lobby",Font=UI.Strong,TextSize=13,TextColor3=ivory,BackgroundColor3=navy,
  BorderSizePixel=0,Visible=false,ZIndex=3})
 UI.stroke(self.Back,gold,.25)
 self.Back.Activated:Connect(function()self:leave()end)

 self.Progress=0;self.ProgressGoal=0
 self.Connections[#self.Connections+1]=Run.RenderStepped:Connect(function(dt)
  if not root.Visible then return end
  self.Fit.Scale=math.min(gui.AbsoluteSize.X/2052,gui.AbsoluteSize.Y/1153)
  self.Clock+=dt
  self.Progress=math.min(self.ProgressGoal,self.Progress+dt*.65)
  self:drawProgress()
  if self.Finishing and self.Progress>=1 then
   if self.FinishShown then self.Root.Visible=false;self.Finishing=false else self.FinishShown=true end
  end
  if self.State and self.Clock>18 then self.Note.Text="Taking longer than usual. We are still waiting for the connection."end
  self.Back.Visible=self.State and(self.State.CancelAllowed or self.State.ReturnAllowed and self.Clock>18)and not self.Leaving or false
 end)
 gui.Destroying:Connect(function()for _,c in self.Connections do c:Disconnect()end;if self.TeleportGui and self.TeleportGui.Parent==nil then self.TeleportGui:Destroy()end end)
 return self
end
function Loading:drawProgress()
 local progress=self.Progress or 0
 self.Sweep.Size=UDim2.fromScale(progress,1)
 self.Percentage.Text=string.format("%d%%",math.floor(progress*100+.001))
 local actual=self.State and self.State.Stage or 1
 local current=math.min(actual,progress<.30 and 1 or progress<.80 and 2 or 3)
 for i,step in self.Steps do
  local done=(i<actual and progress>=({.30,.80,1})[i])or(self.Finishing and progress>=1)
  local number=self.StepNumbers[i]
  step.TextColor3=(i==current or done)and Color3.fromRGB(255,191,42)or Color3.fromRGB(153,185,220)
  number.BackgroundColor3=i==current and Color3.fromRGB(255,191,42)or Color3.fromRGB(48,79,111)
  number.TextColor3=i==current and Color3.fromRGB(16,41,67)or Color3.fromRGB(153,185,220)
  number.Text=done and "✓"or tostring(i)
 end
end
function Loading:set(state)
 self.State=state;self.Token+=1
 if state.Visible then
  if not self.Root.Visible then self.Clock=0;self.Progress=0;self.ProgressGoal=0 end
  self.Finishing=false;self.FinishShown=false;self.Root.Visible=true
  self.Title.Text=state.Returning and "Returning to the lobby"or "Preparing the battlefield"
  self.Mode.Text=state.Mode and Modes.label(state.Mode)or ""
  self.Detail.Text=state.Detail
  self.Note.Text=state.Returning and "Your progress stays with you."or "Tip: Keep a Builder nearby to expand your kingdom."
  self.ProgressGoal=math.max(self.ProgressGoal,({.30,.80,.95})[math.clamp(state.Stage or 1,1,3)])
  for i,step in self.Steps do step.Visible=not state.Returning;self.StepNumbers[i].Visible=not state.Returning end
  self.Back.Text=state.CancelAllowed and "Leave queue"or "Back to lobby"
  self:drawProgress()
 else
  self.Back.Visible=false
  if self.Root.Visible and self.Completed then
   self.Finishing=true;self.ProgressGoal=1
  else self.Root.Visible=false;self.Progress=0;self.ProgressGoal=0;self.Finishing=false end
 end
end
function Loading:refresh()
 local m=self.Match or{}
 self.Completed=m.Participant and({Ready=true,Voting=true,Countdown=true,Playing=true,Results=true})[m.Phase]or false
 local ready=self.Player:GetAttribute("RTS_ReadyScreenVisible110")==true and self.Player:GetAttribute("RTS_ReadyScreenRound110")==m.Round
 self:set(Rules.resolve(self.Queue,m,ready,self.Arriving))
end
function Loading:setMatch(state)
 if typeof(state)~="table"or(state.Revision or 0)<self.Revision then return end
 self.Revision=state.Revision or 0;self.Match=state;self:refresh()
end
function Loading:setQueue(state)
 if typeof(state)~="table"then return end
 self.Queue=state;self.Arriving=false;self:refresh()
 if state.Status=="Travelling"and not Run:IsStudio()then
  if self.TeleportGui then self.TeleportGui:Destroy()end
  local copy=self.Gui:Clone();copy.Enabled=true;copy.MatchLoading.Visible=true
  local back=copy.MatchLoading:FindFirstChild("LeaveLoading");if back then back.Visible=false end
  local ok=pcall(function()Teleport:SetTeleportGui(copy)end)
  if ok then self.TeleportGui=copy else copy:Destroy()end
 end
end
function Loading:leave()
 if self.Leaving or not self.Events or not self.State then return end
 if self.State.ReadyLeave then
  local match=self.Events:FindFirstChild("MatchAction")
  if match then match:FireServer("Leave")end
  return
 end
 local action=self.State.CancelAllowed and"Cancel"or self.State.ReturnAllowed and"ReturnLobby"
 if not action then return end
 self.Leaving=true;self.Back.Visible=false
 task.spawn(function()
  local remote=self.Events:FindFirstChild("QueueAction")
  local ok,result=pcall(function()return remote and remote:InvokeServer(action)end)
  self.Leaving=false
  if not ok or not result or not result.Ok then self.Note.Text=type(result)=="table"and result.Message or"Unable to return yet. Please try again."end
 end)
end
function Loading:start()
 local ok,data=pcall(function()return Teleport:GetLocalPlayerTeleportData()end)
 self.Arriving=ok and type(data)=="table"and type(data.MatchId)=="string"or false
 if self.Arriving then self:refresh()end
 local success,old=pcall(function()return Teleport:GetArrivingTeleportGui()end)
 if success and old and old~=self.Gui and old.Name=="RTSMatchLoading110"then old:Destroy()end
 self.Connections[#self.Connections+1]=self.Player:GetAttributeChangedSignal("RTS_ReadyScreenVisible110"):Connect(function()self:refresh()end)
 self.Connections[#self.Connections+1]=self.Player:GetAttributeChangedSignal("RTS_ReadyScreenRound110"):Connect(function()self:refresh()end)
 task.spawn(function()
  local event=self.Events:WaitForChild("QueueState",60);if not event or not self.Gui.Parent then return end
  self.Connections[#self.Connections+1]=event.OnClientEvent:Connect(function(state)self.QueueRevision+=1;self:setQueue(state)end)
  local query=self.Events:WaitForChild("GetQueueState",60);if not query then return end
  local rev=self.QueueRevision;local good,state=pcall(function()return query:InvokeServer()end)
  if good and self.Gui.Parent and rev==self.QueueRevision then self:setQueue(state)end
 end)
 return self
end
return Loading
