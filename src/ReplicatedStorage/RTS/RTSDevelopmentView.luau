-- Contextual administration: one panel, clear tabs, live timers; no permanent action grid.
local View={};View.__index=View
local Http=game:GetService("HttpService")
local Covenants=require(script.Parent.RTSCovenantRules)
local GameplayRules=require(script.Parent.RTSGameplayRules)
local function make(c,p,t)local x=Instance.new(c);for k,v in pairs(t)do x[k]=v end;x.Parent=p;return x end
local UI=require(script.Parent.IronvaleUI);local gold=UI.C.Gold;local ink=UI.C.Panel;local text=UI.C.Text
function View.new(o)
 local self=setmetatable({O=o,Tab="Overview",Timers={}},View)
 local sh=make("Frame",o.Gui,{Name="BuildingAdministration",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=.45,Active=true,Visible=false,ZIndex=650});self.Shade=sh
 local p=make("Frame",sh,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(520,470),BackgroundColor3=ink,BorderSizePixel=0,ZIndex=651});self.Panel=p;UI.modal(sh,p);UI.skin(p)
 sh.BackgroundTransparency=.46
 -- Material edge is provided by the shared glass surface.
 self.Title=make("TextLabel",p,{Position=UDim2.fromOffset(18,10),Size=UDim2.new(1,-100,0,38),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextSize=26,TextColor3=gold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=653})
 local close=make("TextButton",p,{Text="Close",Position=UDim2.new(1,-76,0,8),Size=UDim2.fromOffset(62,44),BackgroundTransparency=1,TextColor3=text,Font=Enum.Font.BuilderSansMedium,TextSize=13,ZIndex=653})
 close.Activated:Connect(function()sh.Visible=false end)
 game:GetService("UserInputService").InputBegan:Connect(function(input)if sh.Visible and input.KeyCode==Enum.KeyCode.Escape then sh.Visible=false end end)
 self.TabButtons={}
 local tabs=make("Frame",p,{Position=UDim2.fromOffset(16,54),Size=UDim2.new(1,-32,0,44),BackgroundTransparency=1,ZIndex=652});self.Tabs=tabs
 for i,name in ipairs({"Overview","Research","Economy","Spells"})do
  local b=make("TextButton",tabs,{Name=name,Text=name,Position=UDim2.new((i-1)/4,0,0,0),Size=UDim2.new(.25,-4,1,0),BackgroundColor3=UI.C.Raised,TextColor3=text,Font=Enum.Font.BuilderSansBold,TextSize=12,BorderSizePixel=0,ZIndex=653})
  self.TabButtons[name]=b
  b.Activated:Connect(function()if name=="Spells"and self.O.SpellsOpen then self.Shade.Visible=false;self.O.SpellsOpen(self.Building);return end;self.Tab=name;self.Signature=nil;self:refresh()end)
 end
 self.List=make("ScrollingFrame",p,{Position=UDim2.fromOffset(16,108),Size=UDim2.new(1,-32,1,-124),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=652})
 make("UIListLayout",self.List,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
 -- pass 236: the Blacksmith has its own screen; the old tree keeps the Keep, fleet and aviary research
 local other=table.clone(o);local order={}
 for _,id in o.C.UpgradeOrder do if o.C.Upgrades[id].Building~="Blacksmith"then order[#order+1]=id end end
 other.C=setmetatable({UpgradeOrder=order},{__index=o.C})
 self.Tree=require(script.Parent.RTSResearchTree).new(p,other);self.Forge=require(script.Parent.RTSForgeView36).new(p,o)
 task.spawn(function()while o.Gui.Parent do task.wait(.2);if sh.Visible then self:refresh()end end end)
 return self
end
function View:row(label,detail,callback,height,spellId,disabled)
 if disabled and callback then detail=(detail or"").."\nUnavailable: "..tostring(disabled==true and"need more gold or an available building"or disabled)end
 local b=make(callback and"TextButton"or"TextLabel",self.List,{Text="<b>"..label.."</b>\n<font color=\"#AFB8BB\" size=\"12\">"..(detail or"").."</font>",RichText=true,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,Font=Enum.Font.BuilderSansMedium,TextSize=13,TextColor3=text,BackgroundColor3=UI.C.Raised,BorderSizePixel=0,Size=UDim2.new(1,-5,0,height or 72),ZIndex=653})
 make("UIPadding",b,{PaddingLeft=UDim.new(0,spellId and 70 or 12),PaddingRight=UDim.new(0,12)})
 if spellId and self.O.Tooltip then self.O.Tooltip(b,function()return label.."\n"..(detail or"")end)end
 if spellId then local icon,shade=require(script.Parent.RTSSpellIcons).mount(b,spellId,46);icon.Position=UDim2.new(0,-60,.5,0);b:SetAttribute("SpellId",spellId);b.Active=not disabled;b.TextColor3=disabled and UI.C.Muted or text;shade.Size=UDim2.fromScale(1,disabled and 1 or 0)end
 if callback and not disabled then UI.button(b);b.Activated:Connect(callback)else UI.panel(b,true)end
 if b:IsA("GuiButton")then b.Active=not disabled end
 return b
end
function View:open(b,tab)if self.O.SpellsOpen and(tab=="Spells"or b:GetAttribute("RTS_BuildingType")=="SpellFactory"and not tab)then self.Shade.Visible=false;self.O.SpellsOpen(b);return end;self.Building=b;local kind=b:GetAttribute("RTS_BuildingType");if kind=="Blacksmith"then self.Forge:openBuilding(b)else self.Tree:openBuilding(b)end;self.Tab=tab or((kind=="Market"or kind=="Bank")and"Economy"or kind=="SpellFactory"and"Spells"or(kind=="Blacksmith"or kind=="NavalResearch"or kind=="OceanDock"or kind=="Keep"or kind=="Aviary")and"Research"or"Overview");self.Signature=nil;self.Shade.Visible=true;self:refresh()end
function View:send(action,value)self.O.Remote:FireServer(action,self.Building:GetAttribute("RTS_NetworkId"),value)end
function View:refresh()
 local b=self.Building;if not b or not b.Parent or not self.O.Playing()then self.Shade.Visible=false;return end
 local C=self.O.C;local perk=self.O.Perk and self.O.Perk();local kind=b:GetAttribute("RTS_BuildingType");local level=b:GetAttribute("RTS_Level")or 1
 local size=self.O.Gui.AbsoluteSize;self.Panel.Size=UDim2.fromOffset(math.min(self.Tab=="Research"and(kind=="Blacksmith"and 1420 or 1180)or 520,size.X-24),math.min(self.Tab=="Research"and(kind=="Blacksmith"and 860 or 740)or 610,size.Y-24))
 self.Panel.AnchorPoint=Vector2.new(.5,.5);self.Panel.Position=UDim2.fromScale(.5,.5)
 local names={"Overview"};for _,id in ipairs(C.UpgradeOrder)do if require(script.Parent.RTSResearchRules78).supports(C.Upgrades[id],kind)then names[#names+1]="Research";break end end
 if kind=="Market"or kind=="Farm"or kind=="Bank"then names[#names+1]="Economy"end
 if kind=="SpellFactory"then names[#names+1]="Spells"end
 for name,x in pairs(self.TabButtons)do
  local i=table.find(names,name);x.Visible=i~=nil
  if i then x.Position=UDim2.new((i-1)/#names,0,0,0);x.Size=UDim2.new(1/#names,-4,1,0)end
  UI.selected(x,name==self.Tab)
 end
 self.Title.Text=(C.Buildings[kind]and C.Buildings[kind].DisplayName or kind).." · Level "..level
 local treeActive=self.Tab=="Research"and table.find(names,"Research")~=nil
 local forge=treeActive and kind=="Blacksmith"
 self.List.Visible=not treeActive;self.Tree.Root.Visible=treeActive and not forge;self.Forge.Root.Visible=forge
 -- the forge fills the panel: its two tabs move up beside the title
 self.Tabs.Position=kind=="Blacksmith"and UDim2.new(1,-330,0,8)or UDim2.fromOffset(16,54);self.Tabs.Size=kind=="Blacksmith"and UDim2.fromOffset(240,44)or UDim2.new(1,-32,0,44)
 self.TabButtons.Research.Text=kind=="Blacksmith"and"Forge"or"Research"
 if forge then self.Title.Text="Blacksmith";self.Forge:update();return end
 if treeActive then self.Tree.Building=b;self.Tree:update();return end
 local now=workspace:GetServerTimeNow()
 for _,t in ipairs(self.Timers)do if t.Object.Parent then
  t.Object.Text="<b>"..t.Label.."</b> · "..math.max(0,math.ceil(t.At-now)).."s\n"..t.Detail
  local icon=t.Object:FindFirstChild("SpellRune_"..tostring(t.Spell));local shade=icon and icon:FindFirstChild("CooldownShade")
  if shade and t.Start then shade.Size=UDim2.fromScale(1,math.clamp((t.At-now)/math.max(.1,t.At-t.Start),0,1))end
 end end
 local ready=b:GetAttribute("RTS_SpellReadyAt");local cd=b:GetAttribute("RTS_SpellCooldownUntil")or 0
 local signature=tostring(game.Players.LocalPlayer:GetAttribute("RTS_Quality"))..self.Tab..level..tostring(b:GetAttribute("RTS_UpgradeFinishes"))..tostring(b:GetAttribute("RTS_Investments"))..tostring(b:GetAttribute("RTS_PreparedSpell"))..tostring(b:GetAttribute("RTS_SpellCooldownUntil"))..tostring(b:GetAttribute("RTS_Researching"))..tostring(self.O.ResearchKey())..tostring(ready and now>=ready)..tostring(cd>now)..tostring(b:GetAttribute("RTS_GarrisonCount"))..tostring(math.floor(self.O.Gold()))..(kind=="Outpost"and tostring(math.floor(now))or"")
 for _,key in ipairs({"RTS_Health","RTS_MaxHealth","RTS_EffectiveDamage","RTS_EffectiveCooldown","RTS_EffectiveRange","RTS_EffectiveProductionSpeed","RTS_IncomePerTick","RTS_RepairStatus","RTS_GuardCount","RTS_GuardSlots","RTS_VisionRadius","RTS_ElevationVisionBonus"})do signature..="|"..tostring(b:GetAttribute(key))end
 if kind=="Bank"then signature..=tostring(math.floor(now))end
 if kind=="NavalResearch"then signature..=tostring(math.floor((b:GetAttribute("RTS_ResearchProgress")or 0)*20))end
 local canDemolish=GameplayRules.canDemolish(C,b,self.O.Player.UserId)
 local demolitionLabel=canDemolish and self.O.DemolitionLabel(b) or ""
 signature..=demolitionLabel
 if signature==self.Signature then return end;self.Signature=signature;self.Timers={}
 for _,x in ipairs(self.List:GetChildren())do if x:IsA("GuiObject")then x:Destroy()end end
 local function timer(label,detail,at,callback,spellId,start)
  local x=self:row(label,detail,callback,spellId and 96 or nil,spellId);self.Timers[#self.Timers+1]={Object=x,Label=label,Detail=detail,At=at,Spell=spellId,Start=start}
 end
 if self.Tab=="Overview"then
  self:row("Purpose",C.Buildings[kind]and C.Buildings[kind].Description or"Your Castle is your victory objective.",nil,68)
  self:row("Building statistics",require(script.Parent.RTSBuildingStats).describe(C,kind,b),nil,kind=="Outpost"and 300 or 210)
  if canDemolish then
   local detail=kind=="Castle" and "No refund. If this is your team's last castle, your team loses."
    or kind=="LinkedWall" and "Disconnects this wall without a refund."
    or "50% refund, adjusted for health. Wait 10 seconds after taking damage."
   self:row(demolitionLabel,detail,function()
    if self.O.Sell(b)then self.Shade.Visible=false else self:refresh()end
   end,84)
  end
  local rows=C.BuildingLevels[kind];local up=level<math.min(2,(C.Buildings[kind]and C.Buildings[kind].MaxLevel)or 2)and rows and rows[level];local finish=b:GetAttribute("RTS_UpgradeFinishes")
   if up and kind=="Farm"then up=table.clone(up);up.Cost=Covenants.farmUpgradeCost(C,perk,up.Cost)end
  if finish then timer("Upgrading","Cancel for 80% refund",finish,function()self:send("CancelBuildingUpgrade")end)
  elseif up then
   local reason=b:GetAttribute("RTS_UnderConstruction")==true and"finish construction"or b:GetAttribute("RTS_Researching")and"research in progress"or self.O.Gold()<up.Cost and"need "..math.ceil(up.Cost-self.O.Gold()).." more gold"or nil
   self:row("Upgrade to level "..(level+1).." · "..up.Cost.."G · "..require(script.Parent.RTSResearchRules78).timeLabel(up.Time),up.Summary,function()self:send("UpgradeBuilding")end,96,nil,reason)
  elseif rows then self:row("Fully upgraded",kind=="Farm"and"Level 2 / 2 · 25 gold/min before bonuses and kingdom yield."or"Maximum architectural level reached.")end
  local g=C.Garrison.Buildings[kind]
  if g then
   self:row("Garrison · "..(b:GetAttribute("RTS_GarrisonCount")or 0).."/"..g.Capacity,g.Benefit or"Operated by your Hornbearer.",nil,90)
   local occupancy=b:GetAttribute("RTS_GarrisonCount")or 0
   self:row("Unload all",b:GetAttribute("RTS_UnloadStatus")or"Returns occupants to safe exits. Blocked exits retry automatically.",function()self.O.Garrison:FireServer("ExitAll",nil,b)end,80,nil,occupancy==0 and"garrison is empty"or nil)
  end
 elseif self.Tab=="Economy"then
  if kind=="Bank"then require(script.Parent.RTSExpansionView).bank(self)
  elseif kind=="Market"then
   local rules=C.Investments
   local researched=self.O.HasResearch("TradeRoutes")
   local profit=Covenants.investmentProfit(C,perk,researched)
   local refund=researched and 1 or rules.CancelRefund
   self:row("Investment ledger",string.format("%gs to maturity · %d active across your Markets\n+%g%% profit at maturity. Cancel for %g%% of your deposit. A destroyed Market loses the deposit.",rules.Duration,rules.Limit,profit*100,refund*100),nil,98)
   for _,amount in ipairs(rules.Amounts)do
    local missing=math.ceil(amount-self.O.Gold())
    self:row("Invest "..amount.." gold",string.format("Return %gG after %gs",amount*(1+profit),rules.Duration),function()self:send("Invest",amount)end,76,nil,missing>0 and ("need "..missing.." more gold")or nil)
   end
   local ok,list=pcall(Http.JSONDecode,Http,b:GetAttribute("RTS_Investments")or"[]")
   if ok then for _,v in ipairs(list)do
    timer("Invested "..v.Principal.."G",string.format("Return %gG · cancel for %gG",v.Return,v.Principal*refund),v.Matures,function()self:send("CancelInvestment",v.Id)end)
   end end
  elseif kind=="Farm"then self:row("Base income",tostring((b:GetAttribute("RTS_BaseFarmIncome")or C.Economy.FarmIncome)*60).." gold/min before bonuses. New fields reward expansion; upgrade for protected efficiency.")
  else self:row("No economic contracts","Markets offer investments. Farms generate steady income, shown per minute.")end
 elseif self.Tab=="Spells"then
  if kind~="SpellFactory"then self:row("Spell Maker required","Prepare a spell, then target visible ground.");return end
  local ready=b:GetAttribute("RTS_SpellReadyAt");local id=b:GetAttribute("RTS_PreparedSpell");local cd=b:GetAttribute("RTS_SpellCooldownUntil")or 0
  if id then local r=C.Spells[id]
   if now<(ready or 0)then timer("Preparing "..r.Name,r.Description.."\n"..r.Cost.."G committed · cooldown "..r.Cooldown.."s",ready,nil,id,b:GetAttribute("RTS_SpellPreparedAt"))
   else self:row("Cast "..r.Name,r.Description.."\n"..r.Cost.."G committed · cooldown "..r.Cooldown.."s · range "..r.Range.." · tap visible ground. Escape/cancel aborts targeting.",function()self.Shade.Visible=false;self.O.Target(b,id)end,112,id)end
  elseif cd>now then
   local last=b:GetAttribute("RTS_LastSpell")or"Rally"
   timer("Recovering · "..C.Spells[last].Name,C.Spells[last].Description.."\nPreparation resumes when this cooldown ends.",cd,nil,last,b:GetAttribute("RTS_SpellCooldownStarted"))
  else for _,spell in ipairs(C.SpellOrder)do local r=C.Spells[spell]
   local poor=self.O.Gold()<r.Cost
   self:row(r.Name.." · "..r.Cost.."G / "..string.format("%g",Covenants.spellPrepare(C,perk,r.Prepare)/(level>1 and 1.1 or 1)).."s",r.Description.."\nCooldown "..r.Cooldown.."s · range "..r.Range..(poor and" · need more gold"or""),function()self:send("PrepareSpell",spell)end,118,spell,poor)
  end end
 end
end
return View
