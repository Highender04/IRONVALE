-- Pass 211: Army Sandbox on the client. One panel: the layout, both armies (troop types and counts), Start, Reset and
-- Exit; while the armies fight it folds to the live count, and the result shows the winner and the survivors.
-- Every edit is sent at once: the server lines the new setup up on the field, so Reset always restores what is shown.
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local RTS=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local UI=require(RTS:WaitForChild("IronvaleUI"))
local Sandbox=require(RTS:WaitForChild("RTSSandbox"))
local Units=require(RTS:WaitForChild("Constants")).Units
local player=Players.LocalPlayer
local events=RTS:WaitForChild("Events")
local remote=events:WaitForChild("SandboxAction",60)
local matchAction=events:WaitForChild("MatchAction",60)
local C=UI.C
local gui=UI.make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="ArmySandbox211",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=54,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local panel=UI.make("Frame",gui,{Name="Panel",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,12,.5,0),Size=UDim2.fromOffset(320,0),AutomaticSize=Enum.AutomaticSize.Y,Visible=false,ZIndex=50})
UI.surface(panel,true,.05,14);UI.stroke(panel,C.Gold,.15)
UI.make("UIPadding",panel,{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)})
UI.make("UIListLayout",panel,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6)})
local function row(name,order,height)
 local f=UI.make("Frame",panel,{Name=name,BackgroundTransparency=1,Size=UDim2.new(1,0,0,height),LayoutOrder=order,ZIndex=51})
 return f
end
local function split(parent,buttons)
 for i,b in buttons do b.Parent=parent;b.Size=UDim2.new(1/#buttons,-4,1,0);b.Position=UDim2.new((i-1)/#buttons,2,0,0);b.ZIndex=52 end
end
local kicker=UI.text(panel,"Kicker","ARMY SANDBOX",12,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Gold,Size=UDim2.new(1,0,0,16),LayoutOrder=1,ZIndex=51})
local state,draft,side=nil,nil,"A"
local editor={}
-- layout choice
local layoutRow=row("Layout",2,40);editor[#editor+1]=layoutRow
local layoutButtons={}
for _,id in Sandbox.LayoutOrder do layoutButtons[id]=UI.action(nil,"Layout_"..id,Sandbox.Layouts[id].Name,nil)end
split(layoutRow,{layoutButtons.Pass,layoutButtons.Field})
-- which army is being edited
local tabRow=row("Armies",3,40);editor[#editor+1]=tabRow
local tabs={A=UI.action(nil,"YourArmy","Your army",nil),B=UI.action(nil,"EnemyArmy","Enemy army",nil)}
split(tabRow,{tabs.A,tabs.B})
-- one-tap presets (player research 2026-12: a kid should get a big battle in three taps)
local presetRow=row("Presets",2,0);editor[#editor+1]=presetRow
presetRow.AutomaticSize=Enum.AutomaticSize.Y
UI.make("UIGridLayout",presetRow,{CellSize=UDim2.new(.5,-4,0,36),CellPadding=UDim2.fromOffset(6,6),SortOrder=Enum.SortOrder.LayoutOrder})
local applySetup -- set below
for i,p in Sandbox.Presets do
 local b=UI.action(presetRow,"Preset"..i,p.Name,function()applySetup(p.Setup)end);b.LayoutOrder=i;b.ZIndex=52;b.TextSize=13
end
-- share codes: copy yours from the box, or paste a friend's and press Load
local codeRow=row("Code",3,36);editor[#editor+1]=codeRow
local codeBox=UI.make("TextBox",codeRow,{Name="CodeBox",Size=UDim2.new(1,-84,1,0),BackgroundColor3=C.Raised,TextColor3=C.Bright,Font=Enum.Font.BuilderSansBold,
 TextSize=14,ClearTextOnFocus=false,PlaceholderText="Army code",Text="",ZIndex=52})
UI.make("UICorner",codeBox,{CornerRadius=UDim.new(0,4)})
local loadButton=UI.action(codeRow,"LoadCode","Load",nil);loadButton.Size=UDim2.new(0,78,1,0);loadButton.Position=UDim2.new(1,-78,0,0);loadButton.ZIndex=52
-- troop counts
local list=UI.make("ScrollingFrame",panel,{Name="Troops",BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.new(1,0,0,236),LayoutOrder=4,ZIndex=51,
 CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=6,ScrollingDirection=Enum.ScrollingDirection.Y})
editor[#editor+1]=list
UI.make("UIListLayout",list,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,4)})
local counts={}
local taps,dirty=0,false -- dirty: local edits the server has not lined up yet
local function send(action,value)
 if action=="Set"then dirty=false end
 task.spawn(function()
  local r,err=UI.request(remote,10,action,value)
  if not r or not r.Ok then kicker.Text="ARMY SANDBOX  ·  "..string.upper((r and r.Message)or err or"Try again")end
 end)
end
local function push() -- a burst of taps becomes one setup change
 dirty=true;taps+=1;local mine=taps
 task.delay(.35,function()if mine==taps and draft then send("Set",draft)end end)
end
local refresh
for i,id in Sandbox.Units do
 local r=UI.make("Frame",list,{Name=id,BackgroundTransparency=1,Size=UDim2.new(1,-8,0,40),LayoutOrder=i,ZIndex=52})
 UI.text(r,"Name",Units[id].DisplayName or id,15,{Font=Enum.Font.BuilderSansBold,Size=UDim2.new(1,-132,1,0),TextColor3=C.Text,ZIndex=53,TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
 local function change(delta)
  if not draft then return end
  local army=draft[side];local n=math.max(0,(army[id]or 0)+delta)
  if delta>0 and Sandbox.count(army)>=Sandbox.Max then kicker.Text=string.format("ARMY SANDBOX  ·  AT MOST %d PER ARMY",Sandbox.Max);return end
  army[id]=n>0 and n or nil;refresh();push()
 end
 local minus=UI.action(r,"Less","−",function()change(-1)end);minus.Size=UDim2.fromOffset(40,40);minus.Position=UDim2.new(1,-132,0,0);minus.ZIndex=53;minus.TextSize=20
 counts[id]=UI.text(r,"Count","0",17,{Font=Enum.Font.BuilderSansBold,Size=UDim2.fromOffset(44,40),Position=UDim2.new(1,-88,0,0),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=C.Bright,ZIndex=53})
 local plus=UI.action(r,"More","+",function()change(1)end);plus.Size=UDim2.fromOffset(40,40);plus.Position=UDim2.new(1,-40,0,0);plus.ZIndex=53;plus.TextSize=20
end
-- status and result
local status=UI.text(panel,"Status","",15,{Font=Enum.Font.BuilderSansBold,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=5,ZIndex=51,TextColor3=C.Text})
local buttonsRow=row("Buttons",6,44)
local startButton=UI.action(nil,"Start","Start",function()send("Start")end,true)
local resetButton=UI.action(nil,"Reset","Reset",function()send("Reset")end)
local exitButton=UI.action(nil,"Exit","Exit",function()matchAction:FireServer("Leave")end)
split(buttonsRow,{startButton,resetButton,exitButton})
local camRow=row("Camera",9,40);split(camRow,{camButton})
-- panel order, top to bottom
for i,f in {kicker,presetRow,codeRow,layoutRow,tabRow,list,status,buttonsRow,camRow}do f.LayoutOrder=i end
for id,b in layoutButtons do b.Activated:Connect(function()if draft and draft.Layout~=id then draft.Layout=id;refresh();send("Set",draft)end end)end
for id,b in tabs do b.Activated:Connect(function()side=id;refresh()end)end

local function copy(setup)return{Layout=setup.Layout,A=table.clone(setup.A or{}),B=table.clone(setup.B or{})}end
function applySetup(setup)
 if not state or state.Phase~="Setup"then return end
 draft=copy(setup);refresh();send("Set",draft)
end
loadButton.Activated:Connect(function()
 local setup=Sandbox.decode(codeBox.Text)
 if setup then applySetup(setup)else kicker.Text="ARMY SANDBOX  ·  THAT CODE DOES NOT WORK"end
end)
-- Battle cam: while the armies fight, a low camera circles the middle of the fight.
local RunService=game:GetService("RunService")
local battleCam,camBound=false,false
local camButton=UI.action(nil,"BattleCam","Battle cam",function()
 battleCam=not battleCam
 if not battleCam then
  if camBound then camBound=false;RunService:UnbindFromRenderStep("SandboxBattleCam")end
  local cam=require(RTS.RTSCamera).Current;if cam then cam:restore()end
 end
 refresh()
end)
local orbit=0
local function fightCentre()
 local folder=workspace:FindFirstChild("RTSUnits");if not folder then return end
 local sum,n=Vector3.zero,0
 for _,u in folder:GetChildren()do
  if u:IsA("Model")and(u:GetAttribute("RTS_Health")or 1)>0 then local p=u:GetPivot().Position;sum+=p;n+=1 end
 end
 return n>0 and sum/n or nil
end
local function camStep(dt)
 local centre=fightCentre();if not centre then return end
 orbit+=dt*.12
 local offset=Vector3.new(math.cos(orbit)*38,18,math.sin(orbit)*38)
 local cam=workspace.CurrentCamera
 cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(centre+offset,centre+Vector3.new(0,2,0)),math.min(1,dt*3))
end
function refresh()
 local s=state;if not s or not draft then return end
 local setup=s.Phase=="Setup"and draft or s.Setup
 for id,b in layoutButtons do UI.selected(b,setup.Layout==id)end
 for id,b in tabs do UI.selected(b,side==id);b.Text=string.format("%s  %d",id=="A"and"Your army"or"Enemy army",Sandbox.count(draft[id]))end
 for id,label in counts do label.Text=tostring(draft[side][id]or 0)end
 for _,f in editor do f.Visible=s.Phase=="Setup"end
 local a,b=s.Alive and s.Alive.A or 0,s.Alive and s.Alive.B or 0
 local armyA,armyB=s.Army and s.Army.A or 0,s.Army and s.Army.B or 0
 if s.Phase=="Setup"then
  status.TextColor3=C.Text
  status.Text=string.format("%s · %d vs %d. Press Start.",Sandbox.Layouts[setup.Layout].Name,armyA,armyB)
 elseif s.Phase=="Fighting"then
  status.TextColor3=C.Text
  status.Text=string.format("Fighting…\nYour army %d / %d   ·   Enemy %d / %d",a,armyA,b,armyB)
 else
  status.TextColor3=s.Winner=="A"and C.Green or s.Winner=="B"and C.Red or C.Gold
  status.Text=string.format("%s\nSurvivors: your army %d / %d   ·   enemy %d / %d\nReset, change one thing, and run it again.",
   s.Winner=="A"and"YOUR ARMY WINS"or s.Winner=="B"and"THE ENEMY ARMY WINS"or"DRAW: TIME RAN OUT",a,armyA,b,armyB)
 end
 UI.enabled(startButton,s.Phase~="Fighting",s.Phase=="Done"and"Run again"or"Start")
 if not codeBox:IsFocused()then codeBox.Text=Sandbox.encode(setup)end
 UI.selected(camButton,battleCam)
 camButton.Text=battleCam and"Battle cam: on"or"Battle cam"
 if battleCam and s.Phase=="Fighting"then
  if not camBound then camBound=true;RunService:BindToRenderStep("SandboxBattleCam",Enum.RenderPriority.Last.Value+5,camStep)end
 elseif camBound then
  camBound=false;RunService:UnbindFromRenderStep("SandboxBattleCam")
  local cam=require(RTS.RTSCamera).Current;if cam then cam:restore()end
 end
end
local opened,viewed
local function apply()
 local raw=RTS:GetAttribute("RTS_Sandbox")
 local ok,s=pcall(function()return typeof(raw)=="string"and HttpService:JSONDecode(raw)end)
 state=ok and typeof(s)=="table"and s or nil
 panel.Visible=state~=nil and player:GetAttribute("RTS_MatchPhase")=="Playing"
 if not state then draft,opened,viewed=nil,nil,nil;return end
 -- the field shows the server's setup; keep local edits only while they are still waiting to be sent
 if state.Phase~="Setup"or not draft or not dirty then draft=copy(state.Setup)end
 if panel.Visible and not opened then opened=true;kicker.Text="ARMY SANDBOX";matchAction:FireServer("SkipOpeningHelp","Battle")end -- no economy: the first-match build steps do not apply
 -- a new layout: the server walked the avatar behind your army; bring the camera with it
 if panel.Visible and state.Setup.Layout~=viewed then
  viewed=state.Setup.Layout
  task.delay(.4,function()local cam=require(RTS.RTSCamera).Current;if cam then cam:restore();cam:establishView()end end)
 end
 refresh()
end
-- phones: the panel and the troop list shrink to the screen
local function fit()
 local s=gui.AbsoluteSize;if s.Y<=0 then return end
 panel.Size=UDim2.fromOffset(math.min(320,s.X-24),0)
 list.Size=UDim2.new(1,0,0,math.clamp(s.Y-470,88,300))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
RTS:GetAttributeChangedSignal("RTS_Sandbox"):Connect(apply)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(apply)
apply()
