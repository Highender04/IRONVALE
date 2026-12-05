local UI=require(script.Parent.IronvaleUI)
local View={};View.__index=View
local Rules=require(script.Parent.RTSArmyRules)
local Selection=require(script.Parent.RTSSelectionTools101)
local function make(class,parent,props)local o=Instance.new(class);for k,v in props do o[k]=v end;o.Parent=parent;return o end
function View.new(o)
 local self=setmetatable({O=o,Buttons={},Filter="All"},View)
 local function button(parent,name,text,fn)
  local b=make("TextButton",parent,{Name=name,Text=text,Size=UDim2.new(1,0,0,44),BackgroundColor3=UI.C.Raised,TextColor3=UI.C.Text,Font=Enum.Font.BuilderSansBold,TextSize=12,TextWrapped=true,BorderSizePixel=0})
  make("UICorner",b,{CornerRadius=UDim.new(0,5)});UI.button(b);b.Activated:Connect(fn);return b
 end
 local function command(kind,units,target)o.Command:FireServer(kind,units or o.Selected(),nil,target)end
 local function commander()
  for _,u in o.Selected()do if u:GetAttribute("RTS_UnitType")=="Commander"then return u end end
 end
 self.Buttons.AddNearby=button(o.Commands,"AddNearby","Add nearby troops",function()local c=commander();if c then command("AssignNearby",{c})end end)
 self.Buttons.AssignSquad=button(o.Commands,"AssignSquad","Add selected to squad",function()command("AssignSquad")end)
 self.Buttons.SelectSquad=button(o.Commands,"SelectSquad","Select squad",function()
  local c=commander();if not c then return end
  local list={c};for _,u in o.Units:GetChildren()do if u:GetAttribute("RTS_CommanderId")==c:GetAttribute("RTS_NetworkId")then list[#list+1]=u end end;o.Select(list)
 end)
 self.Buttons.RegroupSquad=button(o.Commands,"RegroupSquad","Regroup",function()local c=commander();if c then command("RegroupSquad",{c})end end)
 self.Buttons.DetachSquad=button(o.Commands,"DetachSquad","Leave squad",function()command("DetachSquad")end)
 self.Buttons.SoundHorn=button(o.Commands,"SoundHorn","Sound horn",function()command("SoundHorn")end)
 self.Buttons.OperateHorn=button(o.Commands,"OperateHorn","Operate Warhorn",function()
  local unit=o.Selected()[1];if not unit then return end
  local best,d
  for _,b in o.Buildings:GetChildren()do if b:GetAttribute("RTS_OwnerUserId")==o.Player.UserId and b:GetAttribute("RTS_BuildingType")=="Warhorn"and b:GetAttribute("RTS_UnderConstruction")~=true then
   local range=(unit:GetPivot().Position-b:GetPivot().Position).Magnitude;if not d or range<d then best,d=b,range end
  end end
  if best then command("OperateHorn",{unit},best)else o.Info("Complete your Warhorn first.")end
 end)
 self.Buttons.SelectionTools=button(o.Commands,"SelectionTools","Selection / groups",function()self.Panel.Visible=true;self.Filter="All";self.RosterKey=nil;self:refresh()end)
 for _,entry in {{"CombatOnly","Combat only","Combat"},{"SupportOnly","Support only","Support"},{"RemoveWorkers","Exclude Builders","WithoutWorkers"},{"RemoveKing","Exclude King","WithoutKing"},{"RemoveSupport","Exclude support","WithoutSupport"}}do
  local id,label,filter=entry[1],entry[2],entry[3]
  self.Buttons[id]=button(o.Commands,id,label,function()local list=Selection.filter(o.Constants,o.Selected(),filter,o.Player.UserId);if #list>0 then o.Select(list)else o.Info("No "..label:lower().." troops in this selection.")end end)
 end
 self.Buttons.ClearQueued=button(o.Commands,"ClearQueued","Clear queued orders",function()command("ClearQueue")end)
 self.Buttons.UnloadWagon=button(o.Commands,"UnloadWagon","Unload troops",function()
  for _,u in o.Selected()do if(u:GetAttribute("RTS_GarrisonCount")or 0)>0 then o.Garrison:FireServer("ExitAll",nil,u)end end
 end)
 for _,b in self.Buttons do b.Visible=false end
 local panel=make("Frame",o.Gui,{Name="ArmyRoster",Size=UDim2.new(.9,0,.65,0),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=UI.C.Panel,Visible=false,Active=true,ZIndex=150})
 local shade=make("Frame",o.Gui,{Name="ArmyOverlay",Size=UDim2.fromScale(1,1),BackgroundColor3=UI.C.Ink,BackgroundTransparency=.7,Active=true,Visible=false,ZIndex=149})
 panel.Parent=shade;UI.modal(shade,panel)
 panel:GetPropertyChangedSignal("Visible"):Connect(function()shade.Visible=panel.Visible end)
 shade:GetPropertyChangedSignal("Visible"):Connect(function()if not shade.Visible then panel.Visible=false end end)
 make("UISizeConstraint",panel,{MaxSize=Vector2.new(480,560)});self.Panel=panel
 UI.panel(panel);UI.skin(panel)
 local list=make("ScrollingFrame",panel,{Name="List",Position=UDim2.fromOffset(12,134),Size=UDim2.new(1,-24,1,-190),BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=4,ZIndex=151})
 make("UIListLayout",list,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder});self.List=list
 UI.text(panel,"Title","Your forces",28,{Font=UI.Heading,Position=UDim2.fromOffset(16,10),Size=UDim2.new(1,-32,0,34),ZIndex=152})
 self.Summary=UI.text(panel,"Summary","",11,{Position=UDim2.fromOffset(16,47),Size=UDim2.new(1,-32,0,34),TextColor3=UI.C.Muted,ZIndex=152})
 self.FilterButtons={}
 local filters=make("ScrollingFrame",panel,{Name="RosterFilters",Position=UDim2.fromOffset(12,86),Size=UDim2.new(1,-24,0,46),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=2,ZIndex=152})
 make("UIListLayout",filters,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,name in {"All","Groups","Production","Orders","Behavior","Shelters","Controls","Alerts","Combat","Infantry","Cavalry","Ranged","Siege","Workers","Support","Idle","Wounded"}do
  local tab=button(filters,"Filter_"..name,name,function()self.Filter=name;self.RosterKey=nil;self:refresh()end)
  tab.Size=UDim2.fromOffset(78,44);tab.LayoutOrder=i;tab.ZIndex=152;self.FilterButtons[name]=tab
 end
 local inputConnection=game:GetService("UserInputService").InputBegan:Connect(function(i)if i.KeyCode==Enum.KeyCode.Escape then panel.Visible=false end end)
 o.Gui.Destroying:Once(function()inputConnection:Disconnect()end)
 local close=button(panel,"Close","Close",function()panel.Visible=false end);close.Position=UDim2.new(0,12,1,-52);close.Size=UDim2.new(1,-24,0,44);close.ZIndex=152
 local menuButton=button(o.Menu,"Armies","Armies, groups & production",function()panel.Visible=not panel.Visible;o.Menu.Visible=false;if panel.Visible then self:refresh()end end)
 menuButton.Size=UDim2.new(1,0,0,44);menuButton.LayoutOrder=8;menuButton.ZIndex=141
 return self
end
function View:refresh()
 if self.Extension115 and self.Extension115:render(self.Filter)then return end
 local o=self.O;local sz=o.Gui.AbsoluteSize
 self.Panel.Size=UDim2.fromOffset(math.min(510,sz.X-24),math.min(610,sz.Y-28))
 for name,b in self.FilterButtons do UI.selected(b,name==self.Filter)end
 local function matches(u)return Selection.matches(o.Constants,u,self.Filter)end
 local counts=o.Counts()or{};local owned={};local signature={}
 local groups=o.Groups and o.Groups()or{}
 local producers={}
 if self.Filter=="Production"then
  local list=o.Buildings:GetChildren();for _,c in o.Castles and o.Castles()or{}do list[#list+1]=c end
  local seen={}
  for _,b in list do
   local identity=b:GetAttribute("RTS_NetworkId")or b
   local kind=b:GetAttribute("RTS_BuildingType");local d=kind=="Castle"and o.Constants.Castle or o.Constants.Buildings[kind]
   if not seen[identity]and b:GetAttribute("RTS_OwnerUserId")==o.Player.UserId and(b:GetAttribute("RTS_Health")or 0)>0 and d and d.Trains then
    seen[identity]=true
    producers[#producers+1]=b;signature[#signature+1]=tostring(b:GetAttribute("RTS_NetworkId"))..":"..tostring(b:GetAttribute("RTS_QueueCount"))..":"..tostring(b:GetAttribute("RTS_TrainingType"))..":"..tostring(b:GetAttribute("RTS_ProductionStatus"))..":"..math.floor((b:GetAttribute("RTS_TrainingProgress")or 0)*20)..":"..tostring(b:GetAttribute("RTS_UnderConstruction"))
   end
  end
 end
 if self.Filter=="Groups"then for i,g in groups do signature[#signature+1]="Group"..i..":"..g.Saved..":"..#g.Units end end
 for name,n in counts do signature[#signature+1]=name..":"..n end
 for _,u in o.Units:GetChildren()do
  if u:GetAttribute("RTS_OwnerUserId")==o.Player.UserId and(u:GetAttribute("RTS_Health")or 0)>0 then
   owned[#owned+1]=u
   signature[#signature+1]=tostring(u:GetAttribute("RTS_NetworkId"))..":"..tostring(u:GetAttribute("RTS_CommanderId"))..":"..tostring(u:GetAttribute("RTS_Garrisoned"))
  end
 end
 if self.Filter~="All"then for _,u in owned do signature[#signature+1]=tostring(u:GetAttribute("RTS_NetworkId"))..":"..tostring(matches(u))end end
 table.sort(signature);local key=self.Filter..table.concat(signature,"|")
 self.Summary.Text="Siege "..(counts.Siege or 0).."/"..o.Constants.UnitLimits.SiegeTotal.." total · Repairmen "..(counts.Repairman or 0).."/"..Rules.cap(o.Constants,"Repairman").."\n"..(self.Filter=="Wounded"and"Showing troops below 75% health."or self.Filter=="Idle"and"Showing available troops without an active order."or"Counts include queues and reserved guards. Select a row to gather troops.")
 if self.Filter=="Groups"then self.Summary.Text="Ctrl+1–9 saves · 1–9 selects. Touch: use Select and Save below. Saved members survive garrison loading."end
 if self.Filter=="Production"then self.Summary.Text="All your recruitment buildings · select a row to recruit or manage its queue. Blocked exits wait safely."end
 if self.RosterKey==key then return end;self.RosterKey=key
 local scroll=self.List.CanvasPosition
 for _,x in self.List:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
 table.sort(owned,function(a,b)return tostring(a:GetAttribute("RTS_NetworkId"))<tostring(b:GetAttribute("RTS_NetworkId"))end)
 local order=0
 local function row(name,detail,callback)
  order+=1;local button=UI.action(self.List,"Roster_"..order,"",callback);button.LayoutOrder=order;button.Size=UDim2.new(1,-5,0,64);button.ZIndex=152
  UI.text(button,"Title",name,14,{Font=UI.Strong,Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-24,0,24),ZIndex=153})
  UI.text(button,"Detail",detail,10,{TextColor3=UI.C.Muted,Position=UDim2.fromOffset(12,32),Size=UDim2.new(1,-24,0,26),ZIndex=153})
 end
 if self.Filter=="Production"then
  table.sort(producers,function(a,b)local x,y=a:GetAttribute("RTS_QueueCount")or 0,b:GetAttribute("RTS_QueueCount")or 0;if x~=y then return x<y end;return a:GetFullName()<b:GetFullName()end)
  for _,b in producers do
   local kind=b:GetAttribute("RTS_BuildingType");local d=kind=="Castle"and o.Constants.Castle or o.Constants.Buildings[kind]
   local training=b:GetAttribute("RTS_TrainingType");local def=training and o.Constants.Units[training]
   local status=b:GetAttribute("RTS_UnderConstruction")and"Under construction"or b:GetAttribute("RTS_ProductionStatus")or(def and((def.DisplayName or training).." · "..math.floor((b:GetAttribute("RTS_TrainingProgress")or 0)*100).."%")or"Idle")
   row((d.DisplayName or kind).." · "..(b:GetAttribute("RTS_QueueCount")or 0).." queued",status.." · Select to recruit / cancel / set rally",function()if o.SelectBuilding then o.SelectBuilding(b);self.Panel.Visible=false end end)
  end
  if #producers==0 then row("Recruitment buildings","Your Castle and completed production buildings appear here.")end
  self.List.CanvasPosition=scroll;return
 end
 if self.Filter=="Groups"then
  for i=1,9 do
   local index=i;local group=groups[index]or{Units={},Saved=0}
   local card=make("Frame",self.List,{Name="Group"..index,Size=UDim2.new(1,-5,0,58),LayoutOrder=i,BackgroundTransparency=1,ZIndex=152})
   local select=UI.action(card,"SelectGroup"..i,"Group "..i.." · "..#group.Units.."/"..group.Saved,function()
    local current=(o.Groups and o.Groups()[index])or{Units={}}
    if #current.Units>0 then o.Select(current.Units);self.Panel.Visible=false else o.Info("No available troops in this group. Select troops, then Save. Garrisoned members return when unloaded.")end
   end);select.Size=UDim2.new(.68,-5,1,0);select.ZIndex=153
   local save=UI.action(card,"SaveGroup"..i,"Save",function()if o.SaveGroup then o.SaveGroup(index);self.RosterKey=nil;self:refresh()end end)
   save.Position=UDim2.new(.68,0,0,0);save.Size=UDim2.new(.32,0,1,0);save.ZIndex=153
  end
  self.List.CanvasPosition=scroll;return
 end
 for _,c in owned do if self.Filter=="All"and c:GetAttribute("RTS_UnitType")=="Commander"then
  local list={c};local id=c:GetAttribute("RTS_NetworkId")
  for _,u in owned do if u:GetAttribute("RTS_CommanderId")==id and u:GetAttribute("RTS_Garrisoned")~=true then list[#list+1]=u end end
  row("Company "..tostring(order+1).."  /  "..(#list-1).."/24 assigned","Select Commander and available company · Add nearby troops gathers free troops around him",function()o.Select(list);self.Panel.Visible=false end)
 end end
 local names={};for name,n in counts do if name~="Siege"and n>0 then names[#names+1]=name end end;table.sort(names)
 for _,name in names do
  local d=o.Constants.Units[name];local cap=Rules.cap(o.Constants,name);local available={}
  for _,u in owned do if u:GetAttribute("RTS_UnitType")==name and u:GetAttribute("RTS_Garrisoned")~=true and u:GetAttribute("RTS_OutpostGuard")~=true and matches(u)then available[#available+1]=u end end
  if self.Filter~="All"and #available==0 then continue end
  row((d and d.DisplayName or name).."  /  "..counts[name].." of "..cap,
   #available.." available · "..(d and(d.Role or d.CombatClass)or"Troop")..(name=="King"and" · never auto-assigned"or""),
   function()if #available>0 then o.Select(available);self.Panel.Visible=false else o.Info("These troops are inside a garrison, reserved, or still training.")end end)
 end
 if order==0 then row("Your first company","Recruit troops at your Castle or Barracks. Commanders organize up to 24 assigned troops.",nil)end
 self.List.CanvasPosition=scroll
end
function View:update(more)
 if not self.O.Playing()then self.Panel.Visible=false end
 if self.Panel.Visible and os.clock()-(self.LastRosterAt or 0)>.75 then self.LastRosterAt=os.clock();self:refresh()end
 if more==self.LastMore and os.clock()<(self.NextQuickAt or 0)then return end
 self.LastMore=more;self.NextQuickAt=os.clock()+.12
 local units=self.O.Selected();local c,horn,assigned=false,false,false
 for _,u in units do c=c or u:GetAttribute("RTS_UnitType")=="Commander";assigned=assigned or u:GetAttribute("RTS_CommanderId")~=nil end
 horn=#units==1 and units[1]:GetAttribute("RTS_UnitType")=="Hornbearer"
 local combat=#Selection.filter(self.O.Constants,units,"Combat",self.O.Player.UserId)
 local support=#Selection.filter(self.O.Constants,units,"Support",self.O.Player.UserId)
 local workers=#Selection.filter(self.O.Constants,units,"Workers",self.O.Player.UserId)
 local king=false;for _,u in units do if u:GetAttribute("RTS_UnitType")=="King"then king=true end end
 local riders=0;for _,u in units do if(self.O.Constants.Units[u:GetAttribute("RTS_UnitType")]or{}).WagonCapacity then riders+=u:GetAttribute("RTS_GarrisonCount")or 0 end end
 local show={AddNearby=c,AssignSquad=c and #units>1,SelectSquad=c,RegroupSquad=c,DetachSquad=assigned,SoundHorn=horn,OperateHorn=horn,SelectionTools=#units>0,ClearQueued=#units>0,
 CombatOnly=combat>0 and combat<#units,SupportOnly=support>0 and support<#units,RemoveWorkers=workers>0 and workers<#units,RemoveKing=king and #units>1,RemoveSupport=support>0 and support<#units,UnloadWagon=riders>0}
 -- With a Commander selected the squad buttons sit next to the core orders, not behind More.
 local pinned={AddNearby=c,AssignSquad=c,SelectSquad=c,UnloadWagon=true}
 for name,b in self.Buttons do b.Visible=(more or pinned[name]==true)and show[name]==true;b:SetAttribute("RTS_Pinned",pinned[name]==true or nil)end
 if c then
  local leader;for _,u in units do if u:GetAttribute("RTS_UnitType")=="Commander"then leader=u;break end end
  local n=leader:GetAttribute("RTS_SquadCount")or 0;local cap=self.O.Constants.Army.SquadCapacity
  self.Buttons.AddNearby.Text=n>=cap and("Squad full · "..n.."/"..cap)or("Add nearby troops · "..n.."/"..cap)
  self.Buttons.SelectSquad.Text="Select squad ("..n..")"
 end
 self.Buttons.UnloadWagon.Text="Unload troops ("..riders..")"
 if not self.O.Playing()then self.Panel.Visible=false end
 local b=self.Buttons.SoundHorn
 if horn then local left=math.ceil(math.max(0,(units[1]:GetAttribute("RTS_HornCooldownUntil")or 0)-workspace:GetServerTimeNow()));b.Text=left>0 and("Horn · "..left.."s")or"Sound horn"end
end
return View