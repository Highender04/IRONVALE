-- Research explanations use the same definitions and state as the existing tree.
local UI = require(script.Parent.IronvaleUI)
local Rules = require(script.Parent.RTSResearchRules78)
local Feedback = require(script.Parent.RTSResearchFeedback147)
local Art = require(script.Parent.RTSResearchIllustrations)
local Dossier = {}
Dossier.__index = Dossier
local readable = Color3.fromRGB(188,204,208)
local panelColor = Color3.fromRGB(29,47,52)
local tileColor = Color3.fromRGB(37,57,62)
local gold = Color3.fromRGB(233,203,144)

local technique = {
 Fire="Ignites targets",Poison="Poisons targets",Bleed="Inflicts bleeding",Frost="Slows targets",
 Lightning="Chain lightning",Cleave="Sweeping strike",Pierce="Piercing hits",Charge="Charged impact",
 FireCloud="Spreads fire",PoisonCloud="Spreads poison",FrostCloud="Slows groups",Quake="Shockwave",
 Ward="One-hit shield",Reflect="Returns damage",Heal="Heals nearby allies",Cleanse="Clears harmful effects",
 Foundation="Shields construction",RepairWard="Shields repaired buildings",RecruitWard="Shields new recruits",
 SelfWard="Shield after theft",Sabotage="Stops farm income",Snare="Slows attackers",
 InvestmentRefund="Refunds investment",
}
local capabilities = {
 ExpandedTransportDecks="Carry 16 foot troops",
 ObsidianHulls="Sail through lava",WarArrows="Burning crossbow bolts",BodkinPractice="Pierces one extra target",
 RiverPatrolPlans76="Foundation for Naval Gunnery",NavalGunnery76="Unlocks Destroyers",
 CruiserDesign76="Unlocks Cruisers",BattleshipDesign76="Unlocks Battleships & Admiral",
 RiverLightRigs160="+8% compact-boat speed",OceanQuickfuse160="+8% ocean attack rate",OceanBluewater160="+10% ocean sailing speed",
}

local damageModes={Fire=true,Poison=true,Bleed=true,Lightning=true,Cleave=true,Pierce=true,Charge=true,
 FireCloud=true,PoisonCloud=true,Quake=true,Reflect=true}
local areaModes={Lightning=true,Cleave=true,Pierce=true,FireCloud=true,PoisonCloud=true,FrostCloud=true,Quake=true}
local lastingModes={Fire=true,Poison=true,Bleed=true,Frost=true,FireCloud=true,PoisonCloud=true,FrostCloud=true,
 Sabotage=true,Snare=true,Ward=true,Foundation=true,RepairWard=true,RecruitWard=true,SelfWard=true}
local wardModes={Ward=true,Foundation=true,RepairWard=true,RecruitWard=true,SelfWard=true}

function Dossier.quick(definition,id)
 local focus=definition.Focus145
 local effect=focus and focus.Effect
 return capabilities[id] or (effect and technique[effect.Mode]) or "Research upgrade"
end

local function firstSentence(text)
 local stop=text:find("%.[%s\n]")
 return stop and text:sub(1,stop) or text
end
local function pct(fraction)
 return string.format("%g%%",100*fraction)
end

function Dossier.describe(C,id)
 local r=C.Upgrades[id]
 local f=r.Focus145
 local e=f and f.Effect
 local effect,timing,counter=Feedback.explain(C,id)
 local data={Summary=firstSentence(effect),Affects=r.Eligible,Facts={},Timing=timing,Counter=counter}
 local function fact(value,label)
  if #data.Facts<4 then data.Facts[#data.Facts+1]={Value=value,Label=label} end
 end
 if id=="ExpandedTransportDecks"then
  data.Summary="Ordinary Transport Ships carry 16 foot troops instead of six."
  fact("6 → 16","Foot troop capacity");fact("40G","One-time research")
 elseif id=="BolaStorm145" then
  data.Summary="A bola hit sends lightning to nearby ground enemies. The original target is still immobilized."
 elseif id=="CropRotation" then
  data.Summary="Farms heal nearby wounded allies while they are out of combat."
 elseif id=="MasonTools" then
  data.Summary="An active Builder gives nearby construction a one-use shield against a direct hit."
 end
 if not data.Affects and f and f.Kinds then
  local names={}
  for _,kind in f.Kinds do
   local def=C.Units[kind] or C.Buildings[kind]
   names[#names+1]=def and def.DisplayName or kind
  end
  if #names>0 then data.Affects=table.concat(names,", ") end
 end
 if e then
  local mode=e.Mode
  if e.Fraction and damageModes[mode] then
   fact(pct(e.Fraction),mode=="Lightning" and "Damage per arc" or "Of hit damage")
  elseif e.Fraction and mode=="Heal" then
   fact(pct(e.Fraction),"Max HP healed")
  elseif wardModes[mode] then
   fact(pct(e.Fraction or C.FocusResearch145.WardFraction),"Max HP shield")
  end
  if areaModes[mode] then
   fact(tostring(math.min(e.Targets or 2,C.FocusResearch145.MaximumExtraTargets)),"Extra targets")
   fact(tostring(e.Radius or 6).." studs",mode=="Pierce" and "Pierce distance" or "From first target")
  elseif e.Trigger=="Aura" and e.Radius then
   fact(tostring(e.Radius).." studs","Effect radius")
   if e.Targets then fact(tostring(e.Targets),"Up to allies") end
  end
  if e.Travel then fact(e.Travel.." studs","Move to charge") end
  if e.Every and e.Every>1 then fact("Every "..e.Every.." hits","Activates") end
  if e.Duration and lastingModes[mode] then fact(e.Duration.." sec","Effect lasts") end
  if e.Cooldown and e.Cooldown>0 then fact(e.Cooldown.." sec",e.Trigger=="Aura" and "Between pulses" or "Before reuse") end
 elseif f and f.Capability=="Crossbow142" then
  local tactical=C.TacticalResearch142
  if id=="WarArrows" then
   fact(pct(tactical.BurnDamageFraction),"Of bolt damage")
   fact(tactical.BurnSeconds.." sec","Burn duration")
  else
   fact(pct(tactical.PierceDamageFraction),"Extra target damage")
   fact(tactical.PierceDistance.." studs","Pierce distance")
  end
 end
 return data
end

local function text(parent,name,size,order,color)
 return UI.text(parent,name,"",size,{
  LayoutOrder=order,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
  TextColor3=color or UI.C.Text,TextYAlignment=Enum.TextYAlignment.Top,
 })
end
local function list(parent,gap)
 UI.make("UIListLayout",parent,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,gap)})
end
local function rounded(parent,radius)
 UI.make("UICorner",parent,{CornerRadius=UDim.new(0,radius)})
end

function Dossier.new(scroll)
 local self=setmetatable({Scroll=scroll,Expanded=false},Dossier)
 list(scroll,9)
 self.Empty=text(scroll,"EmptyResearch",14,0,readable)
 self.Empty.Text="No research matches this search."
 self.Empty.Visible=false
 local body=UI.make("Frame",scroll,{Name="ResearchContent",BackgroundTransparency=1,
  Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y})
 self.Body=body
 list(body,9)

 local header=UI.make("Frame",body,{Name="SelectedResearch",LayoutOrder=1,BackgroundTransparency=1,Size=UDim2.new(1,0,0,76)})
 self.Art=UI.make("Frame",header,{Name="SelectedIllustration",BackgroundColor3=tileColor,Size=UDim2.fromOffset(70,72),BorderSizePixel=0})
 rounded(self.Art,10)
 self.Title=UI.text(header,"ResearchTitle","",21,{
  Font=UI.Heading,TextScaled=true,Position=UDim2.fromOffset(80,0),Size=UDim2.new(1,-80,0,44)})
 UI.make("UITextSizeConstraint",self.Title,{MinTextSize=14,MaxTextSize=22})
 self.Meta=UI.text(header,"ResearchStatus","",12,{
  Position=UDim2.fromOffset(80,46),Size=UDim2.new(1,-80,0,30),
  TextYAlignment=Enum.TextYAlignment.Top,TextColor3=gold})

 local summary=UI.make("Frame",body,{Name="QuickSummary",LayoutOrder=2,BackgroundColor3=panelColor,
  Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BorderSizePixel=0})
 rounded(summary,9)
 UI.make("UIPadding",summary,{PaddingTop=UDim.new(0,9),PaddingBottom=UDim.new(0,9),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
 list(summary,6)
 self.Summary=text(summary,"Effect",15,1)
 self.Who=text(summary,"AppliesTo",12,2,readable)
 self.Facts=UI.make("Frame",summary,{Name="EffectFacts",LayoutOrder=3,Size=UDim2.new(1,0,0,0),BackgroundTransparency=1})
 UI.make("UIGridLayout",self.Facts,{SortOrder=Enum.SortOrder.LayoutOrder,CellPadding=UDim2.fromOffset(6,5),CellSize=UDim2.new(.5,-3,0,43)})
 self.FactTiles={}
 for i=1,4 do
  local tile=UI.make("Frame",self.Facts,{Name="Fact"..i,LayoutOrder=i,BackgroundColor3=tileColor,BorderSizePixel=0})
  rounded(tile,6)
  local value=UI.text(tile,"Value","",16,{Font=UI.Strong,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.new(1,0,0,24)})
  local caption=UI.text(tile,"Label","",10,{TextColor3=readable,TextXAlignment=Enum.TextXAlignment.Center,
   Position=UDim2.fromOffset(2,24),Size=UDim2.new(1,-4,0,18)})
  self.FactTiles[i]={Tile=tile,Value=value,Label=caption}
 end

 self.Requirements=text(body,"ResearchRequirements",13,3)
 self.Requirements.RichText=true
 self.Restriction=text(body,"ChoiceOrBlocker",12,4,Color3.fromRGB(239,190,130))
 self.More=UI.action(body,"ResearchDetails","Show timing and counterplay",function()
  self.Expanded=not self.Expanded
  self:disclosure()
 end)
 self.More.LayoutOrder=5
 self.More.Size=UDim2.new(1,0,0,34)
 self.More.TextSize=12
 self.Detail=text(body,"FullResearchDetails",13,6,readable)
 return self
end

function Dossier:disclosure()
 self.Detail.Visible=self.Expanded
 self.More.Text=self.Expanded and "Hide timing and counterplay" or "Show timing and counterplay"
end

local function escape(value)
 return (tostring(value):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"))
end

local function researchBuildings(C,r)
 local names, seen={},{}
 local function add(id)
  if not id or seen[id] then return end
  seen[id]=true
  names[#names+1]=C.Buildings[id] and C.Buildings[id].DisplayName or id
 end
 add(r.Building)
 for _,id in r.Buildings or {} do add(id) end
 return table.concat(names," / ")
end

function Dossier:show(C,id,state,reason,tint,has)
 local r=id and C.Upgrades[id]
 self.Empty.Visible=not r
 self.Body.Visible=r~=nil
 if not r then
  Art.clear(self.Art)
  self.Id=nil
  return
 end
 if self.Id~=id then
  self.Id=id
  self.Data=Dossier.describe(C,id)
  self.Expanded=false
  self.Scroll.CanvasPosition=Vector2.zero
  self.Title.Text=r.DisplayName
  self.Summary.Text=self.Data.Summary
  self.Who.Visible=self.Data.Affects~=nil
  self.Who.Text=self.Data.Affects and "Applies to  ·  "..self.Data.Affects or ""
  self.Facts.Visible=#self.Data.Facts>0
  self.Facts.Size=UDim2.new(1,0,0,math.ceil(#self.Data.Facts/2)*48-5)
  for i,tile in self.FactTiles do
   local fact=self.Data.Facts[i]
   tile.Tile.Visible=fact~=nil
   if fact then tile.Value.Text=fact.Value;tile.Label.Text=fact.Label;tile.Value.TextColor3=tint end
  end
 end
 Art.mount(self.Art,id,r,tint)
 self.Title.TextColor3=tint
 self.Art.BackgroundColor3=tileColor:Lerp(tint,.13)
 self.Meta.Text=string.format("%g gold  ·  %s\n%s",r.GoldCost,Rules.timeLabel(r.ResearchTime),state)

 local requirements={"<b>Research at</b>  "..escape(researchBuildings(C,r))}
 if #(r.RequiresUpgrades or {})>0 then
  requirements[#requirements+1]="<b>Requires</b>"
  for _,need in r.RequiresUpgrades do
   local passed=has(need)
   requirements[#requirements+1]=(passed and "✓ " or "○ ")..escape(C.Upgrades[need].DisplayName)
  end
 end
 self.Requirements.Text=table.concat(requirements,"\n")
 local notices={}
 if state~="Available" and state~="Completed" and state~="Replaced" and reason~="" and not (state=="Locked" and reason:sub(1,9)=="Requires ") then
  notices[#notices+1]=reason
 end
 if #(r.ExcludesUpgrades or {})>0 then
  local choices={}
  for _,other in r.ExcludesUpgrades do choices[#choices+1]=C.Upgrades[other].DisplayName end
  notices[#notices+1]="Choose one per match. This excludes "..table.concat(choices,", ").."."
 end
 self.Restriction.Visible=#notices>0
 self.Restriction.Text=table.concat(notices,"\n")

 local details={}
 if r.Description and r.Description~=self.Data.Summary then details[#details+1]=r.Description end
 if self.Data.Timing~="" then details[#details+1]="Timing and limits\n"..self.Data.Timing end
 if self.Data.Counter~="" then details[#details+1]="Counterplay\n"..self.Data.Counter end
 local replaced={}
 for _,old in r.Focus145 and r.Focus145.Replaces or {} do replaced[#replaced+1]=C.Upgrades[old].DisplayName end
 if #replaced>0 then details[#details+1]="Replaces for these units\n"..table.concat(replaced,", ") end
 if (state=="Completed" or state=="Replaced") and reason~="" then details[#details+1]=reason end
 self.Detail.Text=table.concat(details,"\n\n")
 self:disclosure()
end

return Dossier
