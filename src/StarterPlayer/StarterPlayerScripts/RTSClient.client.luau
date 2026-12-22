-- StarterPlayer > StarterPlayerScripts > RTSClient
-- Medieval RTS v9.0.1 client - PERFORMANCE FIX: cached fog/minimap/map data + reduced UI churn.
-- Uses the NORMAL ROBLOX CAMERA. RMB input is captured before camera-lock so move orders are reliable.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() camera=workspace.CurrentCamera end)

local function rtsUIIsActive()
	local state = player:GetAttribute("RTS_UIState")
	local matchPhase = player:GetAttribute("RTS_MatchPhase")
	if matchPhase and matchPhase ~= "Playing" then return false end
	-- If UIManager is not installed yet, keep the RTS playable for backwards compatibility.
	return state == nil or state == "InGame"
end

local RTS = ReplicatedStorage:WaitForChild("RTS")
local Constants = require(RTS:WaitForChild("Constants"))
local GateLayout = require(RTS:WaitForChild("RTSGateLayout"))
local Events = RTS:WaitForChild("Events")
local BuildRequested = Events:WaitForChild("BuildRequested")
local CommandRequested = Events:WaitForChild("CommandRequested")
local TrainRequested = Events:WaitForChild("TrainRequested")
local StateUpdate = Events:WaitForChild("StateUpdate")
local GameMessage = Events:WaitForChild("GameMessage")

-- V9 expansion namespace. Keeping new UI objects/functions under one table avoids
-- pushing this already-large LocalScript toward Luau's 200-active-local limit.
local V9 = {}
V9.Theme90=require(RTS:WaitForChild("RTSInterfaceTheme90")).C
V9.UI38=require(RTS:WaitForChild("IronvaleUI"))
V9.Covenants=require(RTS:WaitForChild("RTSCovenantRules"))
function V9.covenantId()return V9.PerkStatus and V9.PerkStatus.Chosen and V9.PerkStatus.Chosen[1]end
function V9.recruitQuote(kind)
 local q=V9.Covenants.unit(Constants,V9.covenantId(),kind);local d=Constants.Units[kind]
 local swift=RTS:GetAttribute("RTS_TrainTimeMultiplier") -- Swiftplay: server trains at this rate
 if q and swift and(q.TrainTime or 0)>0 then q.TrainTime=math.max(1,math.floor(q.TrainTime*swift*10+.5)/10)end
 if q and d then
  q=require(RTS.RTSResearchRules78).preview(Constants,function(id)return V9.Secrets and V9.Secrets["RTS_Upgrade_"..id]==true end,kind,q)
 end
 return q
end
V9.TerrainPlacement=require(RTS:WaitForChild("RTSFortificationPlacement"))
V9.Placement130=require(RTS:WaitForChild("RTSPlacementGeometry130"))
V9.ConstructionTrees=require(RTS:WaitForChild("RTSConstructionTrees156"))
V9.PlacementIntent144=require(RTS:WaitForChild("RTSPlacementIntent144")).new()
V9.WorldInput139=require(RTS:WaitForChild("RTSWorldInput139"))
-- Mouse location uses device-safe viewport coordinates; InputObject.Position already accounts for the GUI inset.
function V9.guiMouseLocation() return UserInputService:GetMouseLocation()+game:GetService("GuiService"):GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets).Min end
V9.Secrets = {}
V9.SelectionTools101=require(RTS.RTSSelectionTools101)
V9.Visual = require(RTS:WaitForChild("RTSVisualWorld")).new(RTS)
V9.Icons = require(RTS:WaitForChild("RTSModelIcons")).new(RTS)
BuildRequested = V9.Visual:wrap(BuildRequested)
CommandRequested = V9.Visual:wrap(CommandRequested)
CommandRequested=require(RTS.RTSCommandFeedback101).new({Events=Events,Command=CommandRequested,Active=rtsUIIsActive})
TrainRequested = V9.Visual:wrap(TrainRequested)
V9.UpgradeRequested = V9.Visual:wrap(Events:WaitForChild("UpgradeRequested"))
V9.GarrisonRequested = V9.Visual:wrap(Events:WaitForChild("GarrisonRequested"))
V9.KingPerkRequested = Events:WaitForChild("KingPerkRequested")
V9.ProductionQueueRequested = V9.Visual:wrap(Events:WaitForChild("ProductionQueueRequested"))
V9.AvatarSpeedRequested = Events:WaitForChild("AvatarSpeedRequested")
V9.CommandMode = nil
V9.PatrolPointA = nil
V9.GoldBreakdown = nil
V9.Visibility = setmetatable({}, { __mode = "k" })
V9.MapBounds = nil
V9.MinimapTimer = 0
V9.FogTimer = 0

-- Performance caches.
-- The original v9 client repeatedly walked the entire map hierarchy and
-- recreated minimap GUI objects several times per second. That becomes very
-- noticeable when combat adds projectiles, health replication and movement.
V9.MapCastles = nil
V9.MapWaterParts = nil
V9.VisualPartCache = setmetatable({}, { __mode = "k" })
V9.MinimapDotCache = {}
V9.LastContextBuilding = nil
V9.LastContextSignature = nil

V9.Performance = {
	-- Minimum update intervals. Constants may request slower updates, but not faster.
	FogInterval = 0.40,
	MinimapInterval = 0.25,
	ContextInterval = 0.50,
}

local map = workspace:WaitForChild("RTSMap")
local farmSpots = map:FindFirstChild("FarmSpots")
local unitsFolder = workspace:WaitForChild("RTSUnits", 10)
local buildingsFolder = workspace:WaitForChild("RTSBuildings", 10)

-- The server replaces Workspace.RTSMap after map voting. Older clients kept references
-- to the destroyed lobby map, which is why Farm placement stopped working.
local mapGeneration = 0

local function bindLiveMap(newMap)
	if not newMap or not newMap:IsDescendantOf(workspace) then return end
	map = newMap
 V9.PlacementIntent144:bind(newMap)
	farmSpots = newMap:FindFirstChild("FarmSpots") or newMap:WaitForChild("FarmSpots", 5)
	V9.MapBounds = nil
	V9.MapCastles = nil
	V9.MapWaterParts = nil
	V9.VisualPartCache = setmetatable({}, { __mode = "k" })

	-- Existing minimap objects belong to the previous live map.
	for object, dot in pairs(V9.MinimapDotCache or {}) do
		if dot and dot.Parent then dot:Destroy() end
		V9.MinimapDotCache[object] = nil
	end

	mapGeneration += 1
	print(string.format(
		"[RTS CLIENT] Bound live map #%d: %s • FarmSpots=%s",
		mapGeneration,
		tostring(newMap:GetAttribute("RTS_MapName") or newMap.Name),
		tostring(farmSpots ~= nil)
		))
end

bindLiveMap(map)

workspace.ChildAdded:Connect(function(child)
	if child.Name == "RTSMap" then
		task.defer(function()
			bindLiveMap(child)
		end)
	end
end)

local character, humanoid, humanoidRootPart
local function bindCharacter(newCharacter)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	humanoidRootPart = character:WaitForChild("HumanoidRootPart")
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = humanoid
end
bindCharacter(player.Character or player.CharacterAdded:Wait())
player.CharacterAdded:Connect(bindCharacter)

-- =========================================================
-- STATE
-- =========================================================

local gamePhase = "Playing"
local playerSlot = tonumber(player:GetAttribute("RTS_PlayerSlot")) or 0
local teamId = tonumber(player:GetAttribute("RTS_TeamId")) or 0
local gameMode = player:GetAttribute("RTS_GameMode") or "1v1"
local gold = Constants.Economy.StartingGold
local goldIncome = Constants.Castle.GoldIncome or 0
local incomeInterval = Constants.Economy.IncomeInterval
local capacity = {
	Build = { Current = 0, Cap = Constants.Capacity.BaseBuild + (Constants.Castle.BuildCapacityBonus or 0) },
	Units = { Current = 0, Cap = Constants.Capacity.BaseHousing + (Constants.Castle.HousingBonus or 0) },
}

local selectedUnits = {}
local selectedBuilding = nil
local controlGroups = { {}, {}, {}, {}, {}, {}, {}, {}, {} }

-- left drag selection
local leftDownPos = nil
local isLeftDragging = false
local dragThreshold = 8
local lastClickAt = 0
local lastClickedUnitType = nil

-- right mouse: quick click = RTS command, drag = normal Roblox camera
local rightHeld = false
local rightPressedAt = 0
local rightDragDistance = 0
local rightLastPointer = nil
local rightSnapshotTarget = nil
local rightSnapshotPosition = nil
-- Capture the world position on RMB DOWN, before Roblox's camera can lock/warp the cursor.
-- A short, mostly-stationary RMB press becomes an RTS command; a drag remains normal camera control.
local QUICK_RMB_MAX_HOLD = 0.45
local QUICK_RMB_MAX_DRAG = 10

-- build placement
local buildMode = nil
local activeBuilder = nil
local buildGhost = nil
local buildRotation = 0
local placementValid = false
local placementTarget = nil
local currentFarmSpot = nil
local spotMarkers = {}

-- Preview walls shown while placing Wall Towers.
local wallTowerPreviews = {}

-- Attack-range preview for selected defensive towers.
local activeRangeIndicator = nil
local activeRangeIndicatorBuilding = nil

local VALID_COLOR = Color3.fromRGB(80, 225, 105)
local INVALID_COLOR = Color3.fromRGB(230, 70, 65)

-- =========================================================
-- HELPERS
-- =========================================================

local function addCorner(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = object
	return corner
end

local function addStroke(object, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = V9.Theme90.Highlight
	stroke.Transparency = transparency or 0.35
	stroke.Thickness = 1
	stroke.Parent = object
	return stroke
end

local function formatNumber(value)
	value = tonumber(value) or 0
	if math.abs(value - math.floor(value + 0.0001)) < 0.001 then return tostring(math.floor(value + 0.0001)) end
	return string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
end

local function getRTSObject(target)
	-- Prefer the highest RTS ancestor. This makes every part of a multipart Castle/building
	-- select the whole model instead of only whichever child happens to carry attributes.
	local current = target
	local found = nil
	while current and current ~= workspace do
		if current:GetAttribute("RTS_ObjectType") then found = current end
		current = current.Parent
	end
	return found
end

local function objectPosition(object)
	if not object then return nil end
	if object:IsA("Model") then return object:GetPivot().Position end
	if object:IsA("BasePart") then return object.Position end
	return nil
end

function V9.getMapCastles()
	if V9.MapCastles and os.clock() - (V9.CastleCacheAt or 0) < 0.5 then
		return V9.MapCastles
	end
	V9.CastleCacheAt = os.clock()

	local result = {}
	if map and map.Parent then
		for _, candidate in ipairs(map:GetDescendants()) do
			if candidate:IsA("Model")
				and candidate:GetAttribute("RTS_BuildingType") == "Castle" then
				table.insert(result, candidate)
			end
		end
	end

 -- Castles may arrive before the streamed map's Static folder.
 -- The visual layer temporarily parents those replicas in RTSBuildings.
 local known={};for _,c in result do known[c]=true end
 local replicas=workspace:FindFirstChild("RTSBuildings")
 for _,candidate in replicas and replicas:GetChildren()or{}do
  if candidate:IsA("Model")and candidate:GetAttribute("RTS_BuildingType")=="Castle"and not known[candidate]then table.insert(result,candidate)end
 end
	V9.MapCastles = result
	return result
end

function V9.getMapWaterParts()
	if V9.MapWaterParts then
		return V9.MapWaterParts
	end

	local result = {}
	if map and map.Parent then
		for _, candidate in ipairs(map:GetDescendants()) do
			if candidate:IsA("BasePart")
				and candidate:GetAttribute("RTS_MapObjectType") == "Water" then
				table.insert(result, candidate)
			end
		end
	end

	V9.MapWaterParts = result
	return result
end

function V9.getVisualParts(object)
	local cached = V9.VisualPartCache[object]
	if cached then
		return cached
	end

	local parts = {}
	if object and object.Parent then
		for _, descendant in ipairs(object:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
			end
		end
	end

	V9.VisualPartCache[object] = parts
	return parts
end


local function localPlayerSlot()
	return tonumber(player:GetAttribute("RTS_PlayerSlot")) or playerSlot or 0
end

local function localTeamId()
	return tonumber(player:GetAttribute("RTS_TeamId")) or teamId or 0
end

local function isOwned(object)
	if not object then return false end
	local owner = tonumber(object:GetAttribute("RTS_OwnerUserId")) or 0
	if owner ~= 0 then return owner == player.UserId end
	return object:GetAttribute("RTS_BuildingType") == "Castle"
		and tonumber(object:GetAttribute("RTS_PlayerSlot")) == localPlayerSlot()
end

local function isFriendly(object)
	return object and localTeamId() > 0 and tonumber(object:GetAttribute("RTS_TeamId")) == localTeamId()
end

local function isEnemy(object)
	local t = tonumber(object and object:GetAttribute("RTS_TeamId")) or 0
	return localTeamId() > 0 and t > 0 and t ~= localTeamId()
end

local function allOwnedUnits()
	local result = {}
	if not unitsFolder then return result end
	for _, u in ipairs(unitsFolder:GetChildren()) do
		if u:IsA("Model")
			and u:GetAttribute("RTS_ObjectType") == "Unit"
			and u:GetAttribute("RTS_Garrisoned") ~= true
   and u:GetAttribute("RTS_OutpostGuard")~=true
			and isOwned(u) then
			table.insert(result, u)
		end
	end
	return result
end

local function getSelectedBuilder()
	for _, u in ipairs(selectedUnits) do
		if u.Parent and require(RTS.RTSWorkerRules).isWorker(u:GetAttribute("RTS_UnitType")) and isOwned(u) then return u end
	end
	return nil
end

local function builderCloseEnough(builder, position)
	local p = objectPosition(builder)
	if not p then return false end
	return (Vector3.new(p.X,0,p.Z) - Vector3.new(position.X,0,position.Z)).Magnitude <= Constants.Building.BuildRange
end

local function pointInsideWater(position)
	if not map or not map.Parent then return false end

	for _, object in ipairs(V9.getMapWaterParts()) do
		if object and object.Parent then
			local p = object.CFrame:PointToObjectSpace(position)
			if math.abs(p.X) <= object.Size.X / 2
				and math.abs(p.Z) <= object.Size.Z / 2 then
				return true
			end
		end
	end

	return false
end

-- Gameplay placement follows the exact surface hit; no world-grid rounding.

local function productionList(building)
	if not building then return nil end
	local t = building:GetAttribute("RTS_BuildingType")
	if t == "Castle" then return Constants.Castle.Trains end
	local def = Constants.Buildings[t]
	return def and def.Trains or nil
end

local function displayBuildingName(t,building)
	local def = Constants.Buildings[t]
	if def then return def.DisplayName or t end
	if t == "Castle" then return(building and building:GetAttribute("RTS_DisplayName76"))or Constants.Castle.DisplayName end
	return t or "Building"
end


function V9.countCompletedOwnedBuilding(buildingType)
	local count = 0
	if buildingsFolder then
		for _, building in ipairs(buildingsFolder:GetChildren()) do
			if building:IsA("Model")
				and building.Parent
				and building:GetAttribute("RTS_BuildingType") == buildingType
				and building:GetAttribute("RTS_UnderConstruction") ~= true
				and isOwned(building) then
				count += 1
			end
		end
	end
	return count
end

function V9.hasRequiredBuilding(def)
	return not def or not def.RequiresBuilding or V9.countCompletedOwnedBuilding(def.RequiresBuilding) > 0
end

function V9.isShiftDown()
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end

function V9.isControlDown()
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
end

function V9.commandName(base)
	if V9.QOL115 and V9.QOL115:insertNext()then return "Next"..base end
 return V9.isShiftDown() and ("Queue" .. base) or base
end

function V9.kingAuraRadius()
	return V9.PerkStatus and V9.PerkStatus.Radius or Constants.King.AuraRadius
end

function V9.getBuildingVision(building)
 local authoritative=building:GetAttribute("RTS_VisionRadius");if authoritative then return authoritative end
	local t = building:GetAttribute("RTS_BuildingType")
	if t == "Castle" then return Constants.Castle.VisionRadius or 70 end
	local def = Constants.Buildings[t]
	return def and def.VisionRadius or (Constants.FogOfWar and Constants.FogOfWar.DefaultBuildingVision) or 38
end

function V9.getUnitVision(unit)
	local def = Constants.Units[unit:GetAttribute("RTS_UnitType")]
	return def and def.VisionRadius or (Constants.FogOfWar and Constants.FogOfWar.DefaultUnitVision) or 34
end

-- =========================================================
-- UI
-- =========================================================

local gui = Instance.new("ScreenGui")
gui.Name = "RTSGuiV9"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Enabled = rtsUIIsActive()
gui.Parent = player:WaitForChild("PlayerGui")

local topBar = Instance.new("Frame")
topBar.Size = UDim2.fromOffset(790, 42)
topBar.Position = UDim2.new(0.5, -395, 0, 8)
topBar.BackgroundColor3 = V9.Theme90.Panel
topBar.BackgroundTransparency = 0.04
topBar.BorderSizePixel = 0
topBar.Parent = gui
addCorner(topBar, 6); addStroke(topBar, 0.15)

local function makeTopLabel(name, x, width)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.fromOffset(width, 42)
	label.Position = UDim2.fromOffset(x, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = V9.Theme90.Text
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 14
	label.Parent = topBar
	return label
end

local goldLabel = makeTopLabel("Gold", 5, 210)
local buildCapLabel = makeTopLabel("BuildCapacity", 215, 190)
local housingLabel = makeTopLabel("Housing", 405, 180)
local playerInfoLabel = makeTopLabel("PlayerInfo", 585, 200)

-- =========================================================
-- PLAYER CHARACTER MOVEMENT SPEED MENU
-- =========================================================
-- This changes only the player's normal Roblox avatar speed.
-- RTS troop speeds are not changed.

local speedButton = Instance.new("TextButton")
speedButton.Name = "CharacterSpeedButton"
speedButton.Size = UDim2.fromOffset(148, 42)
speedButton.Position = UDim2.new(1, -156, 0, 8)
speedButton.BackgroundColor3 = Color3.fromRGB(35, 38, 44)
speedButton.BackgroundTransparency = 0.08
speedButton.BorderSizePixel = 0
speedButton.Text = "CHARACTER SPEED"
speedButton.TextColor3 = Color3.fromRGB(245, 245, 245)
speedButton.Font = Enum.Font.FredokaOne
speedButton.TextSize = 12
speedButton.AutoButtonColor = true
speedButton.Parent = gui
addCorner(speedButton, 6)
addStroke(speedButton, 0.35)

local speedMenu = Instance.new("Frame")
speedMenu.Name = "CharacterSpeedMenu"
speedMenu.Size = UDim2.fromOffset(270, 230)
speedMenu.Position = UDim2.new(1, -278, 0, 58)
speedMenu.BackgroundColor3 = Color3.fromRGB(31, 34, 40)
speedMenu.BackgroundTransparency = 0.06
speedMenu.BorderSizePixel = 0
speedMenu.Visible = false
speedMenu.Active = true
speedMenu.ZIndex = 120
speedMenu.Parent = gui
addCorner(speedMenu, 9)
addStroke(speedMenu, 0.25)

local speedTitle = Instance.new("TextLabel")
speedTitle.Size = UDim2.new(1, -52, 0, 34)
speedTitle.Position = UDim2.fromOffset(14, 8)
speedTitle.BackgroundTransparency = 1
speedTitle.Text = "CHARACTER MOVEMENT"
speedTitle.TextColor3 = Color3.fromRGB(250, 250, 250)
speedTitle.TextXAlignment = Enum.TextXAlignment.Left
speedTitle.Font = Enum.Font.FredokaOne
speedTitle.TextSize = 15
speedTitle.ZIndex = 121
speedTitle.Parent = speedMenu

local speedClose = Instance.new("TextButton")
speedClose.Size = UDim2.fromOffset(34, 34)
speedClose.Position = UDim2.new(1, -42, 0, 6)
speedClose.BackgroundTransparency = 1
speedClose.Text = "×"
speedClose.TextColor3 = Color3.fromRGB(245, 245, 245)
speedClose.Font = Enum.Font.FredokaOne
speedClose.TextSize = 25
speedClose.ZIndex = 122
speedClose.Parent = speedMenu

local speedCurrent = Instance.new("TextLabel")
speedCurrent.Size = UDim2.new(1, -28, 0, 38)
speedCurrent.Position = UDim2.fromOffset(14, 47)
speedCurrent.BackgroundColor3 = Color3.fromRGB(43, 47, 55)
speedCurrent.BorderSizePixel = 0
speedCurrent.TextColor3 = Color3.fromRGB(255, 218, 105)
speedCurrent.Font = Enum.Font.FredokaOne
speedCurrent.TextSize = 18
speedCurrent.ZIndex = 121
speedCurrent.Parent = speedMenu
addCorner(speedCurrent, 6)

local speedHint = Instance.new("TextLabel")
speedHint.Size = UDim2.new(1, -28, 0, 32)
speedHint.Position = UDim2.fromOffset(14, 89)
speedHint.BackgroundTransparency = 1
speedHint.Text = "Changes your avatar only — not RTS units"
speedHint.TextColor3 = Color3.fromRGB(175, 180, 190)
speedHint.Font = Enum.Font.BuilderSansMedium
speedHint.TextSize = 11
speedHint.TextWrapped = true
speedHint.ZIndex = 121
speedHint.Parent = speedMenu

local speedMinus = Instance.new("TextButton")
speedMinus.Size = UDim2.fromOffset(58, 38)
speedMinus.Position = UDim2.fromOffset(14, 126)
speedMinus.BackgroundColor3 = Color3.fromRGB(52, 57, 66)
speedMinus.BorderSizePixel = 0
speedMinus.Text = "−"
speedMinus.TextColor3 = Color3.fromRGB(245, 245, 245)
speedMinus.Font = Enum.Font.FredokaOne
speedMinus.TextSize = 22
speedMinus.ZIndex = 121
speedMinus.Parent = speedMenu
addCorner(speedMinus, 6)

local speedPlus = Instance.new("TextButton")
speedPlus.Size = UDim2.fromOffset(58, 38)
speedPlus.Position = UDim2.new(1, -72, 0, 126)
speedPlus.BackgroundColor3 = Color3.fromRGB(52, 57, 66)
speedPlus.BorderSizePixel = 0
speedPlus.Text = "+"
speedPlus.TextColor3 = Color3.fromRGB(245, 245, 245)
speedPlus.Font = Enum.Font.FredokaOne
speedPlus.TextSize = 20
speedPlus.ZIndex = 121
speedPlus.Parent = speedMenu
addCorner(speedPlus, 6)

local normalSpeed = Instance.new("TextButton")
normalSpeed.Size = UDim2.new(1, -156, 0, 38)
normalSpeed.Position = UDim2.fromOffset(78, 126)
normalSpeed.BackgroundColor3 = Color3.fromRGB(60, 103, 76)
normalSpeed.BorderSizePixel = 0
normalSpeed.Text = "NORMAL 16"
normalSpeed.TextColor3 = Color3.fromRGB(245, 245, 245)
normalSpeed.Font = Enum.Font.FredokaOne
normalSpeed.TextSize = 12
normalSpeed.ZIndex = 121
normalSpeed.Parent = speedMenu
addCorner(normalSpeed, 6)

local speedPresetFrame = Instance.new("Frame")
speedPresetFrame.Size = UDim2.new(1, -28, 0, 42)
speedPresetFrame.Position = UDim2.fromOffset(14, 174)
speedPresetFrame.BackgroundTransparency = 1
speedPresetFrame.ZIndex = 121
speedPresetFrame.Parent = speedMenu

local speedPresetLayout = Instance.new("UIListLayout")
speedPresetLayout.FillDirection = Enum.FillDirection.Horizontal
speedPresetLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
speedPresetLayout.Padding = UDim.new(0, 6)
speedPresetLayout.Parent = speedPresetFrame

local function makeSpeedPreset(text, value)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(74, 38)
	button.BackgroundColor3 = V9.Theme90.Raised
	button.BorderSizePixel = 0
	button.Text = text
	button.TextColor3 = V9.Theme90.Text
	button.Font = Enum.Font.FredokaOne
	button.TextSize = 11
	button.ZIndex = 122
	button.Parent = speedPresetFrame
	addCorner(button, 6)
	button.Activated:Connect(function()
		local remote = Events:FindFirstChild("AvatarSpeedRequested")
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer(value)
		else
			warn("[RTS] AvatarSpeedRequested RemoteEvent is missing. Check RTSServer v9.0.")
		end
	end)
	return button
end

makeSpeedPreset("SLOW 10", 10)
makeSpeedPreset("FAST 48", 48)
makeSpeedPreset("MAX "..Constants.Avatar.MaxWalkSpeed, Constants.Avatar.MaxWalkSpeed)

local function currentAvatarSpeed()
	return tonumber(player:GetAttribute("RTS_AvatarWalkSpeed"))
		or (Constants.Avatar and Constants.Avatar.DefaultWalkSpeed)
		or 16
end

local function refreshSpeedMenu()
	local value = currentAvatarSpeed()
	speedCurrent.Text = string.format("CURRENT SPEED: %d studs/s", value)
end

local function requestAvatarSpeed(value)
	local remote = Events:FindFirstChild("AvatarSpeedRequested")
	if not remote or not remote:IsA("RemoteEvent") then
		warn("[RTS] AvatarSpeedRequested RemoteEvent is missing. Check RTSServer v9.0.")
		return
	end

	local minSpeed = (Constants.Avatar and Constants.Avatar.MinWalkSpeed) or 8
	local maxSpeed = (Constants.Avatar and Constants.Avatar.MaxWalkSpeed) or 30
	remote:FireServer(math.clamp(value, minSpeed, maxSpeed))
end

speedButton.Activated:Connect(function()
	speedMenu.Visible = not speedMenu.Visible
	refreshSpeedMenu()
end)

speedClose.Activated:Connect(function()
	speedMenu.Visible = false
end)

speedMinus.Activated:Connect(function()
	requestAvatarSpeed(currentAvatarSpeed() - ((Constants.Avatar and Constants.Avatar.Step) or 2))
end)

speedPlus.Activated:Connect(function()
	requestAvatarSpeed(currentAvatarSpeed() + ((Constants.Avatar and Constants.Avatar.Step) or 2))
end)

normalSpeed.Activated:Connect(function()
	requestAvatarSpeed((Constants.Avatar and Constants.Avatar.DefaultWalkSpeed) or 16)
end)

player:GetAttributeChangedSignal("RTS_AvatarWalkSpeed"):Connect(refreshSpeedMenu)
task.defer(refreshSpeedMenu)


-- Compact bottom-left HUD, closer to the reference screenshots.
-- There is deliberately NO full-width bottom bar anymore.
local bottomBar = Instance.new("Frame")
bottomBar.Name = "BottomLeftHUD"
bottomBar.Size = UDim2.fromOffset(640, 168)
bottomBar.Position = UDim2.new(0, 14, 1, -182)
bottomBar.BackgroundTransparency = 1
bottomBar.BorderSizePixel = 0
bottomBar.Parent = gui

local selectionFrame = Instance.new("Frame")
selectionFrame.Name = "SelectionPanel"
selectionFrame.Size = UDim2.fromOffset(220, 150)
selectionFrame.Position = UDim2.fromOffset(0, 0)
selectionFrame.BackgroundColor3 = V9.Theme90.Panel
selectionFrame.BackgroundTransparency = 0.15
selectionFrame.BorderSizePixel = 0
selectionFrame.Visible = false
selectionFrame.Parent = bottomBar
addCorner(selectionFrame, 8)
addStroke(selectionFrame, 0.5)

local selectionLabel = Instance.new("TextLabel")
selectionLabel.Size = UDim2.new(1, -18, 1, -18)
selectionLabel.Position = UDim2.fromOffset(9, 9)
selectionLabel.BackgroundTransparency = 1
selectionLabel.TextColor3 = Color3.fromRGB(245, 245, 245)
selectionLabel.TextXAlignment = Enum.TextXAlignment.Left
selectionLabel.TextYAlignment = Enum.TextYAlignment.Top
selectionLabel.TextWrapped = true
selectionLabel.Font = Enum.Font.BuilderSansMedium
selectionLabel.TextSize = 13
selectionLabel.Text = ""
selectionLabel.Parent = selectionFrame

local actionArea = Instance.new("Frame")
actionArea.Name = "BuilderActions"
actionArea.Size = UDim2.fromOffset(405, 150)
actionArea.Position = UDim2.fromOffset(232, 0)
actionArea.BackgroundTransparency = 1
actionArea.Parent = bottomBar

local buildPanel = Instance.new("ScrollingFrame")
buildPanel.Name = "BuildPanel"
buildPanel.Size = UDim2.fromScale(1, 1)
buildPanel.CanvasSize = UDim2.new(0, 0, 0, 0)
buildPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
buildPanel.ScrollBarThickness = 4
buildPanel.BackgroundColor3 = V9.Theme90.Panel
buildPanel.BackgroundTransparency = 0.16
buildPanel.BorderSizePixel = 0
buildPanel.Visible = false
buildPanel.Parent = actionArea
addCorner(buildPanel, 8)
addStroke(buildPanel, 0.55)

local buildGrid = Instance.new("UIGridLayout")
buildGrid.CellSize = UDim2.fromOffset(126, 66)
buildGrid.CellPadding = UDim2.fromOffset(7, 7)
buildGrid.SortOrder = Enum.SortOrder.LayoutOrder
buildGrid.Parent = buildPanel

-- Kept as a hidden compatibility object; production buttons now float over the building.
local trainPanel = Instance.new("ScrollingFrame")
trainPanel.Name = "TrainPanel"
trainPanel.Size = UDim2.fromScale(1,1)
trainPanel.BackgroundTransparency = 1
trainPanel.BorderSizePixel = 0
trainPanel.Visible = false
trainPanel.Parent = actionArea

local trainGrid = Instance.new("UIGridLayout")
trainGrid.CellSize = UDim2.fromOffset(126, 66)
trainGrid.CellPadding = UDim2.fromOffset(7, 7)
trainGrid.SortOrder = Enum.SortOrder.LayoutOrder
trainGrid.Parent = trainPanel

-- Floating production menu. This is a normal ScreenGui Frame that is projected
-- over the selected building every frame. Unlike a BillboardGui, its buttons are
-- reliably clickable while still LOOKING like it floats above the castle.
local floatingTargetBuilding = nil

local floatingTrainGui = Instance.new("Frame")
floatingTrainGui.Name = "RTSFloatingProductionMenu"
floatingTrainGui.AnchorPoint = Vector2.new(0.5, 1)
floatingTrainGui.Size = UDim2.fromOffset(380, 278)
floatingTrainGui.Position = UDim2.fromOffset(-1000, -1000)
floatingTrainGui.BackgroundColor3 = V9.Theme90.Panel
floatingTrainGui.BackgroundTransparency = 0.18
floatingTrainGui.BorderSizePixel = 0
floatingTrainGui.Visible = false
floatingTrainGui.Active = true
floatingTrainGui.ZIndex = 100
floatingTrainGui.Parent = gui
addCorner(floatingTrainGui, 9)
addStroke(floatingTrainGui, 0.38)

local floatingTrainTitle = Instance.new("TextLabel")
floatingTrainTitle.Size = UDim2.new(1, -48, 0, 34)
floatingTrainTitle.Position = UDim2.fromOffset(12, 5)
floatingTrainTitle.BackgroundTransparency = 1
floatingTrainTitle.Text = "Castle"
floatingTrainTitle.TextColor3 = Color3.fromRGB(250, 250, 250)
floatingTrainTitle.TextXAlignment = Enum.TextXAlignment.Left
floatingTrainTitle.Font = Enum.Font.FredokaOne
floatingTrainTitle.TextSize = 18
floatingTrainTitle.ZIndex = 101
floatingTrainTitle.Parent = floatingTrainGui

local floatingTrainClose = Instance.new("TextButton")
floatingTrainClose.Size = UDim2.fromOffset(34, 34)
floatingTrainClose.Position = UDim2.new(1, -39, 0, 5)
floatingTrainClose.BackgroundTransparency = 1
floatingTrainClose.Text = "×"
floatingTrainClose.TextColor3 = Color3.fromRGB(250,250,250)
floatingTrainClose.TextSize = 28
floatingTrainClose.Font = Enum.Font.FredokaOne
floatingTrainClose.AutoButtonColor = true
floatingTrainClose.Active = true
floatingTrainClose.ZIndex = 102
floatingTrainClose.Parent = floatingTrainGui

local floatingTrainButtons = Instance.new("ScrollingFrame")
floatingTrainButtons.Size = UDim2.new(1, -20, 0, 158)
floatingTrainButtons.Position = UDim2.fromOffset(10, 42)
floatingTrainButtons.BackgroundTransparency = 1
floatingTrainButtons.Active = true
floatingTrainButtons.BorderSizePixel=0
floatingTrainButtons.ScrollBarThickness=4
floatingTrainButtons.AutomaticCanvasSize=Enum.AutomaticSize.Y
floatingTrainButtons.CanvasSize=UDim2.new()
floatingTrainButtons.ZIndex = 101
floatingTrainButtons.Parent = floatingTrainGui

local floatingTrainGrid = Instance.new("UIGridLayout")
floatingTrainGrid.CellSize = UDim2.fromOffset(108, 70)
floatingTrainGrid.CellPadding = UDim2.fromOffset(7, 7)
floatingTrainGrid.SortOrder = Enum.SortOrder.LayoutOrder
floatingTrainGrid.Parent = floatingTrainButtons


V9.QueueLabel = Instance.new("TextLabel")
V9.QueueLabel.Size = UDim2.new(1,-116,0,34)
V9.QueueLabel.Position = UDim2.fromOffset(12, 205)
V9.QueueLabel.BackgroundColor3 = V9.Theme90.Raised
V9.QueueLabel.BackgroundTransparency = 0.12
V9.QueueLabel.BorderSizePixel = 0
V9.QueueLabel.TextColor3 = V9.Theme90.Text
V9.QueueLabel.Font = Enum.Font.FredokaOne
V9.QueueLabel.TextSize = 11
V9.QueueLabel.Text = "QUEUE: 0"
V9.QueueLabel.ZIndex = 102
V9.QueueLabel.Parent = floatingTrainGui
addCorner(V9.QueueLabel, 5)

V9.CancelQueueButton = Instance.new("TextButton")
V9.CancelQueueButton.Size = UDim2.fromOffset(94,34)
V9.CancelQueueButton.Position = UDim2.new(1,-106,0,205)
V9.CancelQueueButton.BackgroundColor3 = Color3.fromRGB(105,54,52)
V9.CancelQueueButton.BorderSizePixel = 0
V9.CancelQueueButton.Text = "CANCEL LAST"
V9.CancelQueueButton.TextColor3 = Color3.fromRGB(245,245,245)
V9.CancelQueueButton.Font = Enum.Font.FredokaOne
V9.CancelQueueButton.TextSize = 10
V9.CancelQueueButton.ZIndex = 102
V9.CancelQueueButton.Parent = floatingTrainGui
addCorner(V9.CancelQueueButton, 5)

V9.RallyHint = Instance.new("TextLabel")
V9.RallyHint.Size = UDim2.new(1,-20,0,24)
V9.RallyHint.Position = UDim2.fromOffset(10,244)
V9.RallyHint.BackgroundTransparency = 1
V9.RallyHint.Text = "";V9.RallyHint.Visible=false
V9.RallyHint.TextColor3 = V9.Theme90.Muted
V9.RallyHint.Font = Enum.Font.BuilderSansMedium
V9.RallyHint.TextSize = 10
V9.RallyHint.ZIndex = 102
V9.RallyHint.Parent = floatingTrainGui

V9.CancelQueueButton.Activated:Connect(function()
	local building = floatingTargetBuilding or selectedBuilding
	if building and building.Parent and isOwned(building) then
		V9.ProductionQueueRequested:FireServer("CancelLast", building)
	end
end)

function V9.recruitmentState(unitType)
 local def=Constants.Units[unitType]
 if not def then return false,"Unavailable"end
 local producer=floatingTargetBuilding or selectedBuilding
 if producer and producer:GetAttribute("RTS_UnderConstruction")==true then return false,"Finish construction"end
 local unlocked,lockReason=require(RTS.RTSNavyResearch76).unitAllowed(Constants,unitType,function(id)return V9.Secrets["RTS_Upgrade_"..id]==true end)
 if not unlocked then return false,lockReason end
 if not V9.hasRequiredBuilding(def)then
  local required=Constants.Buildings[def.RequiresBuilding]
  return false,"Needs "..(required and required.DisplayName or def.RequiresBuilding)
 end
 for id,perk in Constants.King.Perks do
  if perk.UnlockUnit==unitType and(not V9.PerkStatus or not V9.PerkStatus.Chosen or V9.PerkStatus.Chosen[1]~=id)then return false,perk.Name.." covenant"end
 end
 local allowed,message=require(RTS.RTSArmyRules).allowed(Constants,V9.UnitCounts or{},unitType)
 if not allowed then return false,def.CombatClass=="Siege"and"Siege cap reached"or"Unit cap reached"end
 local quote=V9.recruitQuote(unitType)
 if gold<quote.GoldCost then return false,"Need gold"end
 local housing=def.Housing or 1
 if capacity.Units.Current+housing>capacity.Units.Cap then return false,"Build more housing"end
 return true,string.format("%dG · %ss · %d housing",quote.GoldCost,quote.TrainTime,housing)
end
function V9.refreshQueueFooter()
	local building = floatingTargetBuilding or selectedBuilding
	if not building or not building.Parent then
		V9.QueueLabel.Text = "QUEUE: 0"
		return
	end
	local count = tonumber(building:GetAttribute("RTS_QueueCount")) or 0
	local training = building:GetAttribute("RTS_TrainingType")
	local progress = tonumber(building:GetAttribute("RTS_TrainingProgress"))
	local unitDef=training and Constants.Units[training]
 local name=require(RTS.RTSTransportRules).displayName(Constants,training,building)
 local left=training and(name.." "..math.floor((progress or 0)*100).."%")or"Idle"
 if building:GetAttribute("RTS_ProductionStatus")=="Exit blocked"then left="Exit blocked · recruit ready"end
 V9.QueueLabel.Text=left.." · "..math.max(0,count-(training and 1 or 0)).." waiting"
 local queueKey=building:GetAttribute("RTS_QueueTypes")or"[]"
 local producerQueueKey=tostring(building:GetAttribute("RTS_BuildingType"))..":"..queueKey
 if V9.QueuePreviewKey~=producerQueueKey then
  V9.QueuePreviewKey=producerQueueKey
  for _,x in V9.QueuePreview:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
  local ok,list=pcall(game.HttpService.JSONDecode,game.HttpService,queueKey)
  local grouped={};if ok and typeof(list)=="table"then for _,kind in list do grouped[#grouped+1]=kind end end
  -- Consecutive recruits form compact chips; horizontal scrolling exposes every group.
  local entries={};for _,kind in grouped do
   local last=entries[#entries];if last and last.Kind==kind then last.Count+=1 else entries[#entries+1]={Kind=kind,Count=1}end
  end
  for index,entry in entries do
   local def=Constants.Units[entry.Kind];local chip=Instance.new("TextLabel");chip.Name="Queued_"..index
   chip.Text=(index==1 and"▶ "or"")..(require(RTS.RTSTransportRules).displayName(Constants,entry.Kind,building))..(entry.Count>1 and(" ×"..entry.Count)or"")
   chip.Font=Enum.Font.BuilderSansBold;chip.TextSize=11;chip.TextColor3=V9.Theme90.Accent;chip.BackgroundColor3=V9.Theme90.Raised;chip.BackgroundTransparency=.18;chip.BorderSizePixel=0
   chip.Size=UDim2.fromOffset(110,V9.Mobile and 34 or 22);chip.LayoutOrder=index;chip.ZIndex=104;chip.Parent=V9.QueuePreview
   V9.UI38.surface(chip,true,.18,8)
   V9.attachTooltip(chip,function()return (require(RTS.RTSTransportRules).displayName(Constants,entry.Kind,building)).." ×"..entry.Count.."\nRecruitment stays sequential. Use Cancel to manage the queue; blocked exits wait safely."end)
  end
 end
	V9.CancelQueueButton.Active = count > 0
	V9.CancelQueueButton.AutoButtonColor = count > 0
	V9.CancelQueueButton.BackgroundTransparency = count > 0 and 0 or 0.55
end

V9.QueuePreview=Instance.new("ScrollingFrame");V9.QueuePreview.Name="QueueOrder";V9.QueuePreview.BackgroundTransparency=1;V9.QueuePreview.BorderSizePixel=0;V9.QueuePreview.ScrollBarThickness=2;V9.QueuePreview.ScrollingDirection=Enum.ScrollingDirection.X;V9.QueuePreview.AutomaticCanvasSize=Enum.AutomaticSize.X;V9.QueuePreview.CanvasSize=UDim2.new();V9.QueuePreview.ZIndex=104;V9.QueuePreview.Parent=floatingTrainGui
V9.QueuePreviewLayout=Instance.new("UIListLayout");V9.QueuePreviewLayout.FillDirection=Enum.FillDirection.Horizontal;V9.QueuePreviewLayout.SortOrder=Enum.SortOrder.LayoutOrder;V9.QueuePreviewLayout.Padding=UDim.new(0,4);V9.QueuePreviewLayout.Parent=V9.QueuePreview

local function clearFloatingTrainButtons()
	for _, child in ipairs(floatingTrainButtons:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
end

local function hideFloatingTrainMenu()
 if V9.hideTooltip then V9.hideTooltip()end
	floatingTrainGui.Visible = false
	floatingTargetBuilding = nil
	clearFloatingTrainButtons()
end

floatingTrainClose.Activated:Connect(function()
	hideFloatingTrainMenu()
end)

local function floatingMenuWorldPosition(object)
	if not object or not object.Parent then return nil end
	if object:IsA("Model") then
		local cf, size = object:GetBoundingBox()
		return cf.Position + Vector3.new(0, size.Y / 2 + 3.5, 0)
	elseif object:IsA("BasePart") then
		return object.Position + Vector3.new(0, object.Size.Y / 2 + 3.5, 0)
	end
	return nil
end

local function updateFloatingTrainPosition()
 if not floatingTargetBuilding or not floatingTargetBuilding.Parent then floatingTrainGui.Visible=false;return end
 floatingTrainGui.Size=UDim2.fromScale(1,1)
 floatingTrainGui.Position=UDim2.fromOffset(0,0)
 floatingTrainButtons.Position=UDim2.fromOffset(0,0)
 local queueHeight=V9.Mobile and 44 or 26
 floatingTrainButtons.Size=UDim2.new(1,0,1,-queueHeight-50)
 V9.QueuePreview.Position=UDim2.new(0,0,1,-queueHeight-46);V9.QueuePreview.Size=UDim2.new(1,0,0,queueHeight)
 floatingTrainGrid.CellSize=UDim2.new(gui.AbsoluteSize.X<900 and .5 or 1/3,-6,0,gui.AbsoluteSize.Y<440 and 58 or 68)
 floatingTrainGrid.CellPadding=UDim2.fromOffset(6,6)
 V9.QueueLabel.Position=UDim2.new(0,0,1,-44)
 V9.QueueLabel.Size=UDim2.new(1,-104,0,44)
 V9.CancelQueueButton.Position=UDim2.new(1,-96,1,-44)
 V9.CancelQueueButton.Size=UDim2.fromOffset(96,44)
 floatingTrainGui.Visible=V9.MobileDetails~=true and floatingTargetBuilding:GetAttribute("RTS_UnderConstruction")~=true
end

local buildModeLabel = Instance.new("TextLabel")
buildModeLabel.Name = "BuildPlacementStatus"
buildModeLabel.Size = UDim2.fromOffset(700, 34)
buildModeLabel.Position = UDim2.new(0.5, -350, 0, 58)
buildModeLabel.BackgroundColor3 = V9.Theme90.Panel
buildModeLabel.BackgroundTransparency = 0.1
buildModeLabel.BorderSizePixel = 0
buildModeLabel.TextColor3 = Color3.fromRGB(230, 215, 170)
buildModeLabel.Font = Enum.Font.FredokaOne
buildModeLabel.TextSize = 14
buildModeLabel.Visible = false
buildModeLabel.Parent = gui
addCorner(buildModeLabel, 6)

local messageLabel = Instance.new("TextLabel")
messageLabel.Size = UDim2.fromOffset(720, 70)
messageLabel.Position = UDim2.new(0.5, -360, 0.18, 0)
messageLabel.BackgroundTransparency = 1
messageLabel.Text = ""
messageLabel.TextColor3 = Color3.new(1,1,1)
messageLabel.TextStrokeTransparency = 0.3
messageLabel.Font = Enum.Font.FredokaOne
messageLabel.TextSize = 26
messageLabel.TextWrapped = true
messageLabel.Visible = false
messageLabel.Parent = gui

local helpLabel = Instance.new("TextLabel")
helpLabel.Size = UDim2.new(1, -30, 0, 22)
helpLabel.Position = UDim2.new(0, 15, 1, -24)
helpLabel.BackgroundTransparency = 1
helpLabel.Text = "WASD walk • RMB drag look • wheel zoom • Q attack • P patrol • F follow • Z formation • Backspace stop • Home castle • End army • . Builder"
helpLabel.TextColor3 = Color3.fromRGB(190, 190, 190)
helpLabel.Font = Enum.Font.BuilderSansMedium
helpLabel.TextSize = 11
helpLabel.Parent = gui

local dragBox = Instance.new("Frame")
dragBox.BackgroundColor3 = Color3.fromRGB(95, 175, 235)
dragBox.BackgroundTransparency = 0.82
dragBox.BorderColor3 = Color3.fromRGB(115, 205, 255)
dragBox.BorderSizePixel = 2
dragBox.Visible = false
dragBox.Parent = gui

local function makeActionButton(parent, text, layoutOrder, callback)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(126,66)
	b.BackgroundColor3 = V9.Theme90.Raised
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = V9.Theme90.Text
	b.TextWrapped = true
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 11
	b.LayoutOrder = layoutOrder or 1
	b.Parent = parent
	addCorner(b, 6); addStroke(b, 0.45)
 b.Activated:Connect(function()if (b:GetAttribute("RTS_InfoHoldUntil101")or 0)>os.clock()then return end;callback()end)
 return b
end

local function refreshTopBar()
	goldLabel.Text = V9.Mobile and tostring(math.floor(gold)) or string.format("%d  +%.0f/min", math.floor(gold), (goldIncome or 0)*60/math.max(1,incomeInterval))
	buildCapLabel.Text = (V9.Mobile and "" or "Build ") .. formatNumber(capacity.Build.Current) .. "/" .. formatNumber(capacity.Build.Cap)
	housingLabel.Text = formatNumber(capacity.Units.Current) .. "/" .. formatNumber(capacity.Units.Cap) .. (V9.Mobile and "" or " troops")
	playerInfoLabel.Text = string.format("%s • P%d • Team %d", require(RTS.RTSMatchModes86).label(gameMode), playerSlot, teamId)
end
refreshTopBar()

local function showMessage(kind,text)
 local now=os.clock();local key=tostring(kind)..":"..tostring(text)
 if V9.MessageKey81==key and now-(V9.MessageAt81 or 0)<1.1 then return end
 if now<(V9.MessagePriorityUntil81 or 0)and kind~="VICTORY"and kind~="DEFEAT"then return end
 V9.MessageKey81=key;V9.MessageAt81=now
 if kind=="VICTORY"or kind=="DEFEAT"then V9.MessagePriorityUntil81=now+4 end
 if V9.Visual and V9.Visual.Audio then
  local lower=tostring(text):lower()
  if lower:find("completed",1,true)then V9.Visual.Audio:play("Research")
  elseif lower:find("cannot",1,true)or lower:find("blocked",1,true)or lower:find("not enough",1,true)then V9.Visual.Audio:play("Invalid")end
 end
 V9.MessageRevision=(V9.MessageRevision or 0)+1
 local revision=V9.MessageRevision
 messageLabel.Text=text
 messageLabel.TextColor3=kind=="VICTORY"and V9.Theme90.Green or(kind=="DEFEAT"and V9.Theme90.Red or V9.Theme90.Text)
 messageLabel.Visible=true
 task.delay((kind=="VICTORY"or kind=="DEFEAT")and 4 or 3.2,function()
  if V9.MessageRevision==revision then messageLabel.Visible=false end
 end)
end

CommandRequested:attach(gui,showMessage)

local destroyAttackRangeIndicator

-- =========================================================
-- V9 QOL UI
-- =========================================================

V9.Tooltip = Instance.new("Frame")
V9.Tooltip.Name = "RTSTooltip"
V9.Tooltip.Size = UDim2.fromOffset(280, 130)
V9.Tooltip.BackgroundColor3 = V9.Theme90.Panel
V9.Tooltip.BackgroundTransparency = 0.04
V9.Tooltip.BorderSizePixel = 0
V9.Tooltip.Visible = false
V9.Tooltip.ZIndex = 500
V9.Tooltip.Parent = gui
addCorner(V9.Tooltip, 7)
addStroke(V9.Tooltip, 0.28)

V9.TooltipText = Instance.new("TextLabel")
V9.TooltipText.Size = UDim2.new(1, -18, 1, -16)
V9.TooltipText.Position = UDim2.fromOffset(9, 8)
V9.TooltipText.BackgroundTransparency = 1
V9.TooltipText.TextColor3 = V9.Theme90.Text
V9.TooltipText.TextXAlignment = Enum.TextXAlignment.Left
V9.TooltipText.TextYAlignment = Enum.TextYAlignment.Top
V9.TooltipText.TextWrapped = true
V9.TooltipText.Font = Enum.Font.BuilderSansMedium
V9.TooltipText.TextSize = 12
V9.TooltipText.ZIndex = 501
V9.TooltipText.Parent = V9.Tooltip

function V9.showTooltip(content)
	local value = typeof(content) == "function" and content() or content
	if not value or value == "" then return end
	V9.TooltipText.Text = tostring(value)
	local width=math.min(340,gui.AbsoluteSize.X-20)
	local bounds=game:GetService("TextService"):GetTextSize(tostring(value),V9.TooltipText.TextSize,V9.TooltipText.Font,Vector2.new(width-18,1000))
	local height=math.min(bounds.Y+24,gui.AbsoluteSize.Y-24)
	V9.Tooltip.Size=UDim2.fromOffset(width,height)
	local pointer=V9.TouchTooltipAt101 or V9.guiMouseLocation()
 V9.Tooltip.Position=UDim2.fromOffset(math.max(8,math.min(pointer.X+16,gui.AbsoluteSize.X-width-8)),math.max(8,math.min(pointer.Y+16,gui.AbsoluteSize.Y-height-8)))
	V9.Tooltip.Visible = true
end

function V9.hideTooltip()
 V9.TouchTooltipAt101=nil
 V9.TooltipOwner=nil
	V9.Tooltip.Visible = false
end

function V9.attachTooltip(guiObject, content)
 if guiObject:GetAttribute("UnitType")or guiObject:GetAttribute("BuildingType")or not guiObject:IsA("GuiButton")then
  local touch,origin,held
  guiObject.InputBegan:Connect(function(input)
   if input.UserInputType~=Enum.UserInputType.Touch then return end;touch=input;held=false;origin=Vector2.new(input.Position.X,input.Position.Y)
   task.delay(.5,function()
    if touch==input and guiObject.Parent then
     held=true;guiObject:SetAttribute("RTS_InfoHoldUntil101",math.huge)
     V9.TouchTooltipAt101=origin;V9.TooltipOwner=guiObject;V9.showTooltip(content)
    end
   end)
  end)
  guiObject.InputChanged:Connect(function(input)
   if input==touch and(Vector2.new(input.Position.X,input.Position.Y)-origin).Magnitude>14 then touch=nil;held=false;guiObject:SetAttribute("RTS_InfoHoldUntil101",os.clock()+.25);V9.hideTooltip()end
  end)
  guiObject.InputEnded:Connect(function(input)
   if input==touch then touch=nil
    if held then held=false
     guiObject:SetAttribute("RTS_InfoHoldUntil101",os.clock()+.25)
     task.delay(2,function()if V9.TooltipOwner==guiObject then V9.hideTooltip()end end)
    end
   end
  end)
 end
	guiObject.MouseEnter:Connect(function()
  V9.TooltipOwner=guiObject
  task.delay(.35,function()if V9.TooltipOwner==guiObject and guiObject.Parent then V9.showTooltip(content)end end)
 end)
	guiObject.MouseLeave:Connect(V9.hideTooltip)
end

V9.StanceFrame = Instance.new("Frame")
V9.StanceFrame.Name = "UnitStances"
V9.StanceFrame.Size = UDim2.fromOffset(342, 42)
V9.StanceFrame.Position = UDim2.new(0, 14, 1, -230)
V9.StanceFrame.BackgroundColor3 = Color3.fromRGB(34, 37, 43)
V9.StanceFrame.BackgroundTransparency = 0.12
V9.StanceFrame.BorderSizePixel = 0
V9.StanceFrame.Visible = false
V9.StanceFrame.Parent = gui
addCorner(V9.StanceFrame, 7)
addStroke(V9.StanceFrame, 0.5)

V9.StanceLayout = Instance.new("UIListLayout")
V9.StanceLayout.FillDirection = Enum.FillDirection.Horizontal
V9.StanceLayout.Padding = UDim.new(0, 5)
V9.StanceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
V9.StanceLayout.VerticalAlignment = Enum.VerticalAlignment.Center
V9.StanceLayout.Parent = V9.StanceFrame

function V9.makeStanceButton(label, stance)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(105, 32)
	button.BackgroundColor3 = Color3.fromRGB(52, 57, 66)
	button.BorderSizePixel = 0
	button.Text = label
	button.TextColor3 = Color3.fromRGB(245,245,245)
	button.Font = Enum.Font.FredokaOne
	button.TextSize = 11
	button.Parent = V9.StanceFrame
	addCorner(button, 5)
	button.Activated:Connect(function()
		if #selectedUnits > 0 then
			CommandRequested:FireServer("SetStance", selectedUnits, nil, stance)
			showMessage("INFO", "Stance: " .. label)
		end
	end)
	return button
end

V9.makeStanceButton("AGGRESSIVE", "Aggressive")
V9.makeStanceButton("DEFENSIVE", "Defensive")
V9.makeStanceButton("HOLD", "Hold")

V9.IdleBuilderButton = Instance.new("TextButton")
V9.IdleBuilderButton.Name = "IdleBuilder"
V9.IdleBuilderButton.Size = UDim2.fromOffset(160, 38)
V9.IdleBuilderButton.Position = UDim2.new(0, 366, 1, -228)
V9.IdleBuilderButton.BackgroundColor3 = Color3.fromRGB(52, 57, 66)
V9.IdleBuilderButton.BorderSizePixel = 0
V9.IdleBuilderButton.TextColor3 = Color3.fromRGB(245,245,245)
V9.IdleBuilderButton.Font = Enum.Font.FredokaOne
V9.IdleBuilderButton.TextSize = 11
V9.IdleBuilderButton.Text = "IDLE BUILDER (0)  [.]"
V9.IdleBuilderButton.Parent = gui
addCorner(V9.IdleBuilderButton, 6)
addStroke(V9.IdleBuilderButton, 0.5)

V9.ContextPanel = Instance.new("ScrollingFrame")
V9.ContextPanel.Name = "BuildingContextPanel"
V9.ContextPanel.Size = UDim2.fromOffset(310, 360)
V9.ContextPanel.Position = UDim2.new(1, -326, 0.5, -180)
V9.ContextPanel.BackgroundColor3 = V9.Theme90.Panel
V9.ContextPanel.BackgroundTransparency = 0.08
V9.ContextPanel.BorderSizePixel = 0
V9.ContextPanel.ScrollBarThickness = 4
V9.ContextPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
V9.ContextPanel.CanvasSize = UDim2.new()
V9.ContextPanel.Visible = false
V9.ContextPanel.Parent = gui
addCorner(V9.ContextPanel, 8)
addStroke(V9.ContextPanel, 0.4)

V9.ContextLayout = Instance.new("UIListLayout")
V9.ContextLayout.Padding = UDim.new(0, 7)
V9.ContextLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
V9.ContextLayout.SortOrder = Enum.SortOrder.LayoutOrder
V9.ContextLayout.Parent = V9.ContextPanel
V9.UnitDetailsButton=Instance.new("TextButton")
V9.UnitDetailsButton.Name="UnitDetails"
V9.UnitDetailsButton.Size=UDim2.fromOffset(78,28)
V9.UnitDetailsButton.Position=UDim2.new(1,-84,1,-34)
V9.UnitDetailsButton.Text="DETAILS"
V9.UnitDetailsButton.Font=Enum.Font.FredokaOne
V9.UnitDetailsButton.TextSize=11
V9.UnitDetailsButton.TextColor3=Color3.fromRGB(239,229,198)
V9.UnitDetailsButton.BackgroundColor3=Color3.fromRGB(54,75,66)
V9.UnitDetailsButton.BorderSizePixel=0
V9.UnitDetailsButton.ZIndex=5
V9.UnitDetailsButton.Visible=false
V9.UnitDetailsButton.Parent=selectionFrame
addCorner(V9.UnitDetailsButton,5)
V9.UnitDetailsButton.Activated:Connect(function()
 V9.MobileDetails=not V9.MobileDetails;V9.UnitDetails=V9.MobileDetails
 V9.refreshContextPanel()
end)

V9.Minimap = Instance.new("Frame")
V9.Minimap.Name = "Minimap"
V9.Minimap.Size = UDim2.fromOffset(
	(Constants.Minimap and Constants.Minimap.Width) or 220,
	(Constants.Minimap and Constants.Minimap.Height) or 220
)
V9.Minimap.Position = UDim2.new(1, -236, 1, -250)
V9.Minimap.BackgroundColor3 = Color3.fromRGB(28, 31, 35)
V9.Minimap.BackgroundTransparency = 0.06
V9.Minimap.BorderSizePixel = 0
V9.Minimap.ClipsDescendants = true
V9.Minimap.Active = true
V9.Minimap.Parent = gui
addCorner(V9.Minimap, 8)
addStroke(V9.Minimap, 0.25)

V9.MinimapTitle = Instance.new("TextLabel")
V9.MinimapTitle.Size = UDim2.new(1,0,0,22)
V9.MinimapTitle.BackgroundColor3 = Color3.fromRGB(22,24,28)
V9.MinimapTitle.BackgroundTransparency = 0.15
V9.MinimapTitle.Text = "MAP"
V9.MinimapTitle.TextColor3 = Color3.fromRGB(220,220,220)
V9.MinimapTitle.Font = Enum.Font.FredokaOne
V9.MinimapTitle.TextSize = 11
V9.MinimapTitle.ZIndex = 301
V9.MinimapTitle.Parent = V9.Minimap

V9.MinimapDots = Instance.new("Frame")
V9.MinimapDots.Name = "Dots"
V9.MinimapDots.Size = UDim2.new(1,0,1,-22)
V9.MinimapDots.Position = UDim2.fromOffset(0,22)
V9.MinimapDots.BackgroundTransparency = 1
V9.MinimapDots.ClipsDescendants = true
V9.MinimapDots.ZIndex = 300
V9.MinimapDots.Parent = V9.Minimap

function V9.clearContextPanel()
 V9.LiveConstructionLabel=nil;V9.LiveResearchLabel=nil;V9.LiveUnitLabel=nil;V9.LiveIncomeLabel=nil;V9.LiveRallyLabel=nil
	for _, child in ipairs(V9.ContextPanel:GetChildren()) do
		if child:IsA("GuiObject") and child ~= V9.ContextLayout then child:Destroy() end
	end
end

function V9.contextLabel(text, height, order)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1,-16,0,height or 34)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(235,235,230)
	label.TextWrapped = true
	label.Font = Enum.Font.BuilderSansMedium
	label.TextSize = 12
 label.TextXAlignment=Enum.TextXAlignment.Left
 label.TextYAlignment=Enum.TextYAlignment.Top
 label.AutomaticSize=Enum.AutomaticSize.Y
 label.LayoutOrder = order or 1
	label.Parent = V9.ContextPanel
	return label
end

function V9.contextButton(text, order, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1,-18,0,46)
	button.BackgroundColor3 = Color3.fromRGB(48,53,61)
	button.BorderSizePixel = 0
	button.Text = text
	button.TextColor3 = Color3.fromRGB(245,245,245)
	button.TextWrapped = true
	button.Font = Enum.Font.FredokaOne
	button.TextSize = 11
	button.LayoutOrder = order or 1
	button.Parent = V9.ContextPanel
	addCorner(button, 6)
	button.Activated:Connect(callback)
	return button
end

-- =========================================================
-- SELECTION VISUALS
-- =========================================================

local function setHighlight(model, enabled)
	if not model then return end
	local hl = model:FindFirstChild("RTS_Highlight")
	if enabled and not hl then
		hl = Instance.new("Highlight")
		hl.Name = "RTS_Highlight"
		hl.FillColor = Color3.fromRGB(90, 235, 115)
		hl.FillTransparency = model:GetAttribute("RTS_ObjectType")=="Building" and 0.95 or 0.85
		hl.OutlineColor = Color3.fromRGB(175, 255, 185)
		hl.Parent = model
	elseif not enabled and hl then
		hl:Destroy()
	end
end

local function updateSelectionText()
 V9.StanceFrame.Visible=false
 if #selectedUnits>0 then
  selectionFrame.Visible=true
  local totalHP,totalMax,wounded=0,0,0
  local firstType=selectedUnits[1] and selectedUnits[1]:GetAttribute("RTS_UnitType")
  local mixed=false
  for _,u in ipairs(selectedUnits)do
   if u.Parent then
    totalHP+=tonumber(u:GetAttribute("RTS_Health"))or 0
    totalMax+=tonumber(u:GetAttribute("RTS_MaxHealth"))or 0
    if u:GetAttribute("RTS_Wounded")==true then wounded+=1 end
    if u:GetAttribute("RTS_UnitType")~=firstType then mixed=true end
   end
  end
  local def=firstType and Constants.Units[firstType]
  local title=#selectedUnits==1 and(require(RTS.RTSTransportRules).displayName(Constants,firstType,selectedUnits[1])or"Unit")or(string.format("%d %s",#selectedUnits,mixed and"troops"or(def and def.DisplayName or"troops")))
  local hp=totalMax>0 and math.floor(totalHP/totalMax*100+.5)or 0
  local line=string.format("HP %d%%",hp)
  if wounded>0 then line..="  ·  "..wounded.." wounded"end
  if firstType=="Builder"and not mixed then line..=string.format("  ·  Build %s/%s",formatNumber(capacity.Build.Current),formatNumber(capacity.Build.Cap))end
  if firstType=="King"and not mixed then
   local status=V9.PerkStatus;line..="  ·  "..tostring(status and #status.Chosen or 0).."/"..tostring(status and status.Slots or 1).." perks"
   if status and status.Active==false then line..="  ·  Aura paused" elseif status and status.Chosen and #status.Chosen>0 then line..="  ·  Aura "..tostring(status.Radius or V9.kingAuraRadius()).." studs" end
  end
  if firstType=="BeastTamer"and #selectedUnits==1 then
   local handler=selectedUnits[1]
   line..=" · Hounds "..tostring(handler:GetAttribute("RTS_PackCount")or 0).."/2"
   line..=(handler:GetAttribute("RTS_MarkUntil")or 0)>workspace:GetServerTimeNow()and" · Hunting"or" · Following"
  end
  selectionLabel.Text=title.."\n"..line
 elseif selectedBuilding and selectedBuilding.Parent then
  selectionFrame.Visible=true
  local kind=selectedBuilding:GetAttribute("RTS_BuildingType")
  local hp=tonumber(selectedBuilding:GetAttribute("RTS_Health"))or 0
  local maxHP=tonumber(selectedBuilding:GetAttribute("RTS_MaxHealth"))or 0
  local line=string.format("HP %d%%",maxHP>0 and math.floor(hp/maxHP*100+.5)or 0)
  if selectedBuilding:GetAttribute("RTS_UnderConstruction")==true then line=string.format("Building %d%% · %d Builders",100*(selectedBuilding:GetAttribute("RTS_ConstructionProgress")or 0),selectedBuilding:GetAttribute("RTS_ConstructionWorkers")or 0)end
  local q=tonumber(selectedBuilding:GetAttribute("RTS_QueueCount"))or 0
  if q>0 then line..="  ·  Queue "..q end
   if kind=="Gatehouse"and selectedBuilding:GetAttribute("RTS_UnderConstruction")~=true then line..="  ·  "..(selectedBuilding:GetAttribute("RTS_GateStatus")or"Closed")end
  local count=0;for _,b in V9.BuildingGroup do if b.Parent then count+=1 end end
  selectionLabel.Text=(count>1 and(count.." × ")or"")..displayBuildingName(kind,selectedBuilding).."\n"..line
 else
  selectionFrame.Visible=false;selectionLabel.Text=""
 end
end
function V9.clearWallPair()
 if V9.WallLinkTarget and V9.WallLinkTarget.Parent then setHighlight(V9.WallLinkTarget,false)end
 V9.WallLinkTarget=nil;V9.WallPick=nil
 if V9.WallLinkPreview then V9.WallLinkPreview:Destroy();V9.WallLinkPreview=nil end
end
function V9.isWallNode(o)
 if not o or not o.Parent or not isOwned(o)then return false end
 local kind=o:GetAttribute("RTS_BuildingType")
 return (kind=="WallTower"or kind=="Gatehouse")and o:GetAttribute("RTS_UnderConstruction")~=true
end
-- Same-type buildings picked by double-click. selectedBuilding stays the primary one the panels use.
V9.BuildingGroup={}
function V9.clearBuildingGroup()
 for _,b in V9.BuildingGroup do if b~=selectedBuilding and b.Parent then setHighlight(b,false)end end
 V9.BuildingGroup={}
end
local function clearSelections()
 V9.clearWallPair()
 if V9.BuilderRepairRing then V9.BuilderRepairRing:Destroy();V9.BuilderRepairRing=nil end
	destroyAttackRangeIndicator()
	for _, u in ipairs(selectedUnits) do if u and u.Parent then setHighlight(u, false) end end
	selectedUnits = {}
	if selectedBuilding and selectedBuilding.Parent then setHighlight(selectedBuilding, false) end
	selectedBuilding = nil
	V9.clearBuildingGroup()
	updateSelectionText()
 if V9.FarmGuideOutline149 then V9.FarmGuideOutline149.Adornee=nil end
end

local function setUnitSelection(list, additive)
 V9.clearWallPair()
 local limit=Constants.Selection.MaxUnitsPerOrder
	if not additive then clearSelections() end
	if selectedBuilding then setHighlight(selectedBuilding, false); selectedBuilding = nil end
	V9.clearBuildingGroup()
	local existing = {}
	for _, u in ipairs(selectedUnits) do existing[u] = true end
	for _, u in ipairs(list) do
		if u and u.Parent
			and isOwned(u)
			and u:GetAttribute("RTS_ObjectType") == "Unit"
			and u:GetAttribute("RTS_Garrisoned") ~= true
   and u:GetAttribute("RTS_OutpostGuard")~=true
			and not existing[u] then
   if #selectedUnits>=limit then
    showMessage("INFO",string.format("Selection limit: %d troops. Use separate groups for larger armies.",limit))
    break
   end
			table.insert(selectedUnits, u); existing[u] = true; setHighlight(u, true)
		end
	end
	updateSelectionText()
 if V9.BuildTray then V9.BuildTray:selectionChanged(selectedUnits)end
 if V9.updateGuidedFarm149 then V9.updateGuidedFarm149() end
end

local refreshActionPanels
local updateAttackRangeIndicator
local createOrderMarker

local function selectBuilding(building)
	clearSelections()
	if building and building.Parent and isFriendly(building) then
		selectedBuilding = building
		setHighlight(building, true)
	end
	updateSelectionText()
end

local function selectSameTypeOnScreen(unitType)
	local list = {}
	for _, u in ipairs(allOwnedUnits()) do
		if u:GetAttribute("RTS_UnitType") == unitType then
			local p = objectPosition(u)
			if p then
				local screen, visible = camera:WorldToViewportPoint(p)
				if visible and screen.Z > 0 then table.insert(list, u) end
			end
		end
	end
	setUnitSelection(list, false)
end


function V9.saveControlGroup101(index,list)
 local ids,seen={},{}
 for _,u in V9.SelectionTools101.filter(Constants,list,"All",player.UserId)do
  local id=u:GetAttribute("RTS_NetworkId");if id and not seen[id]then ids[#ids+1]=id;seen[id]=true end
 end
 controlGroups[index]=ids
 return #ids
end
function V9.controlGroup101(index)
 local available={};for _,u in allOwnedUnits()do available[u:GetAttribute("RTS_NetworkId")or u]=u end
 local list={};for _,saved in controlGroups[index]or{}do
  local unit=typeof(saved)=="Instance"and saved or available[saved]
  if V9.SelectionTools101.available(unit,player.UserId)then list[#list+1]=unit end
 end
 return list
end
RTS:GetAttributeChangedSignal("RTS_RoundEpoch"):Connect(function()for i=1,9 do controlGroups[i]={}end;V9.TouchToggle101=false;if V9.TouchSelectButton101 then V9.TouchSelectButton101.Text="SELECT"end end)

function V9.selectSameTypeEverywhere(unitType)
	local list = {}
	for _, unit in ipairs(allOwnedUnits()) do
		if unit:GetAttribute("RTS_UnitType") == unitType then table.insert(list, unit) end
	end
	setUnitSelection(list, false)
end

-- Double-click a building: select every owned building of that type (built ones; the clicked one stays primary).
function V9.selectSameBuildings(building,onScreenOnly)
 selectBuilding(building)
 if selectedBuilding~=building or not isOwned(building)then return end
 local kind=building:GetAttribute("RTS_BuildingType")
 local group={building}
 for _,b in buildingsFolder:GetChildren()do
  if b~=building and isOwned(b)and b:GetAttribute("RTS_BuildingType")==kind and b:GetAttribute("RTS_UnderConstruction")~=true then
   local keep=true
   if onScreenOnly then
    local p=objectPosition(b);keep=false
    if p then local screen,visible=camera:WorldToViewportPoint(p);keep=visible and screen.Z>0 end
   end
   if keep then group[#group+1]=b;setHighlight(b,true)end
  end
 end
 V9.BuildingGroup=group
 updateSelectionText()
end

-- =========================================================
-- DYNAMIC BUILD / TRAIN PANELS
-- =========================================================

local function clearButtons(frame)
	for _, child in ipairs(frame:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
end



local rangeSegments = {}
local rangeTicks = {}
local rangeLabelAnchor = nil
local rangeCenter = nil
local rangeRadius = nil
local lastRangeProjection = 0

destroyAttackRangeIndicator = function()
	if activeRangeIndicator then
		activeRangeIndicator:Destroy()
		activeRangeIndicator = nil
	end
	activeRangeIndicatorBuilding = nil
	table.clear(rangeSegments)
	table.clear(rangeTicks)
	rangeLabelAnchor = nil
	rangeCenter = nil
	rangeRadius = nil
end

local function rangeGroundPosition(x, z, fallbackY, ignoreBuilding)
	local origin = Vector3.new(x, fallbackY + 120, z)
	local direction = Vector3.new(0, -300, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local exclude = {}
	if ignoreBuilding then table.insert(exclude, ignoreBuilding) end
	if unitsFolder then table.insert(exclude, unitsFolder) end
	if buildingsFolder then table.insert(exclude, buildingsFolder) end
	if character then table.insert(exclude, character) end
	if activeRangeIndicator then table.insert(exclude, activeRangeIndicator) end

	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = false

	local result = workspace:Raycast(origin, direction, params)
	if result then
		return result.Position + Vector3.new(0, 0.45, 0)
	end

	return Vector3.new(x, fallbackY + 0.45, z)
end

local function createAttackRangeIndicator(building, radius, color, caption)
	destroyAttackRangeIndicator()

	if not building or not building.Parent or not radius or radius <= 0 then
		return
	end

	local center = objectPosition(building)
	if not center then
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "RTS_AttackRangeIndicator"
	folder.Parent = workspace

	activeRangeIndicator = folder
	activeRangeIndicatorBuilding = building

	-- Strong segmented ring. Each segment is raycast onto the actual map surface,
	-- so the range remains visible even when the tower model sits partly below/above the ground.
	local segmentCount = building:GetAttribute("RTS_UnitType") == "King" and 48 or 72
	local circumference = 2 * math.pi * radius
	local segmentLength = (circumference / segmentCount) * 0.92
	local ringThickness = 0.72

	for i = 0, segmentCount - 1 do
		local angle = (i / segmentCount) * math.pi * 2
		local nextAngle = ((i + 1) / segmentCount) * math.pi * 2

		local x = center.X + math.cos(angle) * radius
		local z = center.Z + math.sin(angle) * radius
		local nextX = center.X + math.cos(nextAngle) * radius
		local nextZ = center.Z + math.sin(nextAngle) * radius

		local pos = rangeGroundPosition(x, z, center.Y, building)
		local nextPos = rangeGroundPosition(nextX, nextZ, center.Y, building)

		local flatDirection = Vector3.new(nextPos.X - pos.X, 0, nextPos.Z - pos.Z)
		if flatDirection.Magnitude < 0.01 then
			flatDirection = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		else
			flatDirection = flatDirection.Unit
		end

		local seg = Instance.new("Part")
		seg.Name = "RangeOutline"
		seg.Size = Vector3.new(ringThickness, 0.16, segmentLength)
		seg.CFrame = CFrame.lookAt(pos, pos + flatDirection)
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanTouch = false
		seg.CanQuery = false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Color = color
		seg.Transparency = 0.08
		seg.Parent = folder
		rangeSegments[#rangeSegments + 1] = seg
	end

	-- Small cross/ticks at the tower so it is obvious which tower owns the circle.
	for _, rotation in ipairs({0, 90}) do
		local tick = Instance.new("Part")
		tick.Name = "RangeCenterTick"
		tick.Size = Vector3.new(0.55, 0.16, 7)
		local ground = rangeGroundPosition(center.X, center.Z, center.Y, building)
		tick.CFrame = CFrame.new(ground) * CFrame.Angles(0, math.rad(rotation), 0)
		tick.Anchored = true
		tick.CanCollide = false
		tick.CanTouch = false
		tick.CanQuery = false
		tick.CastShadow = false
		tick.Material = Enum.Material.Neon
		tick.Color = color
		tick.Transparency = 0.18
		tick.Parent = folder
		rangeTicks[#rangeTicks + 1] = tick
	end

	-- Range label placed just outside the circle.
	local labelAnchorPos = rangeGroundPosition(center.X, center.Z - radius - 2, center.Y, building)

	local labelPart = Instance.new("Part")
	labelPart.Name = "RangeLabelAnchor"
	labelPart.Size = Vector3.new(0.2, 0.2, 0.2)
	labelPart.Transparency = 1
	labelPart.Anchored = true
	labelPart.CanCollide = false
	labelPart.CanTouch = false
	labelPart.CanQuery = false
	labelPart.CFrame = CFrame.new(labelAnchorPos + Vector3.new(0, 1.25, 0))
	labelPart.Parent = folder
	rangeLabelAnchor = labelPart
	rangeCenter = center
	rangeRadius = radius
	lastRangeProjection = os.clock()

	local label = Instance.new("BillboardGui")
	label.Name = "RangeLabel"
	label.Size = UDim2.fromOffset(120, 30)
	label.AlwaysOnTop = true
	label.Parent = labelPart

	local labelText = Instance.new("TextLabel")
	labelText.Size = UDim2.fromScale(1, 1)
	labelText.BackgroundTransparency = 0.12
	labelText.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	labelText.Text = (caption or "Range") .. ": " .. formatNumber(radius)
	labelText.TextColor3 = color
	labelText.Font = Enum.Font.FredokaOne
	labelText.TextSize = 13
	labelText.Parent = label
	addCorner(labelText, 6)
	addStroke(labelText, 0.25)
end

-- Follow the King smoothly, then reproject onto the ground occasionally as
-- terrain height changes. Reuse the same parts instead of rebuilding the ring.
local function followKingRangeIndicator(king, radius)
 local center = objectPosition(king)
 if not center or not rangeCenter then return end
 local delta = Vector3.new(center.X - rangeCenter.X, 0, center.Z - rangeCenter.Z)
 if delta.Magnitude > 0.01 then
  for _,part in ipairs(rangeSegments) do part.CFrame = part.CFrame + delta end
  for _,part in ipairs(rangeTicks) do part.CFrame = part.CFrame + delta end
  if rangeLabelAnchor then rangeLabelAnchor.CFrame = rangeLabelAnchor.CFrame + delta end
  rangeCenter = center
 end
 if os.clock() - lastRangeProjection < 0.35 then return end
 lastRangeProjection = os.clock()
 local count = #rangeSegments
 local positions = {}
 for i = 0, count - 1 do
  local angle = i / count * math.pi * 2
  positions[i + 1] = rangeGroundPosition(
   center.X + math.cos(angle) * radius,
   center.Z + math.sin(angle) * radius,
   center.Y, king)
 end
 for i,segment in ipairs(rangeSegments) do
  local first = positions[i]
  local nextPosition = positions[i % count + 1]
  local direction = Vector3.new(nextPosition.X - first.X, 0, nextPosition.Z - first.Z)
  if direction.Magnitude > 0.01 then
   segment.CFrame = CFrame.lookAt(first, first + direction.Unit)
  end
 end
 local ground = rangeGroundPosition(center.X, center.Z, center.Y, king)
 for i,tick in ipairs(rangeTicks) do
  tick.CFrame = CFrame.new(ground) * CFrame.Angles(0, math.rad((i - 1) * 90), 0)
 end
 if rangeLabelAnchor then
  local labelGround = rangeGroundPosition(center.X, center.Z - radius - 2, center.Y, king)
  rangeLabelAnchor.CFrame = CFrame.new(labelGround + Vector3.new(0, 1.25, 0))
 end
end

-- A single selected-object range view owns attack, vision and support circles.
-- Retain the old helpers for safe compatibility; this update path creates no legacy rings.
updateAttackRangeIndicator=function()
 destroyAttackRangeIndicator()
 if V9.BuilderRepairRing then V9.BuilderRepairRing:Destroy();V9.BuilderRepairRing=nil end
 if not V9.RangeView then V9.RangeView=require(RTS.RTSRangeView).new({
  Gui=gui,C=Constants,Map=function()return map end,Tooltip=V9.attachTooltip,
  HasResearch=function(id)return V9.Secrets["RTS_Upgrade_"..id]==true end,
 })end
 local selected=selectedBuilding or selectedUnits[1]
 V9.RangeView:update(selected,rtsUIIsActive()and player:GetAttribute("RTS_OverlayOpen")~=true,{KingAura=V9.kingAuraRadius()})
end

local function clearWallTowerPreviews()
	for tower, preview in pairs(wallTowerPreviews) do
		if preview then preview:Destroy() end
		wallTowerPreviews[tower] = nil
	end
end

local function createOrUpdateWallTowerPreview(tower,placementCF)
 local previous=wallTowerPreviews[tower]
 local key=tostring(placementCF)..tostring(tower:GetPivot())..tostring(placementValid)
 if previous and previous:GetAttribute("GeometryKey")==key then return end
 if previous then previous:Destroy();wallTowerPreviews[tower]=nil end
 local plan=require(RTS.RTSWallGeometry).plan(map,tower:GetPivot(),tower:GetAttribute("RTS_BuildingType"),placementCF,buildMode,Constants,{BaseA=tower:GetAttribute("RTS_BuildSurfaceY"),BaseB=placementCF.Y,ModelA=tower})
 if not plan then return end
 local preview=Instance.new("Model");preview.Name="RTS_WallLinkPreview";preview:SetAttribute("GeometryKey",key)
 preview.PrimaryPart=require(RTS.RTSWallGeometry).build(plan,function(name,size,cf,solid)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=plan.CF*cf
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Material=Enum.Material.ForceField
  p.Transparency=.55;p.Color=placementValid and VALID_COLOR or INVALID_COLOR;p.Parent=preview;return p
 end)
 preview.Parent=workspace;wallTowerPreviews[tower]=preview
end

local function updateWallTowerPreviews(placementCF)
 if (buildMode~="Gatehouse"and buildMode~="WallTower")or not buildingsFolder then
  clearWallTowerPreviews();return
 end
 local selected={}
 if buildMode=="Gatehouse" then
  local entries=GateLayout.neighbors(placementCF,buildingsFolder,player.UserId,Constants.Buildings.WallTower.LinkRange or 38,Constants.Buildings.Gatehouse.Size.X,nil)
  for _,side in ipairs({-1,1})do
   if entries[side]then selected[entries[side].Model]=true end
  end
 else
  local candidates={}
  for _,tower in ipairs(buildingsFolder:GetChildren())do
   local kind=tower:GetAttribute("RTS_BuildingType")
   if tower:IsA("Model") and (kind=="WallTower" or kind=="Gatehouse")
    and tower:GetAttribute("RTS_UnderConstruction")~=true and isOwned(tower) then
    local pos=objectPosition(tower)
    if pos then
     local d=(Vector3.new(pos.X,0,pos.Z)-Vector3.new(placementCF.Position.X,0,placementCF.Position.Z)).Magnitude
     if d<=Constants.Buildings.WallTower.LinkRange and GateLayout.linkCount(tower,buildingsFolder)<2 then candidates[#candidates+1]={Model=tower,Distance=d}end
    end
   end
  end
  table.sort(candidates,function(a,b)return a.Distance<b.Distance end)
  for i=1,math.min(2,#candidates)do selected[candidates[i].Model]=true end
 end
 for tower in pairs(selected)do createOrUpdateWallTowerPreview(tower,placementCF)end
 for tower,preview in pairs(wallTowerPreviews)do
  if not selected[tower]then if preview then preview:Destroy()end;wallTowerPreviews[tower]=nil end
 end
end

-- Harbor Chain Posts / Chain Buoys: while placing, show the chain the new holder would get, the way a
-- Wall Tower shows its wall. Holders placed in this build session that the Work Boat has not started yet
-- (V9.ChainSites) count too and show as see-through floats, so the second buoy already shows its chain.
-- Mirrors RTSHarborChain.tick: shortest links first, a post holds one chain and a buoy two.
-- shortcut: no water-crossing test and lowered chains look like free slots; upgrade if the preview misleads.
V9.ChainSites={}
local function clearChainPreview()if V9.ChainPreview then V9.ChainPreview:Destroy();V9.ChainPreview=nil end;V9.ChainChosen={}end
local function chainAnchor(def)return Vector3.new(0,def.ChainAnchor or 1.5,0)end
local function updateChainPreview(placementCF)
 local def=buildMode and Constants.Buildings[buildMode]
 if not(def and def.ChainMaxSpan and buildingsFolder and typeof(placementCF)=="CFrame")then clearChainPreview();return end
 local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
 local holders={}
 for _,b in buildingsFolder:GetChildren()do
  local d=Constants.Buildings[b:GetAttribute("RTS_BuildingType")]
  if d and d.ChainMaxSpan and isOwned(b)and(b:GetAttribute("RTS_Health")or 1)>0 then holders[#holders+1]={Model=b,At=b:GetPivot().Position,Def=d,Used=0}end
 end
 -- a placed site is done once its real holder stands there
 for i=#V9.ChainSites,1,-1 do for _,h in holders do if flat(h.At,V9.ChainSites[i].At)<3 then table.remove(V9.ChainSites,i);break end end end
 -- chains already drawn: each one fills a slot at both ends
 for _,h in holders do for _,key in {"RTS_ChainTo","RTS_ChainTo2"}do local to=h.Model:GetAttribute(key)
  if typeof(to)=="Vector3"then h.Used+=1;for _,o in holders do if o~=h and flat(o.At,to)<1 then o.Used+=1 end end end
 end end
 local options={}
 for _,o in holders do options[#options+1]=o end
 for _,site in V9.ChainSites do options[#options+1]=site end
 local at=placementCF.Position
 local picked={}
 for _,o in options do
  local d=flat(o.At,at)
  if d>=4 and d<=math.min(def.ChainMaxSpan,o.Def.ChainMaxSpan)and o.Used<(o.Def.ChainLinks or 1)then picked[#picked+1]={O=o,D=d}end
 end
 table.sort(picked,function(a,b)return a.D<b.D end)
 local chosen={};for i=1,math.min(def.ChainLinks or 1,#picked)do chosen[i]=picked[i].O end
 local key=string.format("%d,%d|%d|%d|%d|%s",math.floor(at.X*2),math.floor(at.Z*2),#chosen,#holders,#V9.ChainSites,tostring(placementValid))
 V9.ChainChosen=chosen
 if V9.ChainPreview and V9.ChainPreview:GetAttribute("Key")==key then return end
 if V9.ChainPreview then V9.ChainPreview:Destroy()end
 local folder=Instance.new("Folder");folder.Name="RTS_ChainPreview";folder:SetAttribute("Key",key)
 local art=require(RTS.RTSHarborChainArt)
 for _,o in chosen do art.links(folder,at+chainAnchor(def),o.At+chainAnchor(o.Def),placementValid and VALID_COLOR or INVALID_COLOR)end
 for _,site in V9.ChainSites do
  local p=Instance.new("Part");p.Name="PlannedHolder";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
  p.Size=site.Def.Size;p.CFrame=CFrame.new(site.At+Vector3.new(0,site.Def.Size.Y/2,0));p.Material=Enum.Material.ForceField;p.Color=Color3.fromRGB(240,150,60);p.Transparency=.3;p.Parent=folder
 end
 folder.Parent=workspace;V9.ChainPreview=folder
end

local function exitBuildMode()
 V9.PlacementIntent144:remember(buildMode,buildRotation)
 V9.PendingBuild=nil
	buildMode = nil
	activeBuilder = nil
	placementValid = false
	placementTarget = nil
	currentFarmSpot = nil
	buildRotation = 0
	if buildGhost then buildGhost:Destroy(); buildGhost = nil end
	for _, marker in pairs(spotMarkers) do if marker then marker:Destroy() end end
	spotMarkers = {}
	clearWallTowerPreviews()
	clearChainPreview();V9.ChainSites={}
	buildModeLabel.Visible = false
end

local function ghostModelFor(buildingType)
 local actual=V9.Placement130.preview(buildingType,teamId)
 if actual then return actual end
	local def = Constants.Buildings[buildingType]
	local model = Instance.new("Model")
	model.Name = "RTS_BuildGhost"
	local part = Instance.new("Part")
	part.Name = "Ghost"
	part.Size = def.RequiresFarmSpot and Vector3.new(12,1,12) or def.Size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.ForceField
	part.Transparency = 0.45
	part.Color = INVALID_COLOR
	part.Parent = model
	model.PrimaryPart = part
	model.Parent = workspace
	return model
end

function V9.buildingLimitReached(kind)
 local cap=Constants.BuildingLimits[kind];if not cap then return false end
 local count=0
 for _,b in buildingsFolder:GetChildren()do if isOwned(b)and b:GetAttribute("RTS_BuildingType")==kind and(b:GetAttribute("RTS_Health")or 0)>0 then count+=1 end end
 return count>=cap
end
local function enterBuildMode(buildingType)
 local definition=Constants.Buildings[buildingType]
 local battlefield=workspace:FindFirstChild("RTSMap")
 if definition and definition.NavalOnly and(not battlefield or battlefield:GetAttribute("RTS_NavalEnabled")~=true)then
  showMessage("INFO","This battlefield has no naval construction.");return
 end
 if V9.buildingLimitReached(buildingType)then showMessage("INFO","Limit reached, including construction.");return end
 if buildingType=="Outpost"and capacity.Units.Cap-capacity.Units.Current<Constants.Outpost.GuardHousing then showMessage("INFO","Outpost patrol reserves 5 housing. Build a House first.");return end
	local builder=getSelectedBuilder() -- Optional; nearby idle Builders assist the plan.
	exitBuildMode()
	buildMode = buildingType
 buildRotation=V9.PlacementIntent144:rotation(buildingType)
	activeBuilder = builder
	buildGhost = ghostModelFor(buildingType)
	local def = Constants.Buildings[buildingType]
	buildModeLabel.Text = string.format(V9.Mobile and "Placing %s • %dG • %.1fs • Tap to place" or "Placing %s • %dG • %.1fs • R rotate • RMB cancel", def.DisplayName, def.GoldCost, def.BuildTime)
	buildModeLabel.Visible = true
	if def.RequiresFarmSpot and farmSpots then
		for _, spot in ipairs(farmSpots:GetChildren()) do
			if spot:IsA("BasePart") then
				local h = Instance.new("Highlight")
				h.Name = "PlacementSpot"
				h.Adornee = spot
				h.FillTransparency = 0.72
				h.OutlineTransparency = 0.15
				h.FillColor = spot:GetAttribute("Occupied") and INVALID_COLOR or VALID_COLOR
				h.OutlineColor = h.FillColor
				h.Parent = spot
				spotMarkers[spot] = h
			end
		end
	end
end

local function showFloatingTrainMenu(building,list)
 local signature=table.concat(list,",")..":"..teamId
 if floatingTargetBuilding==building and V9.TrainCardSignature101==signature and #floatingTrainButtons:GetChildren()>1 then
  floatingTrainGui.Visible=true;V9.refreshQueueFooter();updateFloatingTrainPosition();return
 end
 hideFloatingTrainMenu();V9.TrainCardSignature101=signature
	if not rtsUIIsActive() then return end
	if not building or not building.Parent then return end

	floatingTargetBuilding = building
	floatingTrainTitle.Text = displayBuildingName(building:GetAttribute("RTS_BuildingType"),building)
	floatingTrainGui.Visible = true

	for i, unitType in ipairs(list) do
		local def = Constants.Units[unitType]
		if def then
   local quote=V9.recruitQuote(unitType)
			local button = Instance.new("TextButton")
			button.Name = unitType .. "Button"
   button:SetAttribute("UnitType",unitType)
			button.BackgroundColor3 = V9.Theme90.Raised
			button.BackgroundTransparency = 0.10
			button.BorderSizePixel = 0
			local locked = not V9.hasRequiredBuilding(def)
			local beats190=require(RTS.RTSCounters190).beats(def)
			button.Text = string.format(
				"%s\n%dG%s",
				require(RTS.RTSTransportRules).displayName(Constants,unitType,building),
				quote.GoldCost,
				locked and ("\nLOCKED: " .. tostring(def.RequiresBuilding)) or (beats190 and ("\n"..beats190) or "")
			)
			button.TextColor3 = V9.Theme90.Text
			button.TextWrapped = true
			button.Font = Enum.Font.FredokaOne
			button.TextSize = 12
			button.LayoutOrder = i
			button.AutoButtonColor = true
			button.Active = true
			button.ZIndex = 102
			button.Parent = floatingTrainButtons
			addCorner(button, 7)
			addStroke(button, 0.55)
            V9.Icons:attach(button,"Unit",unitType,teamId)
			V9.attachTooltip(button, function()
    local quote=V9.recruitQuote(unitType)
				return string.format(
					"%s\n%d Gold • %ss • %d Housing\nHP %d • Damage %g • Range %s\n%s\n%s%s",
					require(RTS.RTSTransportRules).displayName(Constants,unitType,building),
					quote.GoldCost,
					quote.TrainTime,
					def.Housing or 0,
					quote.MaxHealth,
					quote.AttackDamage,
					formatNumber(quote.AttackRange or def.AttackRange or 0),
					def.Tooltip or "",
					(def.CounterHint or "").."\nSpeed "..tostring(quote.WalkSpeed),
					def.RequiresBuilding and ("\nRequires: " .. def.RequiresBuilding) or ""
				) .. "\nCovenant and completed research included; before royal aura, veterancy and target-specific counters.\nLimit: "..tostring((V9.UnitCounts or{})[unitType]or 0).."/"..tostring(require(RTS.RTSArmyRules).cap(Constants,unitType))..(def.CombatClass=="Siege"and(" · Total siege: "..tostring((V9.UnitCounts or{}).Siege or 0).."/5")or"")
			end)

			button.Activated:Connect(function()
    if(button:GetAttribute("RTS_InfoHoldUntil101")or 0)>os.clock()then return end
				local buildingNow = floatingTargetBuilding or selectedBuilding
				if buildingNow and buildingNow.Parent and isOwned(buildingNow) then
					local allowed,message=require(RTS.RTSArmyRules).allowed(Constants,V9.UnitCounts or{},unitType)
     local ready,reason=V9.recruitmentState(unitType)
     -- With a double-clicked group, the server spreads recruits over the least busy building.
     local producers={buildingNow}
     if buildingNow==selectedBuilding and table.find(V9.BuildingGroup,buildingNow)then
      for _,b in V9.BuildingGroup do if b~=buildingNow and b.Parent and isOwned(b)and #producers<Constants.Selection.MaxUnitsPerOrder then producers[#producers+1]=b end end
     end
     if allowed and ready then CommandRequested:FireServer("RecruitBatch",producers,nil,{Kind=unitType,Count=V9.isShiftDown()and 5 or 1})else showMessage("INFO",message or reason)end
				end
			end)
		end
	end

	V9.refreshQueueFooter()
	updateFloatingTrainPosition()
end

refreshActionPanels = function()
 local rebuild=V9.BuildMenuTeam101~=teamId or not V9.BuildMenuReady101
 if rebuild then clearButtons(buildPanel)end
 V9.StanceFrame.Visible=false
 clearButtons(trainPanel)
 if not selectedBuilding or not selectedBuilding.Parent or not isOwned(selectedBuilding)or not productionList(selectedBuilding)then hideFloatingTrainMenu()end

	local builder = getSelectedBuilder()
	buildPanel.Visible = gamePhase == "Playing" and rtsUIIsActive()
	trainPanel.Visible = false

	if gamePhase=="Playing"and rebuild then
  V9.BuildMenuReady101=true;V9.BuildMenuTeam101=teamId
		for i, buildingType in ipairs(Constants.BuildMenuOrder) do
			local def = Constants.Buildings[buildingType]
			if def and not def.Hidden then
				local hotkey = Constants.BuildHotkeys and Constants.BuildHotkeys[buildingType]
				local bonus = ""
				if def.HousingBonus then bonus = "\n+" .. def.HousingBonus .. " Housing" end
				if def.BuildCapacityBonus then bonus = "\n+" .. def.BuildCapacityBonus .. " Build Cap" end
				if def.GoldIncome then bonus = "\n+Income" end
				if buildingType == "Farm" then bonus = "\nIncome" end

				local button = makeActionButton(
					buildPanel,
					string.format("%s%s\n%dG%s", def.DisplayName, hotkey and (" ["..hotkey.."]") or "", def.GoldCost, bonus),
					i,
					function() enterBuildMode(buildingType) end
				)
                button:SetAttribute("BuildingType",buildingType)
                V9.Icons:attach(button,"Building",buildingType,teamId)

				V9.attachTooltip(button, function()
                    return (def.DisplayName or buildingType).."\n"..require(RTS.RTSBuildingStats).describe(Constants,buildingType).."\n"..(def.Description or"")

				end)
			end
		end
	end

	if selectedBuilding and selectedBuilding.Parent and isOwned(selectedBuilding) then
		local list = productionList(selectedBuilding)
		if list and #list > 0 then
			showFloatingTrainMenu(selectedBuilding, list)
		end
	end

	V9.refreshContextPanel()
end

local function applyUIState()
	local active = rtsUIIsActive()
 if not active and V9.RallyMarker then V9.RallyMarker:Destroy();V9.RallyMarker=nil end
	gui.Enabled = active
	if not active then
  V9.clearWallPair()
  messageLabel.Visible=false;messageLabel.Text=""
		floatingTrainGui.Visible = false
		speedMenu.Visible = false
		V9.ContextPanel.Visible = false
		V9.StanceFrame.Visible = false
		V9.Minimap.Visible = false
		V9.Tooltip.Visible = false
		destroyAttackRangeIndicator()
		V9.restoreNormalCamera()
	end

	if not active then
		buildPanel.Visible = false
		trainPanel.Visible = false
		if V9.Hud then V9.Hud.PerkView:close();V9.Hud.Menu.Visible=false end
		player:SetAttribute("RTS_OverlayOpen",false)
		dragBox.Visible = false
		hideFloatingTrainMenu()
		if buildMode then exitBuildMode() end
		leftDownPos = nil
		isLeftDragging = false
		rightHeld = false
	else
		refreshActionPanels()
		updateAttackRangeIndicator()
	end
end

player:GetAttributeChangedSignal("RTS_UIState"):Connect(applyUIState)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(applyUIState)
task.defer(applyUIState)

-- =========================================================
-- BUILD GHOST VALIDATION
-- =========================================================

local function localAreaClear(cf,size,buildingType,support,supportChecked)
 local Surface=require(RTS.RTSBuildSurface)
 if not supportChecked then
  local _,resolvedSupport=V9.Placement130.resolve(map,buildingType,teamId,cf,size)
  support=resolvedSupport
 end
 if V9.Placement130.noBuild(map,buildingType,teamId,cf,size)then return false end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local ignored={buildGhost}
 if activeBuilder then ignored[#ignored+1]=activeBuilder end
 if character then ignored[#ignored+1]=character end
 overlap.FilterDescendantsInstances=ignored
 local parts = V9.Placement130.parts(buildingType,teamId,cf,size,overlap)
	for _, p in ipairs(parts) do
  local placeDef=Constants.Buildings[buildingType]or{}
  if(placeDef.WaterTrap107 or placeDef.WaterPlacement)and p:GetAttribute("RTS_MapObjectType")=="Water"then continue end
  if p==support or Surface.belowSupport(p,cf,support) or V9.ConstructionTrees.root(map,p) then continue end
		local wall=p:FindFirstAncestorOfClass("Model")
		if buildingType=="Gatehouse" and wall and wall:GetAttribute("RTS_BuildingType")=="LinkedWall" and isOwned(wall) then continue end
		if p:IsA("BasePart") then
			local mapType = p:GetAttribute("RTS_MapObjectType")
			if (farmSpots and p:IsDescendantOf(farmSpots))
				or p.Name == "Ground"
				or mapType == "PlayerSpawn"
				or mapType == "Road" then
				continue
			end
			if p:GetAttribute("RTS_MapObjectType") == "Water" or V9.Placement130.blocks(p,localTeamId(),player.UserId) then return false end
		end
	end
	return true
end

function V9.guidedFarm149(builder, requireNearby)
 local at = builder and objectPosition(builder)
 if not at or not farmSpots then return nil end
 local FarmSizes = require(RTS.RTSFarmPlots68)
 local best, bestDistance
 for _, spot in farmSpots:GetChildren() do
  if not spot:IsA("BasePart") or spot:GetAttribute("Occupied")==true or not FarmSizes.validPlot(spot) then continue end
  local distance = (spot.Position-at).Magnitude
  if bestDistance and distance>=bestDistance then continue end
  if requireNearby and not V9.Placement130.nearbyFriendlyUnit(unitsFolder,localTeamId(),player.UserId,spot.Position,Constants.Building.BuildRange) then continue end
  if localAreaClear(spot.CFrame,FarmSizes.footprint(spot,Constants.Buildings.Farm.Size),"Farm") then
   best, bestDistance = spot, distance
  end
 end
 return best
end

function V9.updateGuidedFarm149()
 local enabled = player:GetAttribute("RTS_MatchPhase")=="Playing" and player:GetAttribute("RTS_GuidedOpening149")==true
  and player:GetAttribute("RTS_ShowTutorial")~=false and player:GetAttribute("RTS_GuideHidden")~=true
 local builder
 if enabled then
  for _, unit in selectedUnits do
   if unit.Parent and unit:GetAttribute("RTS_UnitType")=="Builder" then builder=unit;break end
  end
 end
 local plot
 if builder then
  local hasFarm = false
  for _, building in buildingsFolder:GetChildren() do
   if isOwned(building) and building:GetAttribute("RTS_BuildingType")=="Farm" then hasFarm=true;break end
  end
  if not hasFarm then plot=V9.guidedFarm149(builder,true) or V9.guidedFarm149(builder,false) end
 end
 if plot and not V9.FarmGuideOutline149 then
  local outline=Instance.new("SelectionBox")
  outline.Name="OpeningFarmPlot"
  outline.Color3=Color3.fromRGB(247,207,111)
  outline.SurfaceColor3=outline.Color3
  outline.SurfaceTransparency=.87
  outline.LineThickness=.055
  outline.Parent=workspace
  V9.FarmGuideOutline149=outline
 end
 if V9.FarmGuideOutline149 then V9.FarmGuideOutline149.Adornee=plot end
end

local function nearestFarmSpot(hitPos)
 if not farmSpots then return nil end
 return require(RTS.RTSFarmPlots68).pick(farmSpots,hitPos)
end

-- Construction uses the authored ground plane, including when a unit or roof is under the pointer.
function V9.placementGroundPoint(fallback)
 local ground=map and map:FindFirstChild("Ground");local y=ground and ground.Position.Y+ground.Size.Y/2 or 0
 local ray=V9.Mobile and V9.TouchPoint and camera:ViewportPointToRay(V9.TouchPoint.X,V9.TouchPoint.Y)or mouse.UnitRay
 local hit=require(RTS.RTSBuildSurface).raycast(map,ray.Origin,ray.Direction*2500)
 V9.PlacementTerrain=hit and hit.Instance
 if hit then return hit.Position end
 if math.abs(ray.Direction.Y)>.0001 then local t=(y-ray.Origin.Y)/ray.Direction.Y;if t>=0 then local p=ray.Origin+ray.Direction*t;return Vector3.new(p.X,y,p.Z)end end
 return Vector3.new(fallback.X,y,fallback.Z)
end

local function updateBuildGhost()
	if not buildMode or not buildGhost then return end
 if activeBuilder and not activeBuilder.Parent then activeBuilder=nil end
	local def = Constants.Buildings[buildMode]
 if not buildGhost:GetAttribute("RTS_ModelPreview130")and V9.Placement130.visualSpec(buildMode,teamId)then
  buildGhost:Destroy();buildGhost=ghostModelFor(buildMode)
 end
	local _, hit = V9.pointer()
	placementValid, placementTarget, currentFarmSpot = false, nil, nil
	V9.PlacementReason = nil
 V9.PlacementAnchored=false

 if V9.Placement130.isTower(buildMode)and not V9.Placement130.spec(buildMode,teamId)then
  V9.PlacementReason="PREPARING TOWER MODEL..."
 elseif V9.PendingBuild then
  V9.PlacementReason="CONFIRMING CONSTRUCTION..."
 elseif gold < (def.GoldCost or 0) then
		V9.PlacementReason = Constants.PlacementFeedback and Constants.PlacementFeedback.Reasons.NotEnoughGold or "NOT ENOUGH GOLD"
	elseif capacity.Build.Current + (def.BuildWeight or 0) > capacity.Build.Cap + 0.001 then
		V9.PlacementReason = Constants.PlacementFeedback and Constants.PlacementFeedback.Reasons.BuildCapacityFull or "BUILD CAPACITY FULL"
	elseif not V9.hasRequiredBuilding(def) then
		V9.PlacementReason = "REQUIRES " .. tostring(def.RequiresBuilding)
	end

	if def.RequiresFarmSpot then
  local FarmSizes=require(RTS.RTSFarmPlots68)
  buildGhost.PrimaryPart.Size=def.Size
		local spot = nearestFarmSpot(V9.placementGroundPoint(hit))
		if spot then
			currentFarmSpot = spot
   def=table.clone(def);def.Size=FarmSizes.footprint(spot,def.Size)
   buildGhost.PrimaryPart.Size=def.Size
   if not FarmSizes.validPlot(spot)then V9.PlacementReason="FARM PLOT NEEDS A VALID WORKSHOP SIZE"end
			buildGhost:PivotTo(spot.CFrame * CFrame.new(0, 0.55, 0))
			placementTarget = spot

			if not V9.PlacementReason then
				if spot:GetAttribute("Occupied") == true then
					V9.PlacementReason = Constants.PlacementFeedback and Constants.PlacementFeedback.Reasons.FarmPlotOccupied or "FARM PLOT OCCUPIED"
				elseif not localAreaClear(spot.CFrame,def.Size,"Farm")then
     V9.PlacementReason="FARM SITE BLOCKED"
				elseif not V9.Placement130.nearbyFriendlyUnit(unitsFolder,localTeamId(),player.UserId,spot.Position,Constants.Building.BuildRange)then
     V9.PlacementReason="PLACE NEAR A FRIENDLY UNIT"
				else
					placementValid = true
				end
			end
		else
			buildGhost:PivotTo(CFrame.new(hit + Vector3.new(0,0.55,0)))
			if not V9.PlacementReason then
				V9.PlacementReason = Constants.PlacementFeedback and Constants.PlacementFeedback.Reasons.NeedsFarmPlot or "FARM REQUIRES A FARM PLOT"
			end
		end
	else
		local groundHit=V9.placementGroundPoint(hit)
  if V9.PlacementTerrain and V9.PlacementTerrain:GetAttribute("RTS_NoBuild")or V9.Placement130.noBuild(map,buildMode,teamId,CFrame.new(groundHit)*CFrame.Angles(0,math.rad(buildRotation),0),def.Size)then V9.PlacementReason="KEEP NATURAL RIDGES AND CAVE ROUTES CLEAR"end
  local pos=groundHit -- Preserve fractional X/Z coordinates through preview and build request.
		local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(buildRotation), 0)
		if buildMode=="Gatehouse" then
			local snapped,found=GateLayout.snap(cf,buildingsFolder,player.UserId,def.Size.X)
			if found then cf=snapped;pos=cf.Position else V9.PlacementReason=V9.PlacementReason or "PLACE OVER A STRAIGHT ALLIED WALL" end
  elseif V9.Placement130.isTower(buildMode)then
   cf,V9.PlacementAnchored=V9.TerrainPlacement.snapTower(map,cf,def.Size,buildMode,teamId,{buildingsFolder},player.UserId);pos=cf.Position
		end
		local supported,supportReason
  if def.WaterTrap107 or def.WaterPlacement then supported,supportReason=require(RTS.RTSNavalFeatures107).waterPlacement(map,cf,def.Size)
  else supported,supportReason=V9.Placement130.resolve(map,buildMode,teamId,cf,def.Size)end
  if supported then cf=supported;pos=cf.Position else V9.PlacementReason=V9.PlacementReason or supportReason end
  V9.Placement130.positionPreview(buildGhost,buildMode,teamId,cf,def.Size,def.PlacementPivotHeight)
		placementTarget = cf

		if not V9.PlacementReason then
			if not V9.Placement130.nearbyFriendlyUnit(unitsFolder,localTeamId(),player.UserId,pos,Constants.Building.BuildRange)then
    V9.PlacementReason="PLACE NEAR A FRIENDLY UNIT"
 			elseif def.NavalOnly and not require(RTS.RTSExpansionDefinitions).nearWater(map,pos,buildMode=="OceanDock"and 28 or 18,buildMode)then
    V9.PlacementReason="CHOOSE A DRY SHORE BY WATER OR LAVA"
   elseif not localAreaClear(cf,def.Size,buildMode,supportReason,not(def.WaterTrap107 or def.WaterPlacement)) then
				V9.PlacementReason = Constants.PlacementFeedback and Constants.PlacementFeedback.Reasons.Blocked or "AREA BLOCKED"
			else
				placementValid = true
			end
		end
	end

	if (buildMode == "WallTower" or buildMode == "Gatehouse") and placementTarget and typeof(placementTarget) == "CFrame" then
		updateWallTowerPreviews(placementTarget)
	else
		clearWallTowerPreviews()
	end
	updateChainPreview(placementTarget)

 if def.RequiresFarmSpot then V9.PlacementIntent144:markPlots(spotMarkers,currentFarmSpot,VALID_COLOR,INVALID_COLOR)end
 local tint=V9.PendingBuild and Color3.fromRGB(225,190,80)or(placementValid and VALID_COLOR or INVALID_COLOR)
 if V9.TintedBuildGhost~=buildGhost or V9.BuildGhostTint~=tint then
  V9.TintedBuildGhost=buildGhost;V9.BuildGhostTint=tint
  for _,part in buildGhost:GetDescendants()do
   if part:IsA("BasePart")then part.Color=tint end
  end
 end

	local hotkey = Constants.BuildHotkeys and Constants.BuildHotkeys[buildMode]
	local prefix = string.format(
		V9.Mobile and "Placing %s%s • %dG • Tap to place" or "Placing %s%s • %dG • R rotate • RMB cancel",
		def.DisplayName or buildMode,
		not V9.Mobile and hotkey and (" [" .. hotkey .. "]") or "",
		def.GoldCost or 0
	)
	buildModeLabel.Text = V9.PlacementReason and (prefix .. "   •   ❌ " .. V9.PlacementReason) or (prefix ..(V9.PlacementAnchored and"   •   ✓ EDGE SNAPPED"or"   •   ✓ PLACE SITE · BUILDER REQUIRED"))
	-- touch: name, cost and the blocking reason only; the dock button cancels
	if V9.Mobile then buildModeLabel.Text=string.format("%s · %dG",def.DisplayName or buildMode,def.GoldCost or 0)..(V9.PlacementReason and("  ❌ "..V9.PlacementReason)or"  ✓") end
	buildModeLabel.TextColor3 = placementValid and Color3.fromRGB(150,240,165) or Color3.fromRGB(255,150,135)
end

local function confirmBuild()
 if not buildMode or not placementValid or V9.PendingBuild then return end
 local kind,builder=buildMode,activeBuilder
 local def=Constants.Buildings[kind]
 local target=def.RequiresFarmSpot and currentFarmSpot or placementTarget
 if def.ContinuousPlacement then BuildRequested:FireServer(kind,target,builder);return end
 V9.BuildRequestId=(V9.BuildRequestId or 0)+1
 -- chain holders stay in placement like Wall Towers: the next buoy shows its chain to this one
 local chain=def.ChainMaxSpan and typeof(target)=="CFrame"and{At=target.Position,Def=def,Used=#(V9.ChainChosen or{}),Partners=V9.ChainChosen or{}}or nil
 local request={Id=V9.BuildRequestId,Kind=kind,Builder=builder,Repeat=V9.isShiftDown()or chain~=nil or(V9.QOL115 and V9.QOL115.RepeatBuild),Chain=chain}
 V9.PendingBuild=request
 BuildRequested:FireServer(kind,target,builder,request.Repeat,request.Id)
 task.delay(10,function()
  if V9.PendingBuild~=request then return end
  V9.PendingBuild=nil
  showMessage("INFO","The server did not confirm this construction request.")
 end)
end

Events:WaitForChild("BuildRequested").OnClientEvent:Connect(function(id,accepted)
 local request=V9.PendingBuild
 if not request or request.Id~=id then return end
 V9.PendingBuild=nil
 if accepted and request.Chain and buildMode==request.Kind then
  for _,o in request.Chain.Partners do o.Used+=1 end -- planned sites fill a slot (real holders recount from the server)
  table.insert(V9.ChainSites,request.Chain)
 end
 if accepted and buildMode==request.Kind and activeBuilder==request.Builder and not request.Repeat then
  exitBuildMode()
 end
end)

-- =========================================================
-- LEFT CLICK / DRAG / RIGHT CLICK
-- =========================================================

function V9.selectWallPartner(other)
 if not V9.isWallNode(selectedBuilding)or not V9.isWallNode(other)or other==selectedBuilding then
  showMessage("INFO","Choose another completed Tower that you own.");return
 end
 V9.clearWallPair();V9.WallLinkTarget=other;setHighlight(other,true)
 V9.MobileDetails=true;V9.LastContextSignature=nil
 V9.refreshContextPanel()
end
local function clickSelect()
 if player:GetAttribute("RTS_OverlayOpen")==true then return end
 if V9.CommandMode=="CastSpell"and V9.Spellbook119 then local _,hit=V9.pointer();V9.Spellbook119:worldTap(hit);return end

	if buildMode then confirmBuild(); return end

	local target, hit = V9.pointer()
	if V9.CommandMode=="TouchMove" then
		if V9.IssuePointerCommand then V9.IssuePointerCommand(target,hit)end
		V9.CommandMode=nil
		return
	end
 local object = getRTSObject(target)
 if V9.QOL115 then
  if V9.QOL115:target(object,hit)then return end
  if not V9.CommandMode and(not object or object:GetAttribute("RTS_ObjectType")=="Building")then
   object=V9.QOL115:pickTroop(object,hit)or object
  end
 end

	if V9.CommandMode == "AttackMove" then
		if #selectedUnits > 0 then
			CommandRequested:FireServer(V9.commandName("AttackMove"), selectedUnits, hit, nil)
			createOrderMarker(hit, Color3.fromRGB(255,175,70))
		end
		V9.CommandMode = nil
		showMessage("INFO", "Attack-move order issued.")
		return
	elseif V9.CommandMode == "Follow" then
		if object and object:GetAttribute("RTS_ObjectType") == "Unit" and isFriendly(object) and object ~= selectedUnits[1] then
			CommandRequested:FireServer(V9.commandName("Follow"), selectedUnits, nil, object)
			showMessage("INFO", "Follow order issued.")
		else
			showMessage("INFO", "Follow: click a friendly unit.")
		end
		V9.CommandMode = nil
		return
	elseif V9.CommandMode == "Patrol" then
		if not V9.PatrolPointA then
			V9.PatrolPointA = hit
			createOrderMarker(hit, Color3.fromRGB(110,190,255))
			showMessage("INFO", "Patrol point A set. Click point B.")
		else
			CommandRequested:FireServer("Patrol", selectedUnits, V9.PatrolPointA, hit)
			createOrderMarker(hit, Color3.fromRGB(110,190,255))
			V9.PatrolPointA = nil
			V9.CommandMode = nil
			showMessage("INFO", "Patrol route created.")
		end
		return
	end

 local shift = V9.isShiftDown()
 if V9.WallPick then
  if V9.isWallNode(object)then V9.selectWallPartner(object)else showMessage("INFO","Select another completed Tower or Gatehouse.")end
  return
 end
 if shift and V9.isWallNode(selectedBuilding)and V9.isWallNode(object)and object~=selectedBuilding then
  V9.selectWallPartner(object);return
 end
	if not object then
		if not shift then clearSelections(); refreshActionPanels() end
		return
	end

	if object:GetAttribute("RTS_OutpostGuard")==true and isOwned(object)then
  local home
  for _,post in buildingsFolder:GetChildren()do if post:GetAttribute("RTS_NetworkId")==object:GetAttribute("RTS_OutpostId")then home=post;break end end
  if home then selectBuilding(home)end
  showMessage("INFO","This Outpost's patrol defends automatically; its guards cannot join an army.")
 elseif object:GetAttribute("RTS_ObjectType") == "Unit" and isOwned(object) then
		local unitType = object:GetAttribute("RTS_UnitType")
  local toggle=shift or(V9.Mobile and V9.TouchToggle101)
		local now = os.clock()
		if not toggle and unitType == lastClickedUnitType and now - lastClickAt <= ((Constants.Controls and Constants.Controls.DoubleClickWindow) or 0.40) then
			-- Ctrl flips the default scope (Constants.Controls.DoubleClickVisibleOnly).
			if V9.isControlDown() ~= (Constants.Controls.DoubleClickVisibleOnly == true) then
				selectSameTypeOnScreen(unitType)
			else
				V9.selectSameTypeEverywhere(unitType)
			end
			if #selectedUnits > 1 then showMessage("INFO", "Selected "..#selectedUnits.." × "..tostring((Constants.Units[unitType] or {}).DisplayName or unitType)..".") end
  elseif toggle then
   setUnitSelection(V9.SelectionTools101.toggle(Constants,selectedUnits,object,player.UserId),false)
  else setUnitSelection({object},false)end
  if toggle then lastClickedUnitType,lastClickAt=nil,0 else lastClickedUnitType,lastClickAt=unitType,now end
  V9.LastClickedBuilding=nil
	elseif object:GetAttribute("RTS_ObjectType") == "Building" and isFriendly(object) then
  local kind=object:GetAttribute("RTS_BuildingType")
  local now=os.clock()
  local last=V9.LastClickedBuilding
  if not shift and last and last.Kind==kind and now-last.At<=((Constants.Controls and Constants.Controls.DoubleClickWindow) or 0.40) then
   V9.selectSameBuildings(object,V9.isControlDown()~=(Constants.Controls.DoubleClickVisibleOnly==true))
   if #V9.BuildingGroup>1 then showMessage("INFO","Selected "..#V9.BuildingGroup.." × "..displayBuildingName(kind,object)..". Recruits are spread over all of them.")end
   V9.LastClickedBuilding=nil
  else
   selectBuilding(object)
   V9.LastClickedBuilding={Kind=kind,At=now}
  end
  lastClickedUnitType=nil
	else
		if not shift then clearSelections() end
	end
	refreshActionPanels()
end

local function finishDragSelection(current)
	local minX, maxX = math.min(leftDownPos.X,current.X), math.max(leftDownPos.X,current.X)
	local minY, maxY = math.min(leftDownPos.Y,current.Y), math.max(leftDownPos.Y,current.Y)
	local list = {}
	for _, u in ipairs(allOwnedUnits()) do
		local p = objectPosition(u)
		if p then
			local sp, visible = camera:WorldToScreenPoint(p)
			if visible and sp.Z > 0 and sp.X >= minX and sp.X <= maxX and sp.Y >= minY and sp.Y <= maxY then table.insert(list,u) end
		end
	end
 if V9.isControlDown()then
  local remove={};for _,u in list do remove[u]=true end
  local keep={};for _,u in selectedUnits do if not remove[u]then keep[#keep+1]=u end end
  setUnitSelection(keep,false)
 else setUnitSelection(list,V9.isShiftDown())end
 refreshActionPanels()
end

createOrderMarker = function(position, markerColor)
	if typeof(position) ~= "Vector3" then return end
	local marker = Instance.new("Part")
	marker.Name = "RTS_OrderMarker"
	marker.Shape = Enum.PartType.Cylinder
	marker.Size = Vector3.new(0.12, 2.8, 2.8)
	marker.CFrame = CFrame.new(position + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanTouch = false
	marker.CanQuery = false
	marker.Material = Enum.Material.Neon
	marker.Color = markerColor or Color3.fromRGB(100, 255, 120)
	marker.Transparency = 0.15
	marker.Parent = workspace
	Debris:AddItem(marker, 0.28)
end

local function issueRightClickCommand(capturedTargetPart, capturedHitPos)
 if V9.Spellbook119 and V9.Spellbook119.CancelledRight119 then V9.Spellbook119.CancelledRight119=false;return end
 if V9.Spellbook119 and V9.Spellbook119.Aiming then V9.Spellbook119:cancel("Spell kept ready");return end
	if gamePhase ~= "Playing" then return end
	if buildMode then exitBuildMode(); return end

	local targetPart = capturedTargetPart
	local object = getRTSObject(targetPart)
	local hitPos = capturedHitPos
	if typeof(hitPos) ~= "Vector3" then return end

	if #selectedUnits > 0 then
		if object and isEnemy(object) then
			local attackers = {}
			local targetIsBuilding = object:GetAttribute("RTS_ObjectType") == "Building"

			for _, unit in ipairs(selectedUnits) do
				local def = Constants.Units[unit:GetAttribute("RTS_UnitType")]
				if def then
					local canAttack = targetIsBuilding and def.CanAttackBuildings == true
						or (not targetIsBuilding and def.CanAttackUnits == true)
					if canAttack and require(RTS.RTSExpansionDefinitions).canTarget(def,object)and(not def.FarmOnly or object:GetAttribute("RTS_BuildingType")=="Farm")then table.insert(attackers, unit) end
				end
			end

			if #attackers > 0 then
				CommandRequested:FireServer(V9.commandName("Attack"), attackers, nil, object)
				createOrderMarker(hitPos, Color3.fromRGB(255,90,80))
			else
    if object:GetAttribute("RTS_TargetLayer")=="Air"or object:GetAttribute("RTS_TargetLayer")=="Sea"then showMessage("INFO","These troops cannot attack that target. Use an appropriate counter.");return end
				CommandRequested:FireServer(V9.commandName("Move"), selectedUnits, hitPos, nil)
				createOrderMarker(hitPos, Color3.fromRGB(100,255,120))
			end
			return
		end

		if object and isFriendly(object) and object:GetAttribute("RTS_ObjectType") == "Unit" then
   if require(RTS.RTSTransportRules).isTransport(Constants,object)then
    local ids={};for _,unit in selectedUnits do ids[#ids+1]=unit:GetAttribute("RTS_NetworkId")end
    Events.ExpansionAction:FireServer("Board",object:GetAttribute("RTS_NetworkId"),ids)
    createOrderMarker(hitPos,Color3.fromRGB(218,185,109));return
   end
   if(Constants.Units[object:GetAttribute("RTS_UnitType")]or{}).WagonCapacity then -- War Wagon: load the selected archers (server filters)
    local riders={};for _,unit in selectedUnits do if unit~=object then riders[#riders+1]=unit end end
    if #riders>0 then V9.GarrisonRequested:FireServer("EnterGroup",riders,object);createOrderMarker(hitPos,Color3.fromRGB(225,205,120));return end
   end
			local hp = tonumber(object:GetAttribute("RTS_Health")) or 0
			local maxHP = tonumber(object:GetAttribute("RTS_MaxHealth")) or 0
			if maxHP > 0 and hp < maxHP then
				local surgeons = {}
				for _, unit in ipairs(selectedUnits) do
					if unit:GetAttribute("RTS_UnitType") == "Surgeon" then table.insert(surgeons, unit) end
				end
				if #surgeons > 0 then
					CommandRequested:FireServer(V9.commandName("Heal"), surgeons, nil, object)
					createOrderMarker(hitPos, Color3.fromRGB(100,240,175))
					return
				end
			end
		end

		if object and isFriendly(object) and object:GetAttribute("RTS_ObjectType") == "Building" then
   if object:GetAttribute("RTS_UnderConstruction")==true and isOwned(object)then
    local builders={}
    for _,unit in ipairs(selectedUnits)do if unit:GetAttribute("RTS_UnitType")=="Builder"then builders[#builders+1]=unit end end
    if #builders>0 then
     CommandRequested:FireServer("AssistBuild",builders,nil,object)
     createOrderMarker(hitPos,Color3.fromRGB(223,190,116));return
    end
   end
			local damaged = (tonumber(object:GetAttribute("RTS_Health")) or 0) < (tonumber(object:GetAttribute("RTS_MaxHealth")) or 0)
			if damaged then
				local repairers = {}
				for _, unit in ipairs(selectedUnits) do
					if(Constants.Units[unit:GetAttribute("RTS_UnitType")]or{}).CanRepair then table.insert(repairers,unit)end
				end
				if #repairers > 0 then
					CommandRequested:FireServer(V9.commandName("Repair"), repairers, nil, object)
					createOrderMarker(hitPos, Color3.fromRGB(90,190,255))
					return
				end
			end

			local buildingType = object:GetAttribute("RTS_BuildingType")
			local garrisonRule = Constants.Garrison and Constants.Garrison.Buildings and Constants.Garrison.Buildings[buildingType]
			if garrisonRule then
    V9.GarrisonRequested:FireServer("EnterGroup",selectedUnits,object)
    createOrderMarker(hitPos,Color3.fromRGB(225,205,120));return
			end
		end

		CommandRequested:FireServer(V9.commandName("Move"), selectedUnits, hitPos, nil)
		createOrderMarker(hitPos, Color3.fromRGB(100,255,120))
		return
	end

end
V9.IssuePointerCommand=issueRightClickCommand

-- =========================================================
-- V9 BUILDING CONTEXT MENUS / MINIMAP / FOG
-- =========================================================

function V9.refreshContextPanel()
	if not selectedBuilding and #selectedUnits==1 and selectedUnits[1].Parent then
		local unit=selectedUnits[1];local kind=unit:GetAttribute("RTS_UnitType");local def=Constants.Units[kind]
		if def then
			local signature=kind
   if V9.LastContextBuilding==unit and V9.LiveUnitLabel and V9.LiveUnitLabel.Parent then
    V9.LiveUnitLabel.Text=string.format("HP %d / %d · Base damage %d · Range %s",math.ceil(unit:GetAttribute("RTS_Health")or 0),unit:GetAttribute("RTS_MaxHealth")or def.MaxHealth,def.AttackDamage or 0,tostring(def.AttackRange))
    if kind=="BeastTamer"then V9.LiveUnitLabel.Text..="\nHounds "..tostring(unit:GetAttribute("RTS_PackCount")or 0).."/2 · "..((unit:GetAttribute("RTS_MarkUntil")or 0)>workspace:GetServerTimeNow()and"Marked target: pursuing"or"Following handler")end
   end
			if V9.LastContextBuilding~=unit or V9.LastContextSignature~=signature then
				V9.clearContextPanel();V9.LastContextBuilding=unit;V9.LastContextSignature=signature
				V9.contextLabel(require(RTS.RTSTransportRules).displayName(Constants,kind,unit):upper(),24,1).Font=Enum.Font.FredokaOne
				V9.contextLabel((def.Role or "").."\n"..(def.Tooltip or ""),0,2)
				local counter=V9.contextLabel(def.CounterHint or "",0,3);counter.TextXAlignment=Enum.TextXAlignment.Left
				V9.LiveUnitLabel=V9.contextLabel(string.format("HP %d / %d • Base damage %d • Base range %s",math.ceil(unit:GetAttribute("RTS_Health") or 0),unit:GetAttribute("RTS_MaxHealth") or def.MaxHealth,def.AttackDamage or 0,tostring(def.AttackRange)),0,4)
				V9.contextButton(kind=="BeastTamer"and"STOP / RECALL HOUNDS"or"STOP CURRENT ORDERS",5,function() V9.CommandMode=nil;V9.PatrolPointA=nil;CommandRequested:FireServer("Stop",{unit}) end)
			end
			V9.ContextPanel.Visible=V9.MobileDetails==true
			return
		end
	end
	if not selectedBuilding
		or not selectedBuilding.Parent
		or not isOwned(selectedBuilding) then

		if V9.LastContextBuilding ~= nil then
			V9.clearContextPanel()
			V9.ContextPanel.Visible = false
			V9.LastContextBuilding = nil
			V9.LastContextSignature = nil
		end

		return
	end

	local buildingType = selectedBuilding:GetAttribute("RTS_BuildingType")
	local def = buildingType == "Castle" and Constants.Castle or Constants.Buildings[buildingType]
	if not def then return end

	local signatureParts = {
		buildingType,
  tostring(V9.WallLinkTarget),tostring(GateLayout.linkCount(selectedBuilding,buildingsFolder)),
		tostring(selectedBuilding:GetAttribute("RTS_GarrisonCount") or 0),
  tostring(selectedBuilding:GetAttribute("RTS_UnloadStatus")or""),
		tostring(selectedBuilding:GetAttribute("RTS_Researching") or ""),
  tostring(selectedBuilding:GetAttribute("RTS_GateMode")or"Auto"),
  tostring(selectedBuilding:GetAttribute("RTS_UnderConstruction")==true),
  tostring(selectedBuilding:GetAttribute("RTS_Level")or 1),tostring(selectedBuilding:GetAttribute("RTS_HornActive")==true),
		tostring(V9.PerkStatus and table.concat(V9.PerkStatus.Chosen,",")or ""),
	}

	if true then
		for _, upgradeId in ipairs(Constants.UpgradeOrder or {}) do
			table.insert(
				signatureParts,
				V9.Secrets["RTS_Upgrade_" .. upgradeId] == true and "1" or "0"
			)
		end
	end

 if buildingType=="Gatehouse"and V9.GateStatusLabel and V9.GateStatusLabel.Parent then
  V9.GateStatusLabel.Text=selectedBuilding:GetAttribute("RTS_UnderConstruction")==true and "Controls unlock when construction finishes."or("Gate: "..(selectedBuilding:GetAttribute("RTS_GateStatus")or"Closed"))
 end
  if V9.LastContextBuilding==selectedBuilding then
  if V9.LiveConstructionLabel and V9.LiveConstructionLabel.Parent then
   local status=selectedBuilding:GetAttribute("RTS_ConstructionStatus")or"Building"
   local remaining=selectedBuilding:GetAttribute("RTS_ConstructionCancelIn")
   V9.LiveConstructionLabel.Text=string.format("%d%% · %s · %d Builders%s",
    math.floor((selectedBuilding:GetAttribute("RTS_ConstructionProgress")or 0)*100),status,selectedBuilding:GetAttribute("RTS_ConstructionWorkers")or 0,
    remaining and("\nReturn a Builder within "..remaining.."s to keep this site.")or"")
  end
  if V9.LiveResearchLabel and V9.LiveResearchLabel.Parent then
   local id=selectedBuilding:GetAttribute("RTS_Researching");local rule=id and Constants.Upgrades[id]
   V9.LiveResearchLabel.Text=rule and string.format("Researching %s · %d%%",rule.DisplayName or id,(selectedBuilding:GetAttribute("RTS_ResearchProgress")or 0)*100)or""
  end
  if V9.LiveWallRepairLabel and V9.LiveWallRepairLabel.Parent and buildingType=="LinkedWall"then
   local progress=selectedBuilding:GetAttribute("RTS_WallRepairProgress")
   V9.LiveWallRepairLabel.Text=progress and string.format("%s · %d%% of 30s active work",selectedBuilding:GetAttribute("RTS_RepairStatus")or"Repair",math.floor(progress*100))or"Repair · 30s active work"
  end
  if V9.LiveIncomeLabel and V9.LiveIncomeLabel.Parent then
   V9.LiveIncomeLabel.Text=string.format("Current income: %.1f gold/min",(selectedBuilding:GetAttribute("RTS_IncomePerTick")or Constants.Economy.FarmIncome)*60/math.max(1,incomeInterval))
  end
 end
 local signature = table.concat(signatureParts, "|")

	if V9.LastContextBuilding == selectedBuilding
		and V9.LastContextSignature == signature then
		return
	end

	V9.LastContextBuilding = selectedBuilding
	V9.LastContextSignature = signature

	V9.clearContextPanel()
	V9.ContextPanel.Visible = false

	local hasContent = false
 -- Management is now a direct selection-card action.
	V9.contextLabel(((def.DisplayName or buildingType)..(buildingType=="Keep"and(" · Level "..tostring(selectedBuilding:GetAttribute("RTS_Level")or 1))or"")):upper(), 30, 1).Font = Enum.Font.FredokaOne
	-- Descriptions stay in tooltips and the optional building details view.
 if buildingType=="LinkedWall"then V9.LiveWallRepairLabel=V9.contextLabel("Repair · 30s active work",48,3)end
 if buildingType=="Warhorn"then V9.contextLabel(selectedBuilding:GetAttribute("RTS_HornActive")==true and"Horn sounding · defenses nearby take 18% less damage."or"Silent · assign your Hornbearer to operate this Warhorn.",48,3)end

	 if selectedBuilding:GetAttribute("RTS_UnderConstruction")==true then
  local site=selectedBuilding
  V9.LiveConstructionLabel=V9.contextLabel("Preparing construction…",48,4)
  V9.contextButton("Assign nearest idle Builder",5,function()
   local best,score
   for _,unit in ipairs(V9.findIdleBuilders())do
    local p=objectPosition(unit);local target=objectPosition(site)
    local d=p and target and(p-target).Magnitude
    if d and(not score or d<score)then best,score=unit,d end
   end
   if best then CommandRequested:FireServer("AssistBuild",{best},nil,site)
   else showMessage("INFO","No idle Builder is available. Train one at your castle, or select a Builder and right-click this site.")end
  end).Name="ResumeConstruction"
  local refund=math.floor((def.GoldCost or 0)*Constants.Building.RefundOnCancel)
  local armed=0
  local cancel
  cancel=V9.contextButton("Cancel construction · "..refund.."G refund",6,function()
   if os.clock()<armed then CommandRequested:FireServer("CancelConstruction",{site});armed=0
   else armed=os.clock()+4;cancel.Text="Cancel for "..refund.."G? Tap again.";task.delay(4,function()if cancel.Parent then cancel.Text="Cancel construction · "..refund.."G refund"end end)end
  end);cancel.Name="CancelConstruction"
  V9.ContextPanel.Visible=V9.MobileDetails==true
  return
 end
 if V9.isWallNode(selectedBuilding)then
  hasContent=true
  local source=selectedBuilding;local partner=V9.WallLinkTarget
  local linked=partner and require(RTS.RTSWallRules108).find(buildingsFolder,source,partner)
  V9.contextLabel(string.format("%d / 2 walls · %d stud reach",GateLayout.linkCount(source,buildingsFolder),Constants.Buildings.WallTower.LinkRange),24,6)
  V9.contextButton(partner and(linked and"Disconnect pair"or"Connect pair")or"Connect…",8,function()
   if partner and partner.Parent then CommandRequested:FireServer(linked and"UnlinkWall"or"LinkWall",{source,partner})
   else V9.WallPick=true;V9.MobileDetails=false;showMessage("INFO","Choose another Tower.")end
  end).Name=linked and"DisconnectWall"or"ConnectWall"
  if not partner then V9.contextButton("Disconnect walls",9,function()CommandRequested:FireServer("UnlinkWall",{source})end).Name="DisconnectWalls"end
 end
 if buildingType=="LinkedWall"then
  hasContent=true
  local wall=selectedBuilding
  V9.contextButton("Disconnect wall",8,function()CommandRequested:FireServer("UnlinkWall",{wall})end).Name="DisconnectWall"
 end
 if (buildingType=="Keep"or buildingType=="Barracks"or buildingType=="Stable"or buildingType=="ArcheryRange"or buildingType=="SiegeWorkshop"or buildingType=="Hospital")and Constants.Upgrades then
		hasContent = true
		local order = 10
		for _, upgradeId in ipairs(Constants.UpgradeOrder or {}) do
			local upgrade = Constants.Upgrades[upgradeId]
			if upgrade and(upgrade.Building==buildingType or table.find(upgrade.Buildings or{},buildingType))then
				local researched = V9.Secrets["RTS_Upgrade_" .. upgradeId] == true
    local researching=selectedBuilding:GetAttribute("RTS_Researching")==upgradeId
				local text = researched
					and ("✓ " .. (upgrade.DisplayName or upgradeId) .. " — RESEARCHED")
					or string.format("%s — %dG · %s", upgrade.DisplayName or upgradeId, upgrade.GoldCost or 0, require(RTS.RTSResearchRules78).timeLabel(upgrade.ResearchTime))
				local button = V9.contextButton(text, order, function()
					if not researched and not researching then V9.UpgradeRequested:FireServer(upgradeId, selectedBuilding) end
				end)
				button.Name="Research_"..upgradeId
    button.AutoButtonColor=not researched and not researching;button.TextColor3=researched and Color3.fromRGB(142,168,151)or Color3.fromRGB(235,235,230)
    V9.attachTooltip(button, upgrade.Description or "")
				order += 1
			end
		end
	elseif buildingType=="Blacksmith"or buildingType=="NavalResearch"or buildingType=="Market"or buildingType=="Bank"then
  hasContent=true
  local target=selectedBuilding
  local button=V9.contextButton(buildingType=="NavalResearch"and"Open naval research"or buildingType=="Blacksmith"and"Open research tree"or(buildingType=="Bank"and"Open loan charter"or"Open investments"),10,function()V9.DevelopmentView:open(target,(buildingType=="Blacksmith"or buildingType=="NavalResearch")and"Research"or"Economy")end)
  button.Name="OpenSpecialistManagement"
 elseif buildingType=="Gatehouse" then
  hasContent=true
  local gate=selectedBuilding
  local mode=gate:GetAttribute("RTS_GateMode")or"Auto"
  local under=gate:GetAttribute("RTS_UnderConstruction")==true
  V9.GateStatusLabel=V9.contextLabel(under and "Controls unlock when construction finishes."or("Gate: "..(gate:GetAttribute("RTS_GateStatus")or"Closed")),26,4)
  local row=Instance.new("Frame");row.Name="GateControls";row.BackgroundTransparency=1;row.Size=UDim2.new(1,0,0,40);row.LayoutOrder=5;row.Parent=V9.ContextPanel
  for index,id in ipairs(Constants.GateControls.Order)do
   local rule=Constants.GateControls.Modes[id]
   local b=Instance.new("TextButton");b.Name="GateMode_"..id;b.Text=(mode==id and "✓ "or"")..rule.DisplayName
   b.Position=UDim2.new((index-1)/3,0,0,0);b.Size=UDim2.new(1/3,-5,0,40)
   b.Font=Enum.Font.BuilderSansBold;b.TextSize=12;b.TextWrapped=true;b.BorderSizePixel=0
   b.BackgroundColor3=mode==id and Color3.fromRGB(65,91,80)or Color3.fromRGB(43,54,62)
   b.TextColor3=under and Color3.fromRGB(125,135,140)or Color3.fromRGB(232,236,231)
   b.Active=not under and mode~=id;b.AutoButtonColor=b.Active;b.Parent=row;addCorner(b,4)
   b.Activated:Connect(function()
    if not under and gate.Parent and gate:GetAttribute("RTS_GateMode")~=id then
     CommandRequested:FireServer("SetGateMode",{gate},nil,id)
    end
   end)
   V9.attachTooltip(b,rule.Description)
  end
 elseif buildingType == "Chapel" then
		hasContent = true
		V9.contextLabel("Trains Wizards; extends the living King's aura by 5 studs. Your lobby covenant stays locked.", 56, 5)
		V9.contextButton("Open the King's Council", 10, function()
			if V9.Hud then V9.Hud.PerkView:open()end
		end)
	end

	 local researching=selectedBuilding:GetAttribute("RTS_Researching")
 if researching then
  local target=selectedBuilding;local upgrade=Constants.Upgrades[researching]
  V9.LiveResearchLabel=V9.contextLabel("",32,3)
  local refund=math.floor((upgrade and upgrade.GoldCost or 0)*Constants.Research.CancelRefund)
  local button=V9.contextButton("Cancel research · "..refund.."G refund",4,function()CommandRequested:FireServer("CancelResearch",{target})end)
  button.Name="CancelResearch"
 end
 local producer=productionList(selectedBuilding)
 if producer and #producer>0 then
  local target=selectedBuilding
  V9.contextButton("Cancel active recruit · 80% refund",63,function()V9.ProductionQueueRequested:FireServer("CancelActive",target)end).Name="CancelActiveRecruit"
  V9.contextButton("Cancel waiting recruits · 80% refund",64,function()V9.ProductionQueueRequested:FireServer("CancelAllQueued",target)end).Name="CancelWaitingRecruits"
 end
 if buildingType=="Farm"then V9.LiveIncomeLabel=V9.contextLabel("",32,50)end
 local garrisonRule = Constants.Garrison and Constants.Garrison.Buildings and Constants.Garrison.Buildings[buildingType]
	if garrisonRule then
		hasContent = true
		local count = tonumber(selectedBuilding:GetAttribute("RTS_GarrisonCount")) or 0
		local blocked=selectedBuilding:GetAttribute("RTS_UnloadStatus")
  V9.contextLabel(string.format("Garrison: %d / %d",count,garrisonRule.Capacity or 0)..(blocked and("\n"..blocked)or""),blocked and 64 or 28,40)
		V9.contextButton("EXIT ALL GARRISONED UNITS", 41, function()
			V9.GarrisonRequested:FireServer("ExitAll", nil, selectedBuilding)
		end)
	end

	if buildingType == "Hospital" then
		hasContent = true
		V9.contextLabel(string.format("Healing: %g HP/s inside", def.HealPerSecond or 0), 28, 50)
	elseif def.ShipRepairRadius then
  hasContent=true
  V9.contextLabel(string.format("Ship repair: %g HP/s · %g-stud range\nBegins after %gs without damage or attacks. No recruitment.",def.ShipRepairPerSecond,def.ShipRepairRadius,def.ShipRepairCombatLock),64,50)
	elseif buildingType == "Market" then
		hasContent = true
		V9.contextLabel("No passive income. Manage contracts: 3.5 minutes, principal +20% profit.", 48, 50)
	end

	V9.ContextPanel.Visible = V9.MobileDetails==true
end

function V9.refreshActionAvailability()
 for _,button in buildPanel:GetChildren()do if button:IsA("TextButton")then
  local kind=button:GetAttribute("BuildingType");local def=Constants.Buildings[kind]
  if def then
   local reason
   local battlefield=workspace:FindFirstChild("RTSMap")
   if def.NavalOnly and(not battlefield or battlefield:GetAttribute("RTS_NavalEnabled")~=true)then reason="No naval access"
   elseif V9.buildingLimitReached(kind)then reason="Limit reached"
   elseif not V9.hasRequiredBuilding(def)then reason="Needs "..displayBuildingName(def.RequiresBuilding)
   elseif capacity.Build.Current+(def.BuildWeight or 0)>capacity.Build.Cap+.001 then reason="Need Builder Hut"
   elseif gold<def.GoldCost then reason="Need "..math.ceil(def.GoldCost-gold).."G"
   elseif kind=="Outpost"and capacity.Units.Cap-capacity.Units.Current<Constants.Outpost.GuardHousing then reason="Need 5 housing"end
   if not reason then for id,perk in Constants.King.Perks do
    if perk.UnlockBuilding==kind and(not V9.PerkStatus or not V9.PerkStatus.Chosen or V9.PerkStatus.Chosen[1]~=id)then reason=perk.Name.." covenant";break end
   end end
   button.Active=reason==nil
   button.Text=(def.DisplayName or kind).."\n"..(reason or(def.GoldCost.."G · "..def.BuildTime.."s"))
   button.TextColor3=reason and V9.Theme90.Muted or V9.Theme90.Text
  end
 end end
 local building=floatingTargetBuilding
 for _,button in floatingTrainButtons:GetChildren()do if button:IsA("TextButton")then
  local id=button:GetAttribute("UnitType");local def=id and Constants.Units[id]
  if def then
   local available,reason=V9.recruitmentState(id)
   available=available and building~=nil and building.Parent~=nil
   button.Active=available
   button.Text=require(RTS.RTSTransportRules).displayName(Constants,id,building).."\n"..reason
   button.TextColor3=available and V9.Theme90.Text or V9.Theme90.Muted
  end
 end end
end

function V9.findIdleBuilders()
 if V9.SelectionTools101 then return V9.SelectionTools101.filter(Constants,allOwnedUnits(),"IdleWorkers",player.UserId)end
	local list = {}
	for _, unit in ipairs(allOwnedUnits()) do
		if unit:GetAttribute("RTS_UnitType") == "Builder"
			and unit:GetAttribute("RTS_Busy") ~= true
			and unit:GetAttribute("RTS_Garrisoned") ~= true then
			table.insert(list, unit)
		end
	end
	return list
end

function V9.selectIdleBuilder()
	local builders = V9.findIdleBuilders()
	V9.IdleBuilderButton.Text = string.format("IDLE BUILDER (%d)  [.]", #builders)
	if #builders == 0 then
		showMessage("INFO", "No idle Builders.")
		return
	end
	V9.IdleBuilderIndex = ((V9.IdleBuilderIndex or 0) % #builders) + 1
	setUnitSelection({builders[V9.IdleBuilderIndex]}, false)
	if V9.Camera then V9.Camera:focus(objectPosition(builders[V9.IdleBuilderIndex])) end
	refreshActionPanels()
end

V9.IdleBuilderButton.Activated:Connect(V9.selectIdleBuilder)
V9.attachTooltip(V9.IdleBuilderButton, "Cycles through Builders that are not currently constructing or following another order.")

function V9.computeMapBounds()
	if V9.MapBounds then return V9.MapBounds end
	if not map or not map.Parent then return nil end
	local playable = map:GetAttribute("RTS_PlayableSizeStuds")
	if typeof(playable) == "number" and playable > 0 and playable < math.huge then
		local half = playable/2
		V9.MapBounds = {MinX=-half,MaxX=half,MinZ=-half,MaxZ=half}
		return V9.MapBounds
	end

	local minX, maxX, minZ, maxZ
	for _, part in ipairs(map:GetDescendants()) do
		if part:IsA("BasePart") then
			local halfX = part.Size.X * 0.5
			local halfZ = part.Size.Z * 0.5
			minX = minX and math.min(minX, part.Position.X-halfX) or part.Position.X-halfX
			maxX = maxX and math.max(maxX, part.Position.X+halfX) or part.Position.X+halfX
			minZ = minZ and math.min(minZ, part.Position.Z-halfZ) or part.Position.Z-halfZ
			maxZ = maxZ and math.max(maxZ, part.Position.Z+halfZ) or part.Position.Z+halfZ
		end
	end

	if not minX then return nil end
	V9.MapBounds = {MinX=minX, MaxX=maxX, MinZ=minZ, MaxZ=maxZ}
	return V9.MapBounds
end

function V9.worldToMinimap(position)
	local bounds = V9.computeMapBounds()
	if not bounds then return nil end
	local width = math.max(1, bounds.MaxX-bounds.MinX)
	local depth = math.max(1, bounds.MaxZ-bounds.MinZ)
	return math.clamp((position.X-bounds.MinX)/width,0,1), math.clamp((position.Z-bounds.MinZ)/depth,0,1)
end

function V9.minimapToWorld(xScale, yScale)
	local bounds = V9.computeMapBounds()
	if not bounds then return nil end
	return Vector3.new(
		bounds.MinX + (bounds.MaxX-bounds.MinX)*xScale,
		0,
		bounds.MinZ + (bounds.MaxZ-bounds.MinZ)*yScale
	)
end

function V9.setLocalHidden(object, hidden)
	if not object or not object.Parent then return end

	local visible = not hidden

	-- Critical performance fix:
	-- Do NOT rewrite LocalTransparencyModifier on every fog tick if visibility
	-- has not actually changed. Large castle models can contain hundreds of parts.
	if V9.Visibility[object] == visible then
		return
	end

	V9.Visibility[object] = visible

	for _, descendant in ipairs(V9.getVisualParts(object)) do
		if descendant and descendant.Parent then
			descendant.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

function V9.friendlyVisionSources()
	local sources = {}

	if humanoidRootPart and humanoidRootPart.Parent then
		table.insert(sources, {
			Position = humanoidRootPart.Position,
			RadiusSquared = 45 * 45,
		})
	end

	for _, unit in ipairs(unitsFolder and unitsFolder:GetChildren() or {}) do
		if unit:IsA("Model")
			and unit.Parent
			and isFriendly(unit)
			and unit:GetAttribute("RTS_Garrisoned") ~= true then

			local p = objectPosition(unit)
			if p then
				local radius = V9.getUnitVision(unit)
				table.insert(sources, {
					Position = p,
					RadiusSquared = radius * radius,
				})
			end
		end
	end

	for _, building in ipairs(buildingsFolder and buildingsFolder:GetChildren() or {}) do
		if building:IsA("Model")
			and building.Parent
			and isFriendly(building)
			and building:GetAttribute("RTS_UnderConstruction") ~= true then

			local p = objectPosition(building)
			if p then
				local radius = V9.getBuildingVision(building)
				table.insert(sources, {
					Position = p,
					RadiusSquared = radius * radius,
				})
			end
		end
	end

	for _, castle in ipairs(V9.getMapCastles()) do
		if castle.Parent and isFriendly(castle) then
			local p = objectPosition(castle)
			if p then
				local radius = Constants.Castle.VisionRadius or 70
				table.insert(sources, {
					Position = p,
					RadiusSquared = radius * radius,
				})
			end
		end
	end

	return sources
end

function V9.isVisibleToPlayer(object, sources)
	if isFriendly(object) or isOwned(object) then return true end

	local p = objectPosition(object)
	if not p then return true end

	for _, source in ipairs(sources) do
		local dx = p.X - source.Position.X
		local dz = p.Z - source.Position.Z

		if dx * dx + dz * dz <= source.RadiusSquared then
			return true
		end
	end

	return false
end

function V9.updateFog()
	-- The server streams only authorized visible objects, including footprint visibility.
	-- A second center-distance test here would hide visible castle approaches.
end

function V9.getOrCreateMinimapDot(object)
	local dot = V9.MinimapDotCache[object]

	if dot and dot.Parent then
		return dot
	end

	dot = Instance.new("Frame")
	dot.Name = "TrackedDot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BorderSizePixel = 0
	dot.ZIndex = 302
	dot.Parent = V9.MinimapDots
	addCorner(dot, 99)

	V9.MinimapDotCache[object] = dot
	return dot
end

function V9.updateMinimapDot(object, color, size, seen)
	if not object or not object.Parent then return end

	if isEnemy(object) and V9.Visibility[object] == false then
		local hiddenDot = V9.MinimapDotCache[object]
		if hiddenDot then hiddenDot.Visible = false end
		seen[object] = true
		return
	end

	local p = objectPosition(object)
	if not p then return end

	local x, y = V9.worldToMinimap(p)
	if not x then return end

	local dot = V9.getOrCreateMinimapDot(object)
	dot.Size = UDim2.fromOffset(size or 5, size or 5)
	dot.Position = UDim2.fromScale(x, y)
	dot.BackgroundColor3 = color
	dot.Visible = true
	seen[object] = true
end

function V9.drawMinimapTerrain()
	local team=player:GetAttribute("RTS_TeamId")
 if V9.MinimapTerrainMap == map and V9.MinimapTerrainTeam==team then return end
 V9.MinimapTerrainTeam=team
	if V9.MinimapTerrain then V9.MinimapTerrain:Destroy() end
	if not map or not map.Parent then return end
	local bounds = V9.computeMapBounds()
	if not bounds then return end
	V9.MinimapTerrainMap = map
	local terrain = Instance.new("Frame")
	terrain.Name = "Terrain"; terrain.Size = UDim2.fromScale(1,1)
	terrain.BackgroundColor3 = Color3.fromRGB(67,88,57); terrain.BorderSizePixel = 0
	terrain.ZIndex = 300; terrain.ClipsDescendants = true; terrain.Parent = V9.MinimapDots
	V9.MinimapTerrain = terrain
 require(RTS.RTSTerritoryView).decorate(terrain,map,team,V9.worldToMinimap)
	for _,part in ipairs(map:GetDescendants()) do
		if part:IsA("BasePart") then
			local kind = part:GetAttribute("RTS_MapObjectType")
			local bridge = part:GetAttribute("RTS_BridgeWalkable") == true
			local barrier=part.Name=="SheerRockFace"
   local ridge=part.Name=="GrassyCrest"
   local entry=part:GetAttribute("RTS_TunnelEntrance")==true
   if kind == "Water" or bridge or barrier or ridge or entry then
				local x,y = V9.worldToMinimap(part.Position)
				local mark = Instance.new("Frame");mark.AnchorPoint = Vector2.new(0.5,0.5)
				mark.Position = UDim2.fromScale(x,y)
				mark.Size = UDim2.fromScale(part.Size.X/(bounds.MaxX-bounds.MinX),part.Size.Z/(bounds.MaxZ-bounds.MinZ))
				mark.Rotation = -part.Orientation.Y;mark.BorderSizePixel = 0
				mark.BackgroundColor3 = barrier and Color3.fromRGB(118,125,116)or ridge and Color3.fromRGB(110,132,93)or entry and Color3.fromRGB(211,184,118)or bridge and Color3.fromRGB(166,149,104) or Color3.fromRGB(48,115,148)
				mark.ZIndex = entry and 303 or barrier and 302 or(bridge or ridge)and 301 or 300;mark.Parent = terrain
			end
		end
	end
end

function V9.updateMinimap() V9.Minimap.Visible=false end

function V9.restoreNormalCamera()
	if humanoid and humanoid.Parent then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end
	V9.MinimapCameraOverride = false
end

V9.Minimap.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local mousePos = input.UserInputType == Enum.UserInputType.Touch and Vector2.new(input.Position.X,input.Position.Y) or V9.guiMouseLocation()
	local absolute = V9.MinimapDots.AbsolutePosition
	local size = V9.MinimapDots.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local x = math.clamp((mousePos.X-absolute.X)/size.X,0,1)
	local y = math.clamp((mousePos.Y-absolute.Y)/size.Y,0,1)
	local target = V9.minimapToWorld(x,y)
	if target and V9.BattleFeedback and V9.BattleFeedback.Mode then V9.BattleFeedback:send(target);return end
 if target and V9.Camera then
		V9.Camera:focus(target)
		showMessage("INFO", "Waypoint marked. Walk with WASD or the joystick; the camera follows you.")
	end
end)


V9.Camera = require(RTS:WaitForChild("RTSCamera")).new()
V9.Input216=require(RTS:WaitForChild("RTSInput216"))
V9.Mobile = V9.Input216.touch()
pcall(function() local sg=game:GetService("StarterGui");sg:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false);sg:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false);sg:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false);sg:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu,false) end)
V9.TouchPoint = nil
function V9.pointer()
 local touch=V9.Mobile and V9.TouchPoint
 local point=touch or UserInputService:GetMouseLocation()
 local ray=touch and camera:ViewportPointToRay(point.X,point.Y) or mouse.UnitRay
 local ignored={}
 if buildGhost then table.insert(ignored,buildGhost)end
 if character then table.insert(ignored,character)end
 for _,part in V9.Landscape and V9.Landscape:ignoredRoofs()or{}do table.insert(ignored,part)end
 local function filter()
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances=ignored
  return params
 end
 if buildMode or V9.CommandMode=="CastSpell" then
  local result=workspace:Raycast(ray.Origin,ray.Direction*2500,filter())
  if result then return result.Instance,result.Position end
 else
  local result
  result,ray=V9.SelectionTools101.pointerObject(camera,point,workspace,filter,getRTSObject,false,ray)
  local surface=V9.SelectionTools101.commandSurface(workspace,map,ray.Origin,ray.Direction*2500)
  if result and getRTSObject(result.Instance) then return result.Instance,surface and surface.Position or result.Position end
  if surface then return result and result.Instance or surface.Instance,surface.Position end
  return nil,nil
 end
 if math.abs(ray.Direction.Y)<.0001 then return nil,nil end
 local ground=map and map:FindFirstChild("Ground")
 local y=ground and ground.Position.Y+ground.Size.Y/2 or 0
 local t=(y-ray.Origin.Y)/ray.Direction.Y
 if t>=0 then return nil,ray.Origin+ray.Direction*t end
 return nil,nil
end

-- =========================================================
-- INPUT
-- =========================================================

UserInputService.InputBegan:Connect(function(input, processed)
 if V9.Spellbook119 and not UserInputService:GetFocusedTextBox()and V9.Spellbook119:input(input)then return end
 if player:GetAttribute("RTS_OverlayOpen")==true then return end
 if V9.BattleFeedback and V9.BattleFeedback:consume(input,processed)then return end
	if not rtsUIIsActive() then return end
	if processed or UserInputService:GetFocusedTextBox() then return end
 if V9.QOL115 and V9.QOL115:input(input)then return end
	if not V9.isControlDown() and (input.KeyCode==Enum.KeyCode.W or input.KeyCode==Enum.KeyCode.A or input.KeyCode==Enum.KeyCode.S or input.KeyCode==Enum.KeyCode.D) then return end

	if V9.MinimapCameraOverride then
		if input.UserInputType == Enum.UserInputType.MouseButton2
			or input.KeyCode == Enum.KeyCode.W
			or input.KeyCode == Enum.KeyCode.A
			or input.KeyCode == Enum.KeyCode.S
			or input.KeyCode == Enum.KeyCode.D then
			V9.restoreNormalCamera()
		end
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
  if V9.WorldInput139.at(player,UserInputService:GetMouseLocation())then return end
		leftDownPos = V9.guiMouseLocation()
		isLeftDragging = true
		return
	end

	if input.KeyCode == Enum.KeyCode.Escape then
		if V9.CommandMode then
			V9.CommandMode = nil
			V9.PatrolPointA = nil
			showMessage("INFO", "Command mode cancelled.")
		elseif buildMode then
			exitBuildMode()
		else
			clearSelections()
			refreshActionPanels()
		end
		return
	end

	if input.KeyCode == Enum.KeyCode.R and buildMode then
		buildRotation = (buildRotation + (V9.isShiftDown()and 15 or 90)) % 360
		return
	end

	-- Builder construction hotkeys take priority while a Builder is selected.
	if getSelectedBuilder() and not V9.isControlDown() then
		for buildingType, hotkey in pairs(Constants.BuildHotkeys or {}) do
			if input.KeyCode.Name == hotkey then
				enterBuildMode(buildingType)
				return
			end
		end
	end

	if input.KeyCode==Enum.KeyCode.Backspace then V9.CommandMode=nil;V9.PatrolPointA=nil;CommandRequested:FireServer("Stop",selectedUnits);return end
	if input.KeyCode==Enum.KeyCode.Home then local a=player.PlayerScripts:FindFirstChild("RTSGuideAction");if a then a:Fire("Castle") end;return end
	if input.KeyCode==Enum.KeyCode.End then local a=player.PlayerScripts:FindFirstChild("RTSGuideAction");if a then a:Fire("Army") end;return end
	if input.KeyCode==Enum.KeyCode.Z and #selectedUnits>0 then
        if V9.FormationPicker then V9.FormationPicker:toggle()end;return
	end
	if input.KeyCode == Enum.KeyCode.Period then
		V9.selectIdleBuilder()
		return
	end

	if input.KeyCode == Enum.KeyCode.A and V9.isControlDown() then
  local combat=V9.SelectionTools101.filter(Constants,allOwnedUnits(),"Combat",player.UserId)
		setUnitSelection(combat, false)
		refreshActionPanels()
		return
	elseif input.KeyCode == Enum.KeyCode.B and V9.isControlDown() then
		local builders = {}
		for _, unit in ipairs(allOwnedUnits()) do
			if unit:GetAttribute("RTS_UnitType") == "Builder" then table.insert(builders, unit) end
		end
		setUnitSelection(builders, false)
		refreshActionPanels()
		return
	end

	if #selectedUnits > 0 and not V9.isControlDown() then
		if input.KeyCode == Enum.KeyCode[Constants.Controls.AttackMoveKey] then
			V9.CommandMode = "AttackMove"
			showMessage("INFO", "ATTACK-MOVE: click destination. Hold Shift to queue it.")
			return
		elseif input.KeyCode == Enum.KeyCode.P then
			V9.CommandMode = "Patrol"
			V9.PatrolPointA = nil
			showMessage("INFO", "PATROL: click point A, then point B.")
			return
		elseif input.KeyCode == Enum.KeyCode.F then
			V9.CommandMode = "Follow"
			showMessage("INFO", "FOLLOW: click a friendly unit.")
			return
		end
	end

	local numberKeys = {
		[Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,
		[Enum.KeyCode.Four]=4,[Enum.KeyCode.Five]=5,[Enum.KeyCode.Six]=6,
		[Enum.KeyCode.Seven]=7,[Enum.KeyCode.Eight]=8,[Enum.KeyCode.Nine]=9,
	}
	local index = numberKeys[input.KeyCode]
	if index then
		if V9.isControlDown() then
   local count=V9.saveControlGroup101(index,selectedUnits)
   showMessage("INFO","Saved group "..index.." ("..count.." troops).")
		else
			local alive=V9.controlGroup101(index)
			if #alive > 0 then
				setUnitSelection(alive, false)
				refreshActionPanels()
			end
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not rtsUIIsActive() then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		if rightHeld then
			local pointer = UserInputService:GetMouseLocation()
			local delta = Vector2.new(input.Delta.X,input.Delta.Y)
			if delta.Magnitude == 0 and rightLastPointer then delta = pointer-rightLastPointer end
			rightDragDistance += delta.Magnitude
			rightLastPointer = pointer
		end
		local current = V9.guiMouseLocation()
		if isLeftDragging and leftDownPos then
			local d = (current - leftDownPos).Magnitude
			if d > dragThreshold then
				local minX, maxX = math.min(leftDownPos.X,current.X), math.max(leftDownPos.X,current.X)
				local minY, maxY = math.min(leftDownPos.Y,current.Y), math.max(leftDownPos.Y,current.Y)
				dragBox.Position = UDim2.fromOffset(minX,minY)
				dragBox.Size = UDim2.fromOffset(maxX-minX,maxY-minY)
				dragBox.Visible = true
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if not rtsUIIsActive() then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if not isLeftDragging or not leftDownPos then return end
		local current = V9.guiMouseLocation()
		local distance = (current - leftDownPos).Magnitude
		isLeftDragging = false
		dragBox.Visible = false
		if not V9.WorldInput139.at(player,UserInputService:GetMouseLocation())then
   if distance > dragThreshold and not buildMode then finishDragSelection(current) else clickSelect()end
  end
		leftDownPos = nil
	end
end)

-- Bind RMB through ContextActionService and always PASS the input onward.
-- This lets Roblox's normal camera keep RMB-drag while guaranteeing the RTS client
-- receives Begin/End even when CoreScripts mark the mouse input as processed.
local function handleRTSRightMouse(_, inputState)
 if V9.WorldInput139.at(player,UserInputService:GetMouseLocation())then
  rightHeld=false;rightSnapshotTarget,rightSnapshotPosition=nil,nil
  return Enum.ContextActionResult.Pass
 end
 if inputState==Enum.UserInputState.Begin and(V9.WallPick or V9.CommandMode and V9.CommandMode~="CastSpell")then
  V9.WallPick=false;V9.CommandMode=nil;V9.PatrolPointA=nil
  rightHeld=false;rightSnapshotTarget,rightSnapshotPosition=nil,nil
  return Enum.ContextActionResult.Pass
 end
	if not rtsUIIsActive() or player:GetAttribute("RTS_OverlayOpen")==true then
		rightHeld = false
		return Enum.ContextActionResult.Pass
	end

	if inputState == Enum.UserInputState.Begin and buildMode then
		exitBuildMode()
		rightHeld = false
		rightSnapshotTarget, rightSnapshotPosition = nil, nil
		return Enum.ContextActionResult.Pass
	end

	if inputState == Enum.UserInputState.Begin then
		rightHeld = true
		rightPressedAt = os.clock()
		rightDragDistance = 0
		rightLastPointer = UserInputService:GetMouseLocation()
		rightSnapshotTarget,rightSnapshotPosition=V9.pointer()
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		if rightHeld then
			local heldFor = os.clock() - rightPressedAt
			local wasQuickCommand = inputState == Enum.UserInputState.End
				and heldFor <= QUICK_RMB_MAX_HOLD
				and rightDragDistance <= QUICK_RMB_MAX_DRAG
			rightHeld = false
			if wasQuickCommand then
				issueRightClickCommand(rightSnapshotTarget, rightSnapshotPosition)
			end
		end
		rightSnapshotTarget = nil
		rightSnapshotPosition = nil
	end
	return Enum.ContextActionResult.Pass
end

UserInputService.WindowFocusReleased:Connect(function()
 isLeftDragging=false;leftDownPos=nil;dragBox.Visible=false
 rightHeld=false;rightSnapshotTarget,rightSnapshotPosition=nil,nil
end)
ContextActionService:BindActionAtPriority(
	"RTS_RightMouseCommand",
	handleRTSRightMouse,
	false,
	Enum.ContextActionPriority.High.Value + 50,
	Enum.UserInputType.MouseButton2
)

-- =========================================================
-- SERVER EVENTS / RENDER REFRESH
-- =========================================================

function V9.applyState(data)
 V9.UnitCounts=data.UnitCounts or V9.UnitCounts
 if V9.ArmyView and V9.ArmyView.Panel.Visible then V9.ArmyView:refresh()end
	V9.Secrets = data.Secrets or V9.Secrets
	V9.PerkStatus = data.KingPerks or V9.PerkStatus
	gamePhase = data.Phase or gamePhase
	playerSlot = data.PlayerSlot or playerSlot
	teamId = data.TeamId or teamId
	gameMode = data.GameMode or gameMode
	gold = data.Gold or gold
	goldIncome = data.GoldIncome or goldIncome
	V9.GoldBreakdown = data.GoldBreakdown or V9.GoldBreakdown
	incomeInterval = data.IncomeInterval or incomeInterval
	if data.Capacity then capacity = data.Capacity end
 if gui.Enabled~=rtsUIIsActive()then applyUIState()end
 refreshTopBar()
	V9.refreshContextPanel()
end
StateUpdate.OnClientEvent:Connect(V9.applyState)
task.spawn(function()
 local getter=Events:WaitForChild("GetPlayerState",30)
 if getter then local ok,state=pcall(function()return getter:InvokeServer()end);if ok and typeof(state)=="table"then V9.applyState(state)end end
end)

GameMessage.OnClientEvent:Connect(showMessage)

local panelRefreshTimer = 0
RunService.RenderStepped:Connect(function(dt)
 if os.clock()>=(V9.NextFarmGuide149 or 0) then
  V9.NextFarmGuide149=os.clock()+.45
  if player:GetAttribute("RTS_GuidedOpening149")==true or V9.FarmGuideOutline149 and V9.FarmGuideOutline149.Adornee then
   V9.updateGuidedFarm149()
  end
 end
	if not rtsUIIsActive() then return end
	if V9.layoutHUD then V9.layoutHUD() end
 if V9.Tooltip.Visible and V9.TooltipOwner then
  local owner=V9.TooltipOwner
  while owner and owner~=gui do
   if not owner.Parent or owner:IsA("GuiObject")and not owner.Visible then V9.hideTooltip();break end
   owner=owner.Parent
  end
 end

	updateFloatingTrainPosition()
	if buildMode then updateBuildGhost() end

	local selectionChanged=false
 for i = #selectedUnits, 1, -1 do
		if not selectedUnits[i]
			or not selectedUnits[i].Parent
			or selectedUnits[i]:GetAttribute("RTS_Garrisoned") == true
   or(selectedUnits[i]:GetAttribute("RTS_Health")or 0)<=0 then
			if selectedUnits[i]and selectedUnits[i].Parent then setHighlight(selectedUnits[i],false)end
   table.remove(selectedUnits, i);selectionChanged=true
		end
	end

 if V9.WallLinkTarget and not V9.WallLinkTarget.Parent then V9.clearWallPair();V9.LastContextSignature=nil end
 if selectedBuilding and not selectedBuilding.Parent then V9.clearWallPair();selectedBuilding = nil;V9.clearBuildingGroup();selectionChanged=true end
 if selectionChanged then refreshActionPanels()end
	updateAttackRangeIndicator()

	V9.FogTimer += dt
	local configuredFogInterval =
		(Constants.FogOfWar and Constants.FogOfWar.UpdateInterval)
		or V9.Performance.FogInterval

	local fogInterval = math.max(
		configuredFogInterval,
		V9.Performance.FogInterval
	)

	if V9.FogTimer >= fogInterval then
		V9.FogTimer = 0
		V9.updateFog()
	end



	panelRefreshTimer += dt
	if panelRefreshTimer >= V9.Performance.ContextInterval then
		panelRefreshTimer = 0
		updateSelectionText()
		V9.refreshQueueFooter()
  V9.refreshActionAvailability()
		V9.refreshContextPanel()

		local idle = V9.findIdleBuilders()
		V9.IdleBuilderButton.Text = string.format("IDLE BUILDER (%d)  [.]", #idle)
	end
end)

local info=Instance.new("TextButton");info.Name="ProductionDetails";info.Size=UDim2.fromOffset(58,44);info.Position=UDim2.new(1,-105,0,0);info.Text="INFO";info.Font=Enum.Font.FredokaOne;info.TextSize=12;info.TextColor3=Color3.fromRGB(239,236,220);info.BackgroundColor3=Color3.fromRGB(54,91,78);info.BorderSizePixel=0;info.ZIndex=103;info.Parent=floatingTrainGui;info.Visible=V9.Mobile;addCorner(info,6)
info.Activated:Connect(function() V9.MobileDetails=not V9.MobileDetails;V9.UnitDetails=V9.MobileDetails end)
V9.MobileCloseDetails=Instance.new("TextButton")
V9.MobileCloseDetails.Name="CloseDetails"
V9.MobileCloseDetails.Size=UDim2.fromOffset(160,44)
V9.MobileCloseDetails.Position=UDim2.fromOffset(12,58)
V9.MobileCloseDetails.Text="BACK TO BATTLE"
V9.MobileCloseDetails.Font=Enum.Font.FredokaOne
V9.MobileCloseDetails.TextSize=12
V9.MobileCloseDetails.TextColor3=Color3.fromRGB(239,229,198)
V9.MobileCloseDetails.BackgroundColor3=Color3.fromRGB(54,75,66)
V9.MobileCloseDetails.BorderSizePixel=0
V9.MobileCloseDetails.ZIndex=120
V9.MobileCloseDetails.Visible=false
V9.MobileCloseDetails.Parent=gui
addCorner(V9.MobileCloseDetails,6)
V9.MobileCloseDetails.Activated:Connect(function()
 V9.MobileDetails=false
 refreshActionPanels()
end)

-- Shared camera/selection guidance, with explicit touch commands.
local guideAction=Instance.new("BindableEvent");guideAction.Name="RTSGuideAction";guideAction.Parent=player.PlayerScripts
local function focusObject(o)
 if o then local p=objectPosition(o);if p then V9.Camera:focus(p) end end
end
function V9.emphasizeGuide(predicate)
 if V9.GuideStroke then V9.GuideStroke:Destroy();V9.GuideStroke=nil end
 task.defer(function()
  if V9.Hud then V9.Hud.Dirty=true;V9.Hud:update()end
  for _,o in gui:GetDescendants()do if o:IsA("TextButton")and o.Visible and predicate(o)then
   local stroke=Instance.new("UIStroke");stroke.Name="RTSGuideFocus";stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
   stroke.Color=Color3.fromRGB(225,194,116);stroke.Thickness=2;stroke.Transparency=.08;stroke.Parent=o
   V9.GuideStroke=stroke;Debris:AddItem(stroke,5);return
  end end
 end)
end
function V9.guideStep(action,kind)
 if action=="Build"then
  local builder
  for _, unit in V9.findIdleBuilders() do
   if unit:GetAttribute("RTS_UnitType")=="Builder" then builder=unit;break end
  end
  if not builder and kind=="Farm" and player:GetAttribute("RTS_GuidedOpening149")==true then
   for _, unit in allOwnedUnits() do
    if unit:GetAttribute("RTS_UnitType")=="Builder" and not unit:GetAttribute("RTS_Garrisoned") then builder=unit;break end
   end
  end
  if not builder then showMessage("INFO","Select an available Builder, or check an active site.");return end
  setUnitSelection({builder},false);focusObject(builder)
  local category=(kind=="Barracks"or kind=="Blacksmith")and"Army"or"Economy"
  if V9.Hud then V9.Hud.Category=category;V9.Hud.Dirty=true end
  if V9.BuildTray then V9.BuildTray:open(category)end
  refreshActionPanels()
  V9.emphasizeGuide(function(b)return b:GetAttribute("BuildingType")==kind end)
  if kind=="Farm"and farmSpots then
   local ready = V9.guidedFarm149(builder,true)
   local best = ready or V9.guidedFarm149(builder,false)
   if best then focusObject(best) end
   if ready then showMessage("INFO","Choose Farm, then select the highlighted plot.")
   elseif best then
    showMessage("INFO",V9.Mobile and "Tap Move, then tap beside the marked plot." or "Right-click beside the marked plot to move your Builder.")
   else showMessage("INFO","Look for a clear Farm plot near your Castle.") end
  else showMessage("INFO","Choose the highlighted building, then place it on clear ground near your Builder.")end
 elseif action=="Site"then
  for _,b in buildingsFolder:GetChildren()do if isOwned(b)and b:GetAttribute("RTS_BuildingType")==kind and b:GetAttribute("RTS_UnderConstruction")==true then
   selectBuilding(b);focusObject(b);refreshActionPanels();return
  end end
 elseif action=="Train"then
  local chosen
  if kind~="Builder"then for _,b in buildingsFolder:GetChildren()do if isOwned(b)and b:GetAttribute("RTS_BuildingType")=="Barracks"and b:GetAttribute("RTS_UnderConstruction")~=true then chosen=b;break end end end
  if not chosen then for _,b in V9.getMapCastles()do if isOwned(b)then chosen=b;break end end end
  if chosen then selectBuilding(chosen);focusObject(chosen);refreshActionPanels()
   V9.emphasizeGuide(function(b)return b.Name==kind.."Button"end)
   showMessage("INFO",kind=="Builder"and"Choose Builder in your castle's recruitment panel."or"Recruit troops here. Spears stop cavalry; protect archers with infantry.")
  end
 elseif action=="Pass" then
  local field = require(RTS.RTSOpeningGround160).field(map)
  if not field then
   showMessage("INFO","Send your troops toward the middle on clear ground.")
   return
  end
  local troops={}
  for _,unit in selectedUnits do
   if unit.Parent and isOwned(unit) and require(RTS.RTSOpeningGuide).isCombat(unit:GetAttribute("RTS_UnitType")) then
    troops[#troops+1]=unit
   end
  end
  if #troops==0 then
   for _,unit in allOwnedUnits() do
    if not unit:GetAttribute("RTS_Garrisoned") and require(RTS.RTSOpeningGuide).isCombat(unit:GetAttribute("RTS_UnitType")) then
     troops[#troops+1]=unit
    end
   end
  end
  if #troops==0 then showMessage("INFO","Recruit a combat troop before moving to the pass.");return end
  exitBuildMode()
  setUnitSelection(troops,false)
  focusObject(field)
  refreshActionPanels()
  if V9.Mobile then V9.CommandMode="TouchMove" end
  showMessage("INFO",V9.Mobile and "Tap clear ground beside the central Farm to move your troops." or "Right-click clear ground beside the central Farm to move your troops.")
 elseif action=="Research" then
  for _, building in buildingsFolder:GetChildren() do
   if isOwned(building) and building:GetAttribute("RTS_BuildingType")=="Blacksmith" and not building:GetAttribute("RTS_UnderConstruction") then
    V9.DevelopmentView:open(building,"Research")
    player:SetAttribute("RTS_GuideResearch149",RTS:GetAttribute("RTS_MatchStartedAt"))
    return
   end
  end
 elseif action=="Assault"then
  -- pass 232: one press sends the whole army at the enemy Castle
  local goal=RTS:GetAttribute("RTS_StoryEnemyCastle")
  local list={}for _,u in allOwnedUnits()do if not u:GetAttribute("RTS_Garrisoned")and require(RTS.RTSOpeningGuide).isCombat(u:GetAttribute("RTS_UnitType"))then list[#list+1]=u end end
  if not goal or #list==0 then showMessage("INFO","Recruit combat troops first.");return end
  exitBuildMode();setUnitSelection(list,false);focusObject(list[1]);refreshActionPanels();V9.CommandMode=nil
  -- aim at the near side: nobody can path to the middle of a Castle
  local from=objectPosition(list[1]);local away=from and Vector3.new(from.X-goal.X,0,from.Z-goal.Z)or Vector3.zero
  if away.Magnitude>18 then goal+=away.Unit*18 end
  CommandRequested:FireServer(V9.commandName("AttackMove"),list,goal,nil)
  createOrderMarker(goal,Color3.fromRGB(255,175,70))
  showMessage("INFO","Your army is marching on the enemy Castle!")
 elseif action=="Perks"then
  player:SetAttribute("RTS_PerkReviewedMatch",RTS:GetAttribute("RTS_MatchStartedAt"))
  for _,u in allOwnedUnits()do if u:GetAttribute("RTS_UnitType")=="King"then
   setUnitSelection({u},false);focusObject(u);refreshActionPanels()
   if V9.Hud then V9.Hud.PerkView:open()end
   return
  end end
 elseif action=="Army"then
  local list={}for _,u in allOwnedUnits()do local def=Constants.Units[u:GetAttribute("RTS_UnitType")]
   if def and def.CanAttackUnits and not def.CanBuild and u:GetAttribute("RTS_UnitType")~="King"then list[#list+1]=u end
  end
  if #list==0 then showMessage("INFO","Recruit combat troops first.");return end
  setUnitSelection(list,false);focusObject(list[1]);refreshActionPanels();V9.CommandMode="AttackMove"
  local routeHint=#V9.getMapWaterParts()>0 and "across a bridge"or"toward enemy territory"
  showMessage("INFO",(V9.Mobile and"Tap a destination "or"Click a destination ")..routeHint..". Your troops will fight enemies on the way.")
 end
end
guideAction.Event:Connect(function(stage)
 if typeof(stage)=="string"and stage:sub(1,6)=="Guide:"then
  local action,kind=stage:match("^Guide:([^:]+):?(.*)$");V9.guideStep(action,kind);return
 end
 if stage=="Castle" then
  for _,o in ipairs(V9.getMapCastles()) do if isOwned(o) then selectBuilding(o);focusObject(o);break end end
 elseif stage=="Builder" then
  V9.selectIdleBuilder();focusObject(selectedUnits[1])
  local hasFarm=false;for _,b in ipairs(buildingsFolder:GetChildren()) do if isOwned(b) and b:GetAttribute("RTS_BuildingType")=="Farm" then hasFarm=true;break end end
  if not hasFarm and selectedUnits[1] and farmSpots then
   local best,distance;local pos=objectPosition(selectedUnits[1])
   for _,spot in ipairs(farmSpots:GetChildren()) do if spot:IsA("BasePart") and spot:GetAttribute("Occupied")~=true then
    local d=(spot.Position-pos).Magnitude;if not distance or d<distance then best,distance=spot,d end
   end end
   if best then focusObject(best) end
  end
 elseif stage=="Barracks" then
  local found
  for _,b in ipairs(buildingsFolder:GetChildren())do
   if isOwned(b)and b:GetAttribute("RTS_BuildingType")=="Barracks"and b:GetAttribute("RTS_UnderConstruction")~=true then selectBuilding(b);focusObject(b);found=true;break end
  end
  if not found then for _,b in ipairs(V9.getMapCastles())do if isOwned(b)then selectBuilding(b);focusObject(b);break end end end
 elseif stage=="Army" then
  local list={};for _,u in ipairs(allOwnedUnits()) do local d=Constants.Units[u:GetAttribute("RTS_UnitType")];if d and d.CanAttackUnits and d.CanBuild~=true and u:GetAttribute("RTS_UnitType")~="King"then table.insert(list,u)end end
  setUnitSelection(list,false);focusObject(list[1])
 elseif stage=="King" then
  for _,u in ipairs(allOwnedUnits())do if u:GetAttribute("RTS_UnitType")=="King"then setUnitSelection({u},false);focusObject(u);break end end
 end
 refreshActionPanels()
end)
local touchBar=Instance.new("ScrollingFrame");touchBar.Name="TouchCommands";touchBar.Size=UDim2.new(1,-24,0,48);touchBar.Position=UDim2.new(0,12,1,-232);touchBar.BackgroundTransparency=1;touchBar.BorderSizePixel=0;touchBar.ScrollBarThickness=3;touchBar.AutomaticCanvasSize=Enum.AutomaticSize.X;touchBar.CanvasSize=UDim2.new();touchBar.ScrollingDirection=Enum.ScrollingDirection.X;touchBar.Visible=V9.Mobile;touchBar.Parent=gui
local touchLayout=Instance.new("UIListLayout");touchLayout.FillDirection=Enum.FillDirection.Horizontal;touchLayout.SortOrder=Enum.SortOrder.LayoutOrder;touchLayout.Padding=UDim.new(0,6);touchLayout.Parent=touchBar
local touchOrder=0
local function touchButton(name,text,callback)
 touchOrder+=1
 local b=Instance.new("TextButton");b.Name=name;b.Text=text;b.Size=UDim2.fromOffset(88,44);b.Font=Enum.Font.FredokaOne;b.TextSize=12;b.TextColor3=Color3.fromRGB(239,236,220);b.BackgroundColor3=Color3.fromRGB(54,91,78);b.BorderSizePixel=0;addCorner(b,6);b.LayoutOrder=touchOrder;b.Parent=touchBar;b.Activated:Connect(callback);return b
end
V9.TouchSelectButton101=touchButton("Select","SELECT",function()
 if V9.CommandMode then V9.CommandMode=nil;V9.TouchToggle101=false else V9.TouchToggle101=not V9.TouchToggle101 end
 V9.TouchSelectButton101.Text=V9.TouchToggle101 and"ADD / REMOVE"or"SELECT"
 showMessage("INFO",V9.TouchToggle101 and"Tap troops to add or remove them. Tap Add / Remove again for single selection."or"Tap a troop or building to select it.")
end)
touchButton("Move","MOVE",function() V9.CommandMode="TouchMove";showMessage("INFO","Tap the map to move; tap an enemy to attack.") end)
touchButton("Attack","ATTACK",function() V9.CommandMode="AttackMove";showMessage("INFO","Tap an attack-move destination.") end)
touchButton("Army","ARMY",function() guideAction:Fire("Army") end)
touchButton("Builder","BUILDER",function() guideAction:Fire("Builder") end)
touchButton("Castle","CASTLE",function() guideAction:Fire("Castle") end)
touchButton("Details","DETAILS",function() V9.MobileDetails=not V9.MobileDetails;V9.UnitDetails=V9.MobileDetails end)
touchButton("Rotate","ROTATE",function() if buildMode then buildRotation=(buildRotation+90)%360 end end)
touchButton("Sell","DISBAND",function()CommandRequested:FireServer("Sell",selectedUnits)end)
touchButton("Stop","STOP",function() V9.CommandMode=nil;V9.PatrolPointA=nil;CommandRequested:FireServer("Stop",selectedUnits) end)
touchButton("Formation","FORMATION",function()if V9.FormationPicker then V9.FormationPicker:toggle()end end)
touchButton("Patrol","PATROL",function() V9.CommandMode="Patrol";V9.PatrolPointA=nil;showMessage("INFO","Tap two patrol points.") end)
touchButton("Follow","FOLLOW",function() V9.CommandMode="Follow";showMessage("INFO","Tap a friendly unit to follow.") end)
touchButton("Stance","STANCE",function()
 local names={"Defensive","Aggressive","Hold"};local current=selectedUnits[1] and selectedUnits[1]:GetAttribute("RTS_Stance") or "Defensive"
 local nextName=names[(table.find(names,current) or 1)%3+1];CommandRequested:FireServer("SetStance",selectedUnits,nil,nextName);showMessage("INFO","Stance: "..nextName)
end)
touchButton("Cancel","CANCEL",function() V9.CommandMode=nil;if buildMode then exitBuildMode() else clearSelections();refreshActionPanels() end end)
UserInputService.TouchTapInWorld:Connect(function(position,processed)
 if V9.BattleFeedback and V9.BattleFeedback:tap(position,processed)then return end
 if processed or not rtsUIIsActive()or V9.WorldInput139.at(player,position)then return end
 V9.TouchPoint=position
 -- pass 190: double-tap a troop to select every unit of that type (screen-only when DoubleClickVisibleOnly)
 local now=os.clock();local last=V9.LastTap190
 V9.LastTap190={At=now,Pos=position}
 if not buildMode and not V9.CommandMode and last and now-last.At<.38 and(position-last.Pos).Magnitude<48 and selectedUnits[1]and selectedUnits[1].Parent then
  local kind=selectedUnits[1]:GetAttribute("RTS_UnitType")
  local cam=workspace.CurrentCamera;local list={}
  for _,u in ipairs(allOwnedUnits())do
   if u:GetAttribute("RTS_UnitType")==kind then
    local pos=u:GetPivot().Position;local sp,on=cam:WorldToViewportPoint(pos)
    if Constants.Controls.DoubleClickVisibleOnly~=true or(on and sp.Z>0)then list[#list+1]=u end
   end
  end
  if #list>0 then setUnitSelection(list,false);refreshActionPanels();showMessage("INFO","Selected "..#list.." "..tostring((Constants.Units[kind]or{}).DisplayName or kind)..(#list==1 and""or"s")..(Constants.Controls.DoubleClickVisibleOnly==true and" on screen."or"."))end
  V9.LastTap190=nil
  return
 end
 if buildMode then updateBuildGhost();confirmBuild()
 elseif V9.CommandMode=="TouchMove" then local target,point=V9.pointer();issueRightClickCommand(target,point);V9.CommandMode=nil
 else clickSelect() end
end)

V9.UI38.panel(V9.Tooltip);V9.TooltipText.TextColor3=V9.UI38.C.Text
V9.Hud=require(RTS:WaitForChild("RTSHud")).new({
 Gui=gui,Player=player,Mobile=V9.Mobile,Constants=Constants,
 OrderFeedback=function()
  local confirmation=CommandRequested:status()
  if confirmation then return confirmation end
  for _, unit in selectedUnits do
   if not unit.Parent or unit:GetAttribute("RTS_NavigationState")~="Blocked" then continue end
   local command=unit:GetAttribute("RTS_ManualCommand101")
   if command=="Move" or command=="AttackMove" or command=="Attack" then
    local def=Constants.Units[unit:GetAttribute("RTS_UnitType")]
    if def and def.CombatClass=="Siege" then return "Route blocked. Try a wider passage for siege." end
    return "Route blocked. Choose a nearer point on clear ground."
   end
  end
 end,
 Selected=function()return selectedUnits end,
 Manage=function(b,tab)if tab=="Spells"and V9.Spellbook119 then V9.Spellbook119:open(b)elseif V9.DevelopmentView then V9.DevelopmentView:open(b,tab)end end,
 Gold=function()return gold end,Perk=V9.covenantId,
 HasResearch=function(id)return V9.Secrets["RTS_Upgrade_"..id]==true end,
 Upgrade=function(b,quote)
  if quote.ResearchId then V9.UpgradeRequested:FireServer(quote.ResearchId,b)
  else Events.DevelopmentAction:FireServer("UpgradeBuilding",b:GetAttribute("RTS_NetworkId"))end
 end,
 -- double-clicked building group: one request upgrades every building the Hud listed
 UpgradeGroup=function(list)
  local ids={};for _,b in list do ids[#ids+1]=b:GetAttribute("RTS_NetworkId")end
  Events.DevelopmentAction:FireServer("UpgradeGroup",ids)
 end,
 Group=function()return V9.BuildingGroup end,
 WallPair=function()return V9.WallLinkTarget end,
 WallCount=function(b)return GateLayout.linkCount(b,buildingsFolder)end,
 WallLinked=function(a,b)return require(RTS.RTSWallRules108).find(buildingsFolder,a,b)~=nil end,
 WallAction=function(action,b)
  local other=V9.WallLinkTarget
  if action=="Connect"and not other then V9.WallPick=true;V9.MobileDetails=false;showMessage("INFO","Choose another Tower.");return end
  local objects=other and{b,other}or{b}
  CommandRequested:FireServer(action=="Disconnect"and"UnlinkWall"or"LinkWall",objects)
 end,
 Unload=function(b)V9.GarrisonRequested:FireServer("ExitAll",nil,b)end,
 SellBuilding=function(b)
   CommandRequested:FireServer(b:GetAttribute("RTS_BuildingType")=="LinkedWall" and "UnlinkWall" or "Sell",{b})
  end,
 Tooltip=V9.attachTooltip,
 Settings=function()local e=player.PlayerScripts:FindFirstChild("RTSOpenSettings");if e then e:Fire()end end,
 Playing=function()return rtsUIIsActive()and gamePhase=="Playing"end,
 State=function()
  local b=selectedBuilding
  local kind=b and b:GetAttribute("RTS_BuildingType")
  local list=b and productionList(b)
  return {UnitCount=#selectedUnits,FirstUnit=selectedUnits[1],Building=b,BuildingType=kind,
   Builder=getSelectedBuilder()~=nil,WorkerKind=getSelectedBuilder()and getSelectedBuilder():GetAttribute("RTS_UnitType")or nil,BuildMode=buildMode~=nil,Details=V9.MobileDetails==true,
   Production=list~=nil and #list>0 and b:GetAttribute("RTS_UnderConstruction")~=true}
 end,
 SetDetails=function(value)
  V9.MobileDetails=value;V9.UnitDetails=value
  V9.refreshContextPanel()
 end,
 Move=function()
  V9.CommandMode="TouchMove";showMessage("INFO","Tap ground to move or an enemy to attack.")
 end,
 RotateBuild=function()if buildMode then buildRotation=(buildRotation+90)%360 end end,
 CancelBuild=function()if buildMode then exitBuildMode()end end,
 Select=function(stage)guideAction:Fire(stage)end,
 ToggleGuide=function()
  if V9.FieldManual then V9.FieldManual:open()end
  player:SetAttribute("RTS_GuideHidden",not(player:GetAttribute("RTS_GuideHidden")==true))
  if player:GetAttribute("RTS_GuideHidden")~=true then
   player:SetAttribute("RTS_ShowTutorial",true)
   player:SetAttribute("RTS_OpeningHelpSkipped149",false)
  end
 end,
 PerkRemote=V9.KingPerkRequested,PerkStatus=function()return V9.PerkStatus end,
 SetPerkStatus=function(status)V9.PerkStatus=status end,
 Refs={
  Top=topBar,Gold=goldLabel,Housing=housingLabel,Capacity=buildCapLabel,PlayerInfo=playerInfoLabel,
  Dock=bottomBar,Selection=selectionFrame,SelectionText=selectionLabel,Action=actionArea,
  Build=buildPanel,BuildGrid=buildGrid,Production=floatingTrainGui,ProductionTitle=floatingTrainTitle,
  ProductionClose=floatingTrainClose,ProductionInfo=info,ProductionButtons=floatingTrainButtons,
  QueueLabel=V9.QueueLabel,CancelQueue=V9.CancelQueueButton,RallyHint=V9.RallyHint,
  Context=V9.ContextPanel,Commands=touchBar,CommandLayout=touchLayout,Details=V9.UnitDetailsButton,
  Stances=V9.StanceFrame,OldIdle=V9.IdleBuilderButton,OldBack=V9.MobileCloseDetails,
  Help=helpLabel,Speed=speedButton,SpeedMenu=speedMenu,Minimap=V9.Minimap,
  Placement=buildModeLabel,Message=messageLabel
 }
})
V9.attachTooltip(buildCapLabel,function()
 return string.format("Construction capacity: %s / %s\nBuildings reserve their build weight while being constructed. Complete Building Huts to raise capacity.",
  formatNumber(capacity.Build.Current),formatNumber(capacity.Build.Cap))
end)
V9.attachTooltip(housingLabel,function()
 return string.format("Housing: %s / %s\n%s active · %s reserved for recruitment\nQueued troops reserve housing immediately. Each Outpost also reserves 5 housing and 2 Knight/1 Archer slots, including dead guards. Build Houses before reaching the cap.",
  formatNumber(capacity.Units.Current),formatNumber(capacity.Units.Cap),formatNumber(capacity.Units.Alive or capacity.Units.Current),formatNumber(capacity.Units.QueueReserved or 0))
end)
V9.attachTooltip(goldLabel,function()
 local b=V9.GoldBreakdown
 if not b then return "Gold available for buildings, troops and research."end
 return (V9.QOL115 and("Training already paid: "..tostring(V9.QOL115.ReservedGold or 0).."G\n")or"")..string.format("Gold per minute\nCastle: %.1f · Keep: %.1f · Farms: %.1f\nMarkets only pay matured investments. Fishing: %.1f/min. Income accrues each second.",(b.Castle or 0)*60,(b.Keeps or 0)*60,(b.Farms or 0)*60,(b.Fishing or 0)*60)
end)
V9.BattleFeedback=require(RTS:WaitForChild("RTSBattleFeedbackView")).new({
 Gui=gui,Hud=V9.Hud,Events=Events,Camera=V9.Camera,Map=V9.MinimapDots,
 ToMap=V9.worldToMinimap,Playing=function()return rtsUIIsActive()and gamePhase=="Playing"end,
 Message=function(text)showMessage("INFO",text)end,
})
V9.DevelopmentView=require(RTS.RTSDevelopmentView).new({Player=player,Perk=V9.covenantId,
 Gui=gui,C=Constants,Remote=Events.DevelopmentAction,Gold=function()return gold end,Tooltip=V9.attachTooltip,
 Cancel=function(b)CommandRequested:FireServer("CancelResearch",{b})end,
 Playing=function()return gamePhase=="Playing"end,
 ResearchKey=function()local out={}for id in Constants.Upgrades do if V9.Secrets["RTS_Upgrade_"..id]then out[#out+1]=id end end;table.sort(out);return table.concat(out,",")end,
 HasResearch=function(id)return V9.Secrets["RTS_Upgrade_"..id]==true end,
 Upgrade=V9.UpgradeRequested,Garrison=V9.GarrisonRequested,
 Sell=function(b)return V9.Hud:confirmDemolition(b)end,
  DemolitionLabel=function(b)return V9.Hud:demolitionLabel(b)end,
 SpellsOpen=function(b)if V9.Spellbook119 then V9.Spellbook119:open(b)end end,
 Target=function(b,id)if V9.Spellbook119 then V9.Spellbook119:aim(b,id)end end,
})
V9.Spellbook119=require(RTS.RTSSpellView119).new({
 Gui=gui,C=Constants,Player=player,Buildings=buildingsFolder,Remote=Events.DevelopmentAction,Mobile=V9.Mobile,
 Gold=function()return gold end,Playing=function()return gamePhase=="Playing"end,Pointer=V9.pointer,
 Message=function(message)showMessage("INFO",message)end,
 BeginAim=function()if buildMode then exitBuildMode()end;V9.CommandMode="CastSpell"end,
 ClearAim=function()if V9.CommandMode=="CastSpell"then V9.CommandMode=nil end end,
 IsAiming=function()return V9.CommandMode=="CastSpell"end,
 OutlineGround=function(pos)
  if not map then return nil end
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map}
  local h=workspace:Raycast(pos+Vector3.new(0,8,0),Vector3.new(0,-25,0),params);return h and h.Position
 end,
 OnMap=function(pos)local q=V9.computeMapBounds();return q and pos.X>=q.MinX and pos.X<=q.MaxX and pos.Z>=q.MinZ and pos.Z<=q.MaxZ end,
 See=function(pos)
  if require(RTS.RTSTerritory).contains(map,player:GetAttribute("RTS_TeamId"),pos)then return true end
  local function grantsVision(object)
   if not object.Parent or not isFriendly(object)or object:GetAttribute("RTS_Garrisoned")==true or object:GetAttribute("RTS_UnderConstruction")==true then return false end
   local at=objectPosition(object);local radius=require(RTS.RTSRangeRules).vision(Constants,object)
   return at and Vector2.new(pos.X-at.X,pos.Z-at.Z).Magnitude<=radius and require(RTS.RTSTerrainRules).clearSight(map,at,pos)
  end
  for _,folder in {unitsFolder,buildingsFolder}do for _,object in ipairs(folder:GetChildren())do if grantsVision(object)then return true end end end
  for _,object in ipairs(V9.getMapCastles())do if grantsVision(object)then return true end end;return false
 end,
 Ground=function(pos)
  if not map then return nil end
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map};params.IgnoreWater=false
  local h=workspace:Raycast(pos+Vector3.new(0,8,0),Vector3.new(0,-25,0),params)
  return h and h.Material~=Enum.Material.Water and h.Position or nil
 end,
})
V9.FieldManual=require(RTS.RTSFieldManual).new({Gui=gui,C=Constants})
V9.ExpansionView=require(RTS.RTSExpansionView).new({Gui=gui,Remote=Events:WaitForChild("ExpansionAction"),Selected=function()return selectedUnits end,Playing=rtsUIIsActive})
V9.OrderPaths=require(RTS.RTSOrderPathView).new({Gui=gui,Player=player,Map=function()return map end,Selected=function()return selectedUnits end,Playing=function()return rtsUIIsActive()and not buildMode end})
 V9.HomeTerritory=require(RTS.RTSTerritoryView).new({Gui=gui,Player=player,Map=function()return map end,Playing=rtsUIIsActive})
 V9.BuildTray=require(RTS.RTSConstructionTray).new({Gui=gui,Player=player,Panel=buildPanel,Grid=buildGrid,Hud=V9.Hud,Playing=rtsUIIsActive,BuildingPlacement=function()return buildMode~=nil end})
 V9.FormationPicker=require(RTS.RTSFormationPicker).new({Gui=gui,Player=player,C=Constants,Selected=function()return selectedUnits end,Command=CommandRequested})
 V9.Landscape=require(RTS:WaitForChild("RTSLandscapeView")).new({Map=function()return map end,Units=unitsFolder})
V9.ArmyView=require(RTS.RTSArmyView).new({
 Gui=gui,Player=player,Constants=Constants,Units=unitsFolder,Buildings=buildingsFolder,Menu=V9.Hud.Menu,Commands=touchBar,Command=CommandRequested,Garrison=V9.GarrisonRequested,
 Selected=function()return selectedUnits end,Select=function(list)setUnitSelection(list,false);refreshActionPanels()end,
 Castles=V9.getMapCastles,SelectBuilding=function(b)selectBuilding(b);refreshActionPanels()end,
 Groups=function()local groups={}for i=1,9 do groups[i]={Units=V9.controlGroup101(i),Saved=#controlGroups[i]}end;return groups end,
 SaveGroup=function(i)local count=V9.saveControlGroup101(i,selectedUnits);showMessage("INFO","Saved group "..i.." ("..count.." troops).")end,
 Counts=function()return V9.UnitCounts end,Playing=rtsUIIsActive,Info=function(text)showMessage("INFO",text)end,
})
V9.QOL115=require(RTS.RTSQOLView115).new({
 Gui=gui,Player=player,C=Constants,Hud=V9.Hud,Roster=V9.ArmyView,Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.getMapCastles,
 Selected=function()return selectedUnits end,Building=function()return selectedBuilding end,
 Select=function(list)setUnitSelection(list,false);refreshActionPanels()end,
 SelectBuilding=function(b)selectBuilding(b);refreshActionPanels()end,
 Playing=function()return rtsUIIsActive()and gamePhase=="Playing"end,
 Quote=V9.recruitQuote,
 Command=CommandRequested,Garrison=V9.GarrisonRequested,Events=Events,Gold=function()return gold end,
 Info=function(s)showMessage("INFO",s)end,Tooltip=V9.attachTooltip,
 Pointer=function()V9.CommandMode="QOL115"end,ClearPointer=function()V9.CommandMode=nil end,
 TargetActive=function()return V9.CommandMode=="QOL115"end,
 ScreenPoint=function()return V9.Mobile and V9.TouchPoint or V9.guiMouseLocation()end,
 CopyBuild=function(kind)
  if not getSelectedBuilder()then local list=V9.findIdleBuilders();if list[1]then setUnitSelection({list[1]},false);refreshActionPanels()end end
  if Constants.Buildings[kind]and not Constants.Buildings[kind].Hidden then enterBuildMode(kind)end
 end,
})
-- Tiles above the dock: one per selected type with its count; clicking a tile drops that type.
V9.SelectionStrip=require(RTS:WaitForChild("RTSSelectionStrip")).new({
 Gui=gui,Dock=bottomBar,Icons=V9.Icons,Constants=Constants,Tooltip=V9.attachTooltip,
 Visible=function()return rtsUIIsActive()and not buildMode end,
 Groups=function()
  local list,index={},{}
  for _,u in selectedUnits do if u.Parent then
   local kind=u:GetAttribute("RTS_UnitType")or"Unit"
   local g=index[kind]
   if not g then g={Kind=kind,Count=0,Team=u:GetAttribute("RTS_TeamId")};index[kind]=g;list[#list+1]=g end
   g.Count+=1
  end end
  if #list==0 and selectedBuilding and selectedBuilding.Parent then
   local n=0;for _,b in V9.BuildingGroup do if b.Parent then n+=1 end end
   list[1]={Kind=selectedBuilding:GetAttribute("RTS_BuildingType"),Count=math.max(1,n),Building=true,Team=selectedBuilding:GetAttribute("RTS_TeamId")}
  end
  return list
 end,
 Remove=function(g)
  if g.Building then clearSelections()
  else
   local keep={};for _,u in selectedUnits do if u:GetAttribute("RTS_UnitType")~=g.Kind then keep[#keep+1]=u end end
   setUnitSelection(keep,false)
  end
  refreshActionPanels()
 end,
})
function V9.layoutHUD()
 V9.Hud:update()
 V9.ArmyView:update(V9.Hud.More);if V9.QOL115 then V9.QOL115:update()end
 V9.SelectionStrip:update()
end
refreshActionPanels()
print("[RTS] Client KINGDOMS v9.0.1 READY • combat performance fix: cached fog/minimap + reduced UI churn")

V9.BeastView=require(RTS.RTSBeastView).new({Gui=gui,Units=unitsFolder,Player=player,Selected=function()return selectedUnits end,Active=rtsUIIsActive})

-- Pass 216: follow PreferredInput when a hybrid device switches between touch and keyboard/mouse.
V9.Input216.changed(function(touch)
 V9.Mobile=touch
 if V9.Hud then V9.Hud.Options.Mobile=touch;V9.Hud.Dirty=true end
 if V9.Spellbook119 and V9.Spellbook119.O then V9.Spellbook119.O.Mobile=touch end
 if V9.BuildTray and V9.BuildTray.layout then pcall(V9.BuildTray.layout,V9.BuildTray)end
end)
