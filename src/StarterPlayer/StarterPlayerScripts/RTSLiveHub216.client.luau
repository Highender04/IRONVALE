-- Pass 216 (client): the lobby "Live" button and panel. Siege Night countdown, featured mode, daily deals, weekly clan
-- chest, Starter Pack / Royal Patron offers (only once the owner fills their ids) and the one-time rating note.
-- The server (remote LiveOps216, RTSLive216) owns every rule and every reward; this only draws and asks.
local Players=game:GetService("Players")
local MPS=game:GetService("MarketplaceService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local UI=require(RTS:WaitForChild("IronvaleUI"))
local Theme=require(RTS:WaitForChild("RTSInterfaceTheme90"))
local Cos=require(RTS:WaitForChild("RTSCosmetics189"))
local remote=RTS:WaitForChild("Events"):WaitForChild("LiveOps216")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local C=UI.C
local old=pg:FindFirstChild("RTSLiveHub216");if old then old:Destroy()end
local gui=UI.make("ScreenGui",pg,{Name="RTSLiveHub216",ResetOnSpawn=false,DisplayOrder=46,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
UI.textFloor(gui,14)
local function txt(parent,t,size,props)
 local p={Text=t,TextSize=size,Font=Theme.Body,TextColor3=C.Text,BackgroundTransparency=1,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22}
 for k,v in pairs(props or{})do p[k]=v end
 return UI.make("TextLabel",parent,p)
end
local function btn(parent,t,primary,fn)
 local b=UI.make("TextButton",parent,{Text=t,TextSize=15,Font=Theme.Strong,AutoButtonColor=false,ZIndex=23})
 UI.button(b,primary);if primary then b.BackgroundColor3=C.Gold;b.TextColor3=C.Ink end
 if fn then b.Activated:Connect(fn)end
 return b
end
local function clock(s)s=math.max(0,math.floor(s));local d,h,m=s//86400,s%86400//3600,s%3600//60
 return d>0 and string.format("%dd %dh",d,h)or h>0 and string.format("%dh %02dm",h,m)or string.format("%dm %02ds",m,s%60)end

-- lobby button (bottom right, under the Home rewards column)
local open=btn(gui,"");open.Name="LiveButton";open.AnchorPoint=Vector2.new(1,1);open.Position=UDim2.new(1,-28,1,-24);open.Size=UDim2.fromOffset(176,52);open.Visible=false -- lobby GUI pass: same quiet row as the Home column
local openTitle=txt(open,"Live",15,{Font=Theme.Strong,TextColor3=C.Text,Position=UDim2.fromOffset(16,7),Size=UDim2.new(1,-24,0,20),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=24})
local openSub=txt(open,"Events and deals",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(16,27),Size=UDim2.new(1,-24,0,16),TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false,ZIndex=24})
local openScale=UI.make("UIScale",open,{})

-- panel
local shade=UI.make("TextButton",gui,{Name="LivePanel",Text="",AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=.35,Visible=false,ZIndex=20})
local panel=UI.make("Frame",shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(560,560),ZIndex=21})
UI.modal(shade,panel)
txt(panel,"Live",30,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(26,22),Size=UDim2.new(1,-120,0,38)})
local close=btn(panel,"×");close.Size=UDim2.fromOffset(44,44);close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-18,0,20)
close.Activated:Connect(function()shade.Visible=false end)
local status=txt(panel,"",14,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,64),Size=UDim2.new(1,-52,0,20)})
local list=UI.make("ScrollingFrame",panel,{Position=UDim2.fromOffset(20,92),Size=UDim2.new(1,-40,1,-110),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=22})
UI.make("UIListLayout",list,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
local scale=UI.make("UIScale",panel,{})
local function fit()local vs=gui.AbsoluteSize;if vs.X<1 then return end
 scale.Scale=UI.popupScale(vs,560,560);openScale.Scale=math.clamp(math.min(vs.X/1500,vs.Y/860),.62,1.45)end
fit();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local state,stateAt=nil,0
local function section(order,title,body,action,primary,fn)
 local card=UI.make("Frame",list,{LayoutOrder=order,Size=UDim2.new(1,-8,0,action and 112 or 74),BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
 txt(card,title,17,{Font=Theme.Heading,Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,22),ZIndex=23})
 local b=txt(card,body,13,{TextColor3=C.Muted,Position=UDim2.fromOffset(14,32),Size=UDim2.new(1,-28,0,36),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
 if action then local x=btn(card,action,primary,fn);x.Position=UDim2.new(0,14,1,-48);x.Size=UDim2.new(1,-28,0,38);x.ZIndex=24;if not fn then UI.enabled(x,false)end end
 return card,b
end
local draw
local function act(action,value)
 local res,why=UI.request(remote,15,action,value)
 if typeof(res)~="table"then status.Text=why or"Try again in a moment.";return end
 if res.Message then status.Text=res.Message end
 if res.Ok and action:find("^Claim")then require(game:GetService("ReplicatedStorage").RTS.RTSAudio).new():play("Claim")end
 if res.State then state=res.State;stateAt=os.clock()end
 draw()
end
local timers={}
function draw()
 for _,c in list:GetChildren()do if c:IsA("Frame")then c:Destroy()end end
 table.clear(timers)
 if not state then section(1,"Loading","Fetching this week's events...");return end
 local s=state
 if s.Rating then section(0,"Enjoying IRONVALE?","Give it a thumbs up on the game page. It helps new players find us.","Got it",true,function()act("AckRating")end)end
 if s.Siege then
  local _,body=section(1,"Siege Night: "..s.Siege.Name,"",nil)
  timers[#timers+1]=function(now)
   body.Text=s.Siege.Done and"Reward claimed this week. See you next Siege Night."
    or s.Siege.Live and("LIVE now, ends in "..clock(s.Siege.End-now)..". Finish this week's siege for +"..s.Siege.Gold.." Royal Gold and the Siege Night crest.")
    or("Starts in "..clock(s.Siege.Start-now)..". Finish the week's siege while it is live for +"..s.Siege.Gold.." Royal Gold.")
  end
 end
 if s.Featured then section(2,"Featured mode: "..s.Featured.Label,"x"..tostring(s.Featured.Multiplier).." Season XP for finished matches in this mode all week.")end
 if s.Clan then local c=s.Clan
  section(3,"Clan chest ["..c.Tag.."]: "..c.XP.." / "..c.Target.." XP",
   c.Claimed and"Claimed this week."or c.Played and"Your clan fills the bar with every finished match. Resets in "..clock(c.SecondsLeft).."."or"Finish a match this week to share the chest.",
   c.Claimed and"Claimed"or"Claim chest",true,c.Claimable and function()act("ClaimClanChest")end or nil)
 end
 if s.Starter then section(4,"Starter Pack  ·  R$ "..s.Starter.Price,s.Starter.Blurb,"Buy",true,function()pcall(function()MPS:PromptProductPurchase(player,s.Starter.Id)end)end)end
 if s.Patron then local p=s.Patron
  if p.Active then section(5,"Royal Patron",p.ClaimReady and"Your daily Royal Gold is ready."or"Thank you! Come back tomorrow for more Royal Gold.","Claim",true,p.ClaimReady and function()act("ClaimPatron")end or nil)
  else section(5,"Royal Patron  ·  R$ "..p.Price.." / month",p.Blurb,"Subscribe",true,function()pcall(function()MPS:PromptSubscriptionPurchase(player,p.Id)end)end)end
 end
 if s.Deals and #s.Deals>0 then local _,b=section(9,"Daily deals","");timers[#timers+1]=function(now)b.Text="New deals in "..clock(s.DealsEnd-now).."."end end
 for i,deal in s.Deals or{}do
  local skin=Cos.ById[deal.Id]
  section(10+i,"Deal: "..deal.Name.."  ·  "..(skin and skin.Rarity or""),deal.Was.." -> "..deal.Price.." Royal Gold today.",
   deal.Owned and"Owned"or(deal.Price.." Royal Gold"),true,not deal.Owned and function()act("BuyDeal",deal.Id)end or nil)
 end
end
open.Activated:Connect(function()shade.Visible=true;status.Text="";draw();act("Get")end)
-- server notes (Siege Night reward, group reward) show on the panel status line
player:GetAttributeChangedSignal("RTS_LiveNote216"):Connect(function()status.Text=player:GetAttribute("RTS_LiveNote216")or""end)
task.spawn(function()
 while gui.Parent do
  local menu=pg:FindFirstChild("MainMenuGui")
  local home=(player:GetAttribute("RTS_MatchPhase")or"Lobby")=="Lobby"and menu and menu.Enabled and(player:GetAttribute("RTS_HomePage")or"Home")=="Home"
  open.Visible=false;if not home then shade.Visible=false end -- the owner removed the Live button from the lobby
  local live=RTS:GetAttribute("RTS_LiveSiegeLive216")==true
  openTitle.Text=live and"Live  ·  Siege Night"or"Live";openSub.Text=player:GetAttribute("RTS_RatingNudge216")==true and"New: a note from us"or"Events and deals"
  if shade.Visible and state then local now=state.Now+(os.clock()-stateAt);for _,f in timers do f(now)end end
  task.wait(.5)
 end
end)
