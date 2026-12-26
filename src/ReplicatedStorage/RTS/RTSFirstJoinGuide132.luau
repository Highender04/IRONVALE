-- First-join choice: play the 5-minute tutorial battle, or skip it (RTS veterans). Remembered in the
-- profile (Settings.Tutorial / VisualGuideSeen132); Settings and the Guide page can open it again.
-- Three cards show what the battle is about, with the same Blender models as the tutorial steps.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local UI=require(script.Parent.IronvaleUI)
local Models=require(script.Parent.RTSForgeModels36)
local Cards={{"helmet","Defend","Beat the raiders at the pass"},{"anvil","Build and forge","Earn gold and make better blades"},{"castle","Attack","Burn down their Castle"}}
local Guide={}
local current
function Guide.eligible(status,matches,seen,tutorial,phase)
 return status=="Ready"and(matches or 0)==0 and seen~=true and tutorial~=false and(phase or"Lobby")=="Lobby"
end
local function events()return script.Parent:FindFirstChild("Events")end
local function saveChoice(values)
 local action=events()and events():FindFirstChild("ProfileAction")
 if not action then return end
 task.spawn(function()
  for attempt=1,2 do
   local ok,result=pcall(function()return action:InvokeServer("Settings",values)end)
   if ok and result and result.Ok then return end
   if attempt<2 then task.wait(2)end
  end
  -- The player can keep playing; an unavailable save leaves the choice to be offered again.
 end)
end
function Guide.startTutorial()
 local queue=events()and events():FindFirstChild("QueueAction")
 if queue then task.spawn(pcall,queue.InvokeServer,queue,"Join",{Mode="Singleplayer",Difficulty="Easy",Guided=true})end
end
function Guide.open(options)
 options=options or{}
 local player=Players.LocalPlayer
 if(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then return end
 if current and current.Parent then current.Enabled=true;return current end
 local gui=Instance.new("ScreenGui");gui.Name="RTSFirstJoinGuide132";gui.ResetOnSpawn=false;gui.DisplayOrder=240;gui.IgnoreGuiInset=true;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=player:WaitForChild("PlayerGui");current=gui;UI.textFloor(gui,14)
 local shade=UI.make("TextButton",gui,{Name="Backdrop",Size=UDim2.fromScale(1,1),Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(5,11,15),BackgroundTransparency=.12,BorderSizePixel=0})
 local panel=UI.make("Frame",shade,{Name="TutorialChoice",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.92,.92),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ClipsDescendants=true});UI.panel(panel)
 UI.make("UISizeConstraint",panel,{MaxSize=Vector2.new(760,540)})
 UI.text(panel,"Kicker",options.Replay and"TUTORIAL"or"WELCOME, COMMANDER",11,{Position=UDim2.fromOffset(20,14),Size=UDim2.new(1,-40,0,20),TextColor3=UI.C.Gold,Font=UI.Strong})
 local picture=UI.make("Frame",panel,{Name="BattlePlan",BackgroundTransparency=1})
 local lines={}
 for i,c in Cards do
  local x=UI.make("Frame",picture,{Name=c[2],Position=UDim2.new((i-1)/3,i==1 and 0 or 5,0,0),Size=UDim2.new(1/3,i==2 and-10 or-5,1,0),BackgroundColor3=Color3.fromRGB(74,56,38),BackgroundTransparency=.35,BorderSizePixel=0});UI.make("UICorner",x,{CornerRadius=UDim.new(0,8)})
  Models.picture(x,c[1],{Name="Picture",Position=UDim2.fromOffset(0,4),Size=UDim2.new(1,0,1,-66)})
  UI.text(x,"Heading",i..". "..c[2],18,{Font=UI.Heading,TextColor3=UI.C.Bright,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.new(0,4,1,-62),Size=UDim2.new(1,-8,0,24)})
  lines[i]=UI.text(x,"Line",c[3],14,{TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Top,Position=UDim2.new(0,6,1,-38),Size=UDim2.new(1,-12,0,36)})
 end
 local title=UI.text(panel,"Title",options.Replay and"Replay the tutorial battle?"or"Raiders are coming!",25,{Font=UI.Heading,TextColor3=UI.C.Bright})
 local caption=UI.text(panel,"Caption","Lead your first battle in about 5 minutes. We show you every step, and the first steps pay extra gold.",15,{TextColor3=UI.C.Text,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 local play=UI.make("TextButton",panel,{Name="PlayTutorial",Text=options.Replay and"Play tutorial"or"DEFEND YOUR CASTLE",Font=UI.Strong,TextSize=16,TextColor3=UI.C.Text,BorderSizePixel=0});UI.button(play,true)
 local skip=UI.make("TextButton",panel,{Name="SkipTutorial",Text=options.Replay and"Not now"or"I know RTS games · Skip",Font=UI.Strong,TextSize=14,TextColor3=UI.C.Text,BorderSizePixel=0});UI.button(skip)
 local note=UI.text(panel,"Note","You can replay it any time from Settings or the Guide.",12,{TextXAlignment=Enum.TextXAlignment.Center,TextColor3=UI.C.Muted})
 local connections={};local previousOverlay=player:GetAttribute("RTS_OverlayOpen")
 player:SetAttribute("RTS_VisualGuideOpen132",true);player:SetAttribute("RTS_OverlayOpen",true)
 local function close()
  if not gui.Parent then return end
  for _,c in connections do c:Disconnect()end
  player:SetAttribute("RTS_VisualGuideOpen132",nil)
  player:SetAttribute("RTS_OverlayOpen",previousOverlay)
  gui:Destroy();if current==gui then current=nil end
 end
 local function layout()
  local w,h=panel.AbsoluteSize.X,panel.AbsoluteSize.Y
  local compact=h<420
  local buttons=compact and 52 or 64
  local imageHeight=math.max(0,math.min((w-32)*.42,h-(compact and 180 or 230)))
  picture.Visible=imageHeight>=60
  for _,x in lines do
   x.Visible=not compact and w>=480
   x.Parent.Picture.Size=UDim2.new(1,0,1,x.Visible and -66 or -30);x.Parent.Heading.Position=UDim2.new(0,4,1,x.Visible and -62 or -28);x.Parent.Heading.TextSize=x.Visible and 18 or 14
  end
  local top=picture.Visible and imageHeight+56 or 40
  picture.Position=UDim2.fromOffset(16,44);picture.Size=UDim2.new(1,-32,0,imageHeight)
  title.Position=UDim2.fromOffset(20,top);title.Size=UDim2.new(1,-40,0,compact and 26 or 32);title.TextSize=compact and 20 or 25
  caption.Position=UDim2.fromOffset(20,top+(compact and 28 or 36));caption.Size=UDim2.new(1,-40,1,-top-(compact and 28 or 36)-buttons-24);caption.TextSize=compact and 13 or 15
  -- side by side on wide screens, stacked buttons would hide the caption on phones, so they stay in one row
  play.Position=UDim2.new(.5,6,1,-buttons-6);play.Size=UDim2.new(.5,-22,0,48)
  skip.Position=UDim2.new(0,16,1,-buttons-6);skip.Size=UDim2.new(.5,-22,0,48)
  note.Position=UDim2.new(0,16,1,-22);note.Size=UDim2.new(1,-32,0,18);note.Visible=not compact
 end
 connections[#connections+1]=panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 connections[#connections+1]=play.Activated:Connect(function()
  saveChoice({VisualGuideSeen132=true,Tutorial=player:GetAttribute("RTS_Tutorial")=="Done"and"Done"or""})
  close();Guide.startTutorial()
 end)
 local function decline()
  if not options.Replay then
   saveChoice({VisualGuideSeen132=true,Tutorial="Skipped"})
   local remote=events()and events():FindFirstChild("MatchAction")
   if remote then remote:FireServer("SkipOpeningHelp","Pictures")end
  end
  close()
 end
 connections[#connections+1]=skip.Activated:Connect(decline)
 connections[#connections+1]=UIS.InputBegan:Connect(function(input,processed)
  if not processed and input.KeyCode==Enum.KeyCode.Escape then decline()end
 end)
 connections[#connections+1]=player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()if(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then close()end end)
 gui:SetAttribute("Page",1);layout()
 return gui
end
return Guide
