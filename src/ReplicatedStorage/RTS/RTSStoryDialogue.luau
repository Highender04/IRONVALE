-- Pass 212 (client): story characters speaking during a battle. A bar under the top HUD with the speaker's crest,
-- name, title and the typed line. Lines queue; each stays long enough to read; a tap skips to the next.
-- Waits while a cutscene plays. Dialogue.say(speakerId, text) from any client script.
local Players=game:GetService("Players")
local UI=require(script.Parent.IronvaleUI)
local Cast=require(script.Parent.RTSStoryCast)
local Dialogue={}
local queue,gui,running={},nil,false
local C=UI.C
-- The crest letter: the first letter of the given name, past any rank ("Captain Brenna Hale" -> "B").
local ranks={Captain=true,Lord=true,Lady=true,Duke=true,Marshal=true,Sir=true}
function Dialogue.initial(name)
 for word in name:gmatch("%a+")do if not ranks[word]then return word:sub(1,1)end end
 return name:sub(1,1)
end
local function build()
 local player=Players.LocalPlayer
 gui=UI.make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="RTSStoryDialogue",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=60,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 local bar=UI.make("TextButton",gui,{Name="Bar",Text="",AutoButtonColor=false,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,62),Size=UDim2.fromOffset(560,0),AutomaticSize=Enum.AutomaticSize.Y,Visible=false,ZIndex=60})
 UI.surface(bar,true,.06,14)
 UI.make("UIPadding",bar,{PaddingLeft=UDim.new(0,78),PaddingRight=UDim.new(0,16),PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)})
 UI.make("UIListLayout",bar,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,2)})
 local crest=UI.make("Frame",bar,{Name="Crest",Size=UDim2.fromOffset(54,54),Position=UDim2.fromOffset(-66,0),ZIndex=61})
 UI.make("UICorner",crest,{CornerRadius=UDim.new(1,0)})
 local ring=UI.make("UIStroke",crest,{Thickness=3,Transparency=.1})
 local initial=UI.text(crest,"Initial","",26,{Font=UI.Heading,Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=Color3.new(1,1,1),ZIndex=62})
 local crestHolder=UI.make("Frame",bar,{Name="CrestHolder",BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),LayoutOrder=0,ZIndex=61})
 crest.Parent=crestHolder -- the list layout places the holder; the crest hangs left of it, outside the padding
 local name=UI.text(bar,"Name","",15,{Font=Enum.Font.BuilderSansBold,Size=UDim2.new(1,0,0,18),LayoutOrder=1,ZIndex=61,TextWrapped=false})
 local title=UI.text(bar,"Title","",11,{Size=UDim2.new(1,0,0,14),LayoutOrder=2,TextColor3=C.Muted,ZIndex=61,TextWrapped=false})
 local line=UI.text(bar,"Line","",16,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=3,TextColor3=C.Bright,ZIndex=61})
 local skip=false
 bar.Activated:Connect(function()skip=true end)
 local function fit()local w=gui.AbsoluteSize.X;bar.Size=UDim2.fromOffset(math.min(560,math.max(260,w-24)),0)end
 gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
 return function(speaker,text)
  local who=Cast.get(speaker)
  local color=who and who.Color or C.Gold
  crest.BackgroundColor3=color:Lerp(Color3.new(0,0,0),.35);ring.Color=color
  initial.Text=who and Dialogue.initial(who.Name)or"?"
  name.Text=who and who.Name or"";name.TextColor3=color;title.Text=who and who.Title or""
  line.Text=text;line.MaxVisibleGraphemes=0;bar.Visible=true;skip=false
  local n=utf8.len(text)or #text
  for i=1,n do if skip then break end;line.MaxVisibleGraphemes=i;task.wait(.022)end
  line.MaxVisibleGraphemes=-1;skip=false
  local t=os.clock()+math.clamp(2.6+n*.035,3,8)
  while os.clock()<t and not skip do task.wait(.1)end
  bar.Visible=false;task.wait(.15)
 end
end
local show
-- replace: drop lines still waiting (a newer tutorial step makes the older advice stale)
function Dialogue.say(speaker,text,replace)
 if typeof(text)~="string"or text==""then return end
 if replace then table.clear(queue)end
 table.insert(queue,{speaker,text})
 if running then return end
 running=true
 task.spawn(function()
  show=show or build()
  local player=Players.LocalPlayer
  while #queue>0 do
   while player:GetAttribute("RTS_CutscenePlaying")==true do task.wait(.25)end
   local l=table.remove(queue,1);show(l[1],l[2])
  end
  running=false
 end)
end
-- Drops anything not yet shown (a match ended or a new one began).
function Dialogue.clear()table.clear(queue)end
return Dialogue
