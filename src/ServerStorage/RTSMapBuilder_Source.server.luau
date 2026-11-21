-- RTS MAP BUILDER v9.0 - LOCAL ROBLOX STUDIO PLUGIN
-- Expansion-compatible map authoring + stronger map audits/QOL.
-- Save this Script as a LOCAL PLUGIN. Players never receive this code.
-- Saved templates: ServerStorage.RTSMaps
-- Active map name: ServerStorage.RTSMapSettings.ActiveMap

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local WORKING_NAME = "RTSMapBuilder_Working"
local GRID = 4
local MAP_SIZES = { Small = 232, Medium = 352, Large = 432 } -- New blank canvases only; existing maps retain their authored dimensions.
local BRUSH_SIZES = { Small = 24, Medium = 48, Large = 80 }
local MODE_INFO = {
	["1v1"] = { RequiredSlots = 2, Teams = { [1]=1, [2]=2 } },
	["2v2"] = { RequiredSlots = 4, Teams = { [1]=1, [2]=1, [3]=2, [4]=2 } },
	["3v3"] = { RequiredSlots = 6, Teams = { [1]=1, [2]=1, [3]=1, [4]=2, [5]=2, [6]=2 } },
}

local toolbar = plugin:CreateToolbar("RTS Kingdoms")
local toggle = toolbar:CreateButton("Map Builder", "Open the private medieval RTS map builder", "rbxassetid://14978048121")
toggle.ClickableWhenViewportHidden = true

local info = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 350, 760, 300, 460)
local widget
local ok, result = pcall(function() return plugin:CreateDockWidgetPluginGuiAsync("RTSKingdomsMapBuilderV900", info) end)
if ok then widget = result else widget = plugin:CreateDockWidgetPluginGui("RTSKingdomsMapBuilderV900", info) end
widget.Title = "RTS Kingdoms Map Builder v9.0"
toggle.Click:Connect(function() widget.Enabled = not widget.Enabled end)

-- =========================================================
-- UI HELPERS
-- =========================================================

local root = Instance.new("ScrollingFrame")
root.Size = UDim2.fromScale(1,1)
root.CanvasSize = UDim2.new(0,0,0,0)
root.AutomaticCanvasSize = Enum.AutomaticSize.Y
root.ScrollBarThickness = 6
root.BackgroundColor3 = Color3.fromRGB(29,29,29)
root.BorderSizePixel = 0
root.Parent = widget
local pad = Instance.new("UIPadding"); pad.PaddingLeft=UDim.new(0,10); pad.PaddingRight=UDim.new(0,10); pad.PaddingTop=UDim.new(0,10); pad.PaddingBottom=UDim.new(0,10); pad.Parent=root
local list = Instance.new("UIListLayout"); list.Padding=UDim.new(0,7); list.SortOrder=Enum.SortOrder.LayoutOrder; list.Parent=root

local function label(text, height, bold)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1,0,0,height or 28)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = Color3.fromRGB(235,235,235)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = true
	l.Font = bold and Enum.Font.FredokaOne or Enum.Font.BuilderSansMedium
	l.TextSize = bold and 16 or 13
	l.Parent = root
	return l
end

local function button(text, height)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1,0,0,height or 38)
	b.BackgroundColor3 = Color3.fromRGB(55,55,55)
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = Color3.fromRGB(245,245,245)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 13
	b.Parent = root
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0,5); c.Parent=b
	return b
end

local function buttonRow(names)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1,0,0,38)
	frame.BackgroundTransparency = 1
	frame.Parent = root
	local lay = Instance.new("UIListLayout"); lay.FillDirection=Enum.FillDirection.Horizontal; lay.Padding=UDim.new(0,6); lay.Parent=frame
	local buttons = {}
	for _, name in ipairs(names) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1/#names, -5, 1, 0)
		b.BackgroundColor3 = Color3.fromRGB(55,55,55)
		b.BorderSizePixel = 0
		b.Text = name
		b.TextColor3 = Color3.fromRGB(245,245,245)
		b.Font = Enum.Font.FredokaOne
		b.TextSize = 12
		b.Parent = frame
		local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,5); c.Parent=b
		buttons[name]=b
	end
	return buttons
end

label("MAP FILE", 26, true)

local mapNameTitle = label("MAP NAME — type the name you want here", 24, false)
mapNameTitle.TextColor3 = Color3.fromRGB(185,205,235)

local mapName = Instance.new("TextBox")
mapName.Name="MapNameInput"
mapName.Size=UDim2.new(1,0,0,46)
mapName.BackgroundColor3=Color3.fromRGB(44,44,44)
mapName.BorderSizePixel=0
mapName.Text=""
mapName.PlaceholderText="CLICK HERE AND TYPE A MAP NAME"
mapName.TextColor3=Color3.fromRGB(245,245,245)
mapName.PlaceholderColor3=Color3.fromRGB(150,170,205)
mapName.Font=Enum.Font.FredokaOne
mapName.TextSize=14
mapName.TextXAlignment=Enum.TextXAlignment.Left
mapName.ClearTextOnFocus=false
mapName.MultiLine=false
mapName.TextEditable=true
mapName.Active=true
mapName.Selectable=true
mapName.ZIndex=20
mapName.Parent=root

local mapNamePadding=Instance.new("UIPadding")
mapNamePadding.PaddingLeft=UDim.new(0,12)
mapNamePadding.PaddingRight=UDim.new(0,12)
mapNamePadding.Parent=mapName
local mcorner=Instance.new("UICorner")
mcorner.CornerRadius=UDim.new(0,5)
mcorner.Parent=mapName

local mapNameStroke=Instance.new("UIStroke")
mapNameStroke.Color=Color3.fromRGB(85,105,135)
mapNameStroke.Transparency=0.15
mapNameStroke.Thickness=1
mapNameStroke.Parent=mapName

local nameHelp = label("Tip: if a placement tool is active, clicking this box now stops placement automatically so you can type.", 38, false)
nameHelp.TextColor3=Color3.fromRGB(155,155,155)

local newButton=button("New Map Using This Name")
local importButton=button("Import Workspace.RTSMap")

label("SAVED MAPS", 26, true)

local savedMapsInfo = label("0 saved maps • click one below to select it.", 22, false)
savedMapsInfo.TextColor3 = Color3.fromRGB(175,175,175)

local savedMapsFrame = Instance.new("ScrollingFrame")
savedMapsFrame.Name = "SavedMapsList"
savedMapsFrame.Size = UDim2.new(1,0,0,210)
savedMapsFrame.BackgroundColor3 = Color3.fromRGB(37,37,37)
savedMapsFrame.BorderSizePixel = 0
savedMapsFrame.ScrollBarThickness = 5
savedMapsFrame.CanvasSize = UDim2.new(0,0,0,0)
savedMapsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
savedMapsFrame.Parent = root
local savedMapsCorner=Instance.new("UICorner")
savedMapsCorner.CornerRadius=UDim.new(0,5)
savedMapsCorner.Parent=savedMapsFrame
local savedMapsPadding=Instance.new("UIPadding")
savedMapsPadding.PaddingLeft=UDim.new(0,6)
savedMapsPadding.PaddingRight=UDim.new(0,6)
savedMapsPadding.PaddingTop=UDim.new(0,6)
savedMapsPadding.PaddingBottom=UDim.new(0,6)
savedMapsPadding.Parent=savedMapsFrame
local savedMapsLayout=Instance.new("UIListLayout")
savedMapsLayout.Padding=UDim.new(0,5)
savedMapsLayout.SortOrder=Enum.SortOrder.Name
savedMapsLayout.Parent=savedMapsFrame

local refreshMapsButton=button("Refresh Saved Maps")
local loadButton=button("Load Selected Map")
local saveButton=button("Save Map / Draft")
local activeButton=button("Save + Set Active Play Map")

local libraryButtons = buttonRow({"Duplicate","Rename","Delete"})
local duplicateButton=libraryButtons["Duplicate"]
local renameButton=libraryButtons["Rename"]
local deleteButton=libraryButtons["Delete"]

local activeMapLabel = label("Active play map: none", 28, false)
activeMapLabel.TextColor3 = Color3.fromRGB(115,225,145)

label("V9 MAP QUALITY",26,true)
local auditButton = button("Run V9 Map Audit")
local mapStatsLabel = label("Audit not run yet.", 62, false)
mapStatsLabel.TextColor3 = Color3.fromRGB(185,205,235)

label("MATCH MODE",26,true)
local modeButtons = buttonRow({"1v1","2v2","3v3"})
label("MAP SIZE",26,true)
local sizeButtons = buttonRow({"Small","Medium","Large"})
label("PLAYER SLOT",26,true)
local slotButtons = buttonRow({"P1","P2","P3"})
local slotButtons2 = buttonRow({"P4","P5","P6"})
for k,v in pairs(slotButtons2) do slotButtons[k]=v end

label("AUTHORING OPTIONS",26,true)
local brushButtons = buttonRow({"Brush Small","Brush Medium","Brush Large"})
local mirrorButton = button("Mirror River: OFF")
local rotateButton = button("Rotate tool 90°")

label("PLACE TOOLS",26,true)
local farmButton=button("Farm Plot")
local castleButton=button("Castle (selected player slot)")
local spawnButton=button("Player Spawn (selected player slot)")
local waterButton=button("Water")
local mountainButton=button("Hex Rocky Mountain")
local treeButton=button("Tree")
local forestButton=button("Forest Cluster")
local roadButton=button("Road")
local bridgeButton=button("Bridge")
local eraseButton=button("Eraser")
local stopButton=button("Stop Placement")

local status = label("Create or load a map.", 90, false)
status.TextColor3 = Color3.fromRGB(185,220,185)
label("Save Map / Draft always saves unfinished work. Save + Set Active only accepts a complete playable map. V9 Audit also checks farm coverage, rivers/bridges, slot spacing and spawn placement. Player-built Hospitals, Keeps, Blacksmiths, Gatehouses, etc. are NOT map-editor objects; players build those during matches.",112,false)

-- =========================================================
-- STATE / STORAGE
-- =========================================================

local selectedMode = "1v1"
local selectedSize = "Medium"
local selectedSlot = 1
local selectedBrush = "Medium"
local mirrorRiver = false
local rotation = 0
local currentTool = nil
local mouse = plugin:GetMouse()

local function cleanName(value)
	value = tostring(value or "")
	value = value:gsub("[%c/\\]", "")
	value = value:gsub("^%s+", ""):gsub("%s+$", "")
	value = value:gsub("%s%s+", " ")
	if #value > 40 then value = value:sub(1,40) end
	return value
end

local function usableMapName()
	local name=cleanName(mapName.Text)
	if name=="" then
		status.Text="Type a map name first. Example: River Crossing"
		mapName:CaptureFocus()
		return nil
	end
	mapName.Text=name
	return name
end


-- When a placement tool is active, Studio's plugin mouse capture can make the
-- map-name field feel unclickable. Clicking the name field now automatically
-- exits placement mode and gives keyboard focus to the TextBox.
mapName.Focused:Connect(function()
	currentTool=nil
	plugin:Deactivate()
	mapNameStroke.Color=Color3.fromRGB(105,165,255)
	mapNameStroke.Thickness=2
	status.Text="Typing map name... press Enter when finished."
end)

mapName.FocusLost:Connect(function(enterPressed)
	local cleaned=cleanName(mapName.Text)
	mapName.Text=cleaned
	mapNameStroke.Color=Color3.fromRGB(85,105,135)
	mapNameStroke.Thickness=1

	if cleaned=="" then
		status.Text="No map name entered yet."
	elseif enterPressed then
		status.Text="Map name set to '"..cleaned.."'. Now use New Map, Save Map / Draft, or Rename."
	else
		status.Text="Map name: '"..cleaned.."'."
	end
end)

local function mapsFolder()
	local f=ServerStorage:FindFirstChild("RTSMaps")
	if not f then f=Instance.new("Folder"); f.Name="RTSMaps"; f.Parent=ServerStorage end
	return f
end

local function settings()
	local f=ServerStorage:FindFirstChild("RTSMapSettings")
	if not f then f=Instance.new("Folder"); f.Name="RTSMapSettings"; f.Parent=ServerStorage end
	local active=f:FindFirstChild("ActiveMap")
	if not active then active=Instance.new("StringValue"); active.Name="ActiveMap"; active.Parent=f end
	return f,active
end


local selectedSavedName = nil
local deleteConfirmName = nil

local function clearSavedMapRows()
	-- Remove every generated row/message, but keep layout/padding UI objects.
	for _,child in ipairs(savedMapsFrame:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function savedMapValidity(template)
	if not template then return false,{} end
	local mode=template:GetAttribute("RTS_GameMode")
	if not MODE_INFO[mode] then mode="1v1" end

	local missing={}
	for slot=1,MODE_INFO[mode].RequiredSlots do
		local castles=0
		local spawns=0
		for _,o in ipairs(template:GetDescendants()) do
			local objectType=o:GetAttribute("RTS_MapObjectType")
			local objectSlot=tonumber(o:GetAttribute("RTS_PlayerSlot"))
			if objectSlot==slot then
				if objectType=="Castle" then castles+=1 end
				if objectType=="PlayerSpawn" then spawns+=1 end
			end
		end
		if castles<1 then table.insert(missing,"P"..slot.." Castle") end
		if spawns<1 then table.insert(missing,"P"..slot.." Spawn") end
	end

	return #missing==0,missing
end

local function refreshSavedMaps()
	clearSavedMapRows()

	local folder=mapsFolder()
	local _,active=settings()
	local children={}

	for _,child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") or child:IsA("Folder") then
			table.insert(children,child)
		end
	end

	table.sort(children,function(a,b)
		return string.lower(a.Name)<string.lower(b.Name)
	end)

	if selectedSavedName and not folder:FindFirstChild(selectedSavedName) then
		selectedSavedName=nil
	end

	savedMapsInfo.Text=tostring(#children).." saved map"..(#children==1 and "" or "s").." • click one below to select it."

	if #children==0 then
		local empty=Instance.new("TextLabel")
		empty.Name="NoSavedMaps"
		empty.Size=UDim2.new(1,-4,0,42)
		empty.BackgroundColor3=Color3.fromRGB(47,47,47)
		empty.BorderSizePixel=0
		empty.Text="No saved maps yet — press Save Map / Draft."
		empty.TextColor3=Color3.fromRGB(190,190,190)
		empty.Font=Enum.Font.BuilderSansMedium
		empty.TextSize=13
		empty.Parent=savedMapsFrame

		local ec=Instance.new("UICorner")
		ec.CornerRadius=UDim.new(0,5)
		ec.Parent=empty
	else
		for index,template in ipairs(children) do
			local valid=select(1,savedMapValidity(template))
			local mode=template:GetAttribute("RTS_GameMode") or "?"
			local size=template:GetAttribute("RTS_MapSize") or "?"
			local auditWarningCount=tonumber(template:GetAttribute("RTS_AuditWarningCount")) or 0
			local warningTag=auditWarningCount>0 and (" • "..auditWarningCount.." WARN") or ""
			local isActive=active.Value==template.Name
			local isSelected=selectedSavedName==template.Name

			local row=Instance.new("TextButton")
			row.Name="MapRow_"..index
			row:SetAttribute("RTS_SavedMapName",template.Name)
			row.Size=UDim2.new(1,-4,0,46)
			row.BackgroundColor3 = isSelected
				and Color3.fromRGB(63,83,112)
				or Color3.fromRGB(51,51,51)
			row.BorderSizePixel=0
			row.TextXAlignment=Enum.TextXAlignment.Left
			row.Text="  "..(isActive and "★ " or "")..template.Name.."   •   "..mode.."   •   "..size.."   •   "..(valid and "READY" or "DRAFT")..warningTag
			row.TextColor3=valid and Color3.fromRGB(225,245,225) or Color3.fromRGB(245,215,155)
			row.Font=Enum.Font.BuilderSansMedium
			row.TextSize=12
			row.Parent=savedMapsFrame

			local c=Instance.new("UICorner")
			c.CornerRadius=UDim.new(0,5)
			c.Parent=row

			row.MouseButton1Click:Connect(function()
				selectedSavedName=template.Name
				mapName.Text=template.Name
				deleteConfirmName=nil
				deleteButton.Text="Delete"
				refreshSavedMaps()
				status.Text="Selected saved map: "..template.Name
			end)
		end
	end

	-- Do not depend on AutomaticCanvasSize inside a Studio DockWidget.
	-- Explicit sizing is more reliable for local plugins.
	local rowHeight=46
	local gap=5
	local contentHeight=12
	if #children==0 then
		contentHeight=54
	else
		contentHeight=12+(#children*rowHeight)+math.max(0,#children-1)*gap
	end
	savedMapsFrame.CanvasSize=UDim2.new(0,0,0,contentHeight)

	activeMapLabel.Text="Active play map: "..(active.Value~="" and active.Value or "none")
end

local function uniqueCopyName(baseName)
	local folder=mapsFolder()
	local candidate=baseName.." Copy"
	local n=2
	while folder:FindFirstChild(candidate) do
		candidate=baseName.." Copy "..n
		n+=1
	end
	return candidate
end

local function workingMap() return Workspace:FindFirstChild(WORKING_NAME) end

local function ensureFolders(map)
	local farm=map:FindFirstChild("FarmSpots") or Instance.new("Folder"); farm.Name="FarmSpots"; farm.Parent=map
	local static=map:FindFirstChild("Static") or Instance.new("Folder"); static.Name="Static"; static.Parent=map
	local markers=map:FindFirstChild("Markers") or Instance.new("Folder"); markers.Name="Markers"; markers.Parent=map
	return farm,static,markers
end

local function setWorking(map,name)
	local old=workingMap(); if old and old~=map then old:Destroy() end
	name=cleanName(name)
	if name=="" then name="Untitled Map" end
	map.Name=WORKING_NAME
	map:SetAttribute("RTS_MapName",name)
	map:SetAttribute("RTS_GameMode",selectedMode)
	map:SetAttribute("RTS_MapSize",selectedSize)
	map.Parent=Workspace
	ensureFolders(map)
	mapName.Text=name
	Selection:Set({map})
end

local function ground(map)
	local g=map and map:FindFirstChild("Ground")
	return g and g:IsA("BasePart") and g or nil
end
local function groundY(map)
	local g=ground(map); return g and g.Position.Y+g.Size.Y/2 or 0
end
local function snap(n) return math.floor(n/GRID+0.5)*GRID end
local function mousePos(map)
	local p=mouse.Hit.Position
	return Vector3.new(snap(p.X),groundY(map),snap(p.Z))
end

local function mark(object,typeName)
	object:SetAttribute("RTS_MapBuilderObject",true)
	object:SetAttribute("RTS_MapObjectType",typeName)
end

local function newPart(parent,name,size,cf,material,color,collide)
	local p=Instance.new("Part")
	p.Name=name; p.Size=size; p.CFrame=cf; p.Anchored=true; p.CanCollide=collide~=false; p.CanTouch=false; p.Material=material; p.Color=color; p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth; p.Parent=parent
	return p
end

local function createGroundAndBorders(map,size)
	local g=newPart(map,"Ground",Vector3.new(size,2,size),CFrame.new(0,-1,0),Enum.Material.Grass,Color3.fromRGB(88,130,78),true)

	-- Invisible safety border:
	-- the rocky mountains are the visible edge of the map, but these blockers make
	-- it impossible for players to leave through an accidental gap between mountains.
	local h=size/2
	for i,data in ipairs({
		{Vector3.new(size+12,28,8),CFrame.new(0,13,-h-4)}, {Vector3.new(size+12,28,8),CFrame.new(0,13,h+4)},
		{Vector3.new(8,28,size+12),CFrame.new(-h-4,13,0)}, {Vector3.new(8,28,size+12),CFrame.new(h+4,13,0)},
		}) do
		local wall=newPart(map,"Border_"..i,data[1],data[2],Enum.Material.SmoothPlastic,Color3.fromRGB(65,65,68),true)
		wall.Transparency=1
		wall.CanQuery=false
		mark(wall,"Border")
		wall:SetAttribute("RTS_BlocksGroundUnits",true)

		local modifier=Instance.new("PathfindingModifier")
		modifier.Label="MapBorder"
		modifier.PassThrough=false
		modifier.Parent=wall
	end
	return g
end

-- =========================================================
-- FACTORIES
-- =========================================================

local function placeFarmPlot(map,pos)
	local farm=ensureFolders(map)
	local p=newPart(farm,"FarmPlot",Vector3.new(14,0.35,14),CFrame.new(pos+Vector3.new(0,0.18,0)),Enum.Material.Ground,Color3.fromRGB(112,78,45),false)
	mark(p,"FarmPlot"); p:SetAttribute("RTS_ObjectType","FarmSpot"); p:SetAttribute("Occupied",false)
	return p
end

local function makeCastle(pos,slot)
	local m=Instance.new("Model"); m.Name="Castle_P"..slot; mark(m,"Castle")
	m:SetAttribute("RTS_ObjectType","Building"); m:SetAttribute("RTS_BuildingType","Castle"); m:SetAttribute("RTS_PlayerSlot",slot); m:SetAttribute("RTS_TeamId",MODE_INFO[selectedMode].Teams[slot])
	local tc=MODE_INFO[selectedMode].Teams[slot]==1 and Color3.fromRGB(73,126,213) or Color3.fromRGB(194,71,63)
	local base=CFrame.new(pos)*CFrame.Angles(0,math.rad(rotation),0)
	local stone=Color3.fromRGB(126,124,116)
	local dark=Color3.fromRGB(91,91,87)
	local timber=Color3.fromRGB(83,57,37)

	local courtyard=newPart(m,"Courtyard",Vector3.new(30,1.2,28),base*CFrame.new(0,0.6,0),Enum.Material.Cobblestone,dark,true); m.PrimaryPart=courtyard
	-- Central keep.
	newPart(m,"Keep",Vector3.new(16,19,14),base*CFrame.new(0,9.8,3),Enum.Material.Cobblestone,stone,true)
	-- Four taller corner towers.
	for _,off in ipairs({Vector3.new(11,0,10),Vector3.new(-11,0,10),Vector3.new(11,0,-10),Vector3.new(-11,0,-10)}) do
		newPart(m,"Tower",Vector3.new(7,23,7),base*CFrame.new(off.X,11.5,off.Z),Enum.Material.Cobblestone,stone,true)
		for _,mx in ipairs({-2.35,0,2.35}) do
			newPart(m,"TowerMerlon",Vector3.new(1.35,1.8,1.5),base*CFrame.new(off.X+mx,23.9,off.Z-2.8),Enum.Material.Cobblestone,stone,true)
			newPart(m,"TowerMerlon",Vector3.new(1.35,1.8,1.5),base*CFrame.new(off.X+mx,23.9,off.Z+2.8),Enum.Material.Cobblestone,stone,true)
		end
	end
	-- Curtain walls, with a central front gate opening.
	newPart(m,"BackWall",Vector3.new(22,8,3),base*CFrame.new(0,4,10),Enum.Material.Cobblestone,stone,true)
	newPart(m,"LeftWall",Vector3.new(3,8,17),base*CFrame.new(-11,4,0),Enum.Material.Cobblestone,stone,true)
	newPart(m,"RightWall",Vector3.new(3,8,17),base*CFrame.new(11,4,0),Enum.Material.Cobblestone,stone,true)
	newPart(m,"FrontWallL",Vector3.new(7,8,3),base*CFrame.new(-7.5,4,-10),Enum.Material.Cobblestone,stone,true)
	newPart(m,"FrontWallR",Vector3.new(7,8,3),base*CFrame.new(7.5,4,-10),Enum.Material.Cobblestone,stone,true)
	newPart(m,"GateHouse",Vector3.new(8,6,4),base*CFrame.new(0,9.5,-10),Enum.Material.Cobblestone,stone,true)
	newPart(m,"Gate",Vector3.new(5.5,6.2,0.6),base*CFrame.new(0,3.1,-11.75),Enum.Material.WoodPlanks,timber,false)
	-- Keep battlements.
	for x=-6.5,6.5,2.6 do
		newPart(m,"KeepMerlon",Vector3.new(1.3,1.7,1.5),base*CFrame.new(x,20.65,-3.3),Enum.Material.Cobblestone,stone,true)
		newPart(m,"KeepMerlon",Vector3.new(1.3,1.7,1.5),base*CFrame.new(x,20.65,9.3),Enum.Material.Cobblestone,stone,true)
	end
	-- Team standards.
	for _,x in ipairs({-3,3}) do
		local pole=newPart(m,"FlagPole",Vector3.new(0.25,8,0.25),base*CFrame.new(x,24,-4),Enum.Material.Metal,dark,false); pole.CanQuery=false
		local banner=newPart(m,"Banner",Vector3.new(3,4.5,0.25),base*CFrame.new(x+1.5,25.2,-4),Enum.Material.Fabric,tc,false); banner.CanQuery=false
	end
	return m
end

local function placeCastle(map,pos,slot)
	local _,static=ensureFolders(map)
	for _,o in ipairs(map:GetDescendants()) do if o:GetAttribute("RTS_MapObjectType")=="Castle" and tonumber(o:GetAttribute("RTS_PlayerSlot"))==slot then top=o; while top.Parent and top.Parent~=map and top.Parent~=static do top=top.Parent end; top:Destroy() end end
	local c=makeCastle(pos,slot); c.Parent=static; return c
end

local function placeSpawn(map,pos,slot)
	local _,_,markers=ensureFolders(map)
	for _,o in ipairs(markers:GetChildren()) do if o:GetAttribute("RTS_MapObjectType")=="PlayerSpawn" and tonumber(o:GetAttribute("RTS_PlayerSlot"))==slot then o:Destroy() end end
	local p=newPart(markers,"PlayerSpawn_P"..slot,Vector3.new(8,0.4,8),CFrame.new(pos+Vector3.new(0,0.22,0)),Enum.Material.Neon,MODE_INFO[selectedMode].Teams[slot]==1 and Color3.fromRGB(55,120,255) or Color3.fromRGB(255,75,65),false)
	p.Transparency=0.35; mark(p,"PlayerSpawn"); p:SetAttribute("RTS_PlayerSlot",slot); p:SetAttribute("RTS_TeamId",MODE_INFO[selectedMode].Teams[slot]); return p
end

local function placeWater(map,pos)
	local _,static=ensureFolders(map)
	local b=BRUSH_SIZES[selectedBrush]
	local size=Vector3.new(b*1.5,0.35,b)
	local cf=CFrame.new(pos+Vector3.new(0,0.05,0))*CFrame.Angles(0,math.rad(rotation),0)
	local p=newPart(static,"Water",size,cf,Enum.Material.Glass,Color3.fromRGB(65,134,191),false); p.Transparency=0.15; mark(p,"Water"); p:SetAttribute("RTS_BlocksGroundUnits",true)
	local nav=newPart(p,"RTS_WaterNavVolume",Vector3.new(size.X+1.5,8,size.Z+1.5),cf*CFrame.new(0,3.7,0),Enum.Material.SmoothPlastic,Color3.new(1,1,1),false)
	nav.Transparency=1; nav.CanQuery=false
	local mod=Instance.new("PathfindingModifier"); mod.Label="Water"; mod.PassThrough=false; mod.Parent=nav
	return p
end

local function placeRoad(map,pos)
	local _,static=ensureFolders(map)
	local b=BRUSH_SIZES[selectedBrush]
	local p=newPart(static,"Road",Vector3.new(b,0.18,8),CFrame.new(pos+Vector3.new(0,0.1,0))*CFrame.Angles(0,math.rad(rotation),0),Enum.Material.Cobblestone,Color3.fromRGB(127,116,97),false); mark(p,"Road")
	local mod=Instance.new("PathfindingModifier"); mod.Label="Road"; mod.PassThrough=false; mod.Parent=p
	return p
end

local function placeBridge(map,pos)
	local _,static=ensureFolders(map)

	local model=Instance.new("Model")
	model.Name="Bridge"
	mark(model,"Bridge")

	local length
	if selectedBrush=="Small" then
		length=32
	elseif selectedBrush=="Large" then
		length=84
	else
		length=52
	end

	local width=14
	local deckThickness=1.0
	local base=CFrame.new(pos+Vector3.new(0,0.78,0))*CFrame.Angles(0,math.rad(rotation),0)

	-- Main invisible/simple walk surface. This is what players and RTS units walk on.
	local deck=newPart(
		model,
		"BridgeDeck",
		Vector3.new(length,deckThickness,width),
		base,
		Enum.Material.WoodPlanks,
		Color3.fromRGB(109,76,47),
		true
	)
	deck:SetAttribute("RTS_MapObjectType","Bridge")
	deck:SetAttribute("RTS_BridgeWalkable",true)
	deck:SetAttribute("RTS_MapBuilderObject",true)
	model.PrimaryPart=deck

	local bridgeMod=Instance.new("PathfindingModifier")
	bridgeMod.Label="Bridge"
	bridgeMod.PassThrough=false
	bridgeMod.Parent=deck

	-- Wooden planks across the bridge.
	local plankCount=math.max(8,math.floor(length/3))
	for i=1,plankCount do
		local t=(i-0.5)/plankCount
		local x=-length/2+t*length

		local plank=newPart(
			model,
			"Plank_"..i,
			Vector3.new(math.max(2.1,length/plankCount-0.15),0.25,width-0.8),
			base*CFrame.new(x,0.62,0),
			Enum.Material.WoodPlanks,
			i%3==0 and Color3.fromRGB(126,86,50) or Color3.fromRGB(113,76,45),
			false
		)
		plank.CanQuery=false
	end

	-- Stone abutments at both ends make the bridge blend into roads/ground.
	local stone=Color3.fromRGB(112,106,96)
	for _,side in ipairs({-1,1}) do
		local endX=side*(length/2-1.6)

		newPart(
			model,
			"StoneAbutment",
			Vector3.new(4.2,2.4,width+3),
			base*CFrame.new(endX,-0.05,0),
			Enum.Material.Cobblestone,
			stone,
			true
		)

		-- Short approach ramp so both Roblox characters and RTS humanoids enter cleanly.
		local ramp=Instance.new("WedgePart")
		ramp.Name="ApproachRamp"
		ramp.Size=Vector3.new(4.5,1.4,width)
		ramp.Anchored=true
		ramp.CanCollide=true
		ramp.CanTouch=false
		ramp.TopSurface=Enum.SurfaceType.Smooth
		ramp.BottomSurface=Enum.SurfaceType.Smooth
		ramp.Material=Enum.Material.WoodPlanks
		ramp.Color=Color3.fromRGB(108,75,46)
		local rampX=side*(length/2+2.1)
		local yaw=math.rad(rotation)+(side==1 and math.rad(180) or 0)
		ramp.CFrame=CFrame.new(pos+Vector3.new(0,0.28,0))*CFrame.Angles(0,yaw,0)*CFrame.new(rampX*side,0,0)
		-- Rebuild position in bridge-local coordinates to avoid rotation errors.
		ramp.CFrame=base*CFrame.new(side*(length/2+2.0),-0.18,0)*CFrame.Angles(0,side==1 and math.rad(180) or 0,0)
		ramp.Parent=model
	end

	-- Side rails.
	local railColor=Color3.fromRGB(75,52,34)
	for _,zSide in ipairs({-1,1}) do
		local z=zSide*(width/2-0.45)

		local rail=newPart(
			model,
			"Rail",
			Vector3.new(length-5,0.5,0.45),
			base*CFrame.new(0,2.15,z),
			Enum.Material.Wood,
			railColor,
			true
		)
		rail.CanQuery=false

		local postSpacing=8
		local posts=math.max(4,math.floor((length-6)/postSpacing))
		for i=0,posts do
			local x=-length/2+3+(length-6)*(i/posts)
			local post=newPart(
				model,
				"RailPost",
				Vector3.new(0.55,3.0,0.55),
				base*CFrame.new(x,1.45,z),
				Enum.Material.Wood,
				railColor,
				true
			)
			post.CanQuery=false
		end
	end

	-- Decorative support beams below the deck.
	local supportCount=math.max(2,math.floor(length/18))
	for i=1,supportCount do
		local x=-length/2+(i/(supportCount+1))*length
		local beam=newPart(
			model,
			"SupportBeam",
			Vector3.new(1.0,2.6,width-2),
			base*CFrame.new(x,-1.05,0),
			Enum.Material.Wood,
			Color3.fromRGB(81,57,38),
			false
		)
		beam.CanQuery=false
	end

	model.Parent=static
	return model
end

local function placeMountain(map,pos)
	local _,static=ensureFolders(map)

	local m=Instance.new("Model")
	m.Name="HexRockyMountain"
	mark(m,"Mountain")
	m:SetAttribute("RTS_BlocksGroundUnits",true)

	-- Brush size controls the overall cliff size.
	local radius
	local height
	if selectedBrush=="Small" then
		radius=17
		height=29
	elseif selectedBrush=="Large" then
		radius=31
		height=48
	else
		radius=23
		height=38
	end

	-- A regular hexagon has its six flat faces at the apothem.
	-- This produces a much more deliberate map-edge shape than the old round rock balls.
	local sideLength=radius
	local apothem=radius*0.8660254
	local faceThickness=7
	local rockColor=Color3.fromRGB(108,82,61)
	local rockDark=Color3.fromRGB(82,62,47)
	local rockLight=Color3.fromRGB(127,99,75)
	local topColor=Color3.fromRGB(119,91,67)

	local center=pos
	local rotationRadians=math.rad(rotation)

	-- Invisible central blocker fills the mountain completely, preventing players or
	-- RTS units from squeezing through tiny visual seams between cliff faces.
	local blocker=newPart(
		m,
		"MountainBlocker",
		Vector3.new(radius*1.45,height,radius*1.45),
		CFrame.new(center+Vector3.new(0,height/2,0))*CFrame.Angles(0,rotationRadians,0),
		Enum.Material.SmoothPlastic,
		rockColor,
		true
	)
	blocker.Transparency=1
	blocker.CanQuery=false
	blocker:SetAttribute("RTS_BlocksGroundUnits",true)

	local nav=Instance.new("PathfindingModifier")
	nav.Label="Mountain"
	nav.PassThrough=false
	nav.Parent=blocker

	-- Six cliff faces form the actual hexagonal silhouette.
	for i=0,5 do
		local angle=rotationRadians+math.rad(i*60)
		local radial=Vector3.new(math.cos(angle),0,math.sin(angle))
		local faceCenter=center+radial*apothem

		-- Slightly uneven heights keep it rocky without losing the hex shape.
		local faceHeight=height+math.random(-3,4)
		local facePos=Vector3.new(faceCenter.X,center.Y+faceHeight/2,faceCenter.Z)
		local lookTarget=Vector3.new(center.X,facePos.Y,center.Z)

		local face=newPart(
			m,
			"CliffFace_"..(i+1),
			Vector3.new(sideLength,faceHeight,faceThickness),
			CFrame.lookAt(facePos,lookTarget),
			Enum.Material.Slate,
			i%2==0 and rockColor or Color3.fromRGB(101,76,57),
			true
		)

		if not m.PrimaryPart then
			m.PrimaryPart=face
		end

		-- Three shallow rock slabs on each face make it look natural from the RTS camera.
		for j=1,3 do
			local slabWidth=math.max(4,sideLength*(0.20+math.random()*0.14))
			local slabHeight=math.max(3,faceHeight*(0.10+math.random()*0.10))
			local xOffset=(math.random()-0.5)*(sideLength-slabWidth-2)
			local yOffset=-faceHeight/2+4+math.random()*(faceHeight-9)
			local outward=faceThickness/2+0.35+math.random()*0.7

			local slab=newPart(
				m,
				"RockSlab_"..(i+1).."_"..j,
				Vector3.new(slabWidth,slabHeight,1.4+math.random()*1.3),
				face.CFrame*CFrame.new(xOffset,yOffset,outward),
				Enum.Material.Rock,
				j==1 and rockDark or rockLight,
				false
			)
			slab.CanQuery=false
		end
	end

	-- Layered top plates overlap to create an angular, roughly hexagonal rocky crown.
	-- They are collidable so units cannot climb into gaps near the summit.
	for i=0,2 do
		local topAngle=rotationRadians+math.rad(i*60)
		local topPlate=newPart(
			m,
			"TopPlate_"..(i+1),
			Vector3.new(radius*1.50,2.4,radius*0.92),
			CFrame.new(center+Vector3.new(0,height+0.4+i*0.08,0))*CFrame.Angles(0,topAngle,0),
			Enum.Material.Rock,
			i==1 and rockLight or topColor,
			true
		)
		topPlate.CanQuery=true
	end

	-- A few chunky boulders on top break up the otherwise clean fortress-like silhouette.
	for i=1,5 do
		local angle=rotationRadians+math.rad(math.random(0,359))
		local dist=math.random()*radius*0.42
		local sx=math.random(5,9)
		local sy=math.random(4,8)
		local sz=math.random(5,9)
		local rockPos=center+Vector3.new(math.cos(angle)*dist,height+sy/2+1.2,math.sin(angle)*dist)

		local boulder=newPart(
			m,
			"TopRock_"..i,
			Vector3.new(sx,sy,sz),
			CFrame.new(rockPos)*CFrame.Angles(
				math.rad(math.random(-8,8)),
				math.rad(math.random(0,180)),
				math.rad(math.random(-8,8))
			),
			Enum.Material.Rock,
			i%2==0 and rockColor or rockLight,
			true
		)
	end

	m.Parent=static
	return m
end

local function makeTreeModel(pos)
	local m=Instance.new("Model"); m.Name="Tree"; mark(m,"Tree")
	local trunk=newPart(m,"Trunk",Vector3.new(2.1,8.5,2.1),CFrame.new(pos+Vector3.new(0,4.25,0)),Enum.Material.Wood,Color3.fromRGB(88,57,36),true); m.PrimaryPart=trunk
	-- Several overlapping crowns read much better than one perfect sphere from the RTS camera.
	for i,data in ipairs({
		{Vector3.new(-1.4,9.3,0.4),Vector3.new(6.8,6.4,6.8),Color3.fromRGB(50,108,55)},
		{Vector3.new(1.5,10.2,-0.8),Vector3.new(6.3,6.0,6.3),Color3.fromRGB(59,123,61)},
		{Vector3.new(0,12.2,1.1),Vector3.new(5.6,5.4,5.6),Color3.fromRGB(65,133,66)},
		}) do
		local leaves=newPart(m,"Leaves"..i,data[2],CFrame.new(pos+data[1]),Enum.Material.Grass,data[3],false); leaves.Shape=Enum.PartType.Ball; leaves.CanQuery=false
	end
	return m
end

local function placeTree(map,pos)
	local _,static=ensureFolders(map); local t=makeTreeModel(pos); t.Parent=static; return t
end

local function placeForest(map,pos)
	local _,static=ensureFolders(map)
	local forest=Instance.new("Model"); forest.Name="Forest"; mark(forest,"Forest")
	local b=BRUSH_SIZES[selectedBrush]
	local count=selectedBrush=="Small" and 5 or selectedBrush=="Medium" and 9 or 14
	for i=1,count do
		local offset=Vector3.new((math.random()-0.5)*b,0,(math.random()-0.5)*b)
		local t=makeTreeModel(pos+offset); t.Name="Tree_"..i; t.Parent=forest
		if not forest.PrimaryPart then forest.PrimaryPart=t.PrimaryPart end
	end
	forest.Parent=static; return forest
end


-- =========================================================
-- RIVER MIRROR
-- =========================================================

local function getRiverMirrorAxis(map)
	if not map then return nil end

	local found = false
	local minX, maxX = math.huge, -math.huge
	local minZ, maxZ = math.huge, -math.huge

	-- Use the complete world-space footprint of every Water part.
	-- This lets the mirror line follow the actual river location instead of assuming
	-- that the river happens to sit on world X=0 or Z=0.
	for _,object in ipairs(map:GetDescendants()) do
		if object:IsA("BasePart") and object:GetAttribute("RTS_MapObjectType")=="Water" then
			found = true

			for _,sx in ipairs({-0.5,0.5}) do
				for _,sz in ipairs({-0.5,0.5}) do
					local corner = object.CFrame:PointToWorldSpace(
						Vector3.new(object.Size.X*sx,0,object.Size.Z*sz)
					)
					minX = math.min(minX,corner.X)
					maxX = math.max(maxX,corner.X)
					minZ = math.min(minZ,corner.Z)
					maxZ = math.max(maxZ,corner.Z)
				end
			end
		end
	end

	if not found then return nil end

	local extentX = maxX-minX
	local extentZ = maxZ-minZ
	local centerX = (minX+maxX)/2
	local centerZ = (minZ+maxZ)/2

	if extentX >= extentZ then
		-- River mainly runs west/east.
		-- "Other side of the river" therefore means reflecting north/south
		-- across the river's actual Z centerline.
		return {
			Axis="Z",
			Value=centerZ,
			Description=string.format("east/west river at Z %.1f",centerZ),
		}
	else
		-- River mainly runs north/south.
		-- Reflect west/east across the river's actual X centerline.
		return {
			Axis="X",
			Value=centerX,
			Description=string.format("north/south river at X %.1f",centerX),
		}
	end
end

local function mirrorPositionAcrossRiver(pos,axisInfo)
	if axisInfo.Axis=="Z" then
		return Vector3.new(pos.X,pos.Y,2*axisInfo.Value-pos.Z)
	else
		return Vector3.new(2*axisInfo.Value-pos.X,pos.Y,pos.Z)
	end
end

local function mirrorRotationAcrossRiver(angle,axisInfo)
	angle = angle % 360

	if axisInfo.Axis=="Z" then
		-- Reflection across a line parallel to world X.
		return (180-angle)%360
	else
		-- Reflection across a line parallel to world Z.
		return (-angle)%360
	end
end

local function distanceFromRiverAxis(pos,axisInfo)
	if axisInfo.Axis=="Z" then
		return math.abs(pos.Z-axisInfo.Value)
	else
		return math.abs(pos.X-axisInfo.Value)
	end
end

-- =========================================================
-- UI STATE
-- =========================================================

local function refreshUI()
	for name,b in pairs(modeButtons) do b.BackgroundColor3=name==selectedMode and Color3.fromRGB(93,77,45) or Color3.fromRGB(55,55,55) end
	for name,b in pairs(sizeButtons) do b.BackgroundColor3=name==selectedSize and Color3.fromRGB(70,90,70) or Color3.fromRGB(55,55,55) end
	for name,b in pairs(brushButtons) do local key=name:gsub("Brush ",""); b.BackgroundColor3=key==selectedBrush and Color3.fromRGB(70,90,70) or Color3.fromRGB(55,55,55) end
	for name,b in pairs(slotButtons) do
		local slot=tonumber(name:sub(2)); local enabled=slot<=MODE_INFO[selectedMode].RequiredSlots
		b.BackgroundColor3=slot==selectedSlot and Color3.fromRGB(67,99,74) or enabled and Color3.fromRGB(55,55,55) or Color3.fromRGB(38,38,38)
		b.TextTransparency=enabled and 0 or 0.55
	end
	mirrorButton.Text="Mirror River: "..(mirrorRiver and "ON" or "OFF")
end

for name,b in pairs(modeButtons) do
	b.MouseButton1Click:Connect(function()
		selectedMode=name
		if selectedSlot>MODE_INFO[name].RequiredSlots then
			selectedSlot=MODE_INFO[name].RequiredSlots
		end

		local m=workingMap()
		if m then
			m:SetAttribute("RTS_GameMode",name)
			local audit=auditMap(m)
			writeV9MapMetadata(m,audit)
			mapStatsLabel.Text=auditSummary(audit)
		end

		refreshUI()
		status.Text="Match mode: "..name
	end)
end
for name,b in pairs(sizeButtons) do b.MouseButton1Click:Connect(function() selectedSize=name; refreshUI(); status.Text="Map size for NEW maps: "..name.." ("..MAP_SIZES[name].." studs)" end) end
for name,b in pairs(brushButtons) do b.MouseButton1Click:Connect(function() selectedBrush=name:gsub("Brush ",""); refreshUI(); status.Text="Brush: "..selectedBrush end) end
for name,b in pairs(slotButtons) do b.MouseButton1Click:Connect(function() local slot=tonumber(name:sub(2)); if slot<=MODE_INFO[selectedMode].RequiredSlots then selectedSlot=slot; refreshUI(); status.Text="Selected P"..slot.." • Team "..MODE_INFO[selectedMode].Teams[slot] end end) end
mirrorButton.MouseButton1Click:Connect(function()
	mirrorRiver=not mirrorRiver
	refreshUI()

	if not mirrorRiver then
		status.Text="Mirror River OFF."
		return
	end

	local m=workingMap()
	local axisInfo=getRiverMirrorAxis(m)
	if axisInfo then
		status.Text="Mirror River ON: objects copy to the opposite river bank • "..axisInfo.Description
	else
		status.Text="Mirror River ON, but no Water has been placed yet. Place/import the river first."
	end
end)
rotateButton.MouseButton1Click:Connect(function() rotation=(rotation+90)%360; status.Text="Tool rotation: "..rotation.."°" end)
refreshUI()

-- =========================================================
-- MAP SAVE / LOAD / VALIDATE
-- =========================================================

local function countObjects(map,typeName,slot)
	local n=0
	for _,o in ipairs(map:GetDescendants()) do
		if o:GetAttribute("RTS_MapObjectType")==typeName
			and (not slot or tonumber(o:GetAttribute("RTS_PlayerSlot"))==slot) then
			n+=1
		end
	end
	return n
end

local function topMapObject(map, object)
	local current = object
	while current and current.Parent and current.Parent ~= map do
		if current:GetAttribute("RTS_MapBuilderObject") == true then
			return current
		end
		current = current.Parent
	end
	return current
end

local function mapObjectsByType(map, typeName, slot)
	local result={}
	local seen={}
	for _,o in ipairs(map:GetDescendants()) do
		if o:GetAttribute("RTS_MapObjectType")==typeName
			and (not slot or tonumber(o:GetAttribute("RTS_PlayerSlot"))==slot) then

			local top=topMapObject(map,o)
			if top and not seen[top] then
				seen[top]=true
				table.insert(result,top)
			end
		end
	end
	return result
end

local function objectWorldPosition(object)
	if not object then return nil end
	if object:IsA("BasePart") then return object.Position end
	if object:IsA("Model") then return object:GetPivot().Position end
	if object:IsA("Folder") then
		local part=object:FindFirstChildWhichIsA("BasePart",true)
		return part and part.Position or nil
	end
	return nil
end

local function nearestDistance(origin, objects)
	if not origin then return nil end
	local best=nil
	for _,object in ipairs(objects) do
		local p=objectWorldPosition(object)
		if p then
			local d=(Vector3.new(origin.X,0,origin.Z)-Vector3.new(p.X,0,p.Z)).Magnitude
			if not best or d<best then best=d end
		end
	end
	return best
end

local function auditMap(map)
	local mode=map:GetAttribute("RTS_GameMode")
	if not MODE_INFO[mode] then mode=selectedMode end
	local requiredSlots=MODE_INFO[mode].RequiredSlots

	local errors={}
	local warnings={}
	local stats={
		Mode=mode,
		RequiredSlots=requiredSlots,
		Castles=0,
		Spawns=0,
		FarmPlots=countObjects(map,"FarmPlot"),
		Water=countObjects(map,"Water"),
		Bridges=countObjects(map,"Bridge"),
		Mountains=countObjects(map,"Mountain"),
		Roads=countObjects(map,"Road"),
		Trees=countObjects(map,"Tree"),
	}

	local allCastles={}

	for slot=1,requiredSlots do
		local castles=mapObjectsByType(map,"Castle",slot)
		local spawns=mapObjectsByType(map,"PlayerSpawn",slot)

		stats.Castles += #castles
		stats.Spawns += #spawns

		if #castles<1 then
			table.insert(errors,"P"..slot.." Castle missing")
		elseif #castles>1 then
			table.insert(warnings,"P"..slot.." has "..#castles.." Castles")
		end

		if #spawns<1 then
			table.insert(errors,"P"..slot.." Spawn missing")
		elseif #spawns>1 then
			table.insert(warnings,"P"..slot.." has "..#spawns.." Spawns")
		end

		if castles[1] then
			table.insert(allCastles,castles[1])
		end

		-- The normal Roblox avatar should begin reasonably close to its Castle.
		if castles[1] and spawns[1] then
			local castlePos=objectWorldPosition(castles[1])
			local spawnPos=objectWorldPosition(spawns[1])
			if castlePos and spawnPos then
				local d=(Vector3.new(castlePos.X,0,castlePos.Z)-Vector3.new(spawnPos.X,0,spawnPos.Z)).Magnitude
				if d>70 then
					table.insert(warnings,string.format("P%d Spawn is %.0f studs from Castle",slot,d))
				elseif d<7 then
					table.insert(warnings,"P"..slot.." Spawn is extremely close to Castle")
				end
			end
		end
	end

	-- Economy: recommend 4 farm plots for every player slot.
	local recommendedFarms=requiredSlots*4
	if stats.FarmPlots<recommendedFarms then
		table.insert(
			warnings,
			"Only "..stats.FarmPlots.." Farm Plots; recommend "..recommendedFarms.."+"
		)
	end

	-- Each Castle should have at least two reasonably nearby farm plots.
	local farmPlots=mapObjectsByType(map,"FarmPlot")
	for slot=1,requiredSlots do
		local castles=mapObjectsByType(map,"Castle",slot)
		local castlePos=castles[1] and objectWorldPosition(castles[1])
		if castlePos then
			local nearby=0
			for _,farm in ipairs(farmPlots) do
				local fp=objectWorldPosition(farm)
				if fp then
					local d=(Vector3.new(castlePos.X,0,castlePos.Z)-Vector3.new(fp.X,0,fp.Z)).Magnitude
					if d<=105 then nearby+=1 end
				end
			end
			if nearby<2 then
				table.insert(warnings,"P"..slot.." has fewer than 2 Farm Plots within 105 studs")
			end
		end
	end

	-- Rivers require authored bridges because water is impassable in normal gameplay.
	if stats.Water>0 and stats.Bridges<1 then
		table.insert(errors,"Water exists but no Bridge exists")
	elseif stats.Water>0 and stats.Bridges<2 and requiredSlots>=4 then
		table.insert(warnings,"Team map has only one Bridge; consider a second crossing")
	end

	-- Castles should not begin almost on top of each other.
	for i=1,#allCastles do
		for j=i+1,#allCastles do
			local a=objectWorldPosition(allCastles[i])
			local b=objectWorldPosition(allCastles[j])
			if a and b then
				local d=(Vector3.new(a.X,0,a.Z)-Vector3.new(b.X,0,b.Z)).Magnitude
				if d<95 then
					table.insert(warnings,string.format("Two Castles are only %.0f studs apart",d))
				end
			end
		end
	end

	return {
		Ready=#errors==0,
		Errors=errors,
		Warnings=warnings,
		Stats=stats,
		RecommendedFarms=recommendedFarms,
	}
end

local function writeV9MapMetadata(map, audit)
	if not map or not audit then return end
	map:SetAttribute("RTS_MapFormatVersion","9.0")
	map:SetAttribute("RTS_V9Ready",audit.Ready)
	map:SetAttribute("RTS_AuditErrorCount",#audit.Errors)
	map:SetAttribute("RTS_AuditWarningCount",#audit.Warnings)
	map:SetAttribute("RTS_FarmPlotCount",audit.Stats.FarmPlots)
	map:SetAttribute("RTS_BridgeCount",audit.Stats.Bridges)
	map:SetAttribute("RTS_WaterCount",audit.Stats.Water)
	map:SetAttribute("RTS_RecommendedFarmPlots",audit.RecommendedFarms)

	local mapSizeName=map:GetAttribute("RTS_MapSize")
	local ground=map:FindFirstChild("Ground")
 map:SetAttribute("RTS_PlayableSizeStuds",ground and math.max(ground.Size.X,ground.Size.Z)or MAP_SIZES[mapSizeName]or MAP_SIZES[selectedSize]or 232)
 if ground then map:SetAttribute("RTS_Width",ground.Size.X);map:SetAttribute("RTS_Depth",ground.Size.Z)end
end

local function auditSummary(audit)
	if not audit then return "Audit unavailable." end

	local s=audit.Stats
	local head=string.format(
		"%s • %s • Castles %d/%d • Spawns %d/%d • Farms %d/%d • Bridges %d",
		audit.Ready and "PLAYABLE" or "NOT READY",
		s.Mode,
		s.Castles,
		s.RequiredSlots,
		s.Spawns,
		s.RequiredSlots,
		s.FarmPlots,
		audit.RecommendedFarms,
		s.Bridges
	)

	if #audit.Errors>0 then
		head..="\nERRORS: "..table.concat(audit.Errors," • ")
	elseif #audit.Warnings>0 then
		head..="\nWARNINGS: "..table.concat(audit.Warnings," • ")
	else
		head..="\nNo V9 map warnings."
	end

	return head
end

local function validateMap(map)
	local audit=auditMap(map)
	local missing={}

	-- Save + Set Active requires the actual hard errors to be fixed.
	for _,message in ipairs(audit.Errors) do
		table.insert(missing,message)
	end

	return audit.Ready,missing
end

auditButton.MouseButton1Click:Connect(function()
	currentTool=nil
	plugin:Deactivate()

	local map=workingMap() or Workspace:FindFirstChild("RTSMap")
	if not map then
		mapStatsLabel.Text="No map loaded."
		status.Text="Create, load, or import a map before running the V9 audit."
		return
	end

	local audit=auditMap(map)
	writeV9MapMetadata(map,audit)
	mapStatsLabel.Text=auditSummary(audit)

	if audit.Ready then
		status.Text=#audit.Warnings>0
			and "V9 audit: PLAYABLE with "..#audit.Warnings.." warning(s)."
			or "V9 audit: PLAYABLE with no warnings."
	else
		status.Text="V9 audit: NOT READY • "..table.concat(audit.Errors,", ")
	end
end)

newButton.MouseButton1Click:Connect(function()
	currentTool=nil
	plugin:Deactivate()
	local name=usableMapName()
	if not name then return end

	local old=workingMap()
	if old then old:Destroy() end

	local m=Instance.new("Model")
	createGroundAndBorders(m,MAP_SIZES[selectedSize])
	ensureFolders(m)
	m:SetAttribute("RTS_GameMode",selectedMode)
	m:SetAttribute("RTS_MapSize",selectedSize)
	setWorking(m,name)

	ChangeHistoryService:SetWaypoint("Create RTS Kingdoms Map")
	local audit=auditMap(m)
	writeV9MapMetadata(m,audit)
	mapStatsLabel.Text=auditSummary(audit)
	status.Text="Created new map '"..name.."'. You can save it immediately as a draft, even before placing Castles/Spawns."
end)

importButton.MouseButton1Click:Connect(function()
	currentTool=nil
	plugin:Deactivate()
	local source=Workspace:FindFirstChild("RTSMap")
	if not source then
		status.Text="Workspace.RTSMap not found."
		return
	end

	local requestedName=cleanName(mapName.Text)
	if requestedName=="" then
		requestedName=cleanName(source:GetAttribute("RTS_MapName"))
	end
	if requestedName=="" then
		requestedName="Imported Map"
	end

	local clone=source:Clone()
	local mode=clone:GetAttribute("RTS_GameMode")
	if MODE_INFO[mode] then
		selectedMode=mode
	else
		clone:SetAttribute("RTS_GameMode",selectedMode)
	end

	local size=clone:GetAttribute("RTS_MapSize")
	if MAP_SIZES[size] then selectedSize=size end

	setWorking(clone,requestedName)
	local imported=workingMap()
	if imported then
		local audit=auditMap(imported)
		writeV9MapMetadata(imported,audit)
		mapStatsLabel.Text=auditSummary(audit)
	end
	refreshUI()
	ChangeHistoryService:SetWaypoint("Import RTS Map")
	status.Text="Imported Workspace.RTSMap as '"..requestedName.."'. Press Save Map / Draft to keep it."
end)

local function loadSavedByName(name)
	name=cleanName(name)
	if name=="" then
		status.Text="Select a saved map first."
		return false
	end

	local template=mapsFolder():FindFirstChild(name)
	if not template then
		status.Text="Saved map '"..name.."' no longer exists. Press Refresh Saved Maps."
		refreshSavedMaps()
		return false
	end

	local clone=template:Clone()

	local mode=clone:GetAttribute("RTS_GameMode")
	if MODE_INFO[mode] then selectedMode=mode end

	local size=clone:GetAttribute("RTS_MapSize")
	if MAP_SIZES[size] then selectedSize=size end

	setWorking(clone,name)
	local loaded=workingMap()
	if loaded then
		local audit=auditMap(loaded)
		writeV9MapMetadata(loaded,audit)
		mapStatsLabel.Text=auditSummary(audit)
	end
	selectedSavedName=name
	refreshUI()
	refreshSavedMaps()
	status.Text="Loaded '"..name.."'. Changes are only permanent after you press Save Map / Draft."
	return true
end

loadButton.MouseButton1Click:Connect(function()
	currentTool=nil
	plugin:Deactivate()
	local name=selectedSavedName or cleanName(mapName.Text)
	loadSavedByName(name)
end)

-- If the developer already has Workspace.RTSMap open, make Save work directly.
-- This removes the confusing requirement to press Import first.
local function ensureWorkingMapForSave()
	local m=workingMap()
	if m then return m end

	local live=Workspace:FindFirstChild("RTSMap")
	if live then
		local clone=live:Clone()

		local existingName=cleanName(mapName.Text)
		if existingName=="" then
			existingName=cleanName(live:GetAttribute("RTS_MapName"))
		end
		if existingName=="" then
			existingName="Untitled Map"
		end

		local mode=clone:GetAttribute("RTS_GameMode")
		if MODE_INFO[mode] then selectedMode=mode end

		local size=clone:GetAttribute("RTS_MapSize")
		if MAP_SIZES[size] then selectedSize=size end

		setWorking(clone,existingName)
		refreshUI()
		status.Text="Workspace.RTSMap was automatically imported for saving."
		return workingMap()
	end

	return nil
end

-- Save Map / Draft intentionally DOES NOT require a complete playable map.
-- It saves unfinished work too.
local function saveWorking(requirePlayable)
	local m=ensureWorkingMapForSave()
	if not m then
		status.Text="Nothing to save. Type a name and click New Map, or make sure Workspace.RTSMap exists."
		return nil
	end

	local name=usableMapName()
	if not name then return nil end

	if requirePlayable then
		local valid,missing=validateMap(m)
		if not valid then
			status.Text="Cannot set active yet. Missing: "..table.concat(missing,", ")..". You CAN still use Save Map / Draft."
			return nil
		end
	end

	m:SetAttribute("RTS_MapContentVersion",DateTime.now().UnixTimestampMillis)
	m:SetAttribute("RTS_MapName",name)
	m:SetAttribute("RTS_GameMode",selectedMode)
	m:SetAttribute("RTS_MapSize",selectedSize)

	local audit=auditMap(m)
	writeV9MapMetadata(m,audit)
	mapStatsLabel.Text=auditSummary(audit)

	local folder=mapsFolder()
	local old=folder:FindFirstChild(name)
	local overwriting=old~=nil
	if old then old:Destroy() end

	local clone=m:Clone()
	clone.Name=name
	clone:SetAttribute("RTS_MapName",name)
	clone:SetAttribute("RTS_GameMode",selectedMode)
	clone:SetAttribute("RTS_MapSize",selectedSize)
	writeV9MapMetadata(clone,audit)
	clone.Parent=folder

	-- Verify the save actually exists before telling the user it succeeded.
	local saved=folder:FindFirstChild(name)
	if not saved then
		status.Text="SAVE FAILED: Roblox did not create ServerStorage > RTSMaps > "..name
		return nil
	end

	selectedSavedName=name
	mapName.Text=name
	deleteConfirmName=nil
	deleteButton.Text="Delete"

	local valid,missing=validateMap(m)
	local farmCount=countObjects(m,"FarmPlot")
	local recommended=MODE_INFO[selectedMode].RequiredSlots*4

	ChangeHistoryService:SetWaypoint("Save RTS Kingdoms Map")
	refreshSavedMaps()

	-- Make the newly saved item immediately visible at the top of the list area.
	savedMapsFrame.CanvasPosition=Vector2.new(0,0)

	if valid then
		local auditNow=auditMap(m)
		local warningSuffix=#auditNow.Warnings>0 and (" • "..#auditNow.Warnings.." V9 warning(s)") or ""
		status.Text=(overwriting and "Updated " or "Saved ").."'"..name.."' • READY • saved in ServerStorage > RTSMaps • Farm plots: "..farmCount..(farmCount<recommended and " (recommend "..recommended.."+)" or "")..warningSuffix
	else
		status.Text=(overwriting and "Updated " or "Saved ").."draft '"..name.."' in ServerStorage > RTSMaps. Still missing: "..table.concat(missing,", ")
	end

	return name
end

saveButton.MouseButton1Click:Connect(function()
	currentTool=nil
	plugin:Deactivate()
	saveWorking(false)
end)

activeButton.MouseButton1Click:Connect(function()
	currentTool=nil
	plugin:Deactivate()
	local name=saveWorking(true)
	if not name then return end

	local _,active=settings()
	active.Value=name
	ChangeHistoryService:SetWaypoint("Set Active RTS Map")
	refreshSavedMaps()
	status.Text="ACTIVE PLAY MAP: '"..name.."'. This map is saved and ready for matches."
end)

refreshMapsButton.MouseButton1Click:Connect(function()
	refreshSavedMaps()
	status.Text="Saved map list refreshed."
end)

duplicateButton.MouseButton1Click:Connect(function()
	if not selectedSavedName then
		status.Text="Select a saved map to duplicate."
		return
	end

	local source=mapsFolder():FindFirstChild(selectedSavedName)
	if not source then
		refreshSavedMaps()
		status.Text="That saved map no longer exists."
		return
	end

	local newName=uniqueCopyName(source.Name)
	local clone=source:Clone()
	clone.Name=newName
	clone:SetAttribute("RTS_MapName",newName)
	clone.Parent=mapsFolder()

	selectedSavedName=newName
	mapName.Text=newName
	ChangeHistoryService:SetWaypoint("Duplicate RTS Map")
	refreshSavedMaps()
	status.Text="Duplicated '"..source.Name.."' as '"..newName.."'."
end)

renameButton.MouseButton1Click:Connect(function()
	if not selectedSavedName then
		status.Text="Select a saved map first."
		return
	end

	local newName=usableMapName()
	if not newName then return end

	local folder=mapsFolder()
	local source=folder:FindFirstChild(selectedSavedName)
	if not source then
		refreshSavedMaps()
		status.Text="That saved map no longer exists."
		return
	end

	if newName~=selectedSavedName and folder:FindFirstChild(newName) then
		status.Text="A saved map named '"..newName.."' already exists. Choose another name."
		return
	end

	local oldName=source.Name
	source.Name=newName
	source:SetAttribute("RTS_MapName",newName)

	local _,active=settings()
	if active.Value==oldName then active.Value=newName end

	local m=workingMap()
	if m and cleanName(m:GetAttribute("RTS_MapName"))==oldName then
		m:SetAttribute("RTS_MapName",newName)
	end

	selectedSavedName=newName
	mapName.Text=newName
	ChangeHistoryService:SetWaypoint("Rename RTS Map")
	refreshSavedMaps()
	status.Text="Renamed '"..oldName.."' to '"..newName.."'."
end)

deleteButton.MouseButton1Click:Connect(function()
	if not selectedSavedName then
		status.Text="Select a saved map first."
		return
	end

	if deleteConfirmName~=selectedSavedName then
		deleteConfirmName=selectedSavedName
		deleteButton.Text="CLICK AGAIN TO DELETE"
		status.Text="Press Delete again to permanently remove '"..selectedSavedName.."'."
		return
	end

	local folder=mapsFolder()
	local target=folder:FindFirstChild(selectedSavedName)
	if target then target:Destroy() end

	local _,active=settings()
	if active.Value==selectedSavedName then active.Value="" end

	local deletedName=selectedSavedName
	selectedSavedName=nil
	deleteConfirmName=nil
	deleteButton.Text="Delete"

	ChangeHistoryService:SetWaypoint("Delete RTS Map")
	refreshSavedMaps()
	status.Text="Deleted saved map '"..deletedName.."'."
end)

-- Keep the list updated if something changes directly in ServerStorage.RTSMaps.
local watchedFolder=mapsFolder()
watchedFolder.ChildAdded:Connect(function()
	task.defer(refreshSavedMaps)
end)
watchedFolder.ChildRemoved:Connect(function()
	task.defer(refreshSavedMaps)
end)

task.defer(refreshSavedMaps)

-- =========================================================
-- PLACEMENT
-- =========================================================

local function stopTool()
	currentTool=nil; plugin:Deactivate(); status.Text="Placement stopped."
end
local function beginTool(name)
	if not workingMap() then status.Text="Create/load a map first."; return end
	currentTool=name; plugin:Activate(true)
	if name=="Castle" or name=="PlayerSpawn" then
		status.Text="Tool: "..name.." for P"..selectedSlot.." Team "..MODE_INFO[selectedMode].Teams[selectedSlot]
	elseif name=="Mountain" then
		status.Text="Tool: Hex Rocky Mountain • brush "..selectedBrush.." • rotation "..rotation.."° • place these around the map edge"
	elseif name=="Bridge" then
		status.Text="Tool: Bridge • brush controls length • rotation "..rotation.."° • place across water"
	else
		status.Text="Tool: "..name.." • brush "..selectedBrush.." • rotation "..rotation.."°"
	end

	if mirrorRiver and name~="Castle" and name~="PlayerSpawn" then
		local axisInfo=getRiverMirrorAxis(workingMap())
		if axisInfo then
			status.Text=status.Text.." • Mirror River ON ("..axisInfo.Description..")"
		else
			status.Text=status.Text.." • Mirror River ON (place Water first)"
		end
	end
end
farmButton.MouseButton1Click:Connect(function() beginTool("FarmPlot") end)
castleButton.MouseButton1Click:Connect(function() beginTool("Castle") end)
spawnButton.MouseButton1Click:Connect(function() beginTool("PlayerSpawn") end)
waterButton.MouseButton1Click:Connect(function() beginTool("Water") end)
mountainButton.MouseButton1Click:Connect(function() beginTool("Mountain") end)
treeButton.MouseButton1Click:Connect(function() beginTool("Tree") end)
forestButton.MouseButton1Click:Connect(function() beginTool("Forest") end)
roadButton.MouseButton1Click:Connect(function() beginTool("Road") end)
bridgeButton.MouseButton1Click:Connect(function() beginTool("Bridge") end)
eraseButton.MouseButton1Click:Connect(function() beginTool("Eraser") end)
stopButton.MouseButton1Click:Connect(stopTool)

local function createAt(map,tool,pos)
	if tool=="FarmPlot" then return placeFarmPlot(map,pos)
	elseif tool=="Castle" then return placeCastle(map,pos,selectedSlot)
	elseif tool=="PlayerSpawn" then return placeSpawn(map,pos,selectedSlot)
	elseif tool=="Water" then return placeWater(map,pos)
	elseif tool=="Mountain" then return placeMountain(map,pos)
	elseif tool=="Tree" then return placeTree(map,pos)
	elseif tool=="Forest" then return placeForest(map,pos)
	elseif tool=="Road" then return placeRoad(map,pos)
	elseif tool=="Bridge" then return placeBridge(map,pos) end
end

mouse.Button1Down:Connect(function()
	if not currentTool then return end
	local m=workingMap(); if not m then stopTool(); return end
	if currentTool=="Eraser" then
		local target=mouse.Target; if not target then return end
		local current=target
		while current and current~=m do
			if current:GetAttribute("RTS_MapBuilderObject")==true then
				current:Destroy()
				ChangeHistoryService:SetWaypoint("Erase Map Object")
				local audit=auditMap(m)
				writeV9MapMetadata(m,audit)
				mapStatsLabel.Text=auditSummary(audit)
				status.Text="Erased object."
				return
			end
			current=current.Parent
		end
		status.Text="That is not a map-builder object."; return
	end
	local pos=mousePos(m)
	local created=createAt(m,currentTool,pos)
	local mirrored=nil

	-- Mirror across the ACTUAL river centerline, not the world/map center.
	-- Example: if the river is centered at Z=-24, an object 30 studs north of it
	-- is copied 30 studs south of Z=-24.
	if mirrorRiver
		and currentTool~="Castle"
		and currentTool~="PlayerSpawn"
		and currentTool~="Water" then

		local axisInfo=getRiverMirrorAxis(m)

		if axisInfo then
			local distanceToRiver=distanceFromRiverAxis(pos,axisInfo)

			-- Avoid creating a duplicate if the click is essentially on the river centerline.
			if distanceToRiver>GRID/2 then
				local originalRotation=rotation
				rotation=mirrorRotationAcrossRiver(originalRotation,axisInfo)

				local mirroredPos=mirrorPositionAcrossRiver(pos,axisInfo)
				mirrored=createAt(m,currentTool,mirroredPos)

				rotation=originalRotation
			end
		else
			status.Text="Placed "..currentTool..", but mirror copy was skipped because no Water/river was found."
		end
	end

	if created then
		Selection:Set({created})
		ChangeHistoryService:SetWaypoint("Place "..currentTool)

		local audit=auditMap(m)
		writeV9MapMetadata(m,audit)
		mapStatsLabel.Text=auditSummary(audit)

		status.Text="Placed "..currentTool..(mirrored and " + copy on opposite side of river." or ".")
	end
end)

plugin.Deactivation:Connect(function() currentTool=nil end)
plugin.Unloading:Connect(function() currentTool=nil end)
settings(); mapsFolder()

print("[RTS MAP BUILDER] v9.0 READY • V9 map audit + expansion compatibility metadata")
