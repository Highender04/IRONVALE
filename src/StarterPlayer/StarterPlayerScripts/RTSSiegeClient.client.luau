-- Pass 210: Beat This Siege on the client. The clock and wave banner during a siege, the opening card with the
-- challenge question, and the result card at the end: score, best, retry and a line to send to a friend.
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local RTS=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local UI=require(RTS:WaitForChild("IronvaleUI"))
local Sieges=require(RTS:WaitForChild("RTSSieges"))
local Spells=require(RTS:WaitForChild("Constants")).Spells
local player=Players.LocalPlayer
local action=RTS:WaitForChild("Events"):WaitForChild("MatchAction",60)
local C=UI.C
local gui=UI.make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="SiegeHud210",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=55,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local function panel(name,size,pos,anchor)
 local f=UI.make("Frame",gui,{Name=name,Size=size,Position=pos,AnchorPoint=anchor or Vector2.new(.5,0),Visible=false,ZIndex=50})
 UI.surface(f,true,.05,14);UI.stroke(f,C.Gold,.15);return f
end
local function playing()return player:GetAttribute("RTS_MatchPhase")=="Playing"end

-- the clock banner
local hud=panel("Clock",UDim2.fromOffset(300,74),UDim2.new(.5,0,0,64))
local hudTitle=UI.text(hud,"Title","",12,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Gold,Size=UDim2.new(1,0,0,16),Position=UDim2.fromOffset(0,8),TextXAlignment=Enum.TextXAlignment.Center,ZIndex=51})
local hudTime=UI.text(hud,"Time","3:00",30,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,32),Position=UDim2.fromOffset(0,22),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=C.Bright,ZIndex=51})
local hudLine=UI.text(hud,"Line","",12,{Size=UDim2.new(1,0,0,16),Position=UDim2.fromOffset(0,54),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=C.Muted,ZIndex=51})

-- the opening card: the challenge and its question
local intro=panel("Brief",UDim2.fromOffset(520,0),UDim2.new(.5,0,.2,0))
intro.AutomaticSize=Enum.AutomaticSize.Y
UI.make("UIPadding",intro,{PaddingLeft=UDim.new(0,22),PaddingRight=UDim.new(0,22),PaddingTop=UDim.new(0,18),PaddingBottom=UDim.new(0,18)})
UI.make("UIListLayout",intro,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
local introKicker=UI.text(intro,"Kicker","BEAT THIS SIEGE",12,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Gold,Size=UDim2.new(1,0,0,14),LayoutOrder=1,ZIndex=51})
local introTitle=UI.text(intro,"Title","",34,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,38),LayoutOrder=2,ZIndex=51})
local introPitch=UI.text(intro,"Pitch","",15,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=3,ZIndex=51})
local introQuestion=UI.text(intro,"Question","",20,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Gold,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=4,ZIndex=51})
local introPlans=UI.text(intro,"Plans","",13,{TextColor3=C.Muted,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=5,ZIndex=51})
local introGo=UI.action(intro,"Begin","Hold the line",function()intro.Visible=false end,true);introGo.LayoutOrder=6;introGo.ZIndex=52

-- the result card (made to be screenshotted), over a dark backdrop that hides the usual results panel
local shade=UI.make("Frame",gui,{Name="Shade",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.2,BorderSizePixel=0,Visible=false,ZIndex=45})
local card=panel("Result",UDim2.fromOffset(460,0),UDim2.new(.5,0,.5,0),Vector2.new(.5,.5))
card.AutomaticSize=Enum.AutomaticSize.Y;card.ZIndex=60
UI.make("UIPadding",card,{PaddingLeft=UDim.new(0,26),PaddingRight=UDim.new(0,26),PaddingTop=UDim.new(0,20),PaddingBottom=UDim.new(0,20)})
UI.make("UIListLayout",card,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6),HorizontalAlignment=Enum.HorizontalAlignment.Center})
local function line(name,size,order,props)
 local p={Size=UDim2.new(1,0,0,size+6),TextXAlignment=Enum.TextXAlignment.Center,LayoutOrder=order,ZIndex=61}
 for k,v in props or{}do p[k]=v end;return UI.text(card,name,"",size,p)
end
local rKicker=line("Kicker",12,1,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Gold})
local rVerdict=line("Verdict",36,2,{Font=Enum.Font.LuckiestGuy})
local rScore=line("Score",56,3,{Font=Enum.Font.LuckiestGuy,TextColor3=C.Gold})
local rBest=line("Best",14,4,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Muted})
local rRows=line("Rows",14,5,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=C.Text})
local rShare=line("Share",13,6,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=C.Muted})
local buttons=UI.make("Frame",card,{Name="Buttons",BackgroundTransparency=1,Size=UDim2.new(1,0,0,48),LayoutOrder=7,ZIndex=61})
local retry=UI.action(buttons,"Retry","Retry",function()action:FireServer("Rematch")end,true)
retry.Size=UDim2.new(.6,-5,1,0);retry.ZIndex=62
local home=UI.action(buttons,"Courtyard","Courtyard",function()action:FireServer("ReturnLobby")end)
home.Size=UDim2.new(.4,-5,1,0);home.Position=UDim2.new(.6,5,0,0);home.ZIndex=62

local shownIntro
local function refresh()
 local id=RTS:GetAttribute("RTS_SiegeId");local def=id and Sieges.ById[id];local ends=RTS:GetAttribute("RTS_SiegeEndsAt")
 hud.Visible=def~=nil and ends~=nil and playing()
 if def and ends then
  if def.Survival then -- pass 197: Survival counts up and never ends on the clock
   hudTitle.Text="SURVIVAL"
   hudTime.Text=Sieges.clock(workspace:GetServerTimeNow()-ends)
   hudLine.Text=string.format("Wave %d  ·  %d cleared  ·  %d enemies defeated",RTS:GetAttribute("RTS_SiegeWave")or 0,RTS:GetAttribute("RTS_SurvivalCleared")or 0,RTS:GetAttribute("RTS_SiegeKills")or 0)
  else
   hudTitle.Text=string.upper("Hold "..def.Title)
   hudTime.Text=Sieges.clock(ends-workspace:GetServerTimeNow())
   hudLine.Text=string.format("Wave %d of %d  ·  %d enemies defeated",RTS:GetAttribute("RTS_SiegeWave")or 0,#def.Waves,RTS:GetAttribute("RTS_SiegeKills")or 0)
  end
  local key=id..":"..tostring(ends)
  if shownIntro~=key and playing()then
   shownIntro=key
   introKicker.Text=def.Survival and"SURVIVAL"or"BEAT THIS SIEGE" -- pass 198
   introTitle.Text=def.Title;introPitch.Text=def.Pitch;introQuestion.Text=def.Question
   local spell=Spells[def.Spell]
   introPlans.Text=def.Plans.."\nYour Spell Maker holds a ready "..(spell and spell.Name or def.Spell)..": select it and aim."
   intro.Visible=true
   if not def.Survival then action:FireServer("SkipOpeningHelp","Battle")end -- a siege has no economy: the first-match build steps do not apply
   task.delay(12,function()if shownIntro==key then intro.Visible=false end end)
  end
 else intro.Visible=false end
 if player:GetAttribute("RTS_MatchPhase")~="Results"then card.Visible=false end
 shade.Visible=card.Visible
end
local function showResult()
 local raw=player:GetAttribute("RTS_SiegeResult");if typeof(raw)~="string"then return end
 local ok,r=pcall(function()return HttpService:JSONDecode(raw)end);if not ok or typeof(r)~="table"then return end
 if r.Survival then -- pass 197
  rKicker.Text="SURVIVAL  ·  "..string.upper(r.Title or"");rVerdict.Text="THE CASTLE FELL";rVerdict.TextColor3=C.Red
  rScore.Text=tostring(r.Score or 0).." WAVES"
  rBest.Text=r.NewBest and"★ NEW PERSONAL BEST"or("Your best: "..tostring(r.Best or 0).." waves")
  rRows.Text=string.format("Waves cleared  %d\nEnemies defeated  %d",r.Score or 0,r.Kills or 0)
  rShare.Text=string.format("Can your friends survive %d waves?\nIRONVALE on Roblox  ·  Survival",r.Score or 0)
  card.Visible=true;shade.Visible=true;intro.Visible=false;hud.Visible=false
  return
 end
 rKicker.Text="BEAT THIS SIEGE  ·  "..string.upper(r.Title or"")
 rVerdict.Text=r.Won and"THE BRIDGE HELD"or"THE CASTLE FELL";rVerdict.TextColor3=r.Won and C.Green or C.Red
 rScore.Text=tostring(r.Score or 0)
 rBest.Text=r.NewBest and"★ NEW PERSONAL BEST"or("Your best: "..tostring(r.Best or 0))
 rRows.Text=string.format("Troops saved  %d / %d\nCastle  %d%%\nEnemies defeated  %d / %d",r.Saved or 0,r.Army or 0,r.Castle or 0,r.Kills or 0,r.Enemies or 0)
 rShare.Text=string.format("Can your friends beat %d on %s?\nIRONVALE on Roblox  ·  Beat This Siege",r.Score or 0,r.Title or"")
 card.Visible=true;shade.Visible=true;intro.Visible=false;hud.Visible=false
end
player:GetAttributeChangedSignal("RTS_SiegeResult"):Connect(showResult)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(refresh)
for _,k in {"RTS_SiegeId","RTS_SiegeEndsAt","RTS_SiegeWave","RTS_SiegeKills"}do RTS:GetAttributeChangedSignal(k):Connect(refresh)end
task.spawn(function()while true do task.wait(.25);if hud.Visible then refresh()end end end)
refresh()
