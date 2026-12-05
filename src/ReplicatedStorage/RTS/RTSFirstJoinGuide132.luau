-- First-join picture guide. Images are captures of this game, never generated illustrations.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Content=game:GetService("ContentProvider")
local UI=require(script.Parent.IronvaleUI)
local Assets=require(script.Parent.RTSVisualGuideAssets132)
local Guide={}
local current
function Guide.eligible(status,matches,seen,tutorial,phase)
 return status=="Ready"and(matches or 0)==0 and seen~=true and tutorial~=false and(phase or"Lobby")=="Lobby"
end
local function markSeen(player)
 local action=script.Parent.Events:FindFirstChild("ProfileAction")
 if not action then return end
 task.spawn(function()
  for attempt=1,2 do
   local ok,result=pcall(function()return action:InvokeServer("Settings",{VisualGuideSeen132=true})end)
   if ok and result and result.Ok then return end
   if attempt<2 then task.wait(2)end
  end
  -- The player can keep playing; an unavailable save will leave the guide replayable.
 end)
end
function Guide.open(options)
 options=options or{}
 local player=Players.LocalPlayer
 if(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then return end
 if current and current.Parent then current.Enabled=true;return current end
 local gui=Instance.new("ScreenGui");gui.Name="RTSFirstJoinGuide132";gui.ResetOnSpawn=false;gui.DisplayOrder=240;gui.IgnoreGuiInset=true;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=player:WaitForChild("PlayerGui");current=gui;UI.textFloor(gui,14) -- visual audit fix 9
 local shade=UI.make("TextButton",gui,{Name="Backdrop",Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(5,11,15),BackgroundTransparency=.12,BorderSizePixel=0})
 local panel=UI.make("Frame",shade,{Name="PictureGuide",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.92,.92),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ClipsDescendants=true});UI.panel(panel)
 UI.make("UISizeConstraint",panel,{MaxSize=Vector2.new(940,720)})
 local step=UI.text(panel,"Step","FIELD GUIDE",11,{Position=UDim2.fromOffset(20,14),Size=UDim2.new(1,-120,0,20),TextColor3=UI.C.Gold,Font=UI.Strong})
 local skip=UI.make("TextButton",panel,{Name="Skip",Text="Skip",Position=UDim2.new(1,-84,0,4),Size=UDim2.fromOffset(76,44),TextSize=13,Font=UI.Strong,TextColor3=UI.C.Muted,BackgroundTransparency=1,BorderSizePixel=0});UI.button(skip)
 local picture=UI.make("ImageLabel",panel,{Name="GameplayPicture",BackgroundColor3=Color3.fromRGB(10,18,22),BorderSizePixel=0,ScaleType=Enum.ScaleType.Fit})
 local loading=UI.text(picture,"Loading","Loading gameplay picture…",13,{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=UI.C.Muted})
 local title=UI.text(panel,"Title","",25,{Font=UI.Heading,TextColor3=UI.C.Bright})
 local caption=UI.text(panel,"Caption","",15,{TextColor3=UI.C.Text,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 local back=UI.make("TextButton",panel,{Name="Back",Text="Back",Size=UDim2.fromOffset(92,44),Font=UI.Strong,TextSize=14,TextColor3=UI.C.Text,BorderSizePixel=0});UI.button(back)
 local nextButton=UI.make("TextButton",panel,{Name="Next",Text="Next",Size=UDim2.fromOffset(152,44),Font=UI.Strong,TextSize=14,TextColor3=UI.C.Text,BorderSizePixel=0});UI.button(nextButton,true)
 local progress=UI.text(panel,"Progress","",12,{TextXAlignment=Enum.TextXAlignment.Center,TextColor3=UI.C.Muted})
 local index=1;local connections={};local previousOverlay=player:GetAttribute("RTS_OverlayOpen")
 player:SetAttribute("RTS_VisualGuideOpen132",true);player:SetAttribute("RTS_OverlayOpen",true)
 local function close(completed)
  if not gui.Parent then return end
  for _,c in connections do c:Disconnect()end
  player:SetAttribute("RTS_VisualGuideOpen132",nil)
  player:SetAttribute("RTS_OverlayOpen",previousOverlay)
  gui:Destroy();if current==gui then current=nil end
  if completed and not options.Replay then markSeen(player)end
 end
 local function layout()
  local w,h=panel.AbsoluteSize.X,panel.AbsoluteSize.Y
  local compact=h<480
  local imageHeight=math.max(80,math.min((w-32)*9/16,h-(compact and 216 or 240)))
  picture.Position=UDim2.fromOffset(16,48);picture.Size=UDim2.new(1,-32,0,imageHeight)
  title.Position=UDim2.fromOffset(20,imageHeight+60);title.Size=UDim2.new(1,-40,0,compact and 28 or 34);title.TextSize=compact and 20 or 25
  caption.Position=UDim2.fromOffset(20,imageHeight+(compact and 92 or 102));caption.Size=UDim2.new(1,-40,1,-imageHeight-(compact and 158 or 172));caption.TextSize=compact and 13 or 15
  back.Position=UDim2.new(0,16,1,-60);nextButton.Position=UDim2.new(1,-168,1,-60)
  progress.Position=UDim2.new(.5,-40,1,-52);progress.Size=UDim2.fromOffset(80,28)
 end
 local function render()
  local page=Assets.Pages[index]
  title.Text=page.Title;caption.Text=page.Caption;picture.Image=page.Image
  step.Text="YOUR FIRST MATCH";progress.Text=index.." / "..#Assets.Pages
  back.Visible=index>1;nextButton.Text=index==#Assets.Pages and"Start playing"or"Next"
  loading.Visible=not picture.IsLoaded
  gui:SetAttribute("Page",index);layout()
 end
 connections[#connections+1]=picture:GetPropertyChangedSignal("IsLoaded"):Connect(function()loading.Visible=not picture.IsLoaded end)
 connections[#connections+1]=panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 connections[#connections+1]=back.Activated:Connect(function()index=math.max(1,index-1);render()end)
 connections[#connections+1]=nextButton.Activated:Connect(function()if index==#Assets.Pages then close(true)else index+=1;render()end end)
 local function skipGuide()
  local remote = game.ReplicatedStorage.RTS.Events:FindFirstChild("MatchAction")
  if remote then remote:FireServer("SkipOpeningHelp","Pictures") end
  close(true)
 end
 connections[#connections+1]=skip.Activated:Connect(skipGuide)
 connections[#connections+1]=UIS.InputBegan:Connect(function(input,processed)
  if not processed and input.KeyCode==Enum.KeyCode.Escape then skipGuide() end
 end)
 connections[#connections+1]=player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()if(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then close(false)end end)
 render()
 task.spawn(function()
  pcall(function()Content:PreloadAsync({picture},function(_,status)
   if gui.Parent and status==Enum.AssetFetchStatus.Success then loading.Visible=false end
  end)end)
  if gui.Parent then loading.Visible=not picture.IsLoaded end
 end)
 -- IsLoaded does not always emit a property change for an image already in cache.
 task.spawn(function()
  for _=1,16 do
   if not gui.Parent then return end
   if picture.IsLoaded then loading.Visible=false;return end
   task.wait(.5)
  end
 end)
 return gui
end
return Guide
