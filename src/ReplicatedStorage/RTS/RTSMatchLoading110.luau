-- Match reservation -> teleport -> Ready. This view never starts or readies a match.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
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
 local content=UI.make("Frame",root,{Name="Content",Size=UDim2.fromScale(1,1),BackgroundColor3=navy,BorderSizePixel=0,ClipsDescendants=true})
 self.Content=content
 local scene=UI.make("ViewportFrame",content,{Name="Kingdom",Position=UDim2.fromScale(.35,0),Size=UDim2.fromScale(.65,1),BackgroundColor3=Color3.fromRGB(158,212,239),BorderSizePixel=0,ZIndex=1})
 self.Scene=scene
 local left=UI.make("Frame",content,{Name="Interface",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2})
 for i,width in {.375,.395,.44}do
  local top=({0,.325,.65})[i];local height=i==3 and .35 or .325
  local panel=UI.make("Frame",left,{Name="NavyPanel"..i,Position=UDim2.fromScale(0,top),Size=UDim2.fromScale(width,height),BackgroundColor3=navy,BorderSizePixel=0})
  UI.make("Frame",panel,{Name="GoldEdge",Position=UDim2.new(1,-4,0,0),Size=UDim2.new(0,4,1,0),BackgroundColor3=gold,BorderSizePixel=0,ZIndex=2})
  if i<3 then
   local nextWidth=({.395,.44})[i]
   UI.make("Frame",left,{Name="GoldStep"..i,Position=UDim2.new(width,0,top+height,-4),Size=UDim2.new(nextWidth-width,0,0,4),BackgroundColor3=gold,BorderSizePixel=0,ZIndex=3})
  end
  for x=1,7 do
   local at=x/8
   UI.make("Frame",panel,{Position=UDim2.fromScale(at,0),Size=UDim2.new(0,1,1,0),BackgroundColor3=muted,BackgroundTransparency=.93,BorderSizePixel=0})
  end
  for y=1,5 do UI.make("Frame",panel,{Position=UDim2.fromScale(0,y/6),Size=UDim2.new(1,0,0,1),BackgroundColor3=muted,BackgroundTransparency=.93,BorderSizePixel=0})end
 end
 local labels=UI.make("Frame",left,{Name="Lettering",Size=UDim2.fromScale(.44,1),BackgroundTransparency=1,ZIndex=4})
 local function text(name,value,x,y,w,h,size,font,color,center)
  return UI.make("TextLabel",labels,{Name=name,Text=value,Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundTransparency=1,BorderSizePixel=0,
   Font=font or Enum.Font.BuilderSansBold,TextSize=size,TextColor3=color or ivory,TextScaled=true,
   TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=4})
 end
 local crest=UI.make("Frame",labels,{Name="Crest",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.44,.135),Size=UDim2.fromScale(.115,.105),BackgroundColor3=gold,BorderSizePixel=0,Rotation=0})
 UI.make("UICorner",crest,{CornerRadius=UDim.new(.45,0)})
 local shield=UI.make("Frame",crest,{Position=UDim2.fromScale(.08,.1),Size=UDim2.fromScale(.84,.8),BackgroundColor3=Color3.fromRGB(45,124,211),BorderSizePixel=0})
 UI.make("UICorner",shield,{CornerRadius=UDim.new(.4,0)})
 local crown=UI.make("Frame",labels,{Name="Crown",Position=UDim2.fromScale(.382,.055),Size=UDim2.fromScale(.117,.026),BackgroundColor3=gold,BorderSizePixel=0,ZIndex=4})
 for i=0,2 do UI.make("Frame",crown,{Position=UDim2.fromScale(i*.4,-.55),Size=UDim2.fromScale(.2,.6),BackgroundColor3=gold,BorderSizePixel=0})end
 text("GameName","IRONVALE",.045,.187,.79,.1,100,Enum.Font.FredokaOne,ivory,true)
 text("Subtitle","—  CASTLES & CONQUEST  —",.07,.302,.73,.04,30,Enum.Font.BuilderSansExtraBold,ivory,true)
 text("Welcome","Your kingdom",.14,.393,.59,.059,65,Enum.Font.FredokaOne,ivory,true)
 text("Awaits","awaits",.135,.452,.60,.105,105,Enum.Font.FredokaOne,ivory,true)
 for _,x in {.07,.79}do
  local stem=UI.make("Frame",labels,{Name="Laurel",Position=UDim2.fromScale(x,.435),Size=UDim2.fromScale(.004,.13),BackgroundColor3=gold,BorderSizePixel=0,Rotation=x<.4 and -12 or 12,ZIndex=4})
  for i=0,3 do for _,side in {-1,1}do
   local leaf=UI.make("Frame",labels,{Name="Leaf",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x+side*.016,.44+i*.032),Size=UDim2.fromScale(.035,.009),BackgroundColor3=gold,BorderSizePixel=0,Rotation=side*35,ZIndex=4})
   UI.make("UICorner",leaf,{CornerRadius=UDim.new(1,0)})
  end end
 end
 UI.make("Frame",labels,{Position=UDim2.fromScale(.085,.608),Size=UDim2.fromScale(.70,.004),BackgroundColor3=gold,BorderSizePixel=0})
 self.Title=text("Title","Preparing the battlefield",.095,.673,.84,.046,44,Enum.Font.FredokaOne)
 self.Mode=text("Mode","",.095,.726,.83,.03,27,nil,muted)
 local track=UI.make("Frame",labels,{Name="Progress",Position=UDim2.fromScale(.095,.775),Size=UDim2.fromScale(.71,.044),BackgroundColor3=Color3.fromRGB(8,24,41),BorderSizePixel=0,ClipsDescendants=true})
 UI.make("UIStroke",track,{Color=Color3.fromRGB(84,119,154),Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 self.Sweep=UI.make("Frame",track,{Name="ProgressFill",Size=UDim2.fromScale(0,1),BackgroundColor3=gold,BorderSizePixel=0,ZIndex=5})
 for i=1,19 do UI.make("Frame",track,{Position=UDim2.new(i/20,-2,0,0),Size=UDim2.new(0,3,1,0),BackgroundColor3=navy,BorderSizePixel=0,ZIndex=6})end
 self.Percentage=text("Percentage","0%",.835,.769,.12,.055,42,Enum.Font.FredokaOne)
 self.Steps={};self.StepNumbers={}
 for i,value in {"MATCH FOUND","JOINING","READY CHECK"}do
  local x=({.095,.415,.675})[i]
  self.StepNumbers[i]=text("StepNumber"..i,tostring(i),x,.859,.035,.028,23,nil,muted,true)
  self.StepNumbers[i].BackgroundTransparency=0;self.StepNumbers[i].BackgroundColor3=Color3.fromRGB(48,79,111)
  self.Steps[i]=text("Step"..i,value,x+.048,.855,i==1 and .23 or .24,.035,23,nil,muted)
 end
 self.Detail=text("Status","Preparing…",.095,.899,.83,.027,22,Enum.Font.BuilderSans,muted)
 self.Note=text("Tip","Tip: Keep a Builder nearby to expand your kingdom.",.095,.945,.83,.033,23,Enum.Font.BuilderSans,muted)
 self.Back=UI.make("TextButton",root,{Name="LeaveLoading",AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-24,1,-24),Size=UDim2.fromOffset(184,44),Text="Back to lobby",Font=Enum.Font.BuilderSansBold,TextSize=14,TextColor3=ivory,BackgroundColor3=navy,BorderSizePixel=0,Visible=false,ZIndex=5})
 UI.stroke(self.Back,gold,.25)
 self.Back.Activated:Connect(function()self:leave()end)
 task.spawn(function()
  local assets=script.Parent:WaitForChild("Visuals",30)
  if not assets or not scene.Parent then return end
  local ok,result=pcall(require(script.Parent.RTSLoadingScene110).build,scene,assets,script.Parent:FindFirstChild("StudArt189"))
  self.SceneBuilt=ok
  if not ok then warn("IRONVALE loading diorama: "..tostring(result))end
 end)

 self.Progress=0;self.ProgressGoal=0
 self.Connections[#self.Connections+1]=Run.RenderStepped:Connect(function(dt)
  if not root.Visible then return end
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
