-- IRONVALE research atlas. Shared eligibility; no client-authored prices or combat effects.
local Layout=require(script.Parent.RTSTechnologyLayout158)
local UI=require(script.Parent.IronvaleUI)
local Rules=require(script.Parent.RTSResearchRules78)
local Seals=require(script.Parent.RTSResearchIcons78)
local Feedback=require(script.Parent.RTSResearchFeedback147)
local Art=require(script.Parent.RTSResearchIllustrations)
local ResearchDossier=require(script.Parent.RTSResearchDossier)
local Tree={};Tree.__index=Tree
-- Research uses brighter discipline colors within the existing Ironvale glass palette.
local Canvas = UI.C.Ink
local Dossier = UI.C.Panel
local Idle = UI.C.Raised
local ReadableMuted = UI.C.Muted
local Complete = Color3.fromRGB(153, 218, 171)
local Excluded = Color3.fromRGB(229, 149, 141)
local Gold = UI.C.Gold
local Choice = Color3.fromRGB(245, 174, 153)
local Elsewhere = Color3.fromRGB(150, 190, 225)

local function choiceGroups(C)
 local groupIds, labels, count = {}, {}, 0
 for _,id in ipairs(C.UpgradeOrder) do
  local alternatives=C.Upgrades[id].ExcludesUpgrades
  if not alternatives or #alternatives==0 then continue end
  local ids=table.clone(alternatives)
  table.insert(ids,id)
  table.sort(ids)
  local key=table.concat(ids,"|")
  if not groupIds[key] then
   count+=1
   groupIds[key]=count<=26 and string.char(64+count) or tostring(count)
  end
  labels[id]="Choice "..groupIds[key]
 end
 return labels
end
local Disciplines = {
 Infantry = Color3.fromRGB(242, 176, 118), Archery = Color3.fromRGB(160, 213, 148),
 Cavalry = Color3.fromRGB(225, 180, 125), Siege = Color3.fromRGB(231, 151, 126),
 Stewardship = Color3.fromRGB(234, 206, 134), Fortifications = Color3.fromRGB(152, 200, 220),
 Arcana = Color3.fromRGB(201, 174, 240), Fieldcraft = Color3.fromRGB(160, 214, 165),
 Support = Color3.fromRGB(131, 223, 201), Leadership = Color3.fromRGB(228, 184, 147),
 Naval = Color3.fromRGB(123, 211, 237), Aviation = Color3.fromRGB(169, 195, 246),
}
local function accent(branch)
 return Disciplines[branch] or Gold
end
local function styleAction(button, enabled, tint)
 UI.enabled(button, enabled)
 button.BackgroundColor3 = enabled and Idle:Lerp(tint,.28) or Idle
 button.TextColor3 = enabled and UI.C.Text or ReadableMuted
 UI.stroke(button, enabled and tint or UI.C.Edge, enabled and .32 or .65)
end
local function make(c,p,t)local x=Instance.new(c);if c=="TextButton"and t.Name and t.Name:sub(1,6)=="Focus_"then x:SetAttribute("IronHitOnly",true)end;for k,v in t do x[k]=v end;x.Parent=p;return x end
local function label(p,t,size,pos,dim,color)
 return make("TextLabel",p,{Text=t,Font=Enum.Font.BuilderSansMedium,TextSize=size,Position=pos,Size=dim,TextColor3=color or UI.C.Text,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,BackgroundTransparency=1,ZIndex=p.ZIndex+1})
end
function Tree.new(parent,o)
 local self=setmetatable({O=o,Nodes={},Links={},Branch="Army"},Tree)
 local root=make("Frame",parent,{Name="TechnologyTree158",Position=UDim2.fromOffset(16,108),Size=UDim2.new(1,-32,1,-124),BackgroundTransparency=1,Visible=false,ZIndex=652});self.Root=root
 self.Tabs=make("ScrollingFrame",root,{Name="Disciplines",Size=UDim2.new(1,0,0,48),CanvasSize=UDim2.fromOffset(#Layout.Groups*136,0),ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=653})
 self.Tabs.Position=UDim2.fromOffset(38,0);self.Tabs.Size=UDim2.new(1,-76,0,48)
 for _,side in {-1,1}do
  local arrow=make("TextButton",root,{Name=side<0 and"PreviousDisciplines"or"NextDisciplines",Text=side<0 and"‹"or"›",Position=side<0 and UDim2.new()or UDim2.new(1,-32,0,0),Size=UDim2.fromOffset(32,42),BackgroundColor3=UI.C.Raised,TextColor3=UI.C.Gold,Font=Enum.Font.BuilderSansBold,TextSize=24,BorderSizePixel=0,ZIndex=655});UI.button(arrow)
  arrow.Activated:Connect(function()local maximum=math.max(0,self.Tabs.CanvasSize.X.Offset-self.Tabs.AbsoluteSize.X);self.Tabs.CanvasPosition=Vector2.new(math.clamp(self.Tabs.CanvasPosition.X+side*408,0,maximum),0)end)
 end
 self.TabButtons={}
 self.TabTitles={}
 for i,group in ipairs(Layout.Groups) do
  local id=group.Id
  local branch=o.C.ResearchBranches78[group.Branches[1]]
  local b=make("TextButton",self.Tabs,{Name=id,Text="",Position=UDim2.fromOffset((i-1)*136,0),Size=UDim2.fromOffset(130,42),BackgroundColor3=UI.C.Raised,BorderSizePixel=0,ZIndex=654});UI.button(b)
  Seals.mount(b,branch.Icon,25).Position=UDim2.fromOffset(8,8)
  self.TabTitles[id]=label(b,group.Name,12,UDim2.fromOffset(40,0),UDim2.new(1,-44,1,0))
  self.TabButtons[id]=b
  b.Activated:Connect(function()self.Branch=id;self.Selected=nil;self.Confirm=nil;self.DetailOpen=false;self:layout();self:focusBranch();self:update()end)
 end
 self.Home=make("TextButton",root,{Name="BuildingResearch",Text="At this building",Position=UDim2.fromOffset(0,54),Size=UDim2.fromOffset(132,32),BackgroundColor3=UI.C.Raised,TextColor3=UI.C.Gold,Font=Enum.Font.BuilderSansBold,TextSize=11,BorderSizePixel=0,ZIndex=654});UI.button(self.Home)
 self.Home.Activated:Connect(function()self:openBuilding(self.Building);self:update()end)
 self.Hint=label(root,"",11,UDim2.fromOffset(142,54),UDim2.new(1,-330,0,32),UI.C.Muted);self.Hint.RichText=true
 self.Search=make("TextBox",root,{Name="FindResearch",PlaceholderText="Search this branch…",Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=UI.C.Text,PlaceholderColor3=UI.C.Muted,Position=UDim2.new(1,-180,0,54),Size=UDim2.fromOffset(180,32),BackgroundColor3=UI.C.Ink,BorderSizePixel=0,ZIndex=654})
 make("UIPadding",self.Search,{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)});UI.input(self.Search)
 self.Search:GetPropertyChangedSignal("Text"):Connect(function()self:layout();self:update()end)
 self.Scroll=make("ScrollingFrame",root,{Name="PrerequisiteCanvas",Position=UDim2.fromOffset(0,94),Size=UDim2.new(1,-310,1,-94),CanvasSize=UDim2.fromOffset(440,720),ScrollingDirection=Enum.ScrollingDirection.XY,ScrollBarThickness=5,BackgroundColor3=UI.C.Ink,BorderSizePixel=0,ZIndex=653})
 self.Scroll.ClipsDescendants=true;UI.surface(self.Scroll,false,.24,12);self.Scroll.BackgroundColor3=Canvas;self.Scroll.BackgroundTransparency=.06
 self.Scroll.ScrollBarImageColor3=Color3.fromRGB(126,170,179)
 self.DragScroll=require(script.Parent.RTSResearchDragScroll).new(self.Scroll)
 local choices=choiceGroups(o.C)
 for _,id in o.C.UpgradeOrder do local r=o.C.Upgrades[id];
  if r then
   local b=make("TextButton",self.Scroll,{Name="Focus_"..id,Text="",Size=UDim2.fromOffset(194,88),BackgroundColor3=Idle,BorderSizePixel=0,ZIndex=656});UI.button(b)
   local badge=make("Frame",b,{Name="TechnologyIcon",Position=UDim2.fromOffset(8,12),Size=UDim2.fromOffset(56,56),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ZIndex=657})
   make("UICorner",badge,{CornerRadius=UDim.new(0,7)})
   -- Sizes follow the card width, which layout() fits to the canvas.
   local chip=make("Frame",b,{Name="StatusPill",Position=UDim2.fromOffset(72,48),Size=UDim2.new(1,-80,0,30),BackgroundColor3=Idle,BorderSizePixel=0,ZIndex=b.ZIndex})
   make("UICorner",chip,{CornerRadius=UDim.new(0,4)})
   local title=label(b,r.DisplayName,14,UDim2.fromOffset(72,6),UDim2.new(1,-80,0,40));title.Font=UI.Strong;title.TextTruncate=Enum.TextTruncate.AtEnd
   local status=label(b,"",11,UDim2.fromOffset(78,48),UDim2.new(1,-90,0,30),UI.C.Gold)
   status.TextTruncate=Enum.TextTruncate.AtEnd;status.TextYAlignment=Enum.TextYAlignment.Center;status.LineHeight=.9
   local bar=make("Frame",b,{Name="StateBar",Size=UDim2.new(0,4,1,0),BackgroundColor3=ReadableMuted,BorderSizePixel=0,ZIndex=b.ZIndex+2})
   local choice=label(b,choices[id] or "",10,UDim2.fromOffset(5,69),UDim2.fromOffset(62,16),Choice)
   choice.Name="ExclusiveChoice";choice.Font=UI.Strong
   choice.TextXAlignment=Enum.TextXAlignment.Center
   choice.TextWrapped=false;choice.Visible=choices[id]~=nil
   if choice.Visible then
    choice.BackgroundColor3=Canvas:Lerp(Choice,.18);choice.BackgroundTransparency=0;choice.BorderSizePixel=0
    make("UICorner",choice,{CornerRadius=UDim.new(0,4)})
   end
   local track=make("Frame",b,{Name="Progress",Position=UDim2.fromOffset(72,81),Size=UDim2.new(1,-80,0,2),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=657})
   local progress=make("Frame",track,{Size=UDim2.fromScale(0,1),BackgroundColor3=UI.C.Gold,BorderSizePixel=0,ZIndex=658})
   self.Nodes[id]={Button=b,Badge=badge,Title=title,Status=status,Chip=chip,Progress=progress,Choice=choice,Bar=bar,Stroke=UI.stroke(b)}
   if o.Tooltip then o.Tooltip(b,function()local state,reason=self:state(id);return r.DisplayName.." · "..state.."\n"..r.GoldCost.." gold · "..Rules.timeLabel(r.ResearchTime).."\n"..ResearchDossier.quick(r,id).."\n"..reason end)end
   self.DragScroll:bind(b)
   b.Activated:Connect(function()if self.DragScroll:blocksClick()then return end;self.Selected=id;self.DetailOpen=true;self.Confirm=nil;self:update()end)
  end
 end
 self.DetailPanel=make("Frame",root,{Name="ResearchDossier",Position=UDim2.new(1,-298,0,94),Size=UDim2.new(0,298,1,-94),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ZIndex=654});UI.panel(self.DetailPanel);self.DetailPanel.BackgroundColor3=Dossier;self.DetailPanel.BackgroundTransparency=.06
 self.Back=make("TextButton",self.DetailPanel,{Text="‹ Return to tree",Size=UDim2.new(1,0,0,40),BackgroundColor3=UI.C.Raised,TextColor3=UI.C.Gold,Font=Enum.Font.BuilderSansBold,TextSize=12,BorderSizePixel=0,ZIndex=655});UI.button(self.Back)
 self.Back.Activated:Connect(function()self.DetailOpen=false;self.Confirm=nil;self:update()end)
 self.Dossier=make("ScrollingFrame",self.DetailPanel,{Position=UDim2.fromOffset(12,12),Size=UDim2.new(1,-24,1,-74),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ZIndex=655})
 self.ResearchDossier=ResearchDossier.new(self.Dossier)
 root:GetPropertyChangedSignal("Visible"):Connect(function()
  if not root.Visible then
   self.DragScroll:finish()
   for _,node in self.Nodes do Art.clear(node.Badge) end
   Art.clear(self.ResearchDossier.Art)
  end
 end)
 self.Action=make("TextButton",self.DetailPanel,{Position=UDim2.new(0,10,1,-56),Size=UDim2.new(1,-20,0,46),BackgroundColor3=UI.C.Raised,TextColor3=UI.C.Gold,Font=Enum.Font.BuilderSansBold,TextSize=12,TextWrapped=true,Text="",BorderSizePixel=0,ZIndex=656});UI.button(self.Action,true)
 self.Action.Activated:Connect(function()
  local state=self:state(self.Selected);local r=o.C.Upgrades[self.Selected]
  if state=="Available"then
   if r.ExcludesUpgrades and #r.ExcludesUpgrades>0 and self.Confirm~=self.Selected then self.Confirm=self.Selected;self:update();return end
   self.Confirm=nil;o.Upgrade:FireServer(self.Selected,self.Building)
  elseif state=="Researching"and o.Cancel then self.Confirm=nil;o.Cancel(self.Building)end
 end)
 return self
end
function Tree:focusBranch()
 local button=self.TabButtons[self.Branch];if not button then return end
 local width=math.max(1,self.Tabs.AbsoluteSize.X)
 self.Tabs.CanvasPosition=Vector2.new(math.clamp(button.Position.X.Offset-8,0,math.max(0,self.Tabs.CanvasSize.X.Offset-width)),0)
 self.LastTabWidth=width
end
function Tree:openBuilding(building)
 if not building then return end
 self.Building=building;self.LastBuilding=building;self.Confirm=nil;self.DetailOpen=false
 local C=self.O.C;local kind=building:GetAttribute("RTS_BuildingType");local chosen=kind=="NavalResearch" and C.Upgrades.ObsidianHulls and "ObsidianHulls"
  or kind=="Blacksmith" and C.Upgrades.InfantryWeapons1 and "InfantryWeapons1" or nil
 -- Prefer this producer's own progression over shared Dock research.
 if not chosen then for _,id in C.UpgradeOrder do if C.Upgrades[id].Building==kind then chosen=id;break end end end
 if not chosen then for _,id in C.UpgradeOrder do if Rules.supports(C.Upgrades[id],kind)then chosen=id;break end end end
 if chosen then self.Branch=Layout.group(C.Upgrades[chosen].Branch78);self.Selected=chosen end
 self.Search.Text="";self:layout();self.Scroll.CanvasPosition=Vector2.zero;self:focusBranch()
 if chosen then
  local card=self.Nodes[chosen].Button.Position
  local view=self.Scroll.AbsoluteSize
  self.Scroll.CanvasPosition=Vector2.new(math.max(0,card.X.Offset-view.X*.52),math.max(0,card.Y.Offset-view.Y*.42))
 end
end
function Tree:layout()
 local C=self.O.C
 local plan=Layout.plan(C,self.Branch)
 local query=(self.Search.Text or ""):lower()
 local top=79
 -- Fit every column into the visible canvas so no card hides past the right edge.
 local view=self.Scroll.AbsoluteSize.X
 local gapX=view>0 and math.clamp(math.floor((view-40)/math.max(1,plan.Columns)),176,250) or 218
 local gapY=133
 local tileW,tileH=gapX-22,88
 local lanes={}
 self.LaidOutWidth=view
 local width=math.max(360,plan.Columns*gapX+34)
 for _,item in self.Links do item.Line:Destroy() end
 self.Links={}
 local function draw(class,name,props)
  props.Name=name
  local object=make(class,self.Scroll,props)
  table.insert(self.Links,{Line=object,Decoration=true})
  return object
 end
 local function place(p)
  return 24+(p.Column-1)*gapX,top+p.Rank*gapY
 end
 for _,lane in plan.Lanes do
  local title=C.ResearchBranches78[lane.Branch]
  draw("TextLabel","ResearchLane",{Text=title and title.Name or lane.Branch,
   Position=UDim2.fromOffset(24+(lane.Column-1)*gapX,8),Size=UDim2.fromOffset(lane.Width*gapX-22,24),
   BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=UI.C.Gold,
   Font=Enum.Font.BuilderSansBold,TextSize=13,ZIndex=655})
 end
 for rank=0,plan.Depth do
  if rank>2 then break end
  draw("TextLabel","ResearchTier",{Text=Layout.Tiers[rank+1],Position=UDim2.fromOffset(8,top+rank*gapY-31),
   Size=UDim2.fromOffset(width-16,23),BackgroundColor3=Canvas:Lerp(UI.C.Raised,.6),BorderSizePixel=0,
   TextXAlignment=Enum.TextXAlignment.Left,TextColor3=UI.C.Text,Font=Enum.Font.BuilderSansBold,TextSize=12,ZIndex=654})
 end
 local visible={}
 for _,id in C.UpgradeOrder do
  local def,n,p=C.Upgrades[id],self.Nodes[id],plan.Nodes[id]
  local search=(def.DisplayName.." "..def.Description.." "..(def.Building or "")):lower()
  local show=p~=nil and (query=="" or search:find(query,1,true)~=nil)
  n.Button.Visible=show
  if p then local x,y=place(p);n.Button.Position=UDim2.fromOffset(x,y);n.Button.Size=UDim2.fromOffset(tileW,tileH) end
  if show then visible[id]=true end
 end
 if not self.Selected or not visible[self.Selected] then
  self.Selected=nil
  for _,id in C.UpgradeOrder do if visible[id] then self.Selected=id;break end end
 end
 local target
 local function line(x0,y0,x1,y1,need)
  local segment=make("Frame",self.Scroll,{Name="TechnologyPrerequisite",
   Position=UDim2.fromOffset(math.min(x0,x1),math.min(y0,y1)),
   Size=UDim2.fromOffset(math.max(2,math.abs(x1-x0)+2),math.max(2,math.abs(y1-y0)+2)),
   BackgroundColor3=UI.C.Edge,BorderSizePixel=0,ZIndex=655})
  table.insert(self.Links,{Line=segment,Requires=need,Target=target})
 end
 for _,id in C.UpgradeOrder do
  if not visible[id] then continue end
  local def=C.Upgrades[id]
  local p=plan.Nodes[id]
  local x,y=place(p)
  target=id
  for _,other in def.ExcludesUpgrades or {} do
   local q=visible[other] and plan.Nodes[other]
   if q and q.Column==p.Column+1 and q.Rank==p.Rank then
    draw("TextLabel","ExclusiveLink",{Text="×",Position=UDim2.fromOffset(x+tileW,y+34),Size=UDim2.fromOffset(gapX-tileW,20),
     BackgroundTransparency=1,TextColor3=Choice,Font=UI.Strong,TextSize=19,ZIndex=656})
   end
  end
  for index,need in ipairs(def.RequiresUpgrades or {}) do
   if not visible[need] then continue end
   local prereq=plan.Nodes[need]
   local a,b=place(prereq)
   local offset=(index-1)*16
   local source,entryX=a+tileW/2+offset,x+tileW/2+offset
   -- Each line gets its own height under the row, so lines from different cards don't merge into one bar.
   lanes[prereq.Rank]=(lanes[prereq.Rank] or 0)+1
   local exit,entry=b+tileH+4+((lanes[prereq.Rank]-1)%4)*3,y-4
   line(source,b+tileH,source,exit,need)
   if p.Rank>prereq.Rank+1 then
    local lane=x+tileW+5+index*3
    line(source,exit,lane,exit,need)
    line(lane,exit,lane,entry,need)
    line(lane,entry,entryX,entry,need)
   else
    line(source,exit,entryX,exit,need)
    line(entryX,exit,entryX,entry,need)
   end
   local arrow=draw("TextLabel","PrerequisiteArrow",{Text="▼",Position=UDim2.fromOffset(entryX-6,y-12),Size=UDim2.fromOffset(14,12),
    BackgroundTransparency=1,TextColor3=UI.C.Gold,Font=Enum.Font.BuilderSansMedium,TextSize=9,ZIndex=656})
   self.Links[#self.Links].Arrow=arrow;self.Links[#self.Links].Requires=need;self.Links[#self.Links].Target=id
  end
 end
 self.Scroll.CanvasSize=UDim2.fromOffset(width,top+plan.Depth*gapY+tileH+25)
end
function Tree:state(id)
 if not id then return "No matches","Try another branch or search."end
 local o=self.O;local r=o.C.Upgrades[id];local b=self.Building
 if o.HasResearch(id)then return Feedback.completion(o.C,id,o.HasResearch)end
 if not b or not b.Parent then return "Unavailable","Select your research building."end
 if b:GetAttribute("RTS_Researching")==id then return "Researching","Progress is controlled by the server."end
 local ok,why=Rules.allowed(o.C,id,o.HasResearch,function(k)return self.Pending and self.Pending[k]end)
 if not ok then return why:find("Excluded",1,true)and"Excluded"or"Locked",why end
 if not Rules.supports(r,b:GetAttribute("RTS_BuildingType"))then return "Other building","Select "..(o.C.Buildings[r.Building]and o.C.Buildings[r.Building].DisplayName or r.Building).." to research this."end
 if b:GetAttribute("RTS_UnderConstruction")==true then return "Construction","Finish this building first."end
 if b:GetAttribute("RTS_Researching")or b:GetAttribute("RTS_UpgradeFinishes")then return "Building busy","Finish or cancel the current job."end
 if o.Gold()<r.GoldCost then return "Need gold",string.format("Need %g more gold.",math.ceil(r.GoldCost-o.Gold()))end
 return "Available",""
end
function Tree:update()
 if not self.Root.Visible or not self.Building then return end
 local o=self.O;local C=o.C
 if self.LastBuilding~=self.Building then self:openBuilding(self.Building)end
 if self.LastTabWidth~=self.Tabs.AbsoluteSize.X then self:focusBranch()end
 self.Hint.Visible=self.Root.AbsoluteSize.X>=640
 self.Pending={}
 -- Only public owned replicas; no hidden enemy data or repeated full-workspace scans.
 local owner=game.Players.LocalPlayer
 local root=workspace:FindFirstChild("RTSClientWorld")or workspace:FindFirstChild("RTSBuildings")
 if root then for _,b in root:GetChildren()do if b:IsA("Model")and owner and b:GetAttribute("RTS_OwnerUserId")==owner.UserId then local id=b:GetAttribute("RTS_Researching");if id then self.Pending[id]=true end end end end
 local narrow=self.Root.AbsoluteSize.X<780
 local short=self.Root.AbsoluteSize.Y<400
 local compactHeader=self.Root.AbsoluteSize.Y<340
 if self.CompactHeader~=compactHeader then self.CompactHeader=compactHeader;self:layout()end
 self.Home.Visible=not compactHeader;self.Search.Visible=not compactHeader;self.Hint.Visible=not compactHeader and self.Root.AbsoluteSize.X>=640
 local header=compactHeader and 52 or 94
 local page=short or(narrow and(self.Root.AbsoluteSize.Y<520 or self.Root.AbsoluteSize.X<520))
 self.Back.Visible=page;self.DetailPanel.Visible=not page or self.DetailOpen==true
 self.Scroll.Visible=not page or not self.DetailOpen
 if page then
  self.DetailPanel.Position=UDim2.fromOffset(0,header);self.DetailPanel.Size=UDim2.new(1,0,1,-header)
  self.Dossier.Position=UDim2.fromOffset(12,48);self.Dossier.Size=UDim2.new(1,-24,1,-110)
  self.Scroll.Position=UDim2.fromOffset(0,header);self.Scroll.Size=UDim2.new(1,0,1,-header)
 elseif narrow then
  self.Scroll.Position=UDim2.fromOffset(0,94);self.Scroll.Size=UDim2.new(1,0,.50,-62)
  self.DetailPanel.Position=UDim2.new(0,0,.50,42);self.DetailPanel.Size=UDim2.new(1,0,.50,-42)
  self.Dossier.Position=UDim2.fromOffset(12,10);self.Dossier.Size=UDim2.new(1,-24,1,-72)
 else
  self.Scroll.Position=UDim2.fromOffset(0,94);self.Scroll.Size=UDim2.new(1,-310,1,-94)
  self.DetailPanel.Position=UDim2.new(1,-298,0,94);self.DetailPanel.Size=UDim2.new(0,298,1,-94)
  self.Dossier.Position=UDim2.fromOffset(12,12);self.Dossier.Size=UDim2.new(1,-24,1,-74)
 end
 if math.abs((self.LaidOutWidth or 0)-self.Scroll.AbsoluteSize.X)>8 then self:layout() end
 local tint=accent(self.Branch)
 for id,b in self.TabButtons do
  local selected=id==self.Branch
  local branchTint=accent(id)
  UI.selected(b,selected)
  b.BackgroundColor3=Idle:Lerp(branchTint,selected and .3 or .10)
  self.TabTitles[id].TextColor3=selected and UI.C.Text or ReadableMuted
  UI.stroke(b,branchTint,selected and .28 or .72)
 end
 self.DetailPanel.BackgroundColor3=Dossier:Lerp(tint,.06)
 UI.stroke(self.DetailPanel,tint,.68)
 local function hue(c,t)return string.format('<font color="#%s">%s</font>',c:ToHex(),t)end
 self.Hint.Text=hue(Gold,"Gold: research now").."  ·  "..hue(Complete,"Green: done").."  ·  "..hue(Elsewhere,"Blue: other building").."  ·  "..hue(ReadableMuted,"Grey: needs the card above").."  ·  Click a card to light up its chain"
 local picked=self.Selected and C.Upgrades[self.Selected]
 local alternatives=picked and picked.ExcludesUpgrades or {}
 -- Cards directly before or after the selected one, so its chain reads at a glance.
 local related={}
 for _,need in picked and picked.RequiresUpgrades or {} do related[need]=true end
 for other,def in C.Upgrades do if self.Selected and table.find(def.RequiresUpgrades or {},self.Selected) then related[other]=true end end
 for id,n in self.Nodes do
  if not (self.Scroll.Visible and n.Button.Visible) then Art.clear(n.Badge) end
  if n.Button.Visible then
  local state,why=self:state(id);local r=C.Upgrades[id]
  local offset=self.Scroll.CanvasPosition
  local view=self.Scroll.AbsoluteSize
  local pos=n.Button.Position
  local onScreen=pos.X.Offset+176>=offset.X-60 and pos.X.Offset<=offset.X+view.X+60
   and pos.Y.Offset+82>=offset.Y-60 and pos.Y.Offset<=offset.Y+view.Y+60
  if self.Scroll.Visible and onScreen then Art.mount(n.Badge,id,r,tint) else Art.clear(n.Badge) end
  local building=C.Buildings[r.Building]
  n.Status.Text=state=="Excluded"and "× Other choice taken"
   or state=="Locked"and(why or ""):sub(1,9)=="Requires "and("Needs "..why:sub(10))
   or state=="Other building"and("At "..(building and building.DisplayName or tostring(r.Building)))
   or (state=="Completed"or state=="Replaced")and "Researched"
   or string.format("%s · %gG",state,r.GoldCost)
  n.Progress.Size=UDim2.fromScale((state=="Completed"or state=="Replaced")and 1 or state=="Researching"and(self.Building:GetAttribute("RTS_ResearchProgress")or 0)or 0,1)
  local complete=state=="Completed" or state=="Replaced"
  local selected=id==self.Selected
  local available=state=="Available" or state=="Researching"
  local elsewhere=state=="Other building"
  local statusColor=complete and Complete or available and Gold or state=="Excluded" and Excluded or elsewhere and Elsewhere or ReadableMuted
  n.Bar.BackgroundColor3=statusColor
  n.Bar.BackgroundTransparency=(available or complete or elsewhere) and 0 or .4
  n.Title.TextColor3=(state=="Excluded" or state=="Locked") and ReadableMuted or UI.C.Text
  n.Status.TextColor3=statusColor
  n.Button.BackgroundColor3=Idle:Lerp(tint,selected and .34 or available and .20 or .07)
  n.Badge.BackgroundColor3=Idle:Lerp(tint,selected and .45 or available and .31 or .15)
  n.Chip.BackgroundColor3=Canvas:Lerp(statusColor,available and .24 or .15)
  n.Progress.BackgroundColor3=statusColor
  local alternative=table.find(alternatives,id)~=nil
  n.Choice.TextColor3=state=="Excluded" and Excluded or Choice
  local linked=related[id]==true
  n.Stroke.Color=state=="Excluded" and Excluded or selected and tint or alternative and Choice or linked and tint or complete and Complete or available and tint:Lerp(UI.C.Edge,.25) or tint:Lerp(UI.C.Edge,.7)
  n.Stroke.Transparency=(selected or alternative)and .04 or linked and .15 or available and .2 or .55
  n.Stroke.Thickness=(selected or alternative or linked)and 2 or 1
 end end
 for _,link in self.Links do if link.Requires then
  local focus=self.Selected~=nil and(link.Target==self.Selected or link.Requires==self.Selected)
  local done=o.HasResearch(link.Requires)
  local color=focus and Gold or done and tint or Idle:Lerp(tint,.33)
  if link.Arrow then link.Arrow.TextColor3=color;link.Arrow.TextTransparency=focus and 0 or done and .4 or .8
  else link.Line.BackgroundColor3=color;link.Line.BackgroundTransparency=focus and 0 or done and .45 or .8;link.Line.ZIndex=focus and 656 or 655 end
 end end
 local id=self.Selected;local r=id and C.Upgrades[id];local state,reason=self:state(id)
 if self.DetailPanel.Visible then
  self.ResearchDossier:show(C,id,state,reason,tint,o.HasResearch)
 else
  Art.clear(self.ResearchDossier.Art)
 end
 if not r then
  self.Action.Text="Choose another branch"
  styleAction(self.Action,false,tint)
  return
 end
 self.Action.Text=state=="Available"and(self.Confirm==id and"Confirm match-long doctrine"or("Research · "..r.GoldCost.."G"))or state=="Researching"and("Cancel · "..math.floor(C.Research.CancelRefund*100).."% refund")or state
 styleAction(self.Action,state=="Available" or state=="Researching",tint)
end
return Tree