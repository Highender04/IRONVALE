-- Small shortcuts plus contextual pages inside the existing army roster.
local UI=require(script.Parent.IronvaleUI)
local Selection=require(script.Parent.RTSSelectionTools101)
local Rules=require(script.Parent.RTSQOLRules115)
local Input=game:GetService("UserInputService")
local View={};View.__index=View
local function live(o)return o and o.Parent and(o:GetAttribute("RTS_Health")or 0)>0 end
local function action(parent,name,text,callback)
 local b=UI.make("TextButton",parent,{Name=name,Text=text,Size=UDim2.new(1,0,0,44),BackgroundColor3=UI.C.Raised,BorderSizePixel=0,Font=UI.Strong,TextSize=12,TextColor3=UI.C.Text,TextWrapped=true,ZIndex=153})
 UI.button(b);b.Activated:Connect(callback);return b
end
function View.new(o)
 local self=setmetatable({O=o,Alerts={},AlertTimes={},Keys={},InsertNext=false,RepeatBuild=false},View)
 o.Roster.Extension115=self
 -- Field shortcuts remain available through Controls and keyboard bindings.
 local orders=action(o.Hud.Refs.Commands,"OrderTools115","Orders",function()self:open("Orders")end)
 local behavior=action(o.Hud.Refs.Commands,"Behavior115","Behavior",function()self:open("Behavior")end)
 orders.Visible=false;behavior.Visible=false
 local menu=action(o.Hud.Menu,"FieldControls115","Controls & shortcuts",function()o.Hud.Menu.Visible=false;self:open("Controls")end);menu.LayoutOrder=21;menu.ZIndex=141
 self.MenuButton=menu
 local capture=Input.InputBegan:Connect(function(i)
  if self.Capture and not Input:GetFocusedTextBox()then self:input(i)end
 end)
 o.Gui.Destroying:Once(function()capture:Disconnect()end)
 return self
end
function View:binding(key)return self.O.Player:GetAttribute("RTS_"..key)or Rules.Bindings[key]end
function View:open(page)
 self.O.Roster.Filter=page;self.O.Roster.RosterKey=nil;self.Key=nil;self.O.Roster.Panel.Visible=true;self.O.Roster:refresh()
end
function View:send(kind,units,target)self.O.Command:FireServer(kind,units or self.O.Selected(),nil,target)end
function View:units(filter)
 return Selection.filter(self.O.C,self.O.Units:GetChildren(),filter,self.O.Player.UserId)
end
function View:selectIdle(filter)
 local units=self:units(filter)
 if #units==0 then self.O.Info(filter=="IdleWorkers"and"No idle Builders."or"No unassigned idle combat troops.")else self.O.Select(units)end
end
function View:producers()
 local list=self.O.Buildings:GetChildren();for _,b in self.O.Castles()do list[#list+1]=b end
 local out,seen={},{}
 for _,b in list do
  local kind=b:GetAttribute("RTS_BuildingType");local d=kind=="Castle"and self.O.C.Castle or self.O.C.Buildings[kind]
  if not seen[b]and live(b)and b:GetAttribute("RTS_OwnerUserId")==self.O.Player.UserId and d and d.Trains then seen[b]=true;out[#out+1]=b end
 end
 table.sort(out,function(a,b)return tostring(a:GetAttribute("RTS_NetworkId"))<tostring(b:GetAttribute("RTS_NetworkId"))end)
 return out
end
function View:saveSettings(values)
 if self.Saving then return end;self.Saving=true
 task.spawn(function()
  local remote=self.O.Events:FindFirstChild("ProfileAction")
  local ok,result=pcall(function()return remote and remote:InvokeServer("Settings",values)end)
  self.Saving=false;self.Key=nil
  self.O.Info(ok and result and result.Ok and"Controls saved."or(result and result.Message or"Settings could not be saved. Your previous settings are retained."))
 end)
end
function View:input(input)
 if not self.O.Playing()or input.UserInputType~=Enum.UserInputType.Keyboard then return false end
 if self.Capture then
  local key=input.KeyCode.Name
  if key=="Escape"then self.Capture=nil;self.Key=nil;return true end
  if not Rules.Keys[key]then self.O.Info("Use Period, Comma, F2–F4, F6–F8, Insert, PageUp or PageDown.");return true end
  local settings={};for k in Rules.Bindings do settings[k]=self:binding(k)end;settings[self.Capture]=key
  if not Rules.validBindings(settings)then self.O.Info("That shortcut is already assigned.");return true end
  self.Capture=nil;self:saveSettings(settings);return true
 end
 if self.O.Roster.Panel.Visible or self.O.Player:GetAttribute("RTS_OverlayOpen")==true then return false end
 local key=input.KeyCode.Name
 if key==self:binding("QOLIdleBuilderKey")then self:selectIdle("IdleWorkers");return true
 elseif key==self:binding("QOLIdleArmyKey")then self:selectIdle("IdleCombat");return true
 elseif key==self:binding("QOLProductionKey")then self:open("Production");return true end
 return false
end
function View:insertNext()return self.InsertNext or Input:IsKeyDown(Enum.KeyCode.LeftAlt)or Input:IsKeyDown(Enum.KeyCode.RightAlt)end
function View:target(object,position)
 if not self.Purpose then return false end
 if not self.O.TargetActive()then self.Purpose=nil;return false end
 local purpose=self.Purpose;self.Purpose=nil;self.O.ClearPointer()
 if not object then self.O.Info("Choose a friendly unit.");return true end
 self:send(purpose,self.TargetObjects,object);return true
end
function View:beginTarget(purpose,objects)
 self.Purpose=purpose;self.TargetObjects=objects;self.O.Roster.Panel.Visible=false;self.O.Pointer()
 self.O.Info("Choose a friendly unit to guard. Escape cancels.")
end
function View:pickTroop(original,hit)
 local point=self.O.ScreenPoint();if not point then return original end
 local camera=workspace.CurrentCamera;local best,dist;local touch=require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch();local threshold=touch and 32 or 15
 for _,u in self.O.Units:GetChildren()do if Selection.available(u,self.O.Player.UserId)then
  -- viewport space: tap and mouse points include the top-bar inset, WorldToScreenPoint does not (a 58px miss)
  local p=u:GetPivot().Position;local s,visible=camera:WorldToViewportPoint(p)
  local d=(Vector2.new(s.X,s.Y)-point).Magnitude
  -- touch: a finger covers the unit and the wall behind it, so the tap only needs to land near the unit on screen
  -- and buildings may not hide it (the tapped wall point can be far from the unit's feet)
  if visible and d<threshold and(not dist or d<dist)and(touch or typeof(hit)~="Vector3"or(p-hit).Magnitude<12)then
   local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude
   local skip={};if self.O.Player.Character then table.insert(skip,self.O.Player.Character)end
   if touch and workspace:FindFirstChild("RTSBuildings")then table.insert(skip,workspace.RTSBuildings)end
   ray.FilterDescendantsInstances=skip
   local h=workspace:Raycast(camera.CFrame.Position,p-camera.CFrame.Position,ray)
   -- unit parts may not be queryable: a clear ray, or one stopping at the unit's feet, also counts as visible
   if not h or h.Instance:IsDescendantOf(u)or(h.Position-p).Magnitude<4 then best,dist=u,d end
  end
 end end
 return best or original
end
function View:addAlert(id,text,object)
 if os.clock()-(self.AlertTimes[id]or-100)<20 then return end
 self.AlertTimes[id]=os.clock();table.insert(self.Alerts,1,{Text=text,Object=object,At=os.clock()});while #self.Alerts>8 do table.remove(self.Alerts)end
end
function View:update()
 if os.clock()<(self.NextUpdate or 0)then return end;self.NextUpdate=os.clock()+.35
 local o=self.O;local inMatch=o.Playing()
 if not inMatch then
  if self.WasPlaying then table.clear(self.Alerts);table.clear(self.AlertTimes);self.Key=nil end
  self.WasPlaying=false;self.InsertNext=false;self.Purpose=nil;self.Capture=nil;self.ReservedGold=0;return
 end
 self.WasPlaying=true
 local reserved=0
 for _,b in self:producers()do
  reserved+=b:GetAttribute("RTS_QueueGold115")or 0
  if b:GetAttribute("RTS_ProductionStatus")=="Exit blocked"then self:addAlert("Exit"..tostring(b:GetAttribute("RTS_NetworkId")),"Recruitment exit blocked",b)end
 end
 self.ReservedGold=reserved
 for _,u in o.Units:GetChildren()do if u:GetAttribute("RTS_OwnerUserId")==o.Player.UserId then
  if u:GetAttribute("RTS_UnitType")=="King"and(u:GetAttribute("RTS_Health")or 0)>0 and(u:GetAttribute("RTS_Health")or 0)<(u:GetAttribute("RTS_MaxHealth")or 1)*.35 then self:addAlert("KingDanger","King critically wounded",u)end
  if u:GetAttribute("RTS_NavigationState")=="Blocked"then self:addAlert("Blocked"..tostring(u:GetAttribute("RTS_NetworkId")),"Troop route blocked",u)end
 end end
 if o.Roster.Panel.Visible then o.Roster:refresh()end
end
function View:render(page)
 local pages={Production=true,Orders=true,Behavior=true,Controls=true,Shelters=true,Alerts=true}
 if not pages[page]then return false end
 local o=self.O;local roster=o.Roster;local size=o.Gui.AbsoluteSize
 roster.Panel.Size=UDim2.fromOffset(math.min(510,size.X-24),math.min(610,size.Y-28))
 for name,b in roster.FilterButtons do UI.selected(b,name==page)end
 local selected=o.Selected();local producers=self:producers();local keys={page,tostring(self.Group),tostring(self.InsertNext),tostring(self.RepeatBuild),tostring(self.Capture),tostring(self.Saving)}
 for _,u in selected do keys[#keys+1]=tostring(u:GetAttribute("RTS_NetworkId"))..tostring(u:GetAttribute("RTS_QueuedOrders115"))..tostring(u:GetAttribute("RTS_Stance"))end
 for _,b in producers do keys[#keys+1]=tostring(b:GetAttribute("RTS_NetworkId"))..tostring(b:GetAttribute("RTS_QueueTypes"))..tostring(b:GetAttribute("RTS_ProductionStatus"))..tostring(b:GetAttribute("RTS_UnderConstruction"))..math.floor((b:GetAttribute("RTS_TrainingProgress")or 0)*20)end
 if page=="Shelters"then
  for _,b in o.Buildings:GetChildren()do keys[#keys+1]=tostring(b:GetAttribute("RTS_GarrisonOccupants115"))..tostring(b:GetAttribute("RTS_UnloadStatus"))end
  for _,b in o.Castles()do keys[#keys+1]=tostring(b:GetAttribute("RTS_GarrisonOccupants115"))end
  for _,b in o.Units:GetChildren()do if b:GetAttribute("RTS_UnitType")=="Ferry"then keys[#keys+1]=tostring(b:GetAttribute("RTS_PassengerManifest115"))end end
 end
 if page=="Controls"then for key in Rules.Bindings do keys[#keys+1]=self:binding(key)end;keys[#keys+1]=tostring(o.Player:GetAttribute("RTS_QOLShowPaths"))end
 if page=="Alerts"then keys[#keys+1]=tostring(#self.Alerts)..tostring(self.Alerts[1])end
 local key=table.concat(keys,"|");if self.Key==key then return true end;self.Key=key;roster.RosterKey=nil
 local scroll=roster.List.CanvasPosition
 for _,c in roster.List:GetChildren()do if c:IsA("GuiObject")then c:Destroy()end end
 local index=0
 local function row(title,detail,buttons)
  index+=1;local height=buttons and 112 or 64
  local card=UI.make("Frame",roster.List,{Name="QOLRow"..index,Size=UDim2.new(1,-5,0,height),LayoutOrder=index,BackgroundColor3=UI.C.Raised,BorderSizePixel=0,ZIndex=152});UI.panel(card)
  UI.text(card,"Title",title,14,{Font=UI.Strong,Position=UDim2.fromOffset(10,6),Size=UDim2.new(1,-20,0,25),ZIndex=153})
  UI.text(card,"Detail",detail or"",11,{TextColor3=UI.C.Muted,Position=UDim2.fromOffset(10,31),Size=UDim2.new(1,-20,0,buttons and 30 or 28),TextWrapped=true,ZIndex=153})
  if buttons then for i,d in buttons do local b=action(card,"Action"..i,d[1],d[2]);b.Position=UDim2.new((i-1)/#buttons,6,1,-48);b.Size=UDim2.new(1/#buttons,-12,0,42)end end
 end
 if page=="Production"then
  roster.Summary.Text="Recruit across producers · costs, housing and caps still apply. Camera stays with you."
  local grouped={};for _,b in producers do local kind=b:GetAttribute("RTS_BuildingType");grouped[kind]=grouped[kind]or{};table.insert(grouped[kind],b)end
  if self.Group and grouped[self.Group]then
   local list=grouped[self.Group];local ready={};for _,b in list do if b:GetAttribute("RTS_UnderConstruction")~=true then ready[#ready+1]=b end end
   row(self.Group.." · "..#ready.." ready",#list.." total · new orders use the shortest eligible queue.",{{"All producers",function()self.Group=nil;self.Key=nil;roster:refresh()end}})
   local d=self.Group=="Castle"and o.C.Castle or o.C.Buildings[self.Group]
   for _,kind in d.Trains do
    local def=o.C.Units[kind]
    local quote=o.Quote(kind)
    row(def.DisplayName or kind,string.format("%s · %dG · %ss · %d housing",def.Role or def.CombatClass or"Troop",quote.GoldCost or 0,quote.TrainTime or 0,def.Housing or 1),{{"Recruit +1",function()self:send("RecruitBatch",ready,{Kind=kind,Count=1})end},{"Recruit +5",function()self:send("RecruitBatch",ready,{Kind=kind,Count=5})end}})
   end
  else self.Group=nil;local kinds={};for kind in grouped do kinds[#kinds+1]=kind end;table.sort(kinds)
   for _,kind in kinds do local list=grouped[kind];local count=0;for _,b in list do count+=b:GetAttribute("RTS_QueueCount")or 0 end
    row(kind.." ×"..#list,count.." recruits queued",{{"Manage together",function()self.Group=kind;self.Key=nil;roster:refresh()end}})
   end
  end
  for _,b in producers do
   local kind=b:GetAttribute("RTS_BuildingType");local training=b:GetAttribute("RTS_TrainingType");local def=training and o.C.Units[training]
   local status=b:GetAttribute("RTS_UnderConstruction")and"Under construction"or b:GetAttribute("RTS_ProductionStatus")or"Idle"
   row(kind.." · "..(b:GetAttribute("RTS_QueueCount")or 0).." queued",status..(def and(" · "..(def.DisplayName or training).." "..math.floor((b:GetAttribute("RTS_TrainingProgress")or 0)*100).."%")or""),{{"Select",function()o.SelectBuilding(b);roster.Panel.Visible=false end},{"Cancel last",function()o.Events.ProductionQueueRequested:FireServer("CancelLast",b:GetAttribute("RTS_NetworkId"))end}})
  end
  if #producers==0 then row("No production buildings","Complete a Castle, Barracks or another recruiter first.")end
 elseif page=="Orders"then
  roster.Summary.Text="Gold marks the current destination; blue marks queued destinations."
  row("Queue controls",#selected.." troops selected · Alt-click inserts an order after the current task.",{{self.InsertNext and"Insert next: ON"or"Insert next: OFF",function()self.InsertNext=not self.InsertNext;self.Key=nil;roster:refresh()end},{"Remove last",function()self:send("RemoveLastOrder")end},{"Clear future",function()self:send("ClearQueue")end}})
  local unit=selected[1]
  if unit then
   local current=unit:GetAttribute("RTS_ManualCommand101")or unit:GetAttribute("RTS_NavigationState")or"Idle"
   row("Current · "..current,"Future list below belongs to the first selected troop.",{{"Stop selected",function()self:send("Stop")end}})
   local queue=Rules.decode(unit:GetAttribute("RTS_QueuedOrders115"))
   for i,order in queue do row((i+1).." · "..Rules.orderLabel(order,o.C),"Remove this future order without cancelling the others.",{{"Remove",function()self:send("RemoveQueued",{unit},{Id=order.Id})end}})end
   if #queue==0 then row("No future orders","Shift-click queues orders. Insert next puts an order ahead of later tasks.")end
  else row("Select troops first","Then inspect or edit their future orders.")end
 elseif page=="Behavior"then
  roster.Summary.Text="Explicit behavior · manual orders always take priority."
  row("Hold position","Attack within reach without chasing. Deliberately held troops are excluded from Idle.",{{"Hold",function()self:send("SetStance",nil,"Hold")end}})
  row("Defend this area","Use your current positions as defensive anchors and return after nearby fights.",{{"Defend here",function()self:send("DefendArea")end},{"Guard unit…",function()self:beginTarget("GuardUnit",selected)end}})
  row("Movement orders","Attack-move fights along the route. Guard follows a friendly unit and engages nearby threats.",{{"Select idle troops",function()self:selectIdle("IdleCombat");roster.Panel.Visible=false end}})
  row("Builder work area","Idle Builders assist eligible nearby sites in this area. Movement clears the area restriction.",{{"Assist here",function()self:send("AssistArea")end},{"Clear future builds",function()self:send("ClearBuildQueue")end}})
  local b=o.Building()
  if b then
   row("Construction shortcuts","Repeat keeps placement active. Shift-place queues sites; Shift+R rotates by 15°.",{{"Copy building",function()local kind=b:GetAttribute("RTS_BuildingType");roster.Panel.Visible=false;o.CopyBuild(kind)end}})
   if b:GetAttribute("RTS_UnderConstruction")==true then row("Prioritize this site","Send the nearest eligible Builder here, keeping its previous site in its work queue.",{{"Prioritize",function()
    local best,distance
    for _,u in self:units("Workers")do local d=(u:GetPivot().Position-b:GetPivot().Position).Magnitude;if not distance or d<distance then best,distance=u,d end end
    if best then self:send("PrioritizeBuild",{best},b)else o.Info("No eligible Builder available.")end
   end}})end
  end
 elseif page=="Shelters"then
  roster.Summary.Text="Occupants and unload actions · blocked exits preserve units inside."
  local shelters=o.Buildings:GetChildren();for _,b in o.Castles()do shelters[#shelters+1]=b end
  local seen={}
  for _,b in shelters do if not seen[b]and live(b)and b:GetAttribute("RTS_OwnerUserId")==o.Player.UserId then seen[b]=true
   local kind=b:GetAttribute("RTS_BuildingType");local rule=o.C.Garrison.Buildings[kind]
   if rule then
    row(kind.." · "..(b:GetAttribute("RTS_GarrisonCount")or 0).." / "..rule.Capacity,b:GetAttribute("RTS_UnloadStatus")or"Unload uses collision-checked ground.",{{"Select",function()o.SelectBuilding(b);roster.Panel.Visible=false end},{"Unload all",function()o.Garrison:FireServer("ExitAll",nil,b)end}})
    for _,occupant in Rules.decode(b:GetAttribute("RTS_GarrisonOccupants115"))do local d=o.C.Units[occupant.Kind]or{}
     row(d.DisplayName or occupant.Kind,"Inside "..kind,{{"Unload this troop",function()o.Garrison:FireServer("Exit",occupant.Id,b:GetAttribute("RTS_NetworkId"))end}})
    end
   end
  end end
  for _,ferry in o.Units:GetChildren()do if live(ferry)and ferry:GetAttribute("RTS_OwnerUserId")==o.Player.UserId and ferry:GetAttribute("RTS_UnitType")=="Ferry"then
   row("Ferry · "..(ferry:GetAttribute("RTS_Passengers")or 0).." / "..o.C.Expansion.FerryCapacity,ferry:GetAttribute("RTS_LandingStatus")or"Safe ground is checked before disembarking.",{{"Select",function()o.Select({ferry});roster.Panel.Visible=false end},{"Preview landing",function()o.Select({ferry});roster.Panel.Visible=false;o.Events.ExpansionAction:FireServer("PreviewUnload115",ferry:GetAttribute("RTS_NetworkId"))end}})
   for _,occupant in Rules.decode(ferry:GetAttribute("RTS_PassengerManifest115"))do local d=o.C.Units[occupant.Kind]or{}
    row(d.DisplayName or occupant.Kind,"Aboard Ferry",{{"Disembark",function()o.Events.ExpansionAction:FireServer("Unload",ferry:GetAttribute("RTS_NetworkId"),occupant.Id)end}})
   end
  end end
 elseif page=="Controls"then
  roster.Summary.Text=self.Capture and"Press a new available key. Escape cancels."or"Shortcuts are saved with your existing player settings."
  for _,entry in {{"QOLIdleBuilderKey","Idle Builders"},{"QOLIdleArmyKey","Idle combat troops"},{"QOLProductionKey","All production"}}do local key,label=entry[1],entry[2]
   row(label,"Current shortcut: "..self:binding(key),{{self.Capture==key and"Press key…"or"Change shortcut",function()self.Capture=key;self.Key=nil;roster:refresh()end}})
  end
  row("Order lines", "Gold: current destination · blue: future destinations.",{{o.Player:GetAttribute("RTS_QOLShowPaths")==false and"Show lines"or"Hide lines",function()self:saveSettings({QOLShowPaths=o.Player:GetAttribute("RTS_QOLShowPaths")==false})end}})
  row("Repeated construction","Free placement is preserved. Shift-place repeats on desktop; this switch also works on touch.",{{self.RepeatBuild and"Repeat: ON"or"Repeat: OFF",function()self.RepeatBuild=not self.RepeatBuild;self.Key=nil;roster:refresh()end}})
  row("Useful controls","Shift: queue/add selection · Alt: insert next · Ctrl-drag: remove from selection · double-click: all of that unit or building (Ctrl: only on screen).")
 elseif page=="Alerts"then
  roster.Summary.Text="Recent operational warnings · locating is always your choice."
  for _,alert in self.Alerts do row(alert.Text,"Select the affected owned object; your camera stays under your control.",{{"Select",function()local b=alert.Object;if live(b)then if b:GetAttribute("RTS_ObjectType")=="Building"then o.SelectBuilding(b)else o.Select({b})end;roster.Panel.Visible=false end end}})end
  if #self.Alerts==0 then row("No operational warnings","Blocked routes, recruitment exits and King danger appear here.")end
 end
 roster.List.CanvasPosition=scroll
 return true
end
return View
