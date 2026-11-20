-- One lobby loadout, with a compact index and a focused covenant detail.
local UI=require(script.Parent.IronvaleUI);local P=UI.C
local View={};View.__index=View
local player=game.Players.LocalPlayer
function View.new(o)
 local self=setmetatable({Options=o,Button=o.Button,Cards={}},View)
 local sh=UI.make("Frame",o.Gui,{Name="RoyalPerks",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,Visible=false,Active=true,ZIndex=600});self.Shade=sh
 local p=UI.make("Frame",sh,{Name="Council",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),ZIndex=601});self.Panel=p;UI.modal(sh,p)
 UI.text(p,"Eyebrow",o.Lobby and"YOUR BANNER • YOUR PLAYSTYLE"or"THE KING'S COUNCIL",10,{Position=UDim2.fromOffset(20,14),Size=UDim2.new(1,-80,0,18),TextColor3=P.Gold})
 UI.text(p,"Title",o.Lobby and"Swear your covenant"or"Your royal covenant",28,{Font=UI.Heading,Position=UDim2.fromOffset(18,33),Size=UDim2.new(1,-90,0,36)})
 self.Status=UI.text(p,"Status","",11,{Position=UDim2.fromOffset(20,72),Size=UDim2.new(1,-40,0,36),TextColor3=P.Muted})
 local close=UI.action(p,"Close","×",function()self:close()end);close.Position=UDim2.new(1,-62,0,16);close.Size=UDim2.fromOffset(44,44);close.TextSize=22
 local list=UI.make("ScrollingFrame",p,{Name="CovenantIndex",BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=P.Gold});self.List=list
 UI.make("UIListLayout",list,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,id in ipairs(o.Constants.King.PerkOrder)do
  local def=o.Constants.King.Perks[id]
  local b=UI.action(list,id,"",function()self.Preview=id;self:render()end);b.Size=UDim2.new(1,-5,0,60);b.LayoutOrder=i
  local seal=UI.icon(b,def.Icon or"Crown",22);seal.Position=UDim2.fromOffset(10,18)
  UI.text(b,"Name",def.Name,14,{Font=UI.Strong,Position=UDim2.fromOffset(42,7),Size=UDim2.new(1,-50,0,22)})
  local tag=UI.text(b,"Tag",def.Playstyle or"",10,{Position=UDim2.fromOffset(42,31),Size=UDim2.new(1,-50,0,18),TextColor3=P.Muted})
  self.Cards[id]={Button=b,Tag=tag}
 end
 self.Detail=UI.make("ScrollingFrame",p,{Name="CovenantDetail",BackgroundColor3=P.Ink,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3})
 UI.make("UIPadding",self.Detail,{PaddingLeft=UDim.new(0,16),PaddingRight=UDim.new(0,16),PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,14)})
 UI.make("UIListLayout",self.Detail,{Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder})
 self.DetailTitle=UI.text(self.Detail,"Name","",28,{Font=UI.Heading,Size=UDim2.new(1,0,0,34),LayoutOrder=1,TextColor3=P.Bright})
 self.Description=UI.text(self.Detail,"Benefits","",13,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextYAlignment=Enum.TextYAlignment.Top,LayoutOrder=2})
 self.Unlock=UI.text(self.Detail,"Unlock","",12,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=P.Gold,LayoutOrder=3})
 self.Tradeoff=UI.text(self.Detail,"Tradeoff","",12,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=Color3.fromRGB(216,158,131),LayoutOrder=4})
 self.Counterplay=UI.text(self.Detail,"Counterplay","",11,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=P.Muted,LayoutOrder=5})
 self.King=UI.text(self.Detail,"KingRule","",11,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=P.Gold,LayoutOrder=6})
 self.Confirm=UI.action(p,"Confirm","",function()
  if not o.Lobby then self:close();if o.FindKing then o.FindKing()end;return end
  if self:locked()or self.Pending or not self.Preview then return end
  self.Pending=self.Preview;self.PendingAt=os.clock()
  game.ReplicatedStorage.RTS.Events.DevelopmentAction:FireServer("ChoosePerk",nil,self.Pending);self:render()
  local requestedAt=self.PendingAt
  task.delay(6,function()if self.Pending and self.PendingAt==requestedAt then self.Pending=nil;self:render();self.Status.Text="No confirmation received. Review your sworn covenant before trying again."end end)
 end,true)
 self.Confirm.Position=UDim2.new(0,20,1,-62);self.Confirm.Size=UDim2.new(1,-40,0,44)
 o.Button.Activated:Connect(function()if sh.Visible then self:close()else self:open()end end)
 player:GetAttributeChangedSignal("RTS_LobbyPerk"):Connect(function()self.Pending=nil;self:render()end)
 for _,key in {"RTS_MatchPhase","RTS_Queued","RTS_LobbyReady","RTS_RematchLoadout"}do
  player:GetAttributeChangedSignal(key):Connect(function()if sh.Visible then self:render()end end)
 end
 game.ReplicatedStorage.RTS.Events.DevelopmentAction.OnClientEvent:Connect(function(kind)if kind=="Perk"then self.Pending=nil;self:render()end end)
 game:GetService("UserInputService").InputBegan:Connect(function(input)if sh.Visible and input.KeyCode==Enum.KeyCode.Escape then self:close()end end)
 o.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()if sh.Visible then self:render()end end)
 return self
end
function View:locked()
 if not self.Options.Lobby then return true end
 if player:GetAttribute("RTS_Queued")==true then return true end
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 return phase~="Lobby"and phase~="Results"and not(phase=="Ready"and player:GetAttribute("RTS_RematchLoadout")==true and player:GetAttribute("RTS_LobbyReady")~=true)
end
function View:open()self.Preview=nil;self.Pending=nil;self.Shade.Visible=true;self:render()end
function View:close()self.Shade.Visible=false end
function View:render()
 local o=self.Options;local size=o.Gui.AbsoluteSize
 local w,h=math.min(780,math.max(260,size.X-24)),math.min(640,math.max(240,size.Y-24))
 self.Panel.Size=UDim2.fromOffset(w,h)
 local narrow=w<530;local top=112;local bottom=76
 local listWidth=narrow and w-40 or math.floor((w-52)*.40)
 local listHeight=narrow and math.min(140,math.max(60,(h-206)*.40))or h-top-bottom
 self.List.Position=UDim2.fromOffset(20,top);self.List.Size=UDim2.fromOffset(listWidth,listHeight)
 self.Detail.Position=narrow and UDim2.fromOffset(20,top+listHeight+10)or UDim2.fromOffset(32+listWidth,top)
 self.Detail.Size=narrow and UDim2.fromOffset(w-40,math.max(42,h-top-listHeight-bottom-10))or UDim2.fromOffset(w-listWidth-52,h-top-bottom)
 local status=o.Status and o.Status()or{}
 local chosen=o.Lobby and(player:GetAttribute("RTS_LobbyPerk")or"WarDrums")or(status.Chosen and status.Chosen[1])
 local id=self.Preview or chosen or"WarDrums";local def=o.Constants.King.Perks[id]
 if not def then return end
 local selected=o.Constants.King.Perks[chosen]
 self.Button.Text=o.Lobby and("Covenant: "..(selected and selected.Name or"Vanguard Oath"))or"King"
 self.DetailTitle.Text=def.Name;self.Description.Text=def.Description
 local unit=def.UnlockUnit and o.Constants.Units[def.UnlockUnit]
 local building=def.UnlockBuilding and o.Constants.Buildings[def.UnlockBuilding]
 self.Unlock.Text=unit and("EXCLUSIVE TROOP\n"..unit.DisplayName.."\n"..(unit.CounterHint or unit.Tooltip or""))
  or building and("EXCLUSIVE BUILDING\n"..building.DisplayName.."\n"..(building.Description or""))or("DOCTRINE\n"..(def.Summary or def.Playstyle or"Match-long strategic benefits."))
 self.Tradeoff.Text="THE PRICE\n"..(def.Tradeoff or"")
 self.Counterplay.Text="ENEMY COUNTERPLAY\n"..(def.Counterplay or"")
 self.King.Text="ROYAL AURA\n"..(def.KingRule or"").." Chapels extend the aura; they cannot change your covenant. Doctrine and unlocks remain after King death."
 local locked=self:locked()
 self.Status.Text=o.Lobby and(locked and"Loadout locked. Review your choice here; leave the queue or wait for the next ready check to change it."or"Choose one covenant, then confirm. Queuing locks this choice for the coming battle.")
  or(status.Active and("Doctrine active. Royal aura: "..tostring(status.Radius or 30).." studs around your deployed King.")or status.Alive and"Doctrine active. Ungarrison your King to add his royal aura."or"Doctrine active. Your fallen King no longer supplies his royal aura.")
 UI.surface(self.Detail,false,.2,12);self.Detail.BackgroundColor3=P.Ink
 local changed=self.Preview and self.Preview~=chosen
 self.Confirm.Text=not o.Lobby and"Find my King"or self.Pending and"Awaiting the council…"or locked and"Locked for this battle"or changed and("Swear "..def.Name.."  →")or("Sworn to "..(selected and selected.Name or def.Name))
 UI.enabled(self.Confirm,not o.Lobby or(not locked and changed~=nil and changed and not self.Pending))
 for key,c in pairs(self.Cards)do
  local yes=key==id;UI.selected(c.Button,yes)
  c.Tag.Text=key==chosen and"SWORN"or(o.Constants.King.Perks[key].Playstyle or"View covenant")
 end
end
function View:update()
 self.Button.Visible=self.Options.Lobby or self.Options.Playing()
 if self.Pending and os.clock()-self.PendingAt>6 then self.Pending=nil;self:render();self.Status.Text="No confirmation received. Review your sworn covenant before trying again."end
end
return View
