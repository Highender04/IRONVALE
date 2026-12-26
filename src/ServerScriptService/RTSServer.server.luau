workspace:SetAttribute("RTS36_BootAt",workspace:GetServerTimeNow())
-- ServerScriptService > RTSServer
-- Medieval RTS v9.0 - expansion server: buildings, units, support systems and RTS QOL orders
-- Server-authoritative economy, production, construction, pathfinding, combat and victory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Teams = game:GetService("Teams")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
require(script.Parent.RTSRuntimeCleanup).prepare()
require(script.Parent.RTSAssetDelivery213).init(game.ReplicatedStorage:WaitForChild("RTS")) -- pass 213: big visual libraries leave the join download
local TweenService = game:GetService("TweenService")
require(script.Parent.RTSCollision).install()

local RTS = ReplicatedStorage:WaitForChild("RTS")
local Constants = require(RTS:WaitForChild("Constants"))
local MatchModes=require(RTS.RTSMatchModes86)
local TeamColors=require(RTS:WaitForChild("RTSTeamColors"))
RTS:SetAttribute("RTS_LoadProgress",0)
RTS:SetAttribute("RTS_GameReady",false)
local GateLayout = require(RTS:WaitForChild("RTSGateLayout"))

-- Create missing remotes automatically so setup mistakes do not kill the whole prototype.
local eventsFolder = RTS:FindFirstChild("Events")
if not eventsFolder then
	eventsFolder = Instance.new("Folder")
	eventsFolder.Name = "Events"
	eventsFolder.Parent = RTS
end

local function ensureRemote(name)
	local remote = eventsFolder:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = eventsFolder
	end
	return remote
end

local BuildRequested = ensureRemote("BuildRequested")
local CommandRequested = ensureRemote("CommandRequested")
local TrainRequested = ensureRemote("TrainRequested")
local GameMessage = ensureRemote("GameMessage")
local StateUpdate = ensureRemote("StateUpdate")
local StartPrototypeMatch = ensureRemote("StartPrototypeMatch")
local AvatarSpeedRequested = ensureRemote("AvatarSpeedRequested")
local StoryLine = ensureRemote("StoryLine") -- pass 212: a story character speaks (speaker id, text)

require(script.Parent.RTSLobbyWorld).ensure(RTS)
local V9 = {
	UpgradeRequested = ensureRemote("UpgradeRequested"),
	GarrisonRequested = ensureRemote("GarrisonRequested"),
	KingPathRequested = ensureRemote("KingPathRequested"),
	KingPerkRequested = ensureRemote("KingPerkRequested"),
	ProductionQueueRequested = ensureRemote("ProductionQueueRequested"),

	GarrisonBuildingByUnit = setmetatable({}, { __mode = "k" }),
	GarrisonUnitsByBuilding = setmetatable({}, { __mode = "k" }),
	OrderQueues = setmetatable({}, { __mode = "k" }),
	OrderQueueRunning = setmetatable({}, { __mode = "k" }),
	Secrets = {},
	FarmOccupancy = {},
}
V9.ConstructionTrees=require(RTS.RTSConstructionTrees156)
V9.FirstMatch149=require(script.Parent.RTSFirstMatch149)
V9.OrderReceipts101=require(script.Parent.RTSOrderReceipts101).new({Events=eventsFolder})
V9.CombatRules = require(RTS:WaitForChild("RTSCombatRules"))
V9.Geometry=require(RTS.RTSObjectGeometry)
V9.SnowMountainBarriers=require(script.Parent.RTSSnowMountainBarriers157)
V9.ActionTiming=require(RTS.RTSActionTiming)
-- The map builder's edit canvas must never overlap the active battlefield in Play.
-- The live copy is kept in ServerStorage; stopping Play restores the edit canvas.
function V9.preserveEditorCanvas(model)
 local editorMap=model.Name=="RTSMap"and model:GetAttribute("RTS_RuntimeBattlefield")~=true and model:GetAttribute("RTS_LobbyPlaceholder")~=true
 local editorName=model.Name:match("^RTSMapBuilder_Working")or model.Name:match("^RTSLobbyBuilder_Working")
 if not editorName and model:GetAttribute("RTS_EditorOnly62")~=true and not editorMap then return end
 local cache=ServerStorage:FindFirstChild("RTSEditorCanvas") or Instance.new("Folder")
 cache.Name="RTSEditorCanvas";cache.Parent=ServerStorage
 model.Parent=cache
end
for _,model in ipairs(workspace:GetChildren()) do V9.preserveEditorCanvas(model) end
workspace.ChildAdded:Connect(function(model) V9.preserveEditorCanvas(model) end)

function V9.getSecret(player, name)
	local state = V9.Secrets[player.UserId]
	return state and state[name] or nil
end
function V9.setSecret(player, name, value)
	V9.Secrets[player.UserId] = V9.Secrets[player.UserId] or {}
	V9.Secrets[player.UserId][name] = value
end


-- =========================================================
-- MAP VOTING
-- =========================================================
-- Map voting is intentionally handled by the separate
-- ServerScriptService > RTSMapVoteServer script.
-- Keeping it out of this very large gameplay script avoids RemoteFunction
-- ownership conflicts and keeps Luau's local-register usage safely below its limit.

-- =========================================================
-- MAP LOADING
-- =========================================================

local function getActiveMapName()
	local settings = ServerStorage:FindFirstChild("RTSMapSettings")
	local active = settings and settings:FindFirstChild("ActiveMap")
	if active and active:IsA("StringValue") and active.Value ~= "" then
		return active.Value
	end
	return nil
end

local function loadRuntimeMap()
 local old=workspace:FindFirstChild("RTSMap")
 if old then
  local cache=ServerStorage:FindFirstChild("RTSEditorCanvas")or Instance.new("Folder");cache.Name="RTSEditorCanvas";cache.Parent=ServerStorage;old.Parent=cache
 end
 local placeholder=Instance.new("Model");placeholder.Name="RTSMap";placeholder:SetAttribute("RTS_GameMode","1v1");placeholder:SetAttribute("RTS_LobbyPlaceholder",true)
 local floor=Instance.new("Part");floor.Name="Ground";floor.Size=Vector3.new(12,1,12);floor.Position=Vector3.new(0,-30,0);floor.Anchored=true;floor.Transparency=1;floor.Parent=placeholder
 Instance.new("Folder",placeholder).Name="FarmSpots";placeholder.PrimaryPart=floor;placeholder.Parent=workspace
 return placeholder
end

local map = loadRuntimeMap()
local farmSpots = map:FindFirstChild("FarmSpots") or Instance.new("Folder")
farmSpots.Name = "FarmSpots"
farmSpots.Parent = map

V9.ServerSpace = Instance.new("Camera")
V9.ServerSpace.Name = "RTSServerSimulation"; V9.ServerSpace.Parent = workspace
local unitsFolder = Instance.new("Folder")
unitsFolder.Name = "RTSUnits"; unitsFolder.Parent = V9.ServerSpace
local buildingsFolder = Instance.new("Folder")
buildingsFolder.Name = "RTSBuildings"; buildingsFolder.Parent = V9.ServerSpace
local effectsFolder = Instance.new("Folder")
effectsFolder.Name = "RTSEffects"; effectsFolder.Parent = V9.ServerSpace
V9.CastleSpace = Instance.new("Folder")
V9.CastleSpace.Name = "Castles"; V9.CastleSpace.Parent = V9.ServerSpace
V9.Spatial = require(script.Parent.RTSSpatialGrid).new({unitsFolder,buildingsFolder,V9.CastleSpace})
V9.RadiusCache = setmetatable({}, {__mode="k"})

-- =========================================================
-- MAP NAVIGATION / AUTHORING ATTRIBUTES
-- =========================================================

local waterParts = {}
local roadParts = {}
local bridgeParts = {}
local EMPTY_PLOT_COLOR = Color3.fromRGB(112, 78, 45)
local BURNT_PLOT_COLOR = Color3.fromRGB(44, 34, 30)

local function ensurePathModifier(part, label, passThrough)
	local modifier = part:FindFirstChildOfClass("PathfindingModifier")
	if not modifier then
		modifier = Instance.new("PathfindingModifier")
		modifier.Parent = part
	end
	modifier.Label = label
	modifier.PassThrough = passThrough == true
	return modifier
end

local function ensureFarmPlotLabel(spot)
	local gui = spot:FindFirstChild("FarmSpotLabel")
	if gui then return gui end
	gui = Instance.new("BillboardGui")
	gui.Name = "FarmSpotLabel"
	gui.Size = UDim2.fromOffset(100, 20)
	gui.MaxDistance = 130
	gui.StudsOffset = Vector3.new(0, 1.2, 0)
	gui.AlwaysOnTop = true
	gui.Parent = spot
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(35, 28, 18)
	text.BackgroundTransparency = 0.15
	text.BorderSizePixel = 0
	text.Text = "FARM FIELD"
	text.TextColor3 = Color3.fromRGB(245, 220, 155)
	text.Font = Enum.Font.FredokaOne
	text.TextSize = 10
	text.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = text
	return gui
end

-- pass 217: seconds left before a raided plot can be farmed again (0 when it can)
function V9.plotBurnt(spot)
	return math.max(0,(spot:GetAttribute("RTS_BurntUntil") or 0)-workspace:GetServerTimeNow())
end

local function setFarmSpotVisual(spot, occupied)
	if not spot:IsA("BasePart") then return end
	local label = ensureFarmPlotLabel(spot)
	local burnt = not occupied and V9.plotBurnt(spot) or 0
	spot.Transparency = 0
	spot.Material = Enum.Material.Ground
	spot.Color = burnt>0 and BURNT_PLOT_COLOR or EMPTY_PLOT_COLOR
	label.Enabled = true
	local text = label:FindFirstChildOfClass("TextLabel")
	if text then
		text.Text = burnt>0 and string.format("BURNT %ds", math.ceil(burnt)) or "FARM FIELD"
		text.TextColor3 = burnt>0 and Color3.fromRGB(255, 150, 110) or Color3.fromRGB(245, 220, 155)
	end
end

for _, spot in ipairs(farmSpots:GetChildren()) do
	if spot:IsA("BasePart") then
		spot.Anchored = true
		spot.CanCollide = false
		spot.CanTouch = false
		spot.CanQuery = true
		spot:SetAttribute("RTS_ObjectType", "FarmSpot")
		if V9.FarmOccupancy[spot] == nil then V9.FarmOccupancy[spot] = nil end
		setFarmSpotVisual(spot, V9.FarmOccupancy[spot] == true)
	end
end

for _, object in ipairs(map:GetDescendants()) do
	if object:IsA("BasePart") then
		local mapType = object:GetAttribute("RTS_MapObjectType")
		if mapType == "Water" then
			object.CanCollide = false
			object.CanTouch = false
			object.CanQuery = true
			object:SetAttribute("RTS_BlocksGroundUnits", true)

			-- Upgrade older map-builder water too. A tall invisible modifier volume is
			-- more reliable than a paper-thin visual water part for the navmesh.
			local oldBlocker = object:FindFirstChild("RTS_WaterPathBlocker")
			if oldBlocker then oldBlocker:Destroy() end
			local nav = object:FindFirstChild("RTS_WaterNavVolume")
			if not nav then
				nav = Instance.new("Part")
				nav.Name = "RTS_WaterNavVolume"
				nav.Parent = object
			end
			nav.Size = Vector3.new(object.Size.X + 1.5, 8, object.Size.Z + 1.5)
			nav.CFrame = object.CFrame * CFrame.new(0, 3.7, 0)
			nav.Anchored = true
			nav.CanCollide = false
			nav.CanTouch = false
			nav.CanQuery = false
			nav.Transparency = 1
			require(RTS.RTSNavalArchitecture76).clipWaterNavigation(map, object, nav)
				ensurePathModifier(nav, "Water", false)
			table.insert(waterParts, object)
		elseif mapType == "Road" then
			object.CanCollide = false
			object.CanTouch = false
			ensurePathModifier(object, "Road", false)
			table.insert(roadParts, object)
		elseif mapType == "Bridge" or object:GetAttribute("RTS_BridgeWalkable") == true then
			-- Bridges are real collidable walk surfaces. They also override the water
			-- rejection checks below whenever a sampled point falls inside their footprint.
			object.CanCollide = true
			object.CanTouch = false
			ensurePathModifier(object, "Bridge", false)
			table.insert(bridgeParts, object)
		end
	end
end

local function pointInsidePartXZ(part, position, padding)
	padding = padding or 0
	local localPos = part.CFrame:PointToObjectSpace(position)
	return math.abs(localPos.X) <= part.Size.X / 2 + padding
		and math.abs(localPos.Z) <= part.Size.Z / 2 + padding
end

local function pointInsideBridge(position, padding)
	for _, bridge in ipairs(bridgeParts) do
		if bridge.Parent and pointInsidePartXZ(bridge, position, padding or 0) then
			return true
		end
	end
	return false
end

local function pointInsideWater(position, padding)
	-- A bridge footprint explicitly makes that portion of authored water traversable.
	-- This is used by both direct smooth movement and path validation.
	if pointInsideBridge(position, 0.9) then
		return false
	end

	for _, water in ipairs(waterParts) do
		if water.Parent and pointInsidePartXZ(water, position, padding or 0) then
			return true
		end
	end
	return false
end

local function segmentCrossesWater(a, b)
	local distance = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude
	local spacing = Constants.Pathfinding.WaterCheckSpacing or 1.5
	local steps = math.max(1, math.ceil(distance / spacing))
	for i = 0, steps do
		local p = a:Lerp(b, i / steps)
		if pointInsideWater(p, Constants.Pathfinding.WaterPadding or 0.75) then
			return true
		end
	end
	return false
end

-- =========================================================
-- MATCH MODE / TEAM SLOTS / CASTLES
-- =========================================================

local modeName = map:GetAttribute("RTS_GameMode")
if not Constants.Match.Modes[modeName] then modeName = Constants.Match.DefaultMode end
local modeInfo = Constants.Match.Modes[modeName]
local requiredSlots = modeInfo.RequiredPlayers

local function ensureTeam(teamId)
	local name = "Team " .. teamId
	local team = Teams:FindFirstChild(name)
	if not team then
		team = Instance.new("Team")
		team.Name = name
		team.AutoAssignable = false
		team.TeamColor = TeamColors.brickColor(teamId)
		team.Parent = Teams
	end
	return team
end

-- Teams 3-6 (Swiftplay free-for-all) are created the first time a match seats them.
local robloxTeams = setmetatable({ [1] = ensureTeam(1), [2] = ensureTeam(2) }, {__index=function(t,teamId)
	if not TeamColors.valid(teamId) then return nil end
	local team = ensureTeam(teamId); rawset(t, teamId, team); return team
end})
local slotCastles = {}
local slotSpawns = {}

local function topAuthoredObject(object)
	local current = object
	local found = object
	while current and current ~= map do
		if current:GetAttribute("RTS_MapObjectType") then found = current end
		current = current.Parent
	end
	return found
end

for _, object in ipairs(map:GetDescendants()) do
	local mapType = object:GetAttribute("RTS_MapObjectType")
	local slot = tonumber(object:GetAttribute("RTS_PlayerSlot"))
	if slot and slot >= 1 and slot <= 6 then
		if mapType == "Castle" then
			slotCastles[slot] = topAuthoredObject(object)
		elseif mapType == "PlayerSpawn" and object:IsA("BasePart") then
			slotSpawns[slot] = object
		end
	end
end

local function setBuildingCoreAttributes(building, ownerUserId, slot, teamId, buildingType, maxHealth, weight, combatClass)
	building:SetAttribute("RTS_ObjectType", "Building")
 building:SetAttribute("RTS_EconomyCreatedAt",os.clock())
	building:SetAttribute("RTS_BuildingType", buildingType)
	building:SetAttribute("RTS_OwnerUserId", ownerUserId or 0)
	building:SetAttribute("RTS_PlayerSlot", slot or 0)
	building:SetAttribute("RTS_TeamId", teamId or 0)
	building:SetAttribute("RTS_Team", teamId and ("Team" .. teamId) or "Neutral")
	building:SetAttribute("RTS_Health", maxHealth)
	building:SetAttribute("RTS_MaxHealth", maxHealth)
	building:SetAttribute("RTS_BuildWeight", weight or 0)
	building:SetAttribute("RTS_CombatClass", combatClass or "Building")
end

-- Large multipart buildings are much easier to select through one invisible query-only hitbox.
-- It does not collide with units and always resolves back to the parent RTS model on the client.
local function ensureBuildingClickTarget(building, padding)
	if not building or not building.Parent then return end
	if building:IsA("BasePart") then
		building.CanQuery = true
		return
	end
	if not building:IsA("Model") then return end
	local old = building:FindFirstChild("RTS_ClickTarget")
	if old and old:IsA("BasePart") then old:Destroy() end
	local selectCF,selectSize=building:GetAttribute("RTS_SelectCF99"),building:GetAttribute("RTS_SelectSize99")
 local cf,size
 if selectSize and building.PrimaryPart then cf,size=building.PrimaryPart.CFrame*selectCF,selectSize
 else cf,size=V9.Geometry.bounds(building)end
	local hitbox = Instance.new("Part")
	hitbox.Name = "RTS_ClickTarget"
	hitbox.Size = size + (selectSize and Vector3.new(.2,.2,.2)or(padding or Vector3.new(.6,.6,.6)))
	hitbox.CFrame = cf
	hitbox.Anchored = true
	hitbox.Transparency = 1
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.CanQuery = true
	hitbox.CastShadow = false
	hitbox.Parent = building
end

for slot = 1, 6 do
	local castle = slotCastles[slot]
	local spawn = slotSpawns[slot]
	if slot > requiredSlots then
		if castle and castle.Parent then castle:Destroy() end
		if spawn and spawn.Parent then spawn:Destroy() end
		slotCastles[slot] = nil
		slotSpawns[slot] = nil
	else
		local teamId = modeInfo.Teams[slot]
		if castle then
			setBuildingCoreAttributes(castle, 0, slot, teamId, "Castle", Constants.Castle.MaxHealth, 0, "Fortification")
			castle:SetAttribute("RTS_UnderConstruction", false)
			for _, d in ipairs(castle:GetDescendants()) do
				if d:IsA("BasePart") then d.CanQuery = true end
			end
			ensureBuildingClickTarget(castle, Vector3.new(2, 2, 2))
		else
			if not map:GetAttribute("RTS_LobbyPlaceholder")then warn("[RTS] Missing Castle for P" .. slot)end
		end
		if not spawn and not map:GetAttribute("RTS_LobbyPlaceholder")then warn("[RTS] Missing Player Spawn for P" .. slot) end
	end
end

-- =========================================================
-- PLAYER STATE / ECONOMY / CAPACITY
-- =========================================================

local playerState = {}
local slotPlayers = {}
local avatarLastSafeCFrame = {}

local productionQueues = setmetatable({}, { __mode = "k" })
local rallyPoints = setmetatable({}, { __mode = "k" })
local manualLockUntil = setmetatable({}, { __mode = "k" })
local matchEnded = true
V9.RoundEpoch = 0
V9.CastleConnections = {}
V9.CanPlay = function(player) return V9.Match ~= nil and V9.Match:canPlay(player) end
local castleEverDestroyed = false

local function ensurePlayerState(player)
	local state = playerState[player.UserId]
	if not state then
		state = {
			Gold = Constants.Economy.StartingGold,
			PlayerSlot = 0,
			TeamId = 0,
			PendingHousing = 0,
		}
		playerState[player.UserId] = state
	end
	return state
end

local function getObjectPosition(object)
	if not object then return nil end
	if object:IsA("Model") then return object:GetPivot().Position end
	if object:IsA("BasePart") then return object.Position end
	return nil
end

local function getTeamId(object)
	return tonumber(object and object:GetAttribute("RTS_TeamId")) or 0
end

local function isEnemy(a, b)
	local ta, tb = getTeamId(a), getTeamId(b)
	return ta > 0 and tb > 0 and ta ~= tb
end

function V9.ownerPlayerForObject(object)
	local userId = tonumber(object and object:GetAttribute("RTS_OwnerUserId"))
	if not userId then return nil end
	return Players:GetPlayerByUserId(userId) or (V9.AIControllers and V9.AIControllers[userId]) or nil
end

function V9.canOwnerSee(owner,target)
 if V9.Expansion and not V9.Expansion:trapVisible(owner,target)then return false end
 if typeof(owner)=="table" then return V9.AIVisible and V9.AIVisible(owner,target) or false end
 return not V9.Stream or V9.Stream:canSee(owner,target)
end

V9.Covenants=require(RTS.RTSCovenantRules)
V9.ResearchRules78=require(RTS.RTSResearchRules78)
function V9.researchModifier78(player,def,effect)
 return V9.ResearchRules78.modifier(Constants,function(id)return player and V9.hasUpgrade(player,id)end,def,effect)
end
-- Swiftplay rules for the current round (nil in normal matches). Set by V9.prepareMatch.
V9.ModeRules=nil
function V9.unitQuote(player,unitType)
 local quote=V9.Covenants.unit(Constants,V9.getSecret(player,"RTS_KingPerk_1"),unitType)
 local rules=V9.ModeRules
 local mult=rules and rules.TrainTimeMultiplier or Constants.Match.BattleTrainTimeMultiplier -- pass 196: every battle trains faster
 if quote and mult and(quote.TrainTime or 0)>0 then
  quote.TrainTime=math.max(1,math.floor(quote.TrainTime*mult*10+.5)/10)
 end
 return quote
end
-- pass 231: a new player's guided battle opens with a fight. Decided once per match in prepareMatch.
V9.FightFirstUnits={{Type="Swordsman",Count=2},{Type="Builder",Count=1}}
-- Housing that the starting army occupies; added on top of the normal cap.
function V9.startingArmyHousing(player)
 local rules=V9.ModeRules;local total=0
 local units=rules and rules.StartingUnits or V9.FightFirst and typeof(player)=="Instance"and V9.FightFirstUnits
 for _,entry in units or{}do
  local def=Constants.Units[entry.Type];total+=(def and(def.Housing or 1)or 1)*(entry.Count or 0)
 end
 return total
end
V9.Kings = require(script.Parent.RTSKingPerks).new({
 Constants=Constants,Units=unitsFolder,Buildings=buildingsFolder,
 Owner=V9.ownerPlayerForObject,Get=V9.getSecret,Set=V9.setSecret,
 Playing=function()return not matchEnded and V9.Match~=nil and V9.Match.Phase=="Playing"end,
})
ensureRemote("PetCommand").OnServerEvent:Connect(function(p,command)if typeof(command)=="string"then V9.Kings:petCommand(p,command)end end)
function V9.castleOf(player)for _,c in V9.CastleSpace:GetChildren()do if V9.ownerPlayerForObject(c)==player then return c end end end
V9.Hill=require(script.Parent.RTSKingsHill).new({Kings=V9.Kings,Castles=V9.CastleSpace,Profiles=function()return V9.Profiles end,
 Playing=function()return not matchEnded and V9.Match~=nil and V9.Match.Phase=="Playing"end,
 Remote=ensureRemote("KingsHillEvent"),
 Message=function(p,text)if p.Parent==Players then GameMessage:FireClient(p,"INFO",text)end end})
function V9.kingAuraRadiusForKing(king)
 local owner=V9.ownerPlayerForObject(king)
 return owner and V9.Kings:radius(owner)or Constants.King.AuraRadius
end
local function unitHasLivingKingAura(unit)return V9.Kings:nearKing(unit)end
V9.RangeRules=require(RTS.RTSRangeRules)
V9.MarchBoost,V9.MarchCalm=1.25,6
function V9.moveSpeedMultiplierForUnit(unit)
 local multiplier=V9.Kings:modifier(unit,"MoveSpeed")
 -- March bonus: out of combat (not attacking, not hit for MarchCalm s) troops walk faster, so big maps get to the fight sooner.
 -- Fights run at normal speed; the Speed cap (WalkSpeed*1.4) still applies.
 if unit:GetAttribute("RTS_Attacking")~=true and os.clock()-(unit:GetAttribute("RTS_LastDamagedAt")or -math.huge)>=V9.MarchCalm then multiplier*=V9.MarchBoost end
 if unit:GetAttribute("RTS_Wounded")==true then multiplier*=Constants.Wounded.MoveSpeedMultiplier or .85 end
 if V9.Development then local owner=V9.ownerPlayerForObject(unit);local def=Constants.Units[unit:GetAttribute("RTS_UnitType")];if owner and def then multiplier*=V9.Development:research(owner,def,"MoveSpeed")end end
 if(unit:GetAttribute("RTS_RallySpellUntil")or 0)>workspace:GetServerTimeNow()then multiplier*=Constants.Spells.Rally.SpeedMultiplier or 1.12 end
 if(unit:GetAttribute("RTS_FrostUntil")or 0)>workspace:GetServerTimeNow()then multiplier*=Constants.Spells.FrostNova.SlowMultiplier end
 local def=Constants.Units[unit:GetAttribute("RTS_UnitType")]
 if(unit:GetAttribute("RTS_FocusFrostUntil145")or 0)>workspace:GetServerTimeNow()then multiplier*=Constants.FocusResearch145.SlowMultiplier end
 return multiplier*(tonumber(unit:GetAttribute("RTS_VeterancyMoveMultiplier"))or 1)*V9.researchModifier78(V9.ownerPlayerForObject(unit),def,"MoveSpeed")
end
function V9.attackSpeedMultiplierForUnit(unit)
 local result=V9.Kings:modifier(unit,"AttackSpeed")
 local def=Constants.Units[unit:GetAttribute("RTS_UnitType")]
 if def and def.CombatClass=="Ranged"then result*=V9.effect(V9.ownerPlayerForObject(unit),"FootRangedAttackSpeed",1)end
 if def and def.FleetSupport then local f=unit:GetAttribute("RTS_FleetSupport");if f==true then result*=def.FleetSupport.AttackSpeed elseif f==false then result*=def.FleetSupport.LostAttackSpeed or 1 end end
 return result*V9.researchModifier78(V9.ownerPlayerForObject(unit),def,"AttackSpeed")
end
function V9.buildSpeedMultiplierForBuilder(builder)return V9.Kings:modifier(builder,"BuildSpeed")*V9.effect(V9.ownerPlayerForObject(builder),"BuildSpeed",1)end

local function attackCooldownFor(unit, def)
	return (def.AttackCooldown or 1) / math.max(0.05, V9.attackSpeedMultiplierForUnit(unit))
end

local function isFriendlyToPlayer(player, object)
	local state = ensurePlayerState(player)
	return state.TeamId > 0 and getTeamId(object) == state.TeamId
end

local function isOwnedByPlayer(player, object)
	return object and tonumber(object:GetAttribute("RTS_OwnerUserId")) == player.UserId
end

local function countCompletedBuilding(player, buildingType)
	local count = 0
	for _, building in ipairs(buildingsFolder:GetChildren()) do
		if building:IsA("Model")
			and isOwnedByPlayer(player, building)
			and building:GetAttribute("RTS_BuildingType") == buildingType
			and building:GetAttribute("RTS_UnderConstruction") ~= true then
			count += 1
		end
	end
	return count
end

local function currentBuildWeight(player)
	local total = 0
	for _, building in ipairs(buildingsFolder:GetChildren()) do
		if building:IsA("Model") and isOwnedByPlayer(player, building) then
			total += tonumber(building:GetAttribute("RTS_BuildWeight")) or 0
		end
	end
	return total
end

local function playerCastle(player)
	local state = ensurePlayerState(player)
	local castle = slotCastles[state.PlayerSlot]
	if castle and castle.Parent and isOwnedByPlayer(player, castle) then return castle end
	return nil
end

local function buildCapacityCap(player)
	local castleBonus = playerCastle(player) and (Constants.Castle.BuildCapacityBonus or 0) or 0
	local keepBonus = countCompletedBuilding(player, "Keep")
		* ((Constants.Buildings.Keep and Constants.Buildings.Keep.BuildCapacityBonus) or 0)

	return Constants.Capacity.BaseBuild
		+ castleBonus
		+ countCompletedBuilding(player, "BuildHut") * Constants.Buildings.BuildHut.BuildCapacityBonus
		+ keepBonus
end

local function housingCap(player)
	local castleBonus = playerCastle(player) and (Constants.Castle.HousingBonus or 0) or 0
	local keepBonus = countCompletedBuilding(player, "Keep")
		* ((Constants.Buildings.Keep and Constants.Buildings.Keep.HousingBonus) or 0)

 local cap=Constants.Capacity.BaseHousing+castleBonus+countCompletedBuilding(player,"House")*Constants.Buildings.House.HousingBonus+keepBonus+countCompletedBuilding(player,"House")*V9.effect(player,"HouseCapacity",0)
 for _,b in buildingsFolder:GetChildren()do if isOwnedByPlayer(player,b)and b:GetAttribute("RTS_UnderConstruction")~=true then cap+=b:GetAttribute("RTS_ExtraHousing")or 0 end end
 local limit=modeInfo.HousingLimit
 cap=limit and math.min(cap,limit)or cap
 cap+=V9.startingArmyHousing(player)
 return V9.Expansion and V9.Expansion:cap(player,cap)or cap
end

local function housingUsed(player)
	local total = 0
	for _, unit in ipairs(unitsFolder:GetChildren()) do
		if unit:IsA("Model") and isOwnedByPlayer(player, unit) and unit:GetAttribute("RTS_ObjectType") == "Unit"and unit:GetAttribute("RTS_OutpostGuard")~=true and(unit:GetAttribute("RTS_Health")or 0)>0 then
			local unitType = unit:GetAttribute("RTS_UnitType")
			local def = Constants.Units[unitType]
			total += def and (def.Housing or 1) or 1
		end
	end
 -- The whole patrol roster remains reserved while a guard is dead or the site is unfinished.
 for _,b in buildingsFolder:GetChildren()do
  if isOwnedByPlayer(player,b)and b:GetAttribute("RTS_BuildingType")=="Outpost"and(b:GetAttribute("RTS_Health")or 0)>0 then total+=Constants.Outpost.GuardHousing end
 end
 return total
end

local function getCompletedOwnedBuildings(player, buildingType)
	local result = {}
	for _, b in ipairs(buildingsFolder:GetChildren()) do
		if b:IsA("Model") and isOwnedByPlayer(player, b)
			and b:GetAttribute("RTS_BuildingType") == buildingType
			and b:GetAttribute("RTS_UnderConstruction") ~= true then
			table.insert(result, b)
		end
	end
	return result
end

function V9.economyBreakdown(player)
	local farms = getCompletedOwnedBuildings(player, "Farm")
	local markets = getCompletedOwnedBuildings(player, "Market")

	local castleIncome = playerCastle(player)
		and (Constants.Castle.GoldIncome or Constants.Economy.CastleIncome or 0)
		or 0

	local farmIncome = 0
	table.sort(farms,function(a,b)return(a:GetAttribute("RTS_EconomyCreatedAt")or 0)<(b:GetAttribute("RTS_EconomyCreatedAt")or 0)end)
 for index, farm in ipairs(farms) do
		local income = farm:GetAttribute("RTS_BaseFarmIncome") or Constants.Economy.FarmIncome
		if V9.hasUpgrade(player, "CropRotation") then income *= Constants.Upgrades.CropRotation.Effects.FarmIncomeMultiplier end
  if(farm:GetAttribute("RTS_SabotagedUntil145")or 0)>workspace:GetServerTimeNow()then income=0 end
		income *= V9.Kings:modifier(farm,"FarmIncome")
		local yield=require(RTS.RTSGameplayRules).farmYield(Constants,index,#markets)
  income*=yield;farm:SetAttribute("RTS_KingdomYield",yield)
  farm:SetAttribute("RTS_IncomePerTick",income)
  farmIncome += income
	end

	local keepIncome=#getCompletedOwnedBuildings(player,"Keep")*Constants.Economy.KeepIncome
 local marketIncome = V9.CombatRules.marketIncome(Constants,#markets,V9.hasUpgrade(player,"TradeRoutes"))
 local fishing=V9.Expansion and(V9.Expansion.Fishing[player.UserId]or 0)or 0
 local boost=V9.ModeRules and V9.ModeRules.IncomeMultiplier or 1 -- Swiftplay doubles every source
 boost*=V9.Kings:petModifier(player,"Income",V9.castleOf(player)) -- Piglet pet: a little gold from every source while near the Castle
 castleIncome,keepIncome,farmIncome,marketIncome,fishing=castleIncome*boost,keepIncome*boost,farmIncome*boost,marketIncome*boost,fishing*boost
	return {
		Castle = castleIncome,
  Keeps = keepIncome,
		Farms = farmIncome,
		Markets = marketIncome,
		Fishing = fishing,
		Total = castleIncome + keepIncome + farmIncome + marketIncome + fishing,
		FarmCount = #farms,
		MarketCount = #markets,
	}
end

local function farmIncomeForPlayer(player)
	local breakdown = V9.economyBreakdown(player)
	return breakdown.Total, breakdown.FarmCount
end

local function sendInfo(player, text)
	if player and player.Parent == Players then GameMessage:FireClient(player, "INFO", text) end
end
function V9.storyLine(player,speaker,text)
 if player and player.Parent==Players and typeof(text)=="string"then StoryLine:FireClient(player,speaker,text)end
end

function V9.patrolHousing(player)
 local reserved,living=0,0
 for _,b in buildingsFolder:GetChildren()do if isOwnedByPlayer(player,b)and b:GetAttribute("RTS_BuildingType")=="Outpost"and(b:GetAttribute("RTS_Health")or 0)>0 then reserved+=Constants.Outpost.GuardHousing end end
 for _,u in unitsFolder:GetChildren()do if isOwnedByPlayer(player,u)and u:GetAttribute("RTS_OutpostGuard")==true and(u:GetAttribute("RTS_Health")or 0)>0 then living+=(Constants.Units[u:GetAttribute("RTS_UnitType")].Housing or 1)end end
 return reserved,math.min(reserved,living)
end
local function statePacket(player)
	local state = ensurePlayerState(player)
	local breakdown=V9.economyBreakdown(player)
 local income=breakdown.Total
	return {
		Phase = V9.Match and V9.Match.Phase or "Lobby",
		Version = Constants.Version,
		GameMode = V9.Match and V9.Match.Mode or modeName,
		PlayerSlot = state.PlayerSlot,
		TeamId = state.TeamId,
		Gold = state.Gold,
		Secrets = V9.Secrets[player.UserId] or {},
  UnitCounts=V9.Army and V9.Army:counts(player.UserId)or{},UnitLimits=Constants.UnitLimits,
		GoldIncome = income,
		GoldBreakdown = breakdown,
		IncomeInterval = Constants.Economy.IncomeInterval,
		KingPath = nil,
		KingPerks = V9.Kings:status(player),
		KingDead = V9.getSecret(player, "RTS_KingDead") == true,
		Capacity = {
			Build = { Current = currentBuildWeight(player), Cap = buildCapacityCap(player) },
   Units=(function()
    local held,live=V9.patrolHousing(player);local used=housingUsed(player)
    return {Current=used+state.PendingHousing,Cap=housingCap(player),Alive=used-held+live,Reserved=state.PendingHousing+held-live,QueueReserved=state.PendingHousing,PatrolReserved=held,PatrolVacant=held-live}
   end)(),
		},
	}
end

local function sendState(player)
	if player.Parent == Players then StateUpdate:FireClient(player, statePacket(player)) end
end

local function sendAllStates()
	for _, p in ipairs(Players:GetPlayers()) do sendState(p) end
end

-- =========================================================
-- RATE LIMITING
-- =========================================================

local rateTimes = setmetatable({}, { __mode = "k" })
local function rateLimit(player, key, interval)
	local t = os.clock()
	local row = rateTimes[player]
	if not row then row = {}; rateTimes[player] = row end
	if t - (row[key] or 0) < interval then return false end
	row[key] = t
	return true
end

-- =========================================================
-- MODEL HELPERS / PROCEDURAL MEDIEVAL ART
-- =========================================================
-- These are deliberately built from Roblox primitives so the prototype already
-- reads as a medieval RTS without depending on external Toolbox assets.

local STONE = Color3.fromRGB(126, 124, 116)
local STONE_DARK = Color3.fromRGB(94, 93, 88)
local PLASTER = Color3.fromRGB(211, 198, 165)
local TIMBER = Color3.fromRGB(91, 61, 37)
local TIMBER_LIGHT = Color3.fromRGB(132, 89, 48)
local ROOF = Color3.fromRGB(83, 51, 44)
local IRON = Color3.fromRGB(113, 118, 124)
local STRAW = Color3.fromRGB(189, 158, 76)

local function makePart(parent, name, size, cframe, material, color, canCollide)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.CanCollide = canCollide ~= false
	p.CanTouch = false
	p.CanQuery = true
	p.Material = material
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeCylinder(parent, name, size, cframe, material, color, canCollide)
	local p = makePart(parent, name, size, cframe, material, color, canCollide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function roofPanel(parent, name, size, cframe, angle)
	local pitch = math.rad(angle)
	local lift = size.X * 0.5 * math.abs(math.sin(pitch))
	-- Keep the underside above the outer wall; reversing the pitch alone clips the walls.
	for _, wallName in ipairs({"PlasterWalls", "MillHouse", "Hall", "Ward", "ArmoryHall", "ChapelHall"}) do
		local wall = parent:FindFirstChild(wallName)
		if wall then
			local wallCenter = cframe:PointToObjectSpace(wall.Position)
			local outerX = wallCenter.X - math.sign(angle) * wall.Size.X * 0.5
			lift = wallCenter.Y + wall.Size.Y * 0.5 - outerX * math.tan(pitch)
				+ size.Y / (2 * math.cos(pitch)) + 0.02
			break
		end
	end
	return makePart(parent, name, size, cframe * CFrame.new(0, lift, 0)
		* CFrame.Angles(0, 0, pitch), Enum.Material.Slate, ROOF, true)
end

local function weldDecoration(parent, root, name, size, offset, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CFrame = root.CFrame * offset
	p.Parent = parent
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = p
	weld.Parent = p
	return p
end

local function weldBall(parent, root, name, size, offset, color, material)
	local p = weldDecoration(parent, root, name, size, offset, color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

local function teamColor(teamId)
	return TeamColors.pick(teamId, Color3.fromRGB(65, 121, 221), Color3.fromRGB(202, 66, 59))
end

local function setupBuildingAttributes(model, player, buildingType)
	local def = Constants.Buildings[buildingType]
	local state = ensurePlayerState(player)
	local isFortification =
		buildingType == "Wall"
		or buildingType == "WallTower"
		or buildingType == "LinkedWall"
		or buildingType == "Gatehouse"
		or buildingType == "Keep"

	setBuildingCoreAttributes(
		model,
		player.UserId,
		state.PlayerSlot,
		state.TeamId,
		buildingType,
		def.MaxHealth,
		def.BuildWeight,
		isFortification and "Fortification" or "Building"
	)

	model:SetAttribute("RTS_VisionRadius", (def.VisionRadius or (Constants.FogOfWar and Constants.FogOfWar.DefaultBuildingVision) or 38)*V9.Kings:petModifier(player,"Vision"))
	model:SetAttribute("RTS_UnderConstruction", true)
	model:SetAttribute("RTS_ConstructionProgress", 0)
end

local function addBanner(model, cf, teamId, y, z)
	local pole = makePart(model, "BannerPole", Vector3.new(0.25, 5.5, 0.25), cf * CFrame.new(0, y, z), Enum.Material.Wood, TIMBER, false)
	pole.CanQuery = false
	local cloth = makePart(model, "Banner", Vector3.new(2.5, 3.2, 0.18), cf * CFrame.new(1.25, y + 1, z), Enum.Material.Fabric, teamColor(teamId), false)
	cloth.CanQuery = false
end

local function addTimberCorners(model, cf, width, height, depth)
	for _, x in ipairs({-width/2 + 0.3, width/2 - 0.3}) do
		for _, z in ipairs({-depth/2 - 0.08, depth/2 + 0.08}) do
			local beam = makePart(model, "TimberPost", Vector3.new(0.45, height, 0.45), cf * CFrame.new(x, height/2, z), Enum.Material.Wood, TIMBER, false)
			beam.CanQuery = false
		end
	end
end

local function createFarmModel(player, spot)
 local model=Instance.new("Model");model.Name="Farm"
 setupBuildingAttributes(model,player,"Farm")
 model:SetAttribute("RTS_FarmSpotName",spot.Name)
 local F=require(RTS.RTSFarmPlots68)
 require(RTS.RTSFarmArt69).build(model,spot.CFrame,F.style(spot),spot:GetAttribute("RTS_FarmArtSeed69")or 1)
 F.fit(model,spot)
 return model
end
local function createHouseModel(player, cf)
	local model = Instance.new("Model"); model.Name = "House"; setupBuildingAttributes(model, player, "House")
	local foundation = makePart(model, "StoneFoundation", Vector3.new(12, 1.2, 10), cf * CFrame.new(0, 0.6, 0), Enum.Material.Cobblestone, STONE_DARK, true)
	model.PrimaryPart = foundation
	makePart(model, "PlasterWalls", Vector3.new(11.2, 5.8, 9.2), cf * CFrame.new(0, 4, 0), Enum.Material.SmoothPlastic, PLASTER, true)
	addTimberCorners(model, cf * CFrame.new(0,1.1,0), 11.2, 5.8, 9.2)
	for _, y in ipairs({2.1, 5.5}) do
		local beam = makePart(model, "TimberBand", Vector3.new(11.6, 0.4, 0.4), cf * CFrame.new(0, y, -4.72), Enum.Material.Wood, TIMBER, false); beam.CanQuery=false
	end
	roofPanel(model, "RoofLeft", Vector3.new(7.6, 0.75, 11.4), cf * CFrame.new(-3.0, 7.2, 0), 32)
	roofPanel(model, "RoofRight", Vector3.new(7.6, 0.75, 11.4), cf * CFrame.new(3.0, 7.2, 0), -32)
	makePart(model, "Door", Vector3.new(2.2, 3.8, 0.35), cf * CFrame.new(0, 2.5, -4.78), Enum.Material.WoodPlanks, TIMBER, false)
	makePart(model, "Chimney", Vector3.new(1.2, 3.5, 1.2), cf * CFrame.new(3.5, 8.1, 2.2), Enum.Material.Brick, Color3.fromRGB(111, 82, 67), true)
	for _, x in ipairs({-3.2,3.2}) do
		local window = makePart(model, "Window", Vector3.new(1.5, 1.5, 0.18), cf * CFrame.new(x, 4.2, -4.82), Enum.Material.Glass, Color3.fromRGB(132, 184, 201), false); window.Transparency=0.25; window.CanQuery=false
	end
	return model
end

local function createBuildHutModel(player, cf)
	local model = Instance.new("Model"); model.Name = "BuildingHut"; setupBuildingAttributes(model, player, "BuildHut")
	local floor = makePart(model, "WorkshopFloor", Vector3.new(9, 0.8, 8), cf * CFrame.new(0,0.4,0), Enum.Material.WoodPlanks, TIMBER_LIGHT, true)
	model.PrimaryPart = floor
	for _, x in ipairs({-3.6,3.6}) do for _, z in ipairs({-3.1,3.1}) do makePart(model,"Post",Vector3.new(0.45,5.5,0.45),cf*CFrame.new(x,3.1,z),Enum.Material.Wood,TIMBER,true) end end
	roofPanel(model, "CanvasRoofL", Vector3.new(5.7,0.5,9.2), cf*CFrame.new(-2.2,6.3,0), 24).Material=Enum.Material.Fabric
	roofPanel(model, "CanvasRoofR", Vector3.new(5.7,0.5,9.2), cf*CFrame.new(2.2,6.3,0), -24).Material=Enum.Material.Fabric
	makePart(model,"Workbench",Vector3.new(5,1.4,1.5),cf*CFrame.new(0,1.2,-2.7),Enum.Material.WoodPlanks,TIMBER,true)
	for i=-1,1 do makeCylinder(model,"Log",Vector3.new(0.9,5,0.9),cf*CFrame.new(-2+i*1.1,0.65,5)*CFrame.Angles(0,0,math.rad(90)),Enum.Material.Wood,TIMBER_LIGHT,false) end
	makePart(model,"ToolRack",Vector3.new(0.4,3.5,4),cf*CFrame.new(4.1,2.1,0),Enum.Material.Wood,TIMBER,false)
	return model
end

local function createHallModel(player, buildingType, cf, bodyColor)
	local def = Constants.Buildings[buildingType]
	local model = Instance.new("Model"); model.Name = buildingType; setupBuildingAttributes(model, player, buildingType)
	local size = def.Size
	local foundation = makePart(model,"StoneFoundation",Vector3.new(size.X,size.Y*0.16,size.Z),cf*CFrame.new(0,size.Y*0.08,0),Enum.Material.Cobblestone,STONE_DARK,true)
	model.PrimaryPart=foundation
	makePart(model,"Hall",Vector3.new(size.X-1,size.Y-2.3,size.Z-1),cf*CFrame.new(0,(size.Y-2.3)/2+1,0),Enum.Material.WoodPlanks,bodyColor,true)
	roofPanel(model,"RoofLeft",Vector3.new(size.X*0.58,0.8,size.Z+1.5),cf*CFrame.new(-size.X*0.22,size.Y+0.2,0),28)
	roofPanel(model,"RoofRight",Vector3.new(size.X*0.58,0.8,size.Z+1.5),cf*CFrame.new(size.X*0.22,size.Y+0.2,0),-28)
	makePart(model,"Door",Vector3.new(3.2,4.2,0.35),cf*CFrame.new(0,2.5,-size.Z/2-0.1),Enum.Material.WoodPlanks,TIMBER,false)
	addBanner(model,cf,ensurePlayerState(player).TeamId,size.Y-2,-size.Z/2-0.4)
	if buildingType=="Barracks" then
		makePart(model,"ShieldRack",Vector3.new(4.5,2.8,0.5),cf*CFrame.new(-4,2.2,-size.Z/2-0.4),Enum.Material.Metal,teamColor(ensurePlayerState(player).TeamId),false)
		makePart(model,"PracticePost",Vector3.new(0.8,5,0.8),cf*CFrame.new(6,2.5,5),Enum.Material.Wood,TIMBER,true)
	elseif buildingType=="ArcheryRange" then
		for x=-5,5,5 do makeCylinder(model,"Target",Vector3.new(0.5,3.5,3.5),cf*CFrame.new(x,2.4,5.5)*CFrame.Angles(0,math.rad(90),0),Enum.Material.Wood,Color3.fromRGB(188,170,120),false) end
	elseif buildingType=="Stable" then
		for x=-7,7,14 do makePart(model,"FencePost",Vector3.new(0.5,3,0.5),cf*CFrame.new(x,1.5,6),Enum.Material.Wood,TIMBER,true) end
		makePart(model,"FenceRail",Vector3.new(14,0.35,0.35),cf*CFrame.new(0,1.8,6),Enum.Material.Wood,TIMBER,true)
	elseif buildingType=="SiegeWorkshop" then
		makePart(model,"CranePost",Vector3.new(0.7,7,0.7),cf*CFrame.new(6,4,4),Enum.Material.Wood,TIMBER,true)
		makePart(model,"CraneArm",Vector3.new(6,0.6,0.6),cf*CFrame.new(3.5,7.2,4),Enum.Material.Wood,TIMBER,true)
		for z=-4,4,4 do makeCylinder(model,"SpareLog",Vector3.new(1.1,7,1.1),cf*CFrame.new(-5,0.8,z)*CFrame.Angles(0,0,math.rad(90)),Enum.Material.Wood,TIMBER_LIGHT,false) end
	end
	return model
end

local function createWatchtowerModel(player, cf)
	local model = Instance.new("Model"); model.Name = "Watchtower"; setupBuildingAttributes(model, player, "Watchtower")
	local footing = makePart(model,"StoneFooting",Vector3.new(7,2,7),cf*CFrame.new(0,1,0),Enum.Material.Cobblestone,STONE_DARK,true)
	model.PrimaryPart=footing
	for _,x in ipairs({-2.5,2.5}) do for _,z in ipairs({-2.5,2.5}) do makePart(model,"Support",Vector3.new(0.7,12,0.7),cf*CFrame.new(x,7,z),Enum.Material.Wood,TIMBER,true) end end
	makePart(model,"Platform",Vector3.new(10,1,10),cf*CFrame.new(0,13.2,0),Enum.Material.WoodPlanks,TIMBER_LIGHT,true)
	for _,x in ipairs({-4.3,4.3}) do makePart(model,"Rail",Vector3.new(0.45,2.4,9),cf*CFrame.new(x,14.6,0),Enum.Material.Wood,TIMBER,false) end
	for _,z in ipairs({-4.3,4.3}) do makePart(model,"Rail",Vector3.new(9,2.4,0.45),cf*CFrame.new(0,14.6,z),Enum.Material.Wood,TIMBER,false) end
	roofPanel(model,"RoofLeft",Vector3.new(6.5,0.6,11),cf*CFrame.new(-2.5,17.6,0),34)
	roofPanel(model,"RoofRight",Vector3.new(6.5,0.6,11),cf*CFrame.new(2.5,17.6,0),-34)
	addBanner(model,cf,ensurePlayerState(player).TeamId,14.7,-4.8)
	return model
end


local nextWallTowerId = 0

local function createWallTowerModel(player, cf)
	nextWallTowerId += 1
	local model = Instance.new("Model")
	model.Name = "WallTower"
	setupBuildingAttributes(model, player, "WallTower")
	model:SetAttribute("RTS_WallTowerId", nextWallTowerId)

	local def = Constants.Buildings.WallTower
	local footing = makePart(
		model,
		"StoneFooting",
		Vector3.new(def.Size.X + 1.4, 1.4, def.Size.Z + 1.4),
		cf * CFrame.new(0, 0.7, 0),
		Enum.Material.Cobblestone,
		STONE_DARK,
		true
	)
	model.PrimaryPart = footing

	makePart(
		model,
		"TowerBody",
		Vector3.new(def.Size.X, def.Size.Y - 1.2, def.Size.Z),
		cf * CFrame.new(0, (def.Size.Y - 1.2) / 2 + 1.2, 0),
		Enum.Material.Cobblestone,
		STONE,
		true
	)

	local topY = def.Size.Y + 0.35
	makePart(
		model,
		"TowerTop",
		Vector3.new(def.Size.X + 1.1, 0.8, def.Size.Z + 1.1),
		cf * CFrame.new(0, topY, 0),
		Enum.Material.Slate,
		STONE_DARK,
		true
	)

	-- Crenellations around all four sides.
	local edge = def.Size.X / 2 + 0.25
	for _, x in ipairs({-2.6, 0, 2.6}) do
		makePart(model, "Merlon", Vector3.new(1.35, 1.8, 1.6), cf * CFrame.new(x, topY + 1.25, -edge), Enum.Material.Cobblestone, STONE, true)
		makePart(model, "Merlon", Vector3.new(1.35, 1.8, 1.6), cf * CFrame.new(x, topY + 1.25, edge), Enum.Material.Cobblestone, STONE, true)
	end
	for _, z in ipairs({-2.6, 0, 2.6}) do
		makePart(model, "Merlon", Vector3.new(1.6, 1.8, 1.35), cf * CFrame.new(-edge, topY + 1.25, z), Enum.Material.Cobblestone, STONE, true)
		makePart(model, "Merlon", Vector3.new(1.6, 1.8, 1.35), cf * CFrame.new(edge, topY + 1.25, z), Enum.Material.Cobblestone, STONE, true)
	end

	-- Narrow arrow slits.
	for _, side in ipairs({
		CFrame.new(0, 6.2, -(def.Size.Z / 2 + 0.08)),
		CFrame.new(0, 6.2,  (def.Size.Z / 2 + 0.08)),
		}) do
		local slit = makePart(model, "ArrowSlit", Vector3.new(0.65, 2.1, 0.16), cf * side, Enum.Material.Metal, IRON, false)
		slit.CanQuery = false
	end

	addBanner(model, cf, ensurePlayerState(player).TeamId, def.Size.Y - 1.0, -(def.Size.Z / 2 + 0.5))
	return model
end

local function createWallModel(player, cf)
	local model = Instance.new("Model"); model.Name = "Wall"; setupBuildingAttributes(model, player, "Wall")
	local size = Constants.Buildings.Wall.Size
	local wall = makePart(model,"WallSegment",size,cf*CFrame.new(0,size.Y/2,0),Enum.Material.Cobblestone,STONE,true)
	model.PrimaryPart=wall
	makePart(model,"WallCap",Vector3.new(size.X+0.5,0.6,size.Z+0.6),cf*CFrame.new(0,size.Y+0.3,0),Enum.Material.Slate,STONE_DARK,true)
	for x=-4.7,4.7,2.35 do makePart(model,"Merlon",Vector3.new(1.35,1.8,2.6),cf*CFrame.new(x,size.Y+1.2,0),Enum.Material.Cobblestone,STONE,true) end
	return model
end

-- Authored castles come directly from the saved map template.
-- IMPORTANT: never add visible runtime geometry here.
-- The castle seen in the Map Builder must be pixel-for-pixel the same castle used in-game.
local function decorateCastleModel(castle, teamId)
	if not castle or not castle.Parent or not castle:IsA("Model") then return end

	-- Clean up runtime decoration created by older server versions.
	local old = castle:FindFirstChild("RTS_V8CastleDetails")
	if old then
		old:Destroy()
	end

	-- Castles are static map geometry. Keep every authored piece exactly where
	-- the Map Builder saved it and prevent physics from shifting pieces.
	for _, object in ipairs(castle:GetDescendants()) do
		if object:IsA("BasePart") then
			object.Anchored = true
			object.CanQuery = true
		end
	end

	-- Only add the invisible click target required by RTS selection.
	-- This does not change the visible castle.
	ensureBuildingClickTarget(castle, Vector3.new(2, 2, 2))
end

task.defer(function()
	for slot,castle in pairs(slotCastles) do
		if castle and castle.Parent and castle:IsA("Model") then decorateCastleModel(castle,modeInfo.Teams[slot]) end
	end
end)

function V9.createSpecialBuilding(player, buildingType, cf)
	local def = Constants.Buildings[buildingType]
	if not def then return nil end

	local state = ensurePlayerState(player)
	local model = Instance.new("Model")
	model.Name = buildingType
	setupBuildingAttributes(model, player, buildingType)

	local size = def.Size or Vector3.new(12, 8, 12)
	local foundation = makePart(
		model,
		"Foundation",
		Vector3.new(size.X, 1, size.Z),
		cf * CFrame.new(0, 0.5, 0),
		Enum.Material.Cobblestone,
		STONE_DARK,
		true
	)
	model.PrimaryPart = foundation
	if buildingType=="Gatehouse" then
		-- The normal solid foundation blocked the doorway even with the door open.
		foundation.Transparency=1;foundation.CanCollide=false;foundation.CanQuery=false
	end

	if buildingType == "Hospital" then
		makePart(model, "Ward", Vector3.new(size.X - 1, size.Y - 2, size.Z - 1), cf * CFrame.new(0, size.Y/2, 0), Enum.Material.SmoothPlastic, PLASTER, true)
		roofPanel(model, "RoofL", Vector3.new(size.X*0.58,0.7,size.Z+1), cf*CFrame.new(-size.X*0.22,size.Y+0.4,0), 28)
		roofPanel(model, "RoofR", Vector3.new(size.X*0.58,0.7,size.Z+1), cf*CFrame.new(size.X*0.22,size.Y+0.4,0), -28)
		makePart(model, "Door", Vector3.new(3.2,4,0.35), cf*CFrame.new(0,2.5,-size.Z/2-0.1), Enum.Material.WoodPlanks, TIMBER, false)
		makePart(model, "MedicCrossV", Vector3.new(0.55,3.0,0.2), cf*CFrame.new(0,size.Y*0.60,-size.Z/2-0.3), Enum.Material.Neon, Color3.fromRGB(180,45,45), false)
		makePart(model, "MedicCrossH", Vector3.new(2.2,0.55,0.2), cf*CFrame.new(0,size.Y*0.60,-size.Z/2-0.31), Enum.Material.Neon, Color3.fromRGB(180,45,45), false)

	elseif buildingType == "Blacksmith" then
  require(RTS.RTSForgeArt).build(model,cf)
 elseif buildingType == "LegacyBlacksmith" then
		makePart(model, "ForgeHall", Vector3.new(size.X-1,size.Y-2,size.Z-1), cf*CFrame.new(0,size.Y/2,0), Enum.Material.Brick, Color3.fromRGB(100,86,74), true)
		makePart(model, "Forge", Vector3.new(4,2.5,3.5), cf*CFrame.new(-3,1.8,-2), Enum.Material.Brick, Color3.fromRGB(87,67,58), true)
		local glow = makePart(model, "ForgeGlow", Vector3.new(2.6,0.45,2.2), cf*CFrame.new(-3,2.65,-2), Enum.Material.Neon, Color3.fromRGB(255,115,32), false)
		glow.CanQuery = false
		makePart(model, "Chimney", Vector3.new(2,7,2), cf*CFrame.new(4,size.Y*0.65,2), Enum.Material.Brick, STONE_DARK, true)

	elseif buildingType == "Market" then
		makePart(model, "MarketFloor", Vector3.new(size.X-1,0.7,size.Z-1), cf*CFrame.new(0,0.9,0), Enum.Material.WoodPlanks, TIMBER_LIGHT, true)
		for _, x in ipairs({-4.5, 0, 4.5}) do
			makePart(model, "Stall", Vector3.new(3.4,2.4,4.2), cf*CFrame.new(x,2.0,1.5), Enum.Material.WoodPlanks, TIMBER_LIGHT, true)
			local cloth = makePart(model, "Awning", Vector3.new(3.8,0.35,4.5), cf*CFrame.new(x,3.6,1.5), Enum.Material.Fabric, teamColor(state.TeamId), false)
			cloth.CanQuery = false
		end

 elseif buildingType=="Outpost"then
  require(RTS.RTSOutpostArt177).build(model,cf,teamColor(state.TeamId))

	elseif buildingType == "Armory" then
		makePart(model,"ArmoryHall",Vector3.new(size.X-1,size.Y-2,size.Z-1),cf*CFrame.new(0,size.Y/2,0),Enum.Material.Cobblestone,STONE,true)
		roofPanel(model,"RoofL",Vector3.new(size.X*0.58,0.8,size.Z+1),cf*CFrame.new(-size.X*0.22,size.Y+0.4,0),28)
		roofPanel(model,"RoofR",Vector3.new(size.X*0.58,0.8,size.Z+1),cf*CFrame.new(size.X*0.22,size.Y+0.4,0),-28)
		makePart(model,"WeaponRack",Vector3.new(5,3,0.5),cf*CFrame.new(0,2.2,-size.Z/2-0.3),Enum.Material.Metal,IRON,false)

	elseif buildingType == "Keep" then
		makePart(model,"KeepBody",Vector3.new(size.X-2,size.Y-1,size.Z-2),cf*CFrame.new(0,size.Y/2,0),Enum.Material.Cobblestone,STONE,true)
		makePart(model,"KeepTop",Vector3.new(size.X,1,size.Z),cf*CFrame.new(0,size.Y+0.25,0),Enum.Material.Slate,STONE_DARK,true)
		for _, x in ipairs({-size.X/2+1.2, size.X/2-1.2}) do
			for _, z in ipairs({-size.Z/2+1.2, size.Z/2-1.2}) do
				makePart(model,"CornerTurret",Vector3.new(3.4,size.Y+3,3.4),cf*CFrame.new(x,(size.Y+3)/2,z),Enum.Material.Cobblestone,STONE,true)
			end
		end
		addBanner(model, cf, state.TeamId, size.Y+2, -size.Z/2)

	elseif buildingType == "Chapel" then
		makePart(model,"ChapelHall",Vector3.new(size.X-1,size.Y-2,size.Z-1),cf*CFrame.new(0,size.Y/2,0),Enum.Material.SmoothPlastic,PLASTER,true)
		roofPanel(model,"RoofL",Vector3.new(size.X*0.62,0.75,size.Z+1),cf*CFrame.new(-size.X*0.23,size.Y+0.3,0),34)
		roofPanel(model,"RoofR",Vector3.new(size.X*0.62,0.75,size.Z+1),cf*CFrame.new(size.X*0.23,size.Y+0.3,0),-34)
		makePart(model,"Steeple",Vector3.new(3.2,6,3.2),cf*CFrame.new(0,size.Y+2.4,2.5),Enum.Material.Cobblestone,STONE,true)
		makePart(model,"CrossV",Vector3.new(0.25,2.4,0.25),cf*CFrame.new(0,size.Y+6.2,2.5),Enum.Material.Metal,Color3.fromRGB(210,180,72),false)
		makePart(model,"CrossH",Vector3.new(1.5,0.25,0.25),cf*CFrame.new(0,size.Y+6.5,2.5),Enum.Material.Metal,Color3.fromRGB(210,180,72),false)

	elseif buildingType == "TrainingYard" then
		makePart(model,"Yard",Vector3.new(size.X,0.6,size.Z),cf*CFrame.new(0,0.7,0),Enum.Material.Ground,Color3.fromRGB(107,82,55),true)
		for _, x in ipairs({-4,0,4}) do
			makePart(model,"DummyPost",Vector3.new(0.6,4,0.6),cf*CFrame.new(x,2.4,1),Enum.Material.Wood,TIMBER,true)
			makePart(model,"DummyArm",Vector3.new(2.3,0.4,0.4),cf*CFrame.new(x,3.1,1),Enum.Material.Wood,TIMBER,false)
		end

	elseif buildingType == "StableYard" then
		makePart(model,"Yard",Vector3.new(size.X,0.6,size.Z),cf*CFrame.new(0,0.7,0),Enum.Material.Ground,Color3.fromRGB(113,91,61),true)
		for _, x in ipairs({-size.X/2+0.6,size.X/2-0.6}) do
			makePart(model,"Fence",Vector3.new(0.45,2.8,size.Z),cf*CFrame.new(x,1.8,0),Enum.Material.Wood,TIMBER,true)
		end
		for _, z in ipairs({-size.Z/2+0.6,size.Z/2-0.6}) do
			makePart(model,"Fence",Vector3.new(size.X,2.8,0.45),cf*CFrame.new(0,1.8,z),Enum.Material.Wood,TIMBER,true)
		end

	elseif buildingType == "Well" then
		local well = makeCylinder(model,"WellRing",Vector3.new(2.2,size.X*0.65,size.X*0.65),cf*CFrame.new(0,1.5,0)*CFrame.Angles(0,0,math.rad(90)),Enum.Material.Cobblestone,STONE,true)
		well.CanQuery = true
		for _, x in ipairs({-2.3,2.3}) do
			makePart(model,"WellPost",Vector3.new(0.45,4.5,0.45),cf*CFrame.new(x,3,0),Enum.Material.Wood,TIMBER,true)
		end
		makePart(model,"WellBeam",Vector3.new(5.5,0.45,0.45),cf*CFrame.new(0,5,0),Enum.Material.Wood,TIMBER,true)

	elseif buildingType == "Gatehouse" then
		nextWallTowerId += 1
		model:SetAttribute("RTS_WallTowerId", nextWallTowerId)
		local pillarX=size.X/2-1.5
		makePart(model,"LeftPillar",Vector3.new(3,size.Y,size.Z),cf*CFrame.new(-pillarX,size.Y/2,0),Enum.Material.Cobblestone,STONE,true)
		makePart(model,"RightPillar",Vector3.new(3,size.Y,size.Z),cf*CFrame.new(pillarX,size.Y/2,0),Enum.Material.Cobblestone,STONE,true)
		makePart(model,"Top",Vector3.new(size.X,3,size.Z),cf*CFrame.new(0,size.Y-1.5,0),Enum.Material.Cobblestone,STONE,true)
		makePart(model,"GateThreshold",Vector3.new(size.X-3,0.12,size.Z),cf*CFrame.new(0,0.07,0),Enum.Material.WoodPlanks,TIMBER_LIGHT,false)
		local gate = makePart(model,"GateDoor",Vector3.new(size.X-6.2,size.Y-3,0.7),cf*CFrame.new(0,(size.Y-3)/2,0),Enum.Material.WoodPlanks,TIMBER,true)
  gate.Transparency=1
  model:SetAttribute("RTS_GateMode","Auto")
  model:SetAttribute("RTS_GateOpen",false)
  model:SetAttribute("RTS_GateStatus","Closed")
  -- The collision slab is hidden; a clipped grille lifts into the stone lintel.
  local grilleWidth=size.X-6.7;local barCount=math.max(2,math.floor(grilleWidth/.85))
  for barIndex=0,barCount do
   local x=-grilleWidth/2+grilleWidth*barIndex/barCount
   local bar=makePart(model,"GateBar",Vector3.new(0.18,6.7,0.32),cf*CFrame.new(x,3.5,0),Enum.Material.Metal,Color3.fromRGB(61,66,68),false)
   bar.CanQuery=false
  end
  for _,y in ipairs({1.5,4.8,6.65})do
   local beam=makePart(model,"GateCrossbar",Vector3.new(size.X-6.3,0.28,0.4),cf*CFrame.new(0,y,0),Enum.Material.Metal,Color3.fromRGB(76,79,76),false)
   beam.CanQuery=false
  end
		gate:SetAttribute("RTS_GateClosed", true)
		ensurePathModifier(gate,"AlliedGateTeam"..tostring(state.TeamId),true)
		addBanner(model, cf, state.TeamId, size.Y+0.5, -size.Z/2)

	elseif buildingType == "TrebuchetWorkshop" then
		makePart(model,"Workshop",Vector3.new(size.X-1,size.Y-2,size.Z-1),cf*CFrame.new(0,size.Y/2,0),Enum.Material.WoodPlanks,Color3.fromRGB(108,87,65),true)
		makePart(model,"CranePost",Vector3.new(0.8,size.Y+5,0.8),cf*CFrame.new(size.X/3,(size.Y+5)/2,3),Enum.Material.Wood,TIMBER,true)
		makePart(model,"CraneArm",Vector3.new(8,0.7,0.7),cf*CFrame.new(size.X/3-3,size.Y+4,3),Enum.Material.Wood,TIMBER,true)

	else
		makePart(model,"Hall",Vector3.new(size.X-1,size.Y-2,size.Z-1),cf*CFrame.new(0,size.Y/2,0),Enum.Material.WoodPlanks,TIMBER_LIGHT,true)
		roofPanel(model,"RoofL",Vector3.new(size.X*0.58,0.8,size.Z+1),cf*CFrame.new(-size.X*0.22,size.Y+0.35,0),28)
		roofPanel(model,"RoofR",Vector3.new(size.X*0.58,0.8,size.Z+1),cf*CFrame.new(size.X*0.22,size.Y+0.35,0),-28)
	end

	return model
end

function V9.createExpansionBuilding(player,kind,cf)
 local def=Constants.Buildings[kind];local m=Instance.new("Model");m.Name=kind;setupBuildingAttributes(m,player,kind)
 local height=def.FoundationHeight76 or(def.Trap and .12 or def.NavalOnly and .65 or math.min(6,def.Size.Y-1))
 m.PrimaryPart=makePart(m,"Foundation",Vector3.new(def.Size.X,height,def.Size.Z),cf*CFrame.new(0,height/2,0),Enum.Material.Limestone,STONE,not def.Trap)
 if kind=="SeaMine"or kind=="ChainBuoy"then m.PrimaryPart.Transparency=1 end -- a mine or buoy is only its float, no stone plate
 require(RTS.RTSExpansionArt).building(m,kind,cf);return m
end
V9.IronboltArt185=require(RTS.RTSIronboltArt185)
local FACTORIES = {
 SentryTower = function(player, cf)
  local def = Constants.Buildings.SentryTower
  local model = Instance.new("Model")
  model.Name = "SentryTower"
  setupBuildingAttributes(model, player, "SentryTower")
  local root = makePart(model, "Foundation", Vector3.new(def.Size.X, 1, def.Size.Z),
   cf * CFrame.new(0, .5, 0), Enum.Material.Wood, TIMBER, false)
  root.Transparency = 1
  model.PrimaryPart = root
  local art = RTS.SentryTowerArt186:Clone()
  art:PivotTo(cf)
  local color = teamColor(ensurePlayerState(player).TeamId)
  for _, part in art:GetDescendants() do
   if part:IsA("BasePart") and part:GetAttribute("SentryTeamTrim186") then
    part.Color = color:Lerp(Color3.fromRGB(89, 76, 60), .28)
   end
  end
  art.Parent = model
  local muzzle = Instance.new("Attachment")
  muzzle.Name = "RTS_ArtistMuzzle92"
  muzzle.Position = Vector3.new(0, 8.9, -1.65)
  muzzle.Parent = root
  return model
 end,
 IronboltTower=function(p,cf)
  local def=Constants.Buildings.IronboltTower
  local model=Instance.new("Model");model.Name="IronboltTower"
  setupBuildingAttributes(model,p,"IronboltTower")
  model.PrimaryPart=makePart(model,"Foundation",Vector3.new(def.Size.X,1,def.Size.Z),cf*CFrame.new(0,.5,0),Enum.Material.SmoothPlastic,STONE,true)
  V9.IronboltArt185.build(model,cf,teamColor(ensurePlayerState(p).TeamId))
  return model
 end,
 SeaMine=function(p,cf)return V9.createExpansionBuilding(p,"SeaMine",cf)end,
 ChainBuoy=function(p,cf)return V9.createExpansionBuilding(p,"ChainBuoy",cf)end,
 NavalResearch=function(p,cf)return V9.createExpansionBuilding(p,"NavalResearch",cf)end,
 Bank=function(p,cf)return V9.createExpansionBuilding(p,"Bank",cf)end,
 Dock=function(p,cf)return V9.createExpansionBuilding(p,"Dock",cf)end,
 OceanDock=function(p,cf)return V9.createExpansionBuilding(p,"OceanDock",cf)end,
 Aviary=function(p,cf)return V9.createExpansionBuilding(p,"Aviary",cf)end,
 SkywardTower=function(p,cf)return V9.createExpansionBuilding(p,"SkywardTower",cf)end,
 SnareTrap=function(p,cf)return V9.createExpansionBuilding(p,"SnareTrap",cf)end,
 CaltropTrap=function(p,cf)return V9.createExpansionBuilding(p,"CaltropTrap",cf)end,
 WizardTower=function(p,cf)local m=V9.createSpecialBuilding(p,"WizardTower",cf);require(RTS.RTSDevelopmentArt).building(m,"WizardTower",cf);return m end,
 SpellFactory=function(p,cf)local m=V9.createSpecialBuilding(p,"SpellFactory",cf);require(RTS.RTSDevelopmentArt).building(m,"SpellFactory",cf);return m end,
 Warhorn=function(player,cf)
  local model=Instance.new("Model");model.Name="Warhorn";setupBuildingAttributes(model,player,"Warhorn")
  model.PrimaryPart=makePart(model,"Foundation",Vector3.new(11,.7,11),cf*CFrame.new(0,.35,0),Enum.Material.Cobblestone,STONE,true)
  require(RTS.RTSArmyArt).warhorn(model,cf);return model
 end,
	Farm = createFarmModel,
	House = createHouseModel,
	BuildHut = createBuildHutModel,

	Barracks = function(p, cf) return createHallModel(p, "Barracks", cf, Color3.fromRGB(137, 100, 70)) end,
	ArcheryRange = function(p, cf) return createHallModel(p, "ArcheryRange", cf, Color3.fromRGB(131, 111, 73)) end,
	Stable = function(p, cf) return createHallModel(p, "Stable", cf, Color3.fromRGB(133, 92, 61)) end,
	SiegeWorkshop = function(p, cf) return createHallModel(p, "SiegeWorkshop", cf, Color3.fromRGB(105, 91, 76)) end,

	Hospital = function(p, cf) return V9.createSpecialBuilding(p, "Hospital", cf) end,
	Blacksmith = function(p, cf) return V9.createSpecialBuilding(p, "Blacksmith", cf) end,
	Market = function(p, cf) return V9.createSpecialBuilding(p, "Market", cf) end,
	Outpost = function(p, cf) return V9.createSpecialBuilding(p, "Outpost", cf) end,
	Armory = function(p, cf) return V9.createSpecialBuilding(p, "Armory", cf) end,
	Keep = function(p, cf) return V9.createSpecialBuilding(p, "Keep", cf) end,
	Chapel = function(p, cf) return V9.createSpecialBuilding(p, "Chapel", cf) end,
	MarineBarracks = function(p, cf) return V9.createSpecialBuilding(p, "MarineBarracks", cf) end,
	CoastalBattery = function(p, cf)
		local m = V9.createSpecialBuilding(p, "CoastalBattery", cf)
		if m and m.PrimaryPart then
			local muzzle = Instance.new("Attachment")
			muzzle.Name = "RTS_ProjectileMuzzle"
			-- The cannon sits on the tower top (art height is about 1.6x the footprint height).
			muzzle.Position = Vector3.new(0, Constants.Buildings.CoastalBattery.Size.Y * 1.45, 0)
			muzzle.Parent = m.PrimaryPart
		end
		return m
	end,
	FishingHarbor = function(p, cf) return V9.createSpecialBuilding(p, "FishingHarbor", cf) end,
	HarborChainPost = function(p, cf) return V9.createSpecialBuilding(p, "HarborChainPost", cf) end,
	TrebuchetWorkshop = function(p, cf) return V9.createSpecialBuilding(p, "TrebuchetWorkshop", cf) end,
	TrainingYard = function(p, cf) return V9.createSpecialBuilding(p, "TrainingYard", cf) end,
	StableYard = function(p, cf) return V9.createSpecialBuilding(p, "StableYard", cf) end,
	Well = function(p, cf) return V9.createSpecialBuilding(p, "Well", cf) end,
	Gatehouse = function(p, cf) return V9.createSpecialBuilding(p, "Gatehouse", cf) end,

	Watchtower = createWatchtowerModel,
	WallTower = createWallTowerModel,
	Wall = createWallModel,
}

-- CONSTRUCTION / BUILD VALIDATION
-- =========================================================

local function releaseFarmSpot(building)
	local name = building:GetAttribute("RTS_FarmSpotName")
	local spot = name and farmSpots:FindFirstChild(name)
	if spot and spot:IsA("BasePart") then
		V9.FarmOccupancy[spot] = nil
		-- pass 217: a Farm destroyed in combat (0 HP; not sold, not a round reset) burns its plot for a while
		local seconds = Constants.Economy.BurntFarmSeconds or 0
		if seconds > 0 and (tonumber(building:GetAttribute("RTS_Health")) or 1) <= 0 then
			local untilAt = workspace:GetServerTimeNow() + seconds
			spot:SetAttribute("RTS_BurntUntil", untilAt)
			task.spawn(function()
				while spot.Parent and spot:GetAttribute("RTS_BurntUntil") == untilAt and V9.FarmOccupancy[spot] ~= true and V9.plotBurnt(spot) > 0 do
					setFarmSpotVisual(spot, false); task.wait(1)
				end
				if spot.Parent and V9.FarmOccupancy[spot] ~= true then setFarmSpotVisual(spot, false) end
			end)
		end
		-- No replicated occupancy.
		setFarmSpotVisual(spot, false)
	end
end

local function isOwnedBuilder(player, unit)
	return typeof(unit) == "Instance" and unit:IsA("Model") and unit:IsDescendantOf(unitsFolder)
		and require(RTS.RTSWorkerRules).isWorker(unit:GetAttribute("RTS_UnitType")) and isOwnedByPlayer(player, unit)
end

local function distanceXZ(a, b)
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

local function builderCloseEnough(builder, position)
	local p = getObjectPosition(builder)
	return p and distanceXZ(p, position) <= Constants.Building.BuildRange
end

local function nearbyOwnedBuilders(player, position)
	local list = {}
	for _, unit in ipairs(unitsFolder:GetChildren()) do
		if isOwnedBuilder(player, unit) then
			local p = getObjectPosition(unit)
			if p and distanceXZ(p, position) <= Constants.Building.BuildRange then
				table.insert(list, unit)
			end
		end
	end
	return list
end

local function isIgnoredBuildPart(part)
	if part:IsDescendantOf(farmSpots) then return true end
	if part.Name == "Ground" then return true end
	local mapType = part:GetAttribute("RTS_MapObjectType")
	if mapType == "PlayerSpawn" or mapType == "Road" then return true end
	return false
end

local function areaIsClear(cf, size, builder, buildingType, player, support)
 local Placement=require(RTS.RTSPlacementGeometry130)
 local team=player and ensurePlayerState(player).TeamId or builder and builder:GetAttribute("RTS_TeamId")or 1
 local ownerId=player and player.UserId or builder and builder:GetAttribute("RTS_OwnerUserId")
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = builder and { builder } or {}
	local overlappingTrees = buildingType and {} or nil
 local parts = Placement.parts(buildingType,team,cf,size,overlap)
 local Surface=require(RTS.RTSBuildSurface)
 if not support then
  local _,resolvedSupport=Placement.resolve(map,buildingType,team,cf,size)
  support=resolvedSupport
 end
 for _, part in ipairs(parts) do
  if (Constants.Buildings[buildingType]or{}).WaterTrap107 and part:GetAttribute("RTS_MapObjectType")=="Water"then continue end
  if part==support or Surface.belowSupport(part,cf,support)then continue end
  if overlappingTrees then
   local tree=V9.ConstructionTrees.root(map,part)
   if tree then overlappingTrees[tree]=true;continue end
  end
		local wall=part:FindFirstAncestorOfClass("Model")
		if buildingType=="Gatehouse" and ownerId and wall and wall:GetAttribute("RTS_BuildingType")=="LinkedWall"
			and wall:GetAttribute("RTS_OwnerUserId")==ownerId then continue end
		if part:IsA("BasePart") and not isIgnoredBuildPart(part) then
			if part:GetAttribute("RTS_MapObjectType") == "Water" then return false end
			if Placement.blocks(part,buildingType and team or nil,buildingType and ownerId or nil) then return false end
		end
	end
	return true, overlappingTrees
end

function V9.clearSiteTrees(building, buildingType, team, cf, size, overlappingTrees)
 local box, footprint = require(RTS.RTSPlacementGeometry130).box(buildingType,team,cf,size)
 V9.ConstructionTrees.clearSite(map,building,box,footprint,overlappingTrees)
end

local function addConstructionLabel(building)
	local adornee = building.PrimaryPart or building:FindFirstChildWhichIsA("BasePart")
	if not adornee then return nil end
	local gui = Instance.new("BillboardGui")
	gui.Name = "RTS_ConstructionLabel"
	gui.Size = UDim2.fromOffset(180, 30)
	gui.StudsOffset = Vector3.new(0, adornee.Size.Y / 2 + 2, 0)
	gui.AlwaysOnTop = true
	gui.Parent = adornee
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(35, 29, 22)
	text.BackgroundTransparency = 0.1
	text.BorderSizePixel = 0
	text.TextColor3 = Color3.fromRGB(245, 220, 150)
	text.Font = Enum.Font.FredokaOne
	text.TextSize = 12
	text.Text = "CONSTRUCTION 0%"
	text.Parent = gui
	return gui
end

local function setConstructionVisual(building, underConstruction)
	for _, part in ipairs(building:GetDescendants()) do
		if part:IsA("BasePart") then
			if part:GetAttribute("RTS_FinalTransparency") == nil then part:SetAttribute("RTS_FinalTransparency", part.Transparency) end
			if part:GetAttribute("RTS_FinalCanCollide") == nil then part:SetAttribute("RTS_FinalCanCollide", part.CanCollide) end
			if underConstruction then
				part.Transparency = math.max(part.Transparency, 0.48)
				part.CanCollide = false
			else
				part.Transparency = tonumber(part:GetAttribute("RTS_FinalTransparency")) or 0
				part.CanCollide = part:GetAttribute("RTS_FinalCanCollide") == true
			end
		end
	end
end


-- =========================================================
-- AUTOMATIC WALL LINKS BETWEEN WALL TOWERS
-- =========================================================

local wallLinksByTowerId = {}
V9.DisabledWallPairs108={}
V9.WallRules108=require(RTS.RTSWallRules108)
function V9.refreshWallNode108(node)
 if not node or not node.Parent then return end
 local id=node:GetAttribute("RTS_WallTowerId");local count=0
 for _,w in buildingsFolder:GetChildren()do
  if w:GetAttribute("RTS_BuildingType")=="LinkedWall"and(w:GetAttribute("RTS_TowerAId")==id or w:GetAttribute("RTS_TowerBId")==id)then count+=1 end
 end
 node:SetAttribute("RTS_WallLinkCount108",count)
end

local function wallTowerId(tower)
	return tonumber(tower and tower:GetAttribute("RTS_WallTowerId"))
end

local function registerWallLinkForTower(towerId, wall)
	if not towerId then return end
	local set = wallLinksByTowerId[towerId]
	if not set then
		set = setmetatable({}, { __mode = "k" })
		wallLinksByTowerId[towerId] = set
	end
	set[wall] = true
end

local function removeWallLinksForTower(tower)
	local id = wallTowerId(tower)
	if not id then return end
	local set = wallLinksByTowerId[id]
	if set then
		for wall in pairs(set) do
			if wall and wall.Parent then wall:Destroy() end
		end
	end
	wallLinksByTowerId[id] = nil
end

local function linkedWallAlreadyExists(towerA, towerB)
	local idA, idB = wallTowerId(towerA), wallTowerId(towerB)
	if not idA or not idB then return true end
	local low, high = math.min(idA, idB), math.max(idA, idB)
	for _, wall in ipairs(buildingsFolder:GetChildren()) do
		if wall:IsA("Model")
			and wall:GetAttribute("RTS_BuildingType") == "LinkedWall"
			and tonumber(wall:GetAttribute("RTS_TowerAId")) == low
			and tonumber(wall:GetAttribute("RTS_TowerBId")) == high then
			return true
		end
	end
	return false
end

local function wallLinkCount(tower)
 local id=wallTowerId(tower)
 if not id then return 0 end
 local count=0
 for _,wall in ipairs(buildingsFolder:GetChildren())do
  if wall:GetAttribute("RTS_BuildingType")=="LinkedWall"
   and (wall:GetAttribute("RTS_TowerAId")==id or wall:GetAttribute("RTS_TowerBId")==id) then count+=1 end
 end
 return count
end

local function gateSideAvailable(gate,other,range)
 local side=GateLayout.gateSide(gate:GetPivot(),getObjectPosition(other),range,Constants.Buildings.Gatehouse.Size.X)
 if not side then return false end
 local id=wallTowerId(gate)
 for _,wall in ipairs(buildingsFolder:GetChildren())do
  if wall:GetAttribute("RTS_BuildingType")=="LinkedWall"
   and (wall:GetAttribute("RTS_TowerAId")==id or wall:GetAttribute("RTS_TowerBId")==id)
   and wall.PrimaryPart then
   local localPoint=gate:GetPivot():PointToObjectSpace(wall.PrimaryPart.Position)
   if (localPoint.X>0 and 1 or -1)==side then return false end
  end
 end
 return true
end

-- A small placed scenery prop (campfire, crates, cart, haystack, log, boulder) that a wall may clear away.
-- Returns the prop's root, or nil for anything that matters to play, is a landmark (ruins, towers) or is large.
local wallClutter={Bonfire=true,Camp=true,Cart=true,HayStack=true,Log=true,Stump=true,Boulder=true,RockCluster=true,BrokenWall=true,
 FallenPillar=true,BasaltRocks=true,Cobble=true,PirateCargo75=true,Bush=true,Flowers=true,FernPatch=true,Reeds=true}
local clutterWords={"campfire","bonfire","crate","barrel","cart","hay","log","stump","boulder","rock","sack","fence"}
local function clutter(root)
 if wallClutter[root:GetAttribute("RTS_EditorAsset57")or""]then return true end
 local name=root.Name:lower()
 for _,w in clutterWords do if name:find(w,1,true)then return true end end
 return false
end
function V9.clearableProp(p)
 if not map or not p:IsDescendantOf(map)then return nil end
 local root,node=nil,p
 while node and node~=map do
  local kind=node:GetAttribute("RTS_MapObjectType")
  if kind and kind~="Scenery"then return nil end
  if node:GetAttribute("RTS_ObjectType")or node:GetAttribute("RTS_BuildingType")or node:GetAttribute("RTS_Cliff50")then return nil end
  if kind=="Scenery"or node:GetAttribute("RTS_EditorAsset57")then root=node end
  node=node.Parent
 end
 if not root or not clutter(root)then return nil end
 local size=root:IsA("Model")and select(2,root:GetBoundingBox())or root.Size
 if math.max(size.X,size.Z)>16 or size.Y>20 then return nil end
 return root
end
function V9.wallPathClear(player,plan,a,b,manual,props)
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude
 overlap.FilterDescendantsInstances={a,b};overlap.RespectCanCollide=true
 for _,row in plan.Rows do
  local size=Vector3.new(plan.Thickness*.9,row.Top-row.Base-.25,row.Length*.9)
  local cf=plan.CF*CFrame.new(0,(row.Top+row.Base)/2+.12,row.Z)
  if require(RTS.RTSTerrainRules).noBuildAt(map,cf.Position,size)then return false,"Keep the cave route clear."end
  local ok,msg=V9.Army:canBuild(player,cf,size,"LinkedWall");if not ok then return false,msg end
  for _,p in workspace:GetPartBoundsInBox(cf,size,overlap)do
   if p==map:FindFirstChild("Ground")or p:GetAttribute("RTS_WalkSurface")or p:GetAttribute("RTS_BridgeWalkable")then continue end
   if V9.WallRules108.vegetation(p,map)then continue end
   local prop=props and V9.clearableProp(p)
   if prop then props[prop]=true;continue end -- cleared once the wall is accepted
   local model=p:FindFirstAncestorOfClass("Model")
   -- Allies can cross this wall, so their bodies must not suppress its automatic creation.
   if model and model:GetAttribute("RTS_ObjectType")=="Unit"and getTeamId(model)==getTeamId(a)then continue end
   local avatar=model and Players:GetPlayerFromCharacter(model)
   if avatar and avatar:GetAttribute("RTS_TeamId")==getTeamId(a)then continue end
   if p:IsDescendantOf(map)and model and model:GetAttribute("RTS_Cliff50")then continue end
   if model and model:GetAttribute("RTS_BuildingType")=="LinkedWall"then
    local ia,ib=model:GetAttribute("RTS_TowerAId"),model:GetAttribute("RTS_TowerBId")
    local nearA=(ia==wallTowerId(a)or ib==wallTowerId(a))and distanceXZ(p.Position,a:GetPivot().Position)<8
    local nearB=(ia==wallTowerId(b)or ib==wallTowerId(b))and distanceXZ(p.Position,b:GetPivot().Position)<8
    if nearA or nearB then continue end
   end
   if p.CanCollide and not isIgnoredBuildPart(p)then return false,"Wall blocked by a structure or terrain. Choose another Tower."end
  end
 end
 return true
end
local function createLinkedWall(player, towerA, towerB, manual)
	if not towerA or not towerB or towerA == towerB then return nil end
	if not towerA.Parent or not towerB.Parent then return nil end
	if towerA:GetAttribute("RTS_UnderConstruction") == true or towerB:GetAttribute("RTS_UnderConstruction") == true then return nil end
	local sideA,sideB=towerA:GetAttribute("RTS_FortSide"),towerB:GetAttribute("RTS_FortSide")
	if sideA and sideB and sideA~=sideB then return nil end -- pass 233: a bot's gate gap stays open
	local typeA = towerA:GetAttribute("RTS_BuildingType")
	local typeB = towerB:GetAttribute("RTS_BuildingType")
	local validA = typeA == "WallTower" or typeA == "Gatehouse"
	local validB = typeB == "WallTower" or typeB == "Gatehouse"
	if not validA or not validB then return nil end
	if not isOwnedByPlayer(player, towerA) or not isOwnedByPlayer(player, towerB) then return nil end
 local pair=V9.WallRules108.key(towerA,towerB)
 if not manual and V9.DisabledWallPairs108[pair]then return nil,"This wall was disconnected."end
	if linkedWallAlreadyExists(towerA, towerB) then return nil,"These Towers already share a wall." end
	if wallLinkCount(towerA)>=2 or wallLinkCount(towerB)>=2 then return nil,"Each Tower supports two wall connections." end

	local posA, posB = getObjectPosition(towerA), getObjectPosition(towerB)
	if not posA or not posB then return nil end

	local flatA = Vector3.new(posA.X, 0, posA.Z)
	local flatB = Vector3.new(posB.X, 0, posB.Z)
	local distance = (flatB - flatA).Magnitude
	local def = Constants.Buildings.WallTower
	local defA = Constants.Buildings[typeA] or def
	local defB = Constants.Buildings[typeB] or def
	local linkRange = math.max(defA.LinkRange or 38, defB.LinkRange or 38)
	if distance > linkRange or distance < 8 then return nil,string.format("Choose Towers between 8 and %d studs apart.",linkRange) end
	if typeA=="Gatehouse" and not gateSideAvailable(towerA,towerB,linkRange) then return nil end
	if typeB=="Gatehouse" and not gateSideAvailable(towerB,towerA,linkRange) then return nil end

	if typeA=="WallTower" and typeB=="WallTower" then
		for _,gate in ipairs(buildingsFolder:GetChildren()) do
			if gate:GetAttribute("RTS_BuildingType")=="Gatehouse" and isOwnedByPlayer(player,gate) and gate:GetAttribute("RTS_UnderConstruction")~=true then
				local gp=getObjectPosition(gate);local ab=flatB-flatA
				local t=gp and (Vector3.new(gp.X,0,gp.Z)-flatA):Dot(ab)/ab:Dot(ab) or -1
				if t>0 and t<1 and (flatA+ab*t-Vector3.new(gp.X,0,gp.Z)).Magnitude<6 then return nil end
			end
		end
	end
 local plan,reason=require(RTS.RTSWallGeometry).plan(map,towerA:GetPivot(),typeA,towerB:GetPivot(),typeB,Constants,{BaseA=towerA:GetAttribute("RTS_BuildSurfaceY"),BaseB=towerB:GetAttribute("RTS_BuildSurfaceY"),ModelA=towerA,ModelB=towerB})
 if not plan then return nil,reason end
 local props={}
 local clear,message=V9.wallPathClear(player,plan,towerA,towerB,manual,props)
 if not clear then return nil,message end
 -- the runtime battlefield is a fresh copy each match, so the saved map keeps its props
 if map and map:GetAttribute("RTS_RuntimeBattlefield")==true then for prop in props do if prop.Parent then prop:Destroy()end end end

	local state = ensurePlayerState(player)
	local wall = Instance.new("Model")
	wall.Name = "LinkedWall"
	setBuildingCoreAttributes(
		wall,
		player.UserId,
		state.PlayerSlot,
		state.TeamId,
		"LinkedWall",
		def.WallMaxHealth or 1450,
		0,
		"Fortification"
	)

	local idA, idB = wallTowerId(towerA), wallTowerId(towerB)
	local low, high = math.min(idA, idB), math.max(idA, idB)
	wall:SetAttribute("RTS_TowerAId", low)
	wall:SetAttribute("RTS_TowerBId", high)
	wall:SetAttribute("RTS_AutoWall", true)

 wall:SetAttribute("RTS_WallLength",plan.Length);wall:SetAttribute("RTS_WallHeight",plan.Height);wall:SetAttribute("RTS_WallThickness",plan.Thickness)
 wall:SetAttribute("RTS_WallProfile",game.HttpService:JSONEncode(plan.Rows))
 wall:SetAttribute("RTS_PurchaseGold",0);wall:SetAttribute("RTS_ManualWall",manual==true)
 wall.PrimaryPart=require(RTS.RTSWallGeometry).build(plan,function(name,size,cf,solid)
  return makePart(wall,name,size,plan.CF*cf,name=="WallCap"and Enum.Material.Slate or Enum.Material.Cobblestone,name=="WallCap"and STONE_DARK or STONE,solid)
 end)

	wall.Parent = buildingsFolder
	ensureBuildingClickTarget(wall, Vector3.new(0.6, 0.6, 0.6))
	registerWallLinkForTower(idA, wall)
	registerWallLinkForTower(idB, wall)
 V9.DisabledWallPairs108[pair]=nil
 V9.refreshWallNode108(towerA);V9.refreshWallNode108(towerB)
 wall.Destroying:Once(function()
  local aSet,bSet=wallLinksByTowerId[idA],wallLinksByTowerId[idB]
  if aSet then aSet[wall]=nil end;if bSet then bSet[wall]=nil end
  task.defer(function()V9.refreshWallNode108(towerA);V9.refreshWallNode108(towerB)end)
 end)

	-- Small build-in animation so the wall visibly appears between the towers.
	for _, part in ipairs(wall:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "RTS_ClickTarget" and part.Name~="WallAxis" then
			local finalTransparency = part.Transparency
			part.Transparency = 0.7
			TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = finalTransparency
			}):Play()
		end
	end

	return wall
end

local function connectWallTowerToNearby(player, tower)
 if not tower or not tower.Parent then return end
 local kind=tower:GetAttribute("RTS_BuildingType")
 local def=Constants.Buildings.WallTower
 local pos=getObjectPosition(tower)
 if not pos then return end
 if kind=="Gatehouse" then
  local nearby=GateLayout.neighbors(tower:GetPivot(),buildingsFolder,player.UserId,def.LinkRange or 38,Constants.Buildings.Gatehouse.Size.X,tower)
  for _,side in ipairs({-1,1})do
   local entry=nearby[side]
   if entry then createLinkedWall(player,tower,entry.Model) end
  end
  return
 end
 local candidates={}
 for _,other in ipairs(buildingsFolder:GetChildren())do
  local otherType=other:GetAttribute("RTS_BuildingType")
  if other:IsA("Model") and other~=tower
   and (otherType=="WallTower" or otherType=="Gatehouse")
   and other:GetAttribute("RTS_UnderConstruction")~=true and isOwnedByPlayer(player,other) then
   local p=getObjectPosition(other)
   if p then
    local d=(Vector3.new(pos.X,0,pos.Z)-Vector3.new(p.X,0,p.Z)).Magnitude
    if d<=(def.LinkRange or 38) then candidates[#candidates+1]={Model=other,Distance=d} end
   end
  end
 end
 table.sort(candidates,function(a,b)return a.Distance<b.Distance end)
 for _,entry in ipairs(candidates)do
  if wallLinkCount(tower)>=2 then break end
  createLinkedWall(player,tower,entry.Model)
 end
end

local function finishGateLinks(player,gate)
 local sourceWall
 for _,wall in ipairs(buildingsFolder:GetChildren())do
  if wall:GetAttribute("RTS_BuildingType")=="LinkedWall"and isOwnedByPlayer(player,wall)
   and GateLayout.containsOpening(wall,gate:GetPivot(),Constants.Buildings.Gatehouse.Size.X)then sourceWall=wall;break end
 end
 if not sourceWall then connectWallTowerToNearby(player,gate);return end
 local aId,bId=sourceWall:GetAttribute("RTS_TowerAId"),sourceWall:GetAttribute("RTS_TowerBId")
 sourceWall:Destroy()
 -- Reuse the exact endpoints of the replaced wall, including chained gatehouses.
 for _,node in ipairs(buildingsFolder:GetChildren())do
  local id=node:GetAttribute("RTS_WallTowerId")
  if id and(id==aId or id==bId)then createLinkedWall(player,gate,node)end
 end
end

function V9.constructionFootprintClear(building,def)
 local cf,size=V9.Construction:bounds(building,def)
 for _,unit in ipairs(unitsFolder:GetChildren())do
  local root=unit:FindFirstChild("HumanoidRootPart")
  local hum=unit:FindFirstChildOfClass("Humanoid")
  if root and hum and hum.Health>0 and unit:GetAttribute("RTS_Garrisoned")~=true then
   local p=cf:PointToObjectSpace(root.Position)
   if math.abs(p.X)<size.X/2+2.5 and math.abs(p.Z)<size.Z/2+2.5
    and p.Y>-3 and p.Y<math.max(10,size.Y+4)then return false end
  end
 end
 return true
end

function V9.cancelConstruction(player,building,refundRate,message)
 if not building or building.Parent~=buildingsFolder or not isOwnedByPlayer(player,building)
  or building:GetAttribute("RTS_UnderConstruction")~=true
  or building:GetAttribute("RTS_ConstructionCancelled")==true then return false end
 local def=Constants.Buildings[building:GetAttribute("RTS_BuildingType")]
 if not def then return false end
 building:SetAttribute("RTS_ConstructionCancelled",true)
 V9.Construction:release(building)
 local refund=math.floor((def.GoldCost or 0)*refundRate)
 ensurePlayerState(player).Gold+=refund
 building:Destroy()
 sendInfo(player,(message or"Construction cancelled.").." Refunded "..refund.." Gold.")
 sendAllStates()
 return true
end

local function constructBuilding(player,building,def,primaryBuilder,queued)
 local roundEpoch=V9.RoundEpoch
 local label=addConstructionLabel(building)
 local progressTime,noBuilderTime,hasWorked=0,0,false
 setConstructionVisual(building,true)
 building:SetAttribute("RTS_ConstructionWorkers",0)
 building:SetAttribute("RTS_ConstructionProgress",0)
 building:SetAttribute("RTS_ConstructionStatus","Waiting for Builder")
 if not V9.Construction:start(player,building,def,primaryBuilder,queued)then
  V9.cancelConstruction(player,building,1,"No clear working space beside that site.")
  return
 end
 task.spawn(function()
  while building.Parent and progressTime<def.BuildTime do
   task.wait(.2)
   if roundEpoch~=V9.RoundEpoch or matchEnded or not building.Parent then V9.Construction:release(building);return end
   local builders=V9.Construction:workers(building)
   local n=math.min(#builders,Constants.Building.MaxAssistBuilders)
   local approaching=V9.Construction:movingCount(building)
   if n>0 then
    hasWorked=true
    local best=1
    for index=1,n do best=math.max(best,V9.buildSpeedMultiplierForBuilder(builders[index]))end
    progressTime=math.min(def.BuildTime,progressTime+.2*(1+math.max(0,n-1)*Constants.Building.ExtraBuilderSpeed)*best)
    noBuilderTime=0
   elseif hasWorked and approaching==0 and not V9.Construction:queued(building)then noBuilderTime+=.2 end
   local progress=math.clamp(progressTime/def.BuildTime,0,1)
   building:SetAttribute("RTS_ConstructionProgress",progress)
   building:SetAttribute("RTS_ConstructionWorkers",n)
   building:SetAttribute("RTS_ConstructionStatus",n>0 and"Building"or approaching>0 and"Builder approaching"or V9.Construction:queued(building)and"Queued for Builder"or"Waiting for Builder")
   building:SetAttribute("RTS_ConstructionCancelIn",hasWorked and n==0 and not V9.Construction:queued(building)and math.ceil(Constants.Building.CancelAfterNoBuilder-noBuilderTime)or nil)
   if label and label.Parent then
    local text=label:FindFirstChild("Text")
    if text then text.Text=n>0 and string.format("BUILDING %d%%  •  %d Builders",progress*100,n)or(approaching>0 and"BUILDER APPROACHING"or"WAITING FOR BUILDER")end
   end
   if noBuilderTime>=Constants.Building.CancelAfterNoBuilder then
    V9.cancelConstruction(player,building,Constants.Building.RefundOnCancel,"Builders stayed away too long.")
    return
   end
  end
  if not building.Parent then return end
  V9.Construction:release(building)
  local nextClear=0
  while building.Parent and not V9.constructionFootprintClear(building,def)do
   if roundEpoch~=V9.RoundEpoch or matchEnded then return end
   building:SetAttribute("RTS_ConstructionStatus","Clear site")
   building:SetAttribute("RTS_ConstructionWorkers",0)
   building:SetAttribute("RTS_ConstructionCancelIn",nil)
   if os.clock()>=nextClear then V9.Construction:evacuate(player,building,def);nextClear=os.clock()+2 end
   task.wait(.2)
  end
  if not building.Parent or roundEpoch~=V9.RoundEpoch or matchEnded then return end
  building:SetAttribute("RTS_UnderConstruction",false)
  building:SetAttribute("RTS_ConstructionProgress",1)
  building:SetAttribute("RTS_ConstructionWorkers",nil)
  building:SetAttribute("RTS_ConstructionStatus",nil)
  building:SetAttribute("RTS_ConstructionCancelIn",nil)
  setConstructionVisual(building,false)
  if label and label.Parent then label:Destroy()end
  local kind=building:GetAttribute("RTS_BuildingType")
  if kind=="Farm" then V9.FirstMatch149.mark(player,"FirstFarm") end
  if kind=="Farm"and V9.Profiles then
   V9.Profiles:challengeEvent(player,"FarmsBuilt",1,tostring(building:GetAttribute("RTS_FarmSpotName")or building:GetAttribute("RTS_FarmSpot")or building:GetPivot().Position))
  end
  if kind=="Gatehouse"then finishGateLinks(player,building)
  elseif kind=="WallTower"and(player.UserId<0 or Constants.Walls.ManualPlayerLinks~=true)then connectWallTowerToNearby(player,building)end
  sendInfo(player,(def.DisplayName or kind).." completed.")
  sendAllStates()
 end)
end

function V9.tryBuild(player,buildingType,target,builder,queueBuild)
	if not V9.CanPlay(player) then return end
	builder = V9.Stream:resolve(builder)
	if not rateLimit(player, "Build", 0.08) then return end
	if matchEnded then return end
	if typeof(buildingType)~="string" or #buildingType>48 then return end
	local def = Constants.Buildings[buildingType]
	if not def or def.Hidden then return end
 if V9.Development then local ok,msg=V9.Development:allowed(player,"Building",buildingType);if not ok then sendInfo(player,msg);return end end
	local state = ensurePlayerState(player)
	if state.PlayerSlot <= 0 then return end
	if builder and not isOwnedBuilder(player, builder)then sendInfo(player,"Choose one of your Builders or place the site without selecting one.");return end
	if builder and not require(RTS.RTSWorkerRules).canBuild(Constants,builder:GetAttribute("RTS_UnitType"),buildingType)then sendInfo(player,def.WaterWorks and"Only a Work Boat can build water structures."or"Only a Builder can build this.");return end
 if buildingType=="House"and modeInfo.HousingLimit and housingCap(player)>=modeInfo.HousingLimit then
  sendInfo(player,"Your 3v3 housing limit is reached; another House will not add capacity.");return
 end
	local cf,farmSpot,support,lavaBerth
 if require(RTS.RTSPlacementGeometry130).isTower(buildingType)and not require(RTS.RTSPlacementGeometry130).spec(buildingType,state.TeamId)then sendInfo(player,"Preparing tower model. Try again shortly.");return end
	if def.RequiresFarmSpot then
		if typeof(target) ~= "Instance" or not target:IsA("BasePart") or not target:IsDescendantOf(farmSpots) then
			sendInfo(player, "Farm must be placed on an empty farm plot."); return
		end
		if V9.FarmOccupancy[target] == true then sendInfo(player, "That farm plot is already occupied."); return end
		local burnt = V9.plotBurnt(target)
		if burnt > 0 then sendInfo(player, string.format("This plot was burnt in a raid. It can be farmed again in %d s.", math.ceil(burnt))); return end
		local FarmSizes=require(RTS.RTSFarmPlots68)
  if not FarmSizes.validPlot(target)then sendInfo(player,"This Farm plot needs a valid size set in the Map Workshop.");return end
  def=table.clone(def);def.Size=FarmSizes.footprint(target,def.Size)
  cf, farmSpot = target.CFrame, target
	else
		if typeof(target) ~= "CFrame" or not require(RTS.RTSBuildSurface).inside(map,target.Position) then return end
		cf = target
		for _,component in ipairs({cf:GetComponents()}) do if component~=component or math.abs(component)>100000 then return end end
		if buildingType=="Gatehouse" then
			local snapped,found=GateLayout.snap(cf,buildingsFolder,player.UserId,def.Size.X)
			if not found then sendInfo(player,"Place a Gatehouse over the middle of a straight allied wall.");return end
			cf=snapped
  elseif require(RTS.RTSPlacementGeometry130).isTower(buildingType)then
   cf=require(RTS.RTSFortificationPlacement).snapTower(map,cf,def.Size,buildingType,state.TeamId,{buildingsFolder,V9.CastleSpace},player.UserId)
		end
		if cf.UpVector.Y<.999 then return end
  local supported,supportReason
  if def.WaterTrap107 or def.WaterPlacement then supported,supportReason=require(RTS.RTSNavalFeatures107).waterPlacement(map,cf,def.Size)
  else supported,supportReason=require(RTS.RTSPlacementGeometry130).resolve(map,buildingType,state.TeamId,cf,def.Size)end
  if not supported then sendInfo(player,supportReason);return end
  cf=supported
  if not(def.WaterTrap107 or def.WaterPlacement)then support=supportReason end
  -- Shared support validation already checks the real tower footprint at map edges.
  if not require(RTS.RTSPlacementGeometry130).isTower(buildingType)then
		for _,x in ipairs({-def.Size.X/2,def.Size.X/2}) do for _,z in ipairs({-def.Size.Z/2,def.Size.Z/2}) do if not require(RTS.RTSBuildSurface).inside(map,(cf*CFrame.new(x,0,z)).Position) then return end end end
  end
		-- Placement.resolve already checks actual liquid height across the footprint.
	end

	if V9.Expansion then
  local ok,why,needsLavaResearch=V9.Expansion:canBuild(buildingType,cf)
  if not ok then sendInfo(player,why);return end
  lavaBerth=needsLavaResearch
 end
 local permitted,placementMessage=V9.Army:canBuild(player,cf,def.Size,buildingType)
 if not permitted then sendInfo(player,placementMessage);return end
 if require(RTS.RTSPlacementGeometry130).noBuild(map,buildingType,state.TeamId,cf,def.Size)then sendInfo(player,"Keep caves and natural ridge routes clear. Build on open ground.");return end
 if not require(RTS.RTSPlacementGeometry130).nearbyFriendlyUnit(unitsFolder,state.TeamId,player.UserId,cf.Position,Constants.Building.BuildRange)then
  V9.FirstMatch149.mark(player,"Blocked","Construction")
  sendInfo(player,"Place the site near a friendly unit.");return
 end
 -- A distant selected worker is only a hint, never a reason to pull it away.
 if builder and not builderCloseEnough(builder,cf.Position)then builder=nil end
 if builder and queueBuild==true and V9.Construction:queueCount(builder)>=8 then
  sendInfo(player,"This Builder already has eight queued sites. Finish or cancel some first.");return
 end

	if def.RequiresBuilding and countCompletedBuilding(player, def.RequiresBuilding) < 1 then
		sendInfo(player, (def.DisplayName or buildingType) .. " requires a completed " .. tostring(def.RequiresBuilding) .. ".")
		return
	end

	if currentBuildWeight(player) + (def.BuildWeight or 0) > buildCapacityCap(player) + 0.001 then sendInfo(player, "Build Capacity is full. Build a Building Hut."); return end
	if state.Gold < (def.GoldCost or 0) then sendInfo(player, "Not enough Gold."); return end
 local clear, overlappingTrees = areaIsClear(cf, def.Size, builder, buildingType, player, support)
	if not clear then
  V9.FirstMatch149.mark(player,"Blocked","Construction")
  sendInfo(player, "That building area is blocked.")
  return
 end

	local factory = FACTORIES[buildingType]
	if not factory then return end
	state.Gold -= def.GoldCost or 0
	if farmSpot then
		V9.FarmOccupancy[farmSpot] = true
		-- Farm ownership stays in server state.
		setFarmSpotVisual(farmSpot, true)
	end

	local building = factory(player, def.RequiresFarmSpot and farmSpot or cf)
	if not building then
		state.Gold += def.GoldCost or 0
		if farmSpot then V9.FarmOccupancy[farmSpot] = nil; setFarmSpotVisual(farmSpot, false) end
		return
	end
	building:SetAttribute("RTS_BuildSurfaceY",cf.Position.Y)
 if lavaBerth then building:SetAttribute("RTS_DockLavaBerth",true) end
 building:SetAttribute("RTS_PurchaseGold",def.GoldCost or 0)
 building.Parent = buildingsFolder
 V9.clearSiteTrees(building,buildingType,state.TeamId,cf,def.Size,overlappingTrees)
	ensureBuildingClickTarget(building, Vector3.new(1, 1, 1))
	building.Destroying:Connect(function()
		if buildingType == "Farm" then releaseFarmSpot(building) end
		if buildingType == "WallTower" or buildingType == "Gatehouse" then removeWallLinksForTower(building) end
		if V9.releaseGarrisonFromBuilding then V9.releaseGarrisonFromBuilding(building,true) end
		task.defer(sendAllStates)
	end)
 constructBuilding(player,building,def,builder,queueBuild==true)
 sendAllStates()
 return building.Parent==buildingsFolder
end
BuildRequested.OnServerEvent:Connect(function(player,kind,target,builder,queued,requestId)
 local accepted=V9.tryBuild(player,kind,target,builder,queued)
 if typeof(requestId)=="number" and requestId>=1 and requestId<=2147483647 and requestId%1==0 and player.Parent==Players then
  BuildRequested:FireClient(player,requestId,accepted==true)
 end
end)

-- =========================================================
-- UNIT CREATION / PLACEHOLDER GEAR
-- =========================================================

local function createFallbackHumanoid()
	local model = Instance.new("Model")
	local root = Instance.new("Part"); root.Name = "HumanoidRootPart"; root.Size = Vector3.new(2,2,1); root.Transparency = 1; root.Anchored = false; root.CanCollide = false; root.Parent = model
	local torso = Instance.new("Part"); torso.Name = "Torso"; torso.Size = Vector3.new(2,2.5,1); torso.Anchored = false; torso.CanCollide = true; torso.CFrame = root.CFrame; torso.Parent = model
	local weld = Instance.new("WeldConstraint"); weld.Part0 = root; weld.Part1 = torso; weld.Parent = torso
	local head = Instance.new("Part"); head.Name = "Head"; head.Shape = Enum.PartType.Ball; head.Size = Vector3.new(1.5,1.5,1.5); head.Anchored = false; head.CanCollide = false; head.CFrame = root.CFrame * CFrame.new(0,2,0); head.Parent = model
	local hw = Instance.new("WeldConstraint"); hw.Part0 = root; hw.Part1 = head; hw.Parent = head
	local humanoid = Instance.new("Humanoid"); humanoid.Parent = model
	model.PrimaryPart = root
	return model
end

local function createHumanoidUnitBase()
	if V9.UnitRigTemplate then return V9.UnitRigTemplate:Clone() end
	local ok, model = pcall(function()
		local description = Instance.new("HumanoidDescription")
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	end)
	if ok and model then V9.UnitRigTemplate = model:Clone(); return model end
	return createFallbackHumanoid()
end

local function applyUnitLook(model, unitType, teamId)
	local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model.PrimaryPart
	local head = model:FindFirstChild("Head")
	if not torso or not torso:IsA("BasePart") then return end
	local tc = teamColor(teamId)
	local skin = Color3.fromRGB(207, 178, 146)
	local leather = Color3.fromRGB(82, 57, 39)
	local clothDark = Color3.fromRGB(64, 58, 53)
	local metal = Color3.fromRGB(145, 150, 157)
	local metalDark = Color3.fromRGB(86, 91, 99)
	local wood = Color3.fromRGB(102, 68, 38)

	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Material = Enum.Material.SmoothPlastic
			if p.Name == "Head" then
				p.Color = skin
			elseif p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" then
				p.Color = tc
			elseif p.Name:find("Leg") then
				p.Color = clothDark
			else
				p.Color = skin
			end
		end
	end

 -- Keep Roblox BodyColors consistent with the authored miniature palette.
 -- Otherwise default HumanoidDescription colors can overwrite the limb colors after cloning.
 local bodyColors=model:FindFirstChildOfClass("BodyColors")
 if bodyColors then
  bodyColors.HeadColor3=skin;bodyColors.LeftArmColor3=skin;bodyColors.RightArmColor3=skin
  bodyColors.TorsoColor3=tc;bodyColors.LeftLegColor3=clothDark;bodyColors.RightLegColor3=clothDark
 end

	-- Shared medieval silhouette: belt + team tabard panel.
	weldDecoration(model, torso, "Belt", Vector3.new(2.15, 0.28, 1.08), CFrame.new(0,-0.72,0), leather, Enum.Material.Fabric)
	local tabard = weldDecoration(model, torso, "Tabard", Vector3.new(1.45, 1.9, 0.16), CFrame.new(0,0,-0.58), tc, Enum.Material.Fabric)
	tabard.CanQuery=false

	if unitType == "King" then
		-- Distinct royal silhouette: gold crown, royal cape, plate chest and sword.
		weldDecoration(model, torso, "RoyalChest", Vector3.new(2.22,2.38,1.18), CFrame.new(0,0,0), metalDark, Enum.Material.Metal)
		weldDecoration(model, torso, "RoyalCape", Vector3.new(1.85,2.55,0.18), CFrame.new(0,-0.05,0.66), Color3.fromRGB(126,28,36), Enum.Material.Fabric)
		weldDecoration(model, torso, "KingSword", Vector3.new(0.3,3.8,0.46), CFrame.new(1.48,0.12,0)*CFrame.Angles(0,0,math.rad(16)), metal, Enum.Material.Metal)
		weldDecoration(model, torso, "KingSwordGuard", Vector3.new(1.05,0.22,0.28), CFrame.new(1.02,-1.18,0)*CFrame.Angles(0,0,math.rad(16)), Color3.fromRGB(220,177,55), Enum.Material.Metal)
		if head then
			local crownBase=weldDecoration(model, head, "CrownBase", Vector3.new(1.7,0.35,1.7), CFrame.new(0,0.72,0), Color3.fromRGB(222,178,48), Enum.Material.Metal)
			crownBase.CanQuery=false
			for _,x in ipairs({-0.55,0,0.55}) do
				weldDecoration(model, head, "CrownPoint", Vector3.new(0.28,0.75,0.28), CFrame.new(x,1.15,-0.35), Color3.fromRGB(238,194,58), Enum.Material.Metal)
			end
		end
	elseif unitType == "Builder" then
		-- Leather apron, hammer and small tool pouch.
		weldDecoration(model, torso, "Apron", Vector3.new(1.55,2.0,0.18), CFrame.new(0,-0.2,-0.62), Color3.fromRGB(111,78,50), Enum.Material.Fabric)
		weldDecoration(model, torso, "HammerHandle", Vector3.new(0.25,2.8,0.25), CFrame.new(1.45,-0.05,0)*CFrame.Angles(0,0,math.rad(25)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "HammerHead", Vector3.new(1.1,0.45,0.45), CFrame.new(1.95,1.1,0)*CFrame.Angles(0,0,math.rad(25)), metalDark, Enum.Material.Metal)
		weldDecoration(model, torso, "ToolPouch", Vector3.new(0.65,0.85,0.45), CFrame.new(-1.05,-0.65,0.45), leather, Enum.Material.Fabric)
		if head then weldDecoration(model, head, "BuilderCap", Vector3.new(1.7,0.45,1.7), CFrame.new(0,0.72,0), Color3.fromRGB(93,69,45), Enum.Material.Fabric) end
	elseif unitType == "Repairman" then
		weldDecoration(model, torso, "LeatherVest", Vector3.new(2.05,2.15,1.15), CFrame.new(0,0,0.02), Color3.fromRGB(101,76,55), Enum.Material.Fabric)
		weldDecoration(model, torso, "RepairHandle", Vector3.new(0.28,2.9,0.28), CFrame.new(1.45,0,0)*CFrame.Angles(0,0,math.rad(-28)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "RepairHead", Vector3.new(1.25,0.5,0.5), CFrame.new(0.78,1.17,0)*CFrame.Angles(0,0,math.rad(-28)), metal, Enum.Material.Metal)
		if head then weldDecoration(model, head, "Coif", Vector3.new(1.65,1.0,1.65), CFrame.new(0,0.45,0), Color3.fromRGB(110,111,113), Enum.Material.Metal) end
	elseif unitType == "Surgeon" then
		weldDecoration(model, torso, "SurgeonApron", Vector3.new(2.05,2.35,1.1), CFrame.new(0,0,0.02), Color3.fromRGB(218,210,184), Enum.Material.Fabric)
		weldDecoration(model, torso, "MedicineBag", Vector3.new(0.8,1.0,0.5), CFrame.new(-1.05,-0.55,0.45), Color3.fromRGB(94,58,38), Enum.Material.Fabric)
		weldDecoration(model, torso, "MedicMarkV", Vector3.new(0.18,0.85,0.18), CFrame.new(0,0,-0.62), Color3.fromRGB(170,40,40), Enum.Material.Neon)
		weldDecoration(model, torso, "MedicMarkH", Vector3.new(0.75,0.18,0.18), CFrame.new(0,0,-0.63), Color3.fromRGB(170,40,40), Enum.Material.Neon)
		if head then weldDecoration(model, head, "SurgeonCap", Vector3.new(1.65,0.45,1.65), CFrame.new(0,0.72,0), Color3.fromRGB(226,220,199), Enum.Material.Fabric) end
	elseif unitType == "Scout" then
		weldDecoration(model, torso, "ScoutJerkin", Vector3.new(2.0,2.2,1.05), CFrame.new(0,0,0), Color3.fromRGB(95,105,66), Enum.Material.Fabric)
		weldDecoration(model, torso, "ScoutSpear", Vector3.new(0.2,4.7,0.2), CFrame.new(1.3,0.2,0)*CFrame.Angles(0,0,math.rad(12)), wood, Enum.Material.Wood)
		if head then weldDecoration(model, head, "ScoutHood", Vector3.new(1.75,1.3,1.75), CFrame.new(0,0.25,0), Color3.fromRGB(76,87,54), Enum.Material.Fabric) end
	elseif unitType == "Swordsman" then
		weldDecoration(model, torso, "MailShirt", Vector3.new(2.15,2.35,1.15), CFrame.new(0,0,0.03), metalDark, Enum.Material.Metal)
		weldDecoration(model, torso, "SwordBlade", Vector3.new(0.28,3.5,0.42), CFrame.new(1.45,0.15,0)*CFrame.Angles(0,0,math.rad(18)), metal, Enum.Material.Metal)
		weldDecoration(model, torso, "SwordGuard", Vector3.new(1.0,0.22,0.28), CFrame.new(1.0,-1.15,0)*CFrame.Angles(0,0,math.rad(18)), Color3.fromRGB(174,140,62), Enum.Material.Metal)
		local shield=weldDecoration(model, torso, "KiteShield", Vector3.new(0.35,3.0,2.25), CFrame.new(-1.35,0.05,0), tc, Enum.Material.Metal); shield.CanQuery=false
		if head then weldBall(model, head, "Helmet", Vector3.new(1.72,1.42,1.72), CFrame.new(0,0.35,0), metalDark, Enum.Material.Metal) end
	elseif unitType == "Shieldman" then
		weldDecoration(model, torso, "HeavyMail", Vector3.new(2.25,2.45,1.2), CFrame.new(0,0,0), metalDark, Enum.Material.Metal)
		weldDecoration(model, torso, "ShortSword", Vector3.new(0.3,3.0,0.4), CFrame.new(1.35,0.1,0)*CFrame.Angles(0,0,math.rad(18)), metal, Enum.Material.Metal)
		weldDecoration(model, torso, "TowerShield", Vector3.new(0.42,3.8,2.7), CFrame.new(-1.45,0.05,0), tc, Enum.Material.Metal)
		if head then weldBall(model, head, "HeavyHelm", Vector3.new(1.82,1.55,1.82), CFrame.new(0,0.28,0), metalDark, Enum.Material.Metal) end
	elseif unitType == "Spearman" then
		weldDecoration(model, torso, "LeatherArmor", Vector3.new(2.1,2.3,1.1), CFrame.new(0,0,0), Color3.fromRGB(104,79,58), Enum.Material.Fabric)
		weldDecoration(model, torso, "SpearShaft", Vector3.new(0.24,6.5,0.24), CFrame.new(1.35,0.3,0)*CFrame.Angles(0,0,math.rad(8)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "SpearTip", Vector3.new(0.42,1.05,0.42), CFrame.new(0.9,3.25,0)*CFrame.Angles(0,0,math.rad(8)), metal, Enum.Material.Metal)
		local shield=weldDecoration(model, torso, "RoundShield", Vector3.new(0.35,2.5,2.5), CFrame.new(-1.35,0,0)*CFrame.Angles(0,math.rad(90),0), tc, Enum.Material.Wood); shield.Shape=Enum.PartType.Cylinder
		if head then weldBall(model, head, "NasalHelmet", Vector3.new(1.7,1.35,1.7), CFrame.new(0,0.35,0), metalDark, Enum.Material.Metal) end
	elseif unitType == "Halberdier" then
		weldDecoration(model, torso, "HalberdMail", Vector3.new(2.2,2.4,1.15), CFrame.new(0,0,0), metalDark, Enum.Material.Metal)
		weldDecoration(model, torso, "HalberdShaft", Vector3.new(0.26,7.2,0.26), CFrame.new(1.25,0.4,0)*CFrame.Angles(0,0,math.rad(7)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "HalberdBlade", Vector3.new(1.4,1.3,0.3), CFrame.new(0.75,3.7,0)*CFrame.Angles(0,0,math.rad(7)), metal, Enum.Material.Metal)
		if head then weldBall(model, head, "HalberdHelm", Vector3.new(1.75,1.4,1.75), CFrame.new(0,0.35,0), metalDark, Enum.Material.Metal) end
	elseif unitType == "Bowman" then
		if head then weldBall(model, head, "Hood", Vector3.new(1.8,1.7,1.8), CFrame.new(0,0.15,0.08), tc, Enum.Material.Fabric) end
		weldDecoration(model, torso, "BowUpper", Vector3.new(0.22,2.7,0.28), CFrame.new(1.25,0.95,-0.1)*CFrame.Angles(0,0,math.rad(-18)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "BowLower", Vector3.new(0.22,2.7,0.28), CFrame.new(1.25,-0.95,-0.1)*CFrame.Angles(0,0,math.rad(18)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "BowString", Vector3.new(0.06,4.8,0.06), CFrame.new(1.5,0,-0.1), Color3.fromRGB(220,214,190), Enum.Material.Fabric)
		weldDecoration(model, torso, "Quiver", Vector3.new(0.72,2.7,0.72), CFrame.new(-0.65,0.25,0.8)*CFrame.Angles(0,0,math.rad(18)), leather, Enum.Material.Fabric)
	elseif unitType == "Longbowman" then
		if head then weldBall(model, head, "LongbowHood", Vector3.new(1.8,1.7,1.8), CFrame.new(0,0.15,0.08), Color3.fromRGB(70,84,54), Enum.Material.Fabric) end
		weldDecoration(model, torso, "LongbowUpper", Vector3.new(0.2,3.6,0.24), CFrame.new(1.25,1.2,-0.1)*CFrame.Angles(0,0,math.rad(-14)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "LongbowLower", Vector3.new(0.2,3.6,0.24), CFrame.new(1.25,-1.2,-0.1)*CFrame.Angles(0,0,math.rad(14)), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "LongbowString", Vector3.new(0.05,6.5,0.05), CFrame.new(1.55,0,-0.1), Color3.fromRGB(220,214,190), Enum.Material.Fabric)
		weldDecoration(model, torso, "LongQuiver", Vector3.new(0.72,3.1,0.72), CFrame.new(-0.7,0.3,0.8), leather, Enum.Material.Fabric)
	elseif unitType == "Crossbowman" then
		weldDecoration(model, torso, "Brigandine", Vector3.new(2.15,2.35,1.15), CFrame.new(0,0,0), Color3.fromRGB(104,86,68), Enum.Material.Fabric)
		weldDecoration(model, torso, "CrossbowStock", Vector3.new(0.4,0.45,3.4), CFrame.new(0,-0.1,-1.15), wood, Enum.Material.Wood)
		weldDecoration(model, torso, "CrossbowArms", Vector3.new(3.6,0.28,0.28), CFrame.new(0,-0.1,-2.2), metalDark, Enum.Material.Metal)
		if head then weldBall(model, head, "KettleHat", Vector3.new(1.85,0.85,1.85), CFrame.new(0,0.62,0), metalDark, Enum.Material.Metal) end
	elseif unitType == "LightCavalry" or unitType == "MountedArcher" then
		local horseColor = unitType == "MountedArcher" and Color3.fromRGB(91,68,51) or Color3.fromRGB(122,86,55)
		weldDecoration(model, torso, "HorseBody", Vector3.new(2.7,1.8,4.5), CFrame.new(0,-2.2,0.45), horseColor, Enum.Material.SmoothPlastic)
		weldDecoration(model, torso, "HorseNeck", Vector3.new(1.2,2.4,1.4), CFrame.new(0,-1.2,-1.95)*CFrame.Angles(math.rad(-22),0,0), horseColor, Enum.Material.SmoothPlastic)
		weldDecoration(model, torso, "HorseHead", Vector3.new(1.3,1.2,1.9), CFrame.new(0,-0.35,-2.7), horseColor, Enum.Material.SmoothPlastic)
		for _,x in ipairs({-0.85,0.85}) do
			for _,z in ipairs({-1.2,1.55}) do
				weldDecoration(model,torso,"HorseLeg",Vector3.new(0.5,2.4,0.5),CFrame.new(x,-3.55,z),horseColor,Enum.Material.SmoothPlastic)
			end
		end
		if unitType == "MountedArcher" then
			weldDecoration(model, torso, "MountedBow", Vector3.new(0.22,4.0,0.25), CFrame.new(1.35,0.1,-0.2)*CFrame.Angles(0,0,math.rad(10)), wood, Enum.Material.Wood)
			weldDecoration(model, torso, "MountedQuiver", Vector3.new(0.7,2.6,0.7), CFrame.new(-0.8,0.2,0.7), leather, Enum.Material.Fabric)
		else
			weldDecoration(model, torso, "RaiderSpear", Vector3.new(0.24,5.2,0.24), CFrame.new(1.35,0.25,0)*CFrame.Angles(0,0,math.rad(12)), wood, Enum.Material.Wood)
		end
	elseif unitType == "Knight" then
		for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "Head" then p.Material=Enum.Material.Metal end end
		weldDecoration(model, torso, "PlateChest", Vector3.new(2.3,2.45,1.25), CFrame.new(0,0,0), metalDark, Enum.Material.Metal)
		weldDecoration(model, torso, "KnightSword", Vector3.new(0.32,4.0,0.5), CFrame.new(1.55,0.15,0)*CFrame.Angles(0,0,math.rad(15)), metal, Enum.Material.Metal)
		weldDecoration(model, torso, "KnightShield", Vector3.new(0.35,3.1,2.35), CFrame.new(-1.4,0.1,0), tc, Enum.Material.Metal)
		if head then weldBall(model, head, "GreatHelm", Vector3.new(1.8,1.75,1.8), CFrame.new(0,0.1,0), metalDark, Enum.Material.Metal) end
		-- Stylised horse that moves as one readable cavalry silhouette.
		weldDecoration(model, torso, "HorseBody", Vector3.new(2.8,1.9,4.6), CFrame.new(0,-2.25,0.45), Color3.fromRGB(105,73,49), Enum.Material.SmoothPlastic)
		weldDecoration(model, torso, "HorseNeck", Vector3.new(1.3,2.5,1.5), CFrame.new(0,-1.25,-2.0)*CFrame.Angles(math.rad(-22),0,0), Color3.fromRGB(105,73,49), Enum.Material.SmoothPlastic)
		weldDecoration(model, torso, "HorseHead", Vector3.new(1.35,1.25,2.0), CFrame.new(0,-0.35,-2.8), Color3.fromRGB(105,73,49), Enum.Material.SmoothPlastic)
		for _,x in ipairs({-0.9,0.9}) do for _,z in ipairs({-1.2,1.6}) do weldDecoration(model,torso,"HorseLeg",Vector3.new(0.55,2.5,0.55),CFrame.new(x,-3.7,z),Color3.fromRGB(85,59,41),Enum.Material.SmoothPlastic) end end
	end
end

function V9.createVehicleRig()
	local model = createHumanoidUnitBase()
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	assert(root and humanoid, "Vehicle locomotion rig is missing.")
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then part.Transparency = 1; part.CanCollide = false; part.Massless = true end
	end
	root.Massless, root.CanCollide = false, true
	humanoid.HipHeight = 0.2
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	model.PrimaryPart = root
	return model, root, humanoid
end

local function createRamModel(noRam)
	local model, root, humanoid = V9.createVehicleRig()
	root.Size = Vector3.new(3,2,5)
	local chassis = weldDecoration(model, root, "Chassis", Vector3.new(6.2,1.2,9.5), CFrame.new(0,0,0), Color3.fromRGB(91,65,40), Enum.Material.WoodPlanks); chassis.CanCollide=false
	for x = -2.6, 2.6, 5.2 do
		for z = -3.3, 3.3, 6.6 do
			local wheel = weldDecoration(model, root, "Wheel", Vector3.new(1.4,3.1,3.1), CFrame.new(x,-1.3,z)*CFrame.Angles(0,0,math.rad(90)), Color3.fromRGB(56,43,32), Enum.Material.Wood)			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	for _,x in ipairs({-2.4,2.4}) do weldDecoration(model,root,"RoofPost",Vector3.new(0.45,4.3,0.45),CFrame.new(x,2.0,0),TIMBER,Enum.Material.Wood) end
	weldDecoration(model,root,"Roof",Vector3.new(6.8,0.7,10.2),CFrame.new(0,4.0,0),Color3.fromRGB(92,55,42),Enum.Material.WoodPlanks)
	if not noRam then -- the War Wagon shares this cart without the ram
	weldDecoration(model,root,"RamLog",Vector3.new(1.35,1.35,12),CFrame.new(0,1.4,-1.2),Color3.fromRGB(126,84,43),Enum.Material.Wood)
	local head=weldDecoration(model,root,"IronRamHead",Vector3.new(2.0,2.0,1.7),CFrame.new(0,1.4,-7.0),Color3.fromRGB(94,99,105),Enum.Material.Metal); head.Shape=Enum.PartType.Ball
	end
	model.PrimaryPart = root
	return model
end

function V9.effect(player,key,default,minimum)
 return require(RTS.RTSGameplayRules).effect(Constants,function(id)return V9.hasUpgrade(player,id)end,key,default,minimum)
end
function V9.hasUpgrade(player, upgradeId)
	return player ~= nil and V9.getSecret(player, "RTS_Upgrade_" .. tostring(upgradeId)) == true
end

function V9.unitIsInfantry(def)
	local class = def and def.CombatClass
	return class == "HeavyInfantry"
		or class == "ShieldInfantry"
		or class == "Spearman"
		or class == "HeavyPolearm"
		or class == "Ranged"
end

function V9.unitIsCavalry(def)
	local class = def and def.CombatClass
	return class == "Cavalry" or class == "RangedCavalry"
end

function V9.unitMaxHealth(player, def,guard)
	local hp = def.MaxHealth or 100
 if player and not guard then
  for kind,catalog in Constants.Units do if catalog==def then hp=V9.unitQuote(player,kind).MaxHealth;break end end
 end
	if def == Constants.Units.King then
		local path = Constants.King.Paths[V9.getSecret(player, "RTS_KingPath")]
		hp += path and path.KingHealthBonus or 0
	end

	if player then
		if V9.unitIsInfantry(def) and V9.hasUpgrade(player, "InfantryArmor1") then
			hp *= V9.effect(player,"InfantryHealthMultiplier",1)
		end

		if V9.unitIsCavalry(def) and V9.hasUpgrade(player, "HorseArmor") then
			hp *= V9.effect(player,"CavalryHealthMultiplier",1)
		end
	end

	if player and def.MovementLayer=="Sea"then hp*=V9.effect(player,"NavalHealthMultiplier",1)end
 if player and not guard then hp*=V9.researchModifier78(player,def,"MaxHealth")end
 return math.floor(hp + 0.5)
end

function V9.applyVeterancy(unit)
	if not unit or not unit.Parent then return end

	local levels = Constants.Veterancy and Constants.Veterancy.Levels
	if not levels then return end

	local kills = tonumber(unit:GetAttribute("RTS_Kills")) or 0
	local selected = levels[1]

	for _, level in ipairs(levels) do
		if kills >= (level.RequiredKills or 0) then
			selected = level
		end
	end

	if not selected then return end

	unit:SetAttribute("RTS_Veterancy", selected.Name or "Recruit")
	unit:SetAttribute("RTS_VeterancyStars", selected.Stars or 0)
	unit:SetAttribute("RTS_VeterancyDamageMultiplier", selected.DamageMultiplier or 1)
	unit:SetAttribute("RTS_VeterancyMoveMultiplier", selected.MoveSpeedMultiplier or 1)

	local baseMax = tonumber(unit:GetAttribute("RTS_BaseMaxHealth"))
		or tonumber(unit:GetAttribute("RTS_MaxHealth"))
		or 1

	local oldMax = tonumber(unit:GetAttribute("RTS_MaxHealth")) or baseMax
	local oldHP = tonumber(unit:GetAttribute("RTS_Health")) or oldMax
	local fraction = oldMax > 0 and oldHP / oldMax or 1
	local newMax = math.floor(baseMax * (selected.HealthMultiplier or 1) + 0.5)
	local newHP = math.clamp(newMax * fraction, 1, newMax)

	unit:SetAttribute("RTS_MaxHealth", newMax)
	unit:SetAttribute("RTS_Health", newHP)

	local humanoid = unit:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.MaxHealth = newMax
		humanoid.Health = newHP
	end

	local labelGui = unit:FindFirstChild("RTS_UnitLabel", true)
	local label = labelGui and labelGui:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		local unitType = unit:GetAttribute("RTS_UnitType")
		local def = unitType and Constants.Units[unitType]
		local stars = string.rep("★", selected.Stars or 0)
		label.Text = (stars ~= "" and (stars .. " ") or "") .. ((def and def.DisplayName) or unitType or "Unit")
	end
end

function V9.recordKill(attacker)
	if not attacker
		or not attacker.Parent
		or attacker:GetAttribute("RTS_OutpostGuard")==true
  or attacker:GetAttribute("RTS_ObjectType") ~= "Unit" then
		return
	end

	attacker:SetAttribute("RTS_Kills", (tonumber(attacker:GetAttribute("RTS_Kills")) or 0) + 1)
	V9.applyVeterancy(attacker)
end

function V9.createSiegeModel(unitType)
	local model, root, humanoid = V9.createVehicleRig()
	root.Size = Vector3.new(3, 2, 4)

	local chassis = weldDecoration(model, root, "Chassis", Vector3.new(6,1.1,7.5), CFrame.new(), Color3.fromRGB(95,68,43), Enum.Material.WoodPlanks)
	chassis.CanCollide = false

	for x = -2.5, 2.5, 5 do
		for z = -2.6, 2.6, 5.2 do
			local wheel = weldDecoration(model, root, "Wheel", Vector3.new(1.3,2.7,2.7), CFrame.new(x,-1.2,z)*CFrame.Angles(0,0,math.rad(90)), Color3.fromRGB(58,43,32), Enum.Material.Wood)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end

	if unitType == "Catapult" then
		weldDecoration(model, root, "ThrowArm", Vector3.new(0.55,0.55,8), CFrame.new(0,2.6,0.7)*CFrame.Angles(math.rad(-38),0,0), TIMBER, Enum.Material.Wood)
		weldDecoration(model, root, "Bucket", Vector3.new(2,1.1,1.8), CFrame.new(0,5.2,3.0), TIMBER_LIGHT, Enum.Material.WoodPlanks)
	else
		weldDecoration(model, root, "TrebuchetFrameL", Vector3.new(0.6,7,0.6), CFrame.new(-2,3.3,0), TIMBER, Enum.Material.Wood)
		weldDecoration(model, root, "TrebuchetFrameR", Vector3.new(0.6,7,0.6), CFrame.new(2,3.3,0), TIMBER, Enum.Material.Wood)
		weldDecoration(model, root, "LongArm", Vector3.new(0.65,0.65,12), CFrame.new(0,5.5,0.8)*CFrame.Angles(math.rad(-22),0,0), TIMBER_LIGHT, Enum.Material.Wood)
		weldDecoration(model, root, "Counterweight", Vector3.new(3,3,3), CFrame.new(0,2.4,-4.8), STONE_DARK, Enum.Material.Cobblestone)
	end

	model.PrimaryPart = root
	return model
end

local function createUnit(player, unitType, spawnCF, guardPost, producer)
	local def = Constants.Units[unitType]
	if not def then return nil end
 if unitType=="AdmiralShip"then
  for _,u in unitsFolder:GetChildren()do if u:GetAttribute("RTS_UnitType")==unitType and u:GetAttribute("RTS_OwnerUserId")==player.UserId and(u:GetAttribute("RTS_Health")or 0)>0 then return nil end end
 end

	local model
	if def.MovementLayer then
  model=require(RTS.RTSExpansionArt).unit(def.ArtKind or unitType,ensurePlayerState(player).TeamId)
 elseif unitType == "BatteringRam" or unitType == "WarWagon" then
		model = createRamModel(unitType == "WarWagon")
	elseif unitType == "Catapult" or unitType == "Trebuchet"or unitType=="Ballista"then
		model = V9.createSiegeModel(unitType=="Ballista"and"Catapult"or unitType)
	else
		model = createHumanoidUnitBase()
	end
 -- R6 models default to Head as PrimaryPart. Public art is authored at the root;
 -- a head pivot raises every visual by 1.5 studs and misaligns projectile releases.
 local simulationRoot=model:FindFirstChild("HumanoidRootPart")
 if simulationRoot and simulationRoot:IsA("BasePart")then model.PrimaryPart=simulationRoot;simulationRoot.PivotOffset=CFrame.identity end
 model:SetAttribute("RTS_NetworkId",game:GetService("HttpService"):GenerateGUID(false))
 model.Name = unitType
 require(RTS.RTSModelFit99).unit(model,def.ArtKind or unitType,true)
 if guardPost then model:SetAttribute("RTS_OutpostGuard",true);model:SetAttribute("RTS_OutpostId",guardPost:GetAttribute("RTS_NetworkId"));model:SetAttribute("RTS_NoOrders",true)end
 model.Parent = unitsFolder
	local state = ensurePlayerState(player)
	model:SetAttribute("RTS_ObjectType", "Unit")
	model:SetAttribute("RTS_UnitType", unitType)
	model:SetAttribute("RTS_OwnerUserId", player.UserId)
 model:SetAttribute("RTS_PurchaseGold",guardPost and 0 or V9.unitQuote(player,unitType).GoldCost)
	model:SetAttribute("RTS_PlayerSlot", state.PlayerSlot)
	model:SetAttribute("RTS_TeamId", state.TeamId)
	model:SetAttribute("RTS_Team", "Team" .. state.TeamId)
	model:SetAttribute("RTS_CombatClass", def.CombatClass or "Unit")

	local maxHealth = V9.unitMaxHealth(player, def,guardPost~=nil)
	model:SetAttribute("RTS_BaseMaxHealth", maxHealth)
	model:SetAttribute("RTS_Health", maxHealth)
	model:SetAttribute("RTS_MaxHealth", maxHealth)

	model:SetAttribute("RTS_CanCrossWater", def.CanCrossWater == true)
 model:SetAttribute("RTS_TargetLayer",def.TargetLayer or "Ground")
	model:SetAttribute("RTS_CommandToken", 0)
	model:SetAttribute("RTS_Busy", false)
	model:SetAttribute("RTS_Garrisoned", false)
	model:SetAttribute("RTS_Stance", (Constants.Stances and Constants.Stances.Default) or "Defensive")
	model:SetAttribute("RTS_Kills", 0)
	model:SetAttribute("RTS_Veterancy", "Recruit")
	model:SetAttribute("RTS_VeterancyStars", 0)
	model:SetAttribute("RTS_VeterancyDamageMultiplier", 1)
	model:SetAttribute("RTS_VeterancyMoveMultiplier", 1)
	model:SetAttribute("RTS_Wounded", false)
	model:SetAttribute("RTS_LastDamagedAt", 0)
	model:SetAttribute("RTS_VisionRadius", (def.VisionRadius or (Constants.FogOfWar and Constants.FogOfWar.DefaultUnitVision) or 34)*V9.Kings:petModifier(player,"Vision"))

	if unitType == "Trebuchet" then
		model:SetAttribute("RTS_Deployed", false)
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.MaxHealth = maxHealth
		humanoid.Health = maxHealth
		humanoid.WalkSpeed = def.WalkSpeed
		humanoid.AutoRotate = true

		humanoid.HealthChanged:Connect(function(h)
			if model.Parent then
				local hp = math.max(0, h)
				model:SetAttribute("RTS_Health", hp)

				local currentMax = tonumber(model:GetAttribute("RTS_MaxHealth")) or humanoid.MaxHealth
				if Constants.Wounded and Constants.Wounded.Enabled and currentMax > 0 then
					local fraction = hp / currentMax
					if fraction <= (Constants.Wounded.TriggerHealthFraction or 0.25) then
						model:SetAttribute("RTS_Wounded", true)
					elseif fraction >= (Constants.Wounded.ClearHealthFraction or 0.50) then
						model:SetAttribute("RTS_Wounded", false)
					end
				end
			end
		end)

		humanoid.Died:Connect(function()
			if unitType == "King" then
				V9.setSecret(player, "RTS_KingDead", true)
				if typeof(player)=="Instance" then sendInfo(player,"Your King has fallen. Your army has lost its command bonuses.") end
			end

			task.delay(0.8, function()
				if model.Parent then model:Destroy() end
				sendAllStates()
			end)
		end)
	end

	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
		if d:IsA("BasePart") then d.Anchored = false end
	end
	if not def.MovementLayer and unitType ~= "BatteringRam" and unitType ~= "Catapult" and unitType ~= "Trebuchet"and unitType~="Ballista"then
		applyUnitLook(model, unitType, state.TeamId)
	end
	V9.Movement.setUnitCollision(model)
	V9.applyVeterancy(model)
	model:PivotTo(spawnCF)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		-- Keep simulation authoritative on the server for a competitive RTS.
		pcall(function() root:SetNetworkOwner(nil) end)
		local gui = Instance.new("BillboardGui"); gui.Name = "RTS_UnitLabel"; gui.Size = UDim2.fromOffset(120,22); gui.StudsOffset = Vector3.new(0, (unitType == "BatteringRam" or unitType == "Catapult" or unitType == "Trebuchet") and 5 or 4, 0); gui.AlwaysOnTop = true; gui.Parent = root
		local text = Instance.new("TextLabel"); text.Size = UDim2.fromScale(1,1); text.BackgroundTransparency = 1; text.Text = def.DisplayName or unitType; text.TextColor3 = Color3.new(1,1,1); text.TextStrokeTransparency = 0.25; text.Font = Enum.Font.FredokaOne; text.TextSize = 11; text.Parent = gui
	end
	if unitType=="BeastTamer"and V9.Beasts then V9.Beasts:attach(player,model)end
 if def.MovementLayer and V9.Expansion then V9.Expansion:attach(model,def,producer)end
 if V9.Stream then require(RTS.RTSModelFit99).unitFromTemplate(model,V9.Stream.Templates[V9.Stream:templateKey("Unit",unitType,state.TeamId)])end
 return model
end

-- =========================================================
-- KING AURA
-- =========================================================

-- Movement speed reacts continuously as units enter/leave the King's aura.
task.spawn(function()
	while true do
		task.wait(0.2)
		if matchEnded then continue end

		for _, unit in ipairs(unitsFolder:GetChildren()) do
			if unit:IsA("Model") and unit.Parent and unit:GetAttribute("RTS_ObjectType") == "Unit" then
				local unitType = unit:GetAttribute("RTS_UnitType")
				local def = Constants.Units[unitType]
				local humanoid = unit:FindFirstChildOfClass("Humanoid")

				if def and humanoid then
					local buffed = V9.Kings:buffed(unit)
					unit:SetAttribute("RTS_KingBuffed", buffed == true)

					if unit:GetAttribute("RTS_Garrisoned") == true or(unit:GetAttribute("RTS_RootedUntil")or 0)>workspace:GetServerTimeNow()then
						humanoid.WalkSpeed = 0
					else
						local allowed=(def.WalkSpeed or 13)*V9.moveSpeedMultiplierForUnit(unit)
                     humanoid.WalkSpeed=allowed;unit:SetAttribute("RTS_AllowedWalkSpeed",allowed)
					end
				end
			end
		end
	end
end)

-- =========================================================
-- TRAINING QUEUES / PRODUCTION BUILDINGS / RALLY POINTS
-- =========================================================

function V9.productionSpeedMultiplier(player, building)
	local buildingType = building:GetAttribute("RTS_BuildingType")
	local pos = getObjectPosition(building)
	if not pos then return 1 end

	local multiplier = 1

	for _, support in ipairs(buildingsFolder:GetChildren()) do
		if support:IsA("Model")
			and support.Parent
			and support:GetAttribute("RTS_UnderConstruction") ~= true
			and isOwnedByPlayer(player, support) then

			local supportType = support:GetAttribute("RTS_BuildingType")
			local supportDef = Constants.Buildings[supportType]

			if supportDef
				and supportDef.ProductionSpeedMultiplier
				and supportDef.AffectsBuildingTypes
				and supportDef.AffectsBuildingTypes[buildingType] then

				local supportPos = getObjectPosition(support)
				if supportPos and V9.RangeRules.distance(supportPos,pos) <= (supportDef.Radius or 0) then
					multiplier = math.max(multiplier, support:GetAttribute("RTS_KeepProduction")or supportDef.ProductionSpeedMultiplier)
				end
			end
		end
	end

	return math.min(1.8,multiplier*V9.Kings:modifier(building,"ProductionSpeed")*(1+(building:GetAttribute("RTS_LocalProductionBonus")or 0))*V9.effect(player,"ProductionSpeed",1))
end

local function trainingList(building)
	local buildingType = building:GetAttribute("RTS_BuildingType")
	if buildingType == "Castle" then return Constants.Castle.Trains end
	local def = Constants.Buildings[buildingType]
	return def and def.Trains or nil
end

local function listContains(list, value)
	for _, v in ipairs(list or {}) do if v == value then return true end end
	return false
end

local function ownsProductionBuilding(player, building)
	if typeof(building) ~= "Instance" or not (building:IsA("Model") or building:IsA("BasePart")) then return false end
	if building:GetAttribute("RTS_ObjectType") ~= "Building" then return false end
	if building:GetAttribute("RTS_UnderConstruction") == true then return false end
	local owner = tonumber(building:GetAttribute("RTS_OwnerUserId")) or 0
	if owner == player.UserId then return true end
	local state = ensurePlayerState(player)
	return building:GetAttribute("RTS_BuildingType") == "Castle"
		and tonumber(building:GetAttribute("RTS_PlayerSlot")) == state.PlayerSlot
end

V9.Standing121=require(script.Parent.RTSStandingSpace121).new({
 Units=unitsFolder,Effects=effectsFolder,Buildings=buildingsFolder,Castles=V9.CastleSpace,
 Map=function()return map end,Bounds=V9.Geometry.bounds,Surface=require(RTS.RTSBuildSurface),
})
local function productionSpawnCF(building,unitType)
 local def=unitType and Constants.Units[unitType]
 if def and def.MovementLayer and V9.Expansion then
  local p,heading=V9.Expansion:spawn(building,unitType)
  if not p then return end
  return heading and CFrame.lookAt(p,p+heading) or CFrame.new(p)
 end
 local profile=(Constants.ModelDimensions99 or{})[unitType]
 local attributes={RTS_CombatClass=def and def.CombatClass,RTS_NavigationRadius99=def and def.NavigationRadius,
  RTS_NavigationHeight99=profile and profile.Body.Y+.8,RTS_TeamId=getTeamId(building),RTS_CanCrossWater=def and def.CanCrossWater}
 local probe={GetAttribute=function(_,key)return attributes[key]end}
 return require(script.Parent.RTSProductionExit100).find(building,unitType,{
  Constants=Constants,Map=map,Surface=require(RTS.RTSBuildSurface),Bounds=V9.Geometry.bounds,
  InBounds=function(p)return V9.PositionOnMap(p)end,InWater=pointInsideWater,
  Clear=function(cf,size)return V9.Standing121:clear(cf,size,probe)end,Units=unitsFolder,
  ExitClear=function(a,b)return V9.Navigation:clearSegment(probe,a,b)end,
 })
end

local function updateQueueAttributes(building, queue, activeType, progress)
	building:SetAttribute("RTS_QueueCount", #queue + (activeType and 1 or 0))
	building:SetAttribute("RTS_TrainingType", activeType)
	building:SetAttribute("RTS_TrainingProgress", progress)
 local types={}
 if activeType then types[#types+1]=activeType end
 for _,item in ipairs(queue)do if not item.Cancelled then types[#types+1]=item.UnitType end end
  building:SetAttribute("RTS_QueueTypes",game:GetService("HttpService"):JSONEncode(types))
  local data=productionQueues[building];local reserved=0
  if data then
   if data.ActiveItem and not data.ActiveItem.Cancelled then reserved+=data.ActiveItem.PaidGold or 0 end
   for _,item in data.Items do if not item.Cancelled then reserved+=item.PaidGold or 0 end end
  end
  building:SetAttribute("RTS_QueueGold115",reserved)
end

local function beginProductionIfNeeded(building)
 local queueData=productionQueues[building]
 if not queueData or queueData.Running then return end
 queueData.Running=true
 task.spawn(function()
  while building.Parent and #queueData.Items>0 and queueData.Round==V9.RoundEpoch and not matchEnded do
   local item=table.remove(queueData.Items,1)
   local player=Players:GetPlayerByUserId(item.UserId)
   local def=Constants.Units[item.UnitType]
   if not player or not def or not ownsProductionBuilding(player,building)then
    if player and not item.HousingReleased then
     local state=ensurePlayerState(player);state.PendingHousing=math.max(0,state.PendingHousing-(def and def.Housing or 1));item.HousingReleased=true
    end
    continue
   end
   queueData.ActiveItem=item
   building:SetAttribute("RTS_ProductionStatus","Training")
   updateQueueAttributes(building,queueData.Items,item.UnitType,0)
   local elapsed=0
   local trainTime=item.TrainTime or V9.unitQuote(player,item.UnitType).TrainTime
   while building.Parent and elapsed<trainTime and not item.Cancelled do
    task.wait(.2)
    if queueData.Round~=V9.RoundEpoch or matchEnded or not building.Parent then return end
    elapsed+=.2*V9.productionSpeedMultiplier(player,building)
    updateQueueAttributes(building,queueData.Items,item.UnitType,math.clamp(elapsed/math.max(.1,trainTime),0,1))
   end
   local spawnCF
   while building.Parent and not item.Cancelled and queueData.Round==V9.RoundEpoch and not matchEnded do
    spawnCF=productionSpawnCF(building,item.UnitType)
    if spawnCF then break end
    building:SetAttribute("RTS_ProductionStatus","Exit blocked")
    task.wait(.5)
   end
   if queueData.Round~=V9.RoundEpoch or matchEnded or not building.Parent then return end
   local state=ensurePlayerState(player)
   if not item.HousingReleased then state.PendingHousing=math.max(0,state.PendingHousing-(def.Housing or 1));item.HousingReleased=true end
   queueData.ActiveItem=nil
   if not item.Cancelled and spawnCF then
    local unit=createUnit(player,item.UnitType,spawnCF,nil,building)
    if unit then
     unit:SetAttribute("RTS_PurchaseGold",item.PaidGold or V9.unitQuote(player,item.UnitType).GoldCost)
     if def.CanAttackUnits==true and (def.AttackDamage or 0)>0 and not def.Companion
      and def.CombatClass~="Support" and item.UnitType~="Commander" then
      V9.FirstMatch149.mark(player,"FirstRecruit")
     end
     if V9.Profiles and def.CanAttackUnits~=false and(def.AttackDamage or 0)>0 then V9.Profiles:challengeEvent(player,"TroopsTrained",1,unit:GetAttribute("RTS_NetworkId")or tostring(unit),true,{UnitType=item.UnitType})end
     V9.Reinforcements:prepare(player,unit,building)
    else state.Gold+=item.PaidGold or V9.unitQuote(player,item.UnitType).GoldCost;sendInfo(player,"Recruitment failed. Your Gold was refunded.")end
   end
   building:SetAttribute("RTS_ProductionStatus",nil)
   sendAllStates()
  end
  queueData.Running=false
  if building.Parent then updateQueueAttributes(building,{},nil,nil);building:SetAttribute("RTS_ProductionStatus",nil)end
 end)
end

function V9.tryTrain115(player,unitType,building)
 if not V9.CanPlay(player)or matchEnded then return false,"Recruitment is available during gameplay."end
 if typeof(unitType)~="string"or #unitType>48 or unitType=="King"or not Constants.Units[unitType]then return false,"Choose a recruitable unit."end
 local unitDef=Constants.Units[unitType]
 if not ownsProductionBuilding(player,building)then return false,"Complete your production building first."end
 if not listContains(trainingList(building),unitType)then return false,"That building cannot train this unit."end
 local allowed,why=V9.Army:canRecruit(player.UserId,unitType);if not allowed then return false,why end
 if unitDef.MovementLayer=="Sea"then
  if map:GetAttribute("RTS_NavalEnabled")~=true then return false,"Naval recruitment is unavailable on this battlefield."end
  local block=V9.Expansion and V9.Expansion:recruitmentBlock(building,player)
  if block then return false,block end
 end
 if V9.Development then local ok,msg=V9.Development:allowed(player,"Unit",unitType);if not ok then return false,msg end end
 if unitDef.RequiresBuilding and countCompletedBuilding(player,unitDef.RequiresBuilding)<1 then return false,"Needs a completed "..tostring(unitDef.RequiresBuilding).."."end
 local state=ensurePlayerState(player);local housing=unitDef.Housing or 1
 if housingUsed(player)+state.PendingHousing+housing>housingCap(player)then return false,"Housing is full. Free housing or build a House."end
 local quote=V9.unitQuote(player,unitType);if state.Gold<quote.GoldCost then return false,"Not enough Gold."end
 if unitDef.MovementLayer=="Sea" and V9.Expansion and building:GetAttribute("RTS_BuildingType")=="OceanDock"
  and not V9.Expansion:spawn(building,unitType,true) then
  return false,"No clear launch for this ship. Try a smaller boat or a deeper, wider berth."
 end
 local q=productionQueues[building]
 if not q then q={Items={},Running=false,Round=V9.RoundEpoch};productionQueues[building]=q end
 state.Gold-=quote.GoldCost;state.PendingHousing+=housing
 table.insert(q.Items,{UserId=player.UserId,UnitType=unitType,PaidGold=quote.GoldCost,TrainTime=quote.TrainTime})
 updateQueueAttributes(building,q.Items,building:GetAttribute("RTS_TrainingType"),building:GetAttribute("RTS_TrainingProgress"))
 beginProductionIfNeeded(building);return true
end
TrainRequested.OnServerEvent:Connect(function(player,unitType,building)
 if not rateLimit(player,"Train",.08)then return end
 building=V9.Stream:resolve(building)
 local ok,why=V9.tryTrain115(player,unitType,building)
 if not ok then
  if V9.CanPlay(player) then V9.FirstMatch149.mark(player,"Blocked","Recruitment") end
  sendInfo(player,why)
 else sendState(player) end
end)

V9.ProductionQueueRequested.OnServerEvent:Connect(function(player, action, building)
	if not V9.CanPlay(player) then return end
	building = V9.Stream:resolve(building)
	if not rateLimit(player, "QueueControl", 0.12) then return end
	if not ownsProductionBuilding(player, building) then return end

	local queueData = productionQueues[building]
	if not queueData then return end

	local refundRate = (Constants.Production and Constants.Production.CancelRefund) or 0.80
	local state = ensurePlayerState(player)

	if action == "CancelLast" or action=="CancelActive" then
		local item
  if action=="CancelActive"then item=queueData.ActiveItem else item=table.remove(queueData.Items)or queueData.ActiveItem end
		if item and item.UserId == player.UserId and not item.Cancelled then
			item.Cancelled=true;item.HousingReleased=true
			local def = Constants.Units[item.UnitType]
			if def then
				state.Gold += math.floor((item.PaidGold or V9.unitQuote(player,item.UnitType).GoldCost) * refundRate)
				state.PendingHousing = math.max(0, state.PendingHousing - (def.Housing or 1))
			end
		end

	elseif action == "CancelQueued" or action == "CancelAllQueued" then
		for i = #queueData.Items, 1, -1 do
			local item = queueData.Items[i]
			if item.UserId == player.UserId then
				local def = Constants.Units[item.UnitType]
				if def then
					state.Gold += math.floor((item.PaidGold or V9.unitQuote(player,item.UnitType).GoldCost) * refundRate)
					state.PendingHousing = math.max(0, state.PendingHousing - (def.Housing or 1))
				end
				table.remove(queueData.Items, i)
			end
		end
	end

	updateQueueAttributes(
		building,
		queueData.Items,
		building:GetAttribute("RTS_TrainingType"),
		building:GetAttribute("RTS_TrainingProgress")
	)

	sendState(player) -- only this player's gold and queue changed
end)

-- Release active and queued reservations exactly once when a producer is destroyed.
function V9.releaseProductionQueue(building)
	local queue=productionQueues[building];if not queue then return end
	local function release(item)
		if not item or item.HousingReleased then return end
		item.HousingReleased=true;item.Cancelled=true
		local player=Players:GetPlayerByUserId(item.UserId);local def=Constants.Units[item.UnitType]
		if player then local state=ensurePlayerState(player);state.PendingHousing=math.max(0,state.PendingHousing-(def and def.Housing or 1)) end
	end
	release(queue.ActiveItem);for _,item in ipairs(queue.Items)do release(item)end;table.clear(queue.Items)
	productionQueues[building]=nil
	task.defer(sendAllStates)
end
buildingsFolder.ChildRemoved:Connect(V9.releaseProductionQueue)
V9.CastleSpace.ChildRemoved:Connect(V9.releaseProductionQueue)

-- =========================================================
-- PATHFINDING / SMOOTH ORDERS
-- =========================================================

local function nextToken(unit,softMovement)
 unit:SetAttribute("RTS_GroupSlot101",nil);unit:SetAttribute("RTS_GroupSize101",nil);unit:SetAttribute("RTS_ManualReceipt101",nil);unit:SetAttribute("RTS_ManualCommand101",nil);unit:SetAttribute("RTS_QueuedOrderCount101",0)
 if V9.PendingMoves100 then V9.PendingMoves100[unit]=nil end
 if V9.BuildingApproach then V9.BuildingApproach:release(unit)end
 if V9.RangedApproach124 then V9.RangedApproach124:release(unit)end
 unit:SetAttribute("RTS_AttackApproachStatus",nil)
 if V9.Reinforcements then V9.Reinforcements:cancel(unit)end
 if V9.GarrisonAdmission144 then V9.GarrisonAdmission144:releaseUnit(unit)end
 if V9.Repairs then V9.Repairs:releaseUnit(unit)end
 if V9.Construction then V9.Construction:releaseUnit(unit)end
 if V9.Navigation then V9.Navigation:cancel(unit,softMovement)end
	local token = (tonumber(unit:GetAttribute("RTS_CommandToken")) or 0) + 1
	unit:SetAttribute("RTS_CommandToken", token)
 unit:SetAttribute("RTS_MoveRoute",nil);unit:SetAttribute("RTS_RouteIndex",nil);unit:SetAttribute("RTS_OrderDestination",nil);unit:SetAttribute("RTS_QueuedDestinations",nil);unit:SetAttribute("RTS_QueuedOrders115",nil)
	unit:SetAttribute("RTS_Attacking", false)
 unit:SetAttribute("RTS_Healing",false)
	unit:SetAttribute("RTS_Deploying", false)
	unit:SetAttribute("RTS_Packing", false)
	unit:SetAttribute("RTS_AttackTarget",nil)
 unit:SetAttribute("RTS_RepairTarget",nil);unit:SetAttribute("RTS_RepairStandPoint",nil);unit:SetAttribute("RTS_Repairing",false)
  unit:SetAttribute("RTS_RepairWorkStatus",nil);unit:SetAttribute("RTS_RepairFailureUntil",nil);unit:SetAttribute("RTS_RepairRetryAfter",nil)
	return token
end

local function tokenValid(unit, token)
	return not matchEnded and unit.Parent and (tonumber(unit:GetAttribute("RTS_Health"))or 0)>0 and tonumber(unit:GetAttribute("RTS_CommandToken")) == token
end

local function pathCostsForUnit(unit)
	local costs = {}
	for key, value in pairs(Constants.Pathfinding.Costs or {}) do costs[key] = value end
	if unit:GetAttribute("RTS_CanCrossWater") == true then costs.Water = 1 end
	local team=getTeamId(unit)
	for other=1,TeamColors.MaxTeams do
		costs["AlliedGateTeam"..other]=team==other and 1 or math.huge
		costs["AlliedWallTeam"..other]=team==other and 1 or math.huge
	end
 costs.LockedGate=math.huge;costs.OpenGate=1
 costs.SnowMountain157=math.huge
	return costs
end

V9.Navigation = require(script.Parent.RTSMovement).new({
	Config = Constants.Pathfinding,
	TokenValid = tokenValid,
	InWater = pointInsideWater,
	CrossesWater = segmentCrossesWater,
	PathCosts = pathCostsForUnit,
	GetBridges = function() return bridgeParts end,
 PackTime=function(unit)return 2*V9.effect(V9.ownerPlayerForObject(unit),"SiegeSetupMultiplier",1,true)end,
	Units = unitsFolder,
	Effects = effectsFolder,Buildings=buildingsFolder,Map=function()return map end,
 OnFailure=function(unit)
  local owner=Players:GetPlayerByUserId(unit:GetAttribute("RTS_OwnerUserId")or 0)
  if owner and rateLimit(owner,"RouteBlocked",3)then sendInfo(owner,"Route blocked. Clear the passage or choose a nearer destination.")end
 end,
})
V9.Movement = require(script.Parent.RTSMovement)
V9.Movement.installCollisionGroup()
V9.PositionOnMap = function(position)
	if not V9.Movement.isFinitePosition(position) then return false end
	local ground = map:FindFirstChild("Ground")
	if not ground or not ground:IsA("BasePart") then return false end
	local p = ground.CFrame:PointToObjectSpace(position)
	return math.abs(p.X) < ground.Size.X / 2 - 5 and math.abs(p.Z) < ground.Size.Z / 2 - 5 and p.Y>-12 and p.Y<96
end

V9.TroopSpacing123=require(RTS.RTSTroopSpacing123)
V9.FormationPlacement=require(script.Parent.RTSFormationPlacement).new({
 Map=function()return map end,Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.ServerSpace.Castles,
 Config=Constants.TerrainControls,Radius=Constants.Pathfinding.AgentRadius,Height=Constants.Pathfinding.AgentHeight,
 ClearanceRadius=function(unit)return V9.Navigation.Geometry:radius(unit)end,
 InWater=pointInsideWater,InBounds=function(position)return V9.PositionOnMap(position)end,
 Connected=function(unit,a,b)return V9.Navigation:clearSegment(unit,a,b)end,
})
V9.Construction=require(script.Parent.RTSConstructionService).new({
 Config=Constants.Building,Units=unitsFolder,Position=getObjectPosition,Navigation=V9.Navigation,Info=sendInfo,
 -- Work Boats build water works from nearby water; RTSWorkerRules decides who may build what.
 IsWorker=function(unit)return require(RTS.RTSWorkerRules).isWorker(unit:GetAttribute("RTS_UnitType"))end,
 CanBuild=function(unit,site)return require(RTS.RTSWorkerRules).canBuild(Constants,unit:GetAttribute("RTS_UnitType"),site:GetAttribute("RTS_BuildingType"))end,
 SeaNavigation=function()return V9.Expansion and V9.Expansion.Nav end,
 WaterPoint=function(unit,site,def)
  local nav=V9.Expansion and V9.Expansion.Nav;local d=Constants.Units[unit:GetAttribute("RTS_UnitType")]
  if not nav or not d then return nil end
  local size=def.Size or Vector3.new(8,8,8)
  return nav:nearest("Sea",site:GetPivot().Position,Constants.Building.BuildRange+math.max(size.X,size.Z)/2,function()return true end,false,d)
 end,
 NewToken=function(unit)
  V9.OrderQueues[unit]=nil
  return nextToken(unit)
 end,
 Idle=function(unit)return(manualLockUntil[unit]or 0)<=os.clock()and(not V9.OrderQueues[unit]or#V9.OrderQueues[unit]==0)end,
 SurfaceDistance=function(position,site)return V9.Geometry.distance(position,site)end,
 Accessible=function(unit,site,def)
  local from=getObjectPosition(unit);if not from then return false end
  return V9.Construction.Options.AccessibleAt(from,site,def)
 end,
 AccessibleAt=function(from,site,def)
  local cf,size=V9.Construction:bounds(site,def);local p=cf:PointToObjectSpace(from)
  local at=cf:PointToWorldSpace(Vector3.new(math.clamp(p.X,-size.X/2,size.X/2),math.clamp(p.Y,-size.Y/2,size.Y/2),math.clamp(p.Z,-size.Z/2,size.Z/2)))
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={unitsFolder,site,effectsFolder,map:FindFirstChild("AvatarWater161")};params.RespectCanCollide=true
  return workspace:Raycast(from+Vector3.new(0,1,0),at-(from+Vector3.new(0,1,0)),params)==nil
 end,
 StandClear=function(position,unit)
  local cf=require(RTS.RTSBuildSurface).resolve(map,CFrame.new(position),Vector3.new(4,6,4),{AllowNoBuild=true})
  if cf and V9.PositionOnMap(cf.Position)and areaIsClear(cf,Vector3.new(4,6,4),unit)then return cf.Position+Vector3.new(0,3,0)end
 end,
})

local function moveDirectSmooth(unit, humanoid, root, destination, token, stopDistance)
	return V9.Navigation:direct(unit, humanoid, root, destination, token, stopDistance)
end

local function moveUnitAlongPath(player, unit, destination, token, stopDistance, arrivalTest)
	if unit:GetAttribute("RTS_MovementLayer")and V9.Expansion then return V9.Expansion.Nav:move(unit,destination,token,stopDistance,arrivalTest)end
 return V9.Navigation:move(unit, destination, token, stopDistance, arrivalTest)
end

-- Movement is one step inside attack/heal/repair/follow orders. Those orders
-- retain ownership until they finish, so idle automation cannot replace them.
local function moveDuringOrder(player, unit, destination, token, stopDistance, arrivalTest, maxSeconds)
	local reached
 if unit:GetAttribute("RTS_MovementLayer")and V9.Expansion then reached=V9.Expansion.Nav:move(unit,destination,token,stopDistance,arrivalTest,maxSeconds or(arrivalTest and 3.5 or nil))
 else reached = V9.Navigation:move(unit, destination, token, stopDistance, arrivalTest, maxSeconds or(arrivalTest and 3.5 or nil))end
	if tokenValid(unit, token) then unit:SetAttribute("RTS_Busy", true) end
	return reached
end

local function formationOffset(index, count, formation)
	if count <= 1 then return Vector3.zero end
	local spacing = Constants.Pathfinding.FormationSpacing*(Constants.Formations[formation or "Box"].SpacingMultiplier or 1)
	local setting=Constants.Formations[formation or "Box"] or Constants.Formations.Box
	local columns = setting.Columns>0 and math.min(count,setting.Columns) or math.ceil(math.sqrt(count))
	local rows = math.ceil(count / columns)
	local row = math.floor((index - 1) / columns)
	local col = (index - 1) % columns
	return Vector3.new((col - (columns - 1) / 2) * spacing, 0, (row - (rows - 1) / 2) * spacing)
end

-- =========================================================
-- COMBAT / PROJECTILES / REPAIR
-- =========================================================

local function targetCombatClass(target)
	if target:GetAttribute("RTS_ObjectType") == "Building" then
		return target:GetAttribute("RTS_CombatClass") or "Building"
	end
	return target:GetAttribute("RTS_CombatClass") or "Unit"
end

local function attackDamage(attacker, def, target)
 -- War Wagon: each shot deals what its passengers would have dealt in the same time (their own research and
 -- counters included), times WagonDamageMultiplier. Empty: nothing.
 if def.WagonCapacity then
  local perSecond=0
  for rider in pairs(V9.GarrisonUnitsByBuilding[attacker]or{})do
   local riderDef=rider.Parent and Constants.Units[rider:GetAttribute("RTS_UnitType")]
   if riderDef and not riderDef.WagonCapacity then perSecond+=attackDamage(rider,riderDef,target)/math.max(.2,riderDef.AttackCooldown or 1)end
  end
  return perSecond*(def.AttackCooldown or 1.5)*(def.WagonDamageMultiplier or .8)
 end
	local targetType=target:GetAttribute("RTS_UnitType")
	local targetDef=targetType and Constants.Units[targetType]
	local amount=V9.CombatRules.baseDamage(def,targetDef,targetCombatClass(target),target:GetAttribute("RTS_ObjectType")=="Building")

	local owner = V9.ownerPlayerForObject(attacker)
	if owner then
		if V9.unitIsInfantry(def)
			and not def.Ranged
			and V9.hasUpgrade(owner, "InfantryWeapons1") then
			amount *= V9.effect(owner,"MeleeDamageMultiplier",1)
		end

		if def.CombatClass == "Siege"
			and target:GetAttribute("RTS_ObjectType") == "Building"
			and V9.hasUpgrade(owner, "SiegeEngineering") then
			amount *= V9.effect(owner,"SiegeBuildingDamageMultiplier",1)
		end
	end

	if owner and def.CombatClass=="Ranged"then amount*=V9.effect(owner,"FootRangedDamageMultiplier",1)end
 if owner and V9.unitIsCavalry(def)and not def.Ranged then amount*=V9.effect(owner,"CavalryMeleeDamage",1)end
 if owner and def.MovementLayer=="Sea"then amount*=V9.effect(owner,"NavalDamageMultiplier",1)end
 amount *= tonumber(attacker:GetAttribute("RTS_VeterancyDamageMultiplier")) or 1

 if owner and V9.Development then
  if targetDef and(targetDef.CombatClass=="Cavalry"or targetDef.CombatClass=="RangedCavalry")then amount+=V9.Development:research(owner,def,"CavalryBonus")end
  if targetDef and targetDef.Tags and targetDef.Tags.Armored and not V9.CombatRules.isNeutralShieldMatchup(def,targetDef) then
   amount+=V9.Development:research(owner,def,"ArmoredBonus")
  end
 end

	amount*=V9.researchModifier78(owner,def,"Damage")
 if target:GetAttribute("RTS_ObjectType")=="Building"then amount*=V9.researchModifier78(owner,def,"BuildingDamage")
 elseif targetDef then
  if targetDef.MovementLayer=="Air"then amount*=V9.researchModifier78(owner,def,"AirDamage")elseif targetDef.MovementLayer~="Sea"then amount*=V9.researchModifier78(owner,def,"GroundDamage")end
  if targetDef.CombatClass=="Cavalry"or targetDef.CombatClass=="RangedCavalry"then amount*=V9.researchModifier78(owner,def,"CavalryDamage")end
 end
 amount*=V9.Kings:modifier(attacker,"Damage",{Target=target})
 -- Marines: set by RTSMarineFleet while one of their own ships is within their vision.
 if def.FleetSupport then local f=attacker:GetAttribute("RTS_FleetSupport");if f==true then amount*=def.FleetSupport.Damage elseif f==false then amount*=def.FleetSupport.LostDamage or 1 end end
 if def.MovementLayer=="Sea"then
  local naval=require(RTS.RTSNavalFeatures107)
  amount*=naval.shipMultiplier(def,target)*naval.admiralMultiplier(attacker,target,unitsFolder)
 end
	return math.max(0, amount)
end

function V9.attackRangeForUnit(unit, def)
 local owner=V9.ownerPlayerForObject(unit)
 return V9.RangeRules.unitAttack(Constants,def,function(id)return owner and V9.hasUpgrade(owner,id)end)
end

local function targetHorizontalRadius(target)
	if not target or not target.Parent then return 1.5 end
	if V9.RadiusCache[target] then return V9.RadiusCache[target] end

	if target:IsA("BasePart") then
		return math.max(target.Size.X, target.Size.Z) * 0.5
	end

	if target:IsA("Model") then
		local ok, _, size = pcall(function()
			local cf, bounds = target:GetBoundingBox()
			return cf, bounds
		end)
		if ok and size then
			local radius=math.max(size.X, size.Z) * 0.5;V9.RadiusCache[target]=radius;return radius
		end
	end

	return 1.5
end

V9.CombatContact111=require(RTS.RTSCombatContact111)
-- Combat distance is measured to the OUTSIDE of a target rather than its pivot.
-- This matters especially for Castles: the pivot is inside the building, so asking
-- pathfinding to walk to the pivot can produce an impossible path.
local function attackSurfaceDistance(attackerPosition, target)
 if target:GetAttribute("RTS_ObjectType")=="Building"then return V9.CombatContact111.distance(attackerPosition,target)end
	local targetPosition = getObjectPosition(target)
	if not targetPosition then return math.huge end

	local flat = Vector3.new(
		attackerPosition.X - targetPosition.X,
		0,
		attackerPosition.Z - targetPosition.Z
	).Magnitude

	local vertical=math.max(0,math.abs(attackerPosition.Y-targetPosition.Y)-3)
 if target:GetAttribute("RTS_ObjectType")=="Building"and target:IsA("Model")then
  local cf,size=target:GetBoundingBox()
  local at=cf:PointToObjectSpace(attackerPosition);vertical=math.max(0,math.abs(at.Y)-size.Y/2)
 end
 local horizontal=math.max(0,flat-targetHorizontalRadius(target))
 return math.sqrt(horizontal*horizontal+vertical*vertical)
end

local function attackApproachPoint(attackerPosition, target, attackRange)
 if target:GetAttribute("RTS_ObjectType")=="Building"then return V9.Geometry.approach(attackerPosition,target,attackRange,Constants.Pathfinding.AgentRadius+.15)end
	local targetPosition = getObjectPosition(target)
	if not targetPosition then return nil end

	local away = Vector3.new(
		attackerPosition.X - targetPosition.X,
		0,
		attackerPosition.Z - targetPosition.Z
	)

	if away.Magnitude < 0.1 then
		away = Vector3.new(0, 0, 1)
	else
		away = away.Unit
	end

	local desiredDistance =
		targetHorizontalRadius(target)
		+ math.max(0.5, (attackRange or 4) - 1.0)

	local point = targetPosition + away * desiredDistance

	-- Keep the unit on approximately its current ground level. Humanoid pathing then
	-- resolves slopes/ramps normally.
	return Vector3.new(point.X,targetPosition.Y,point.Z)
end

local function validAttackTarget(def, target)
	if not target or not target.Parent then return false end
	local health=target:GetAttribute("RTS_Health")
	if typeof(health)=="number" and health<=0 then return false end
	if not require(RTS.RTSExpansionDefinitions).canTarget(def,target)then return false end
 local kind = target:GetAttribute("RTS_ObjectType")
	if kind == "Building" then return def.CanAttackBuildings ~= false and(not def.FarmOnly or target:GetAttribute("RTS_BuildingType")=="Farm")end
 if target:GetAttribute("RTS_TargetLayer")=="Air"and def.CanTargetAir~=true then return false end
	if kind == "Unit" then
		if target:GetAttribute("RTS_Garrisoned") == true then return false end
		return def.CanAttackUnits ~= false
	end
	return false
end

function V9.recordFirstFight149(target, attacker, targetOwner)
 if not attacker or not isEnemy(attacker, target) then return end
 local attackerOwner = V9.ownerPlayerForObject(attacker)
 if V9.Match and V9.Match.Guided then
  for _, player in V9.Match.Participants do
   if (player==attackerOwner or player==targetOwner) and player:GetAttribute("RTS_GuideFight149")~=V9.Match.StartedAt then
    player:SetAttribute("RTS_GuideFight149",V9.Match.StartedAt)
   end
  end
 end
 if attackerOwner then V9.FirstMatch149.mark(attackerOwner,"FirstFight") end
 if targetOwner then V9.FirstMatch149.mark(targetOwner,"FirstFight") end
end

-- pass 190: tell both sides when a counter lands (throttled), and explain the first few each match
V9.CounterTips190={};V9.CounterTipsEpoch190=nil
function V9.counterHit190(attacker,target,attackDef,targetDef,category)
 local C190=require(RTS.RTSCounters190)
 if not C190.isCounter(attackDef,targetDef,category)then return end
 local now=os.clock()
 if(attacker:GetAttribute("RTS_CounterFxAt190")or 0)>now then return end
 attacker:SetAttribute("RTS_CounterFxAt190",now+1.6)
 local pos=getObjectPosition(target);if not pos then return end
 local a,t=attacker:GetAttribute("RTS_OwnerUserId"),target:GetAttribute("RTS_OwnerUserId")
 local ap,tp=a and Players:GetPlayerByUserId(a),t and Players:GetPlayerByUserId(t)
 local ev=RTS.Events:FindFirstChild("CounterHit190")
 if ev and ap then ev:FireClient(ap,pos,true,attackDef.DisplayName,targetDef.DisplayName)end
 if ev and tp then ev:FireClient(tp,pos,false,attackDef.DisplayName,targetDef.DisplayName)end
 if V9.CounterTipsEpoch190~=V9.RoundEpoch then V9.CounterTips190={};V9.CounterTipsEpoch190=V9.RoundEpoch end
 for _,info in ipairs({{ap,true},{tp,false}})do
  local p=info[1]
  if p then
   local key=p.UserId..":"..attackDef.DisplayName..">"..targetDef.DisplayName
   local n=V9.CounterTips190[p.UserId]or 0
   if n<3 and not V9.CounterTips190[key]then
    V9.CounterTips190[key]=true;V9.CounterTips190[p.UserId]=n+1
    sendInfo(p,info[2]and("Counter! Your "..attackDef.DisplayName.." deal bonus damage to "..targetDef.DisplayName..".")
     or("Countered! Enemy "..attackDef.DisplayName.." deal bonus damage to your "..targetDef.DisplayName..". Answer with a unit that beats them."))
   end
  end
 end
end
local function damageObject(target, amount, attacker, category, researchSecondary145, primaryProjectileDef)
	if matchEnded then return end
	if not target or not target.Parent or amount <= 0 then return end
	if target:GetAttribute("RTS_Garrisoned") == true then return end
 local researchRaw145=amount

 local targetDef=Constants.Units[target:GetAttribute("RTS_UnitType")]
 local attackDef=primaryProjectileDef or attacker and(Constants.Units[attacker:GetAttribute("RTS_UnitType")]or Constants.Buildings[attacker:GetAttribute("RTS_BuildingType")]or(attacker:GetAttribute("RTS_BuildingType")=="Castle"and Constants.Castle))
 category=category or(attackDef and attackDef.DamageCategory)or "Direct"
 amount*=V9.CombatRules.takenMultiplier(attackDef or {Ranged=true},targetDef,category,primaryProjectileDef~=nil)
 if attacker and attackDef and targetDef and attacker:GetAttribute("RTS_ObjectType")=="Unit"then pcall(V9.counterHit190,attacker,target,attackDef,targetDef,category)end
 local targetOwner=V9.ownerPlayerForObject(target)
 if targetOwner and target:GetAttribute("RTS_ObjectType")=="Building"and attackDef and attackDef.CombatClass=="Siege"then amount*=V9.effect(targetOwner,"DefenseSiegeTaken",1,true)end
 if V9.Army then amount*=V9.Army:damageTaken(target)*V9.Army:damageMultiplier(attacker);if category=="Direct"and not researchSecondary145 then V9.Army:bola(attacker,target)end end
 -- troops in a Commander's squad (RTS_CommanderId, cleared by RTSArmyService when the Commander falls) shrug off some ranged fire
 if target:GetAttribute("RTS_CommanderId")and attackDef and(attackDef.Ranged or attackDef.CombatClass=="Ranged")then amount*=Constants.Army.SquadRangedTaken or 1 end
 -- pass 225: troops holding the Spread line take less from every splash hit (siege, wizards, ships, spells)
 if category=="Splash"and target:GetAttribute("RTS_Formation")=="Spread"then amount*=Constants.Formations.Spread.SplashTaken or 1 end
 amount *= V9.Kings:modifier(target,"DamageTaken",{Category=category,Target=attacker})
 if RTS:GetAttribute("RTS_SuddenDeath")==true and target:GetAttribute("RTS_BuildingType")=="Castle"then amount*=(MatchModes.clock(Constants,V9.Match.Mode)or{}).SuddenDeathCastleDamage or 2 end
 if V9.FocusResearch145 then amount=V9.FocusResearch145:beforeDamage(target,amount,attacker,category)end
	target:SetAttribute("RTS_LastDamagedAt", os.clock())
 if target:GetAttribute("RTS_ObjectType")=="Building"then
  target:SetAttribute("RTS_RepairReadyAt",workspace:GetServerTimeNow()+Constants.Repair.DamageLock)
  target:SetAttribute("RTS_RepairStatus","Under fire · "..Constants.Repair.DamageLock.."s recovery required");target:SetAttribute("RTS_WallRepairProgress",nil)
 end

	local humanoid = target:IsA("Model") and target:FindFirstChildOfClass("Humanoid") or nil
	if humanoid then
		local before = humanoid.Health
  if V9.Feedback and before>0 then V9.Feedback:hit(target,attacker,math.min(before,amount),before<=amount)end
		humanoid:TakeDamage(amount)
  if humanoid.Health < before then V9.recordFirstFight149(target,attacker,targetOwner) end
  if V9.FocusResearch145 and not researchSecondary145 then V9.FocusResearch145:hit(attacker,target,researchRaw145,category)end

		if before > 0 and before - amount <= 0 and target:GetAttribute("RTS_OutpostGuard")~=true then
			V9.recordKill(attacker)
		end
		return
	end

	local hp = tonumber(target:GetAttribute("RTS_Health"))
	if not hp then return end

	local before = hp
 if V9.Feedback and hp>0 then V9.Feedback:hit(target,attacker,math.min(hp,amount),hp<=amount)end
	hp = math.max(0, hp - amount)
	target:SetAttribute("RTS_Health", hp)
 if hp < before then V9.recordFirstFight149(target,attacker,targetOwner) end
 if V9.FocusResearch145 and not researchSecondary145 then V9.FocusResearch145:hit(attacker,target,researchRaw145,category)end

	if before > 0 and hp <= 0 then
		if target:GetAttribute("RTS_ObjectType") == "Unit"and target:GetAttribute("RTS_OutpostGuard")~=true then
			V9.recordKill(attacker)
		end

		if target:GetAttribute("RTS_BuildingType") == "Castle" then
			castleEverDestroyed = true
		end
		target:Destroy()
	end
end

local function lineOfSight(attacker, target, origin, targetPos)
 return require(RTS.RTSRangedSight107).clear(attacker,target,origin,targetPos,map,buildingsFolder,V9.CastleSpace)
end

local function projectileOrigin(attacker,target)
 local artistBuilding=attacker:GetAttribute("RTS_BuildingType")
 if artistBuilding=="IronboltTower"then
  return V9.IronboltArt185.muzzle(attacker,target and getObjectPosition(target))
 end
 if artistBuilding and attacker.PrimaryPart and V9.Stream and V9.Stream.Templates then
  local template=V9.Stream.Templates[V9.Stream:templateKey("Building",artistBuilding,getTeamId(attacker))]
  local offset=template and template:GetAttribute("RTS_ProjectileOffset")
  if offset then return attacker.PrimaryPart.CFrame:PointToWorldSpace(offset)end
 end
 local muzzle=attacker:FindFirstChild("RTS_ProjectileMuzzle",true);if muzzle and muzzle:IsA("Attachment")then return muzzle.WorldPosition end
 if attacker:GetAttribute("RTS_BuildingType")=="SkywardTower"then return attacker:GetPivot().Position+Vector3.new(0,9,0)end
 local kind=attacker:GetAttribute("RTS_UnitType")
 if kind and V9.Stream and V9.Stream.Templates then
  local template=V9.Stream.Templates[V9.Stream:templateKey("Unit",kind,getTeamId(attacker))]
  local offset=template and template:GetAttribute("RTS_ProjectileOffset")
  if offset and attacker.PrimaryPart then return attacker.PrimaryPart.CFrame:PointToWorldSpace(offset)end
 end
	local buildingType = attacker:GetAttribute("RTS_BuildingType")
 if buildingType=="WizardTower"then local lens=attacker:FindFirstChild("EmberLens",true);if lens then return lens.Position end end
 if attacker:GetAttribute("RTS_UnitType")=="Wizard"then local root=attacker.PrimaryPart;if root then return root.Position+root.CFrame.LookVector*.8+Vector3.new(0,2.4,0)end end
 if buildingType == "WallTower" then
		local pos = getObjectPosition(attacker)
		return pos and pos + Vector3.new(0, 10.5, 0)
	end
	if buildingType == "Castle" then
		local pos = getObjectPosition(attacker)
		return pos and pos + Vector3.new(0, 12, 0)
	end
	local root = attacker:FindFirstChild("HumanoidRootPart")
 if root then
  local kind=attacker:GetAttribute("RTS_UnitType")
  if kind=="Bowman"or kind=="Longbowman"then return root.CFrame:PointToWorldSpace(Vector3.new(-.85,.35,-1.25))
  elseif kind=="MountedArcher"then return root.CFrame:PointToWorldSpace(Vector3.new(-.85,1.55,-1.25))
  elseif kind=="Crossbowman"or kind=="MarineGunner"then return root.CFrame:PointToWorldSpace(Vector3.new(.45,.25,-1.75))
  elseif kind=="BeastTamer"then return root.CFrame:PointToWorldSpace(Vector3.new(.3,1.15,-2.1))
   elseif kind=="Bola"then return root.CFrame:PointToWorldSpace(Vector3.new(.8,.4,-.7))
  elseif kind=="Ballista"then return root.CFrame:PointToWorldSpace(Vector3.new(0,.8,-3.4))
  elseif kind=="Catapult"then return root.CFrame:PointToWorldSpace(Vector3.new(0,3.0,-1.4))
  elseif kind=="Trebuchet"then return root.CFrame:PointToWorldSpace(Vector3.new(0,7.3,-1.9))end
  return root.Position+Vector3.new(0,2.2,0)
 end
 return getObjectPosition(attacker)

end

local function targetPoint(target,origin)
	local root = target:IsA("Model") and target:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then return root.Position + Vector3.new(0,target:GetAttribute("RTS_UnitType")=="WarHound"and -1.6 or 1.4,0) end
	if origin and target:GetAttribute("RTS_ObjectType")=="Building"then return V9.Geometry.closest(origin,target)end
	return getObjectPosition(target)
end

local function fireProjectile(attacker, target, damage, speed, color)
 -- A released shot may finish against its original target, but acquisition and release use the exact displayed centre radius.
 if attacker:GetAttribute("RTS_ObjectType")=="Building"and not V9.RangeRules.inAttackRange(attacker,target,V9.RangeRules.attack(Constants,attacker))then return end
 local origin=projectileOrigin(attacker,target);local destination=targetPoint(target,origin)
 if not origin or not destination then return end
 local unitType=attacker:GetAttribute("RTS_UnitType")
 local ammunition=V9.TacticalResearch and V9.TacticalResearch:ammunition(attacker)
 local markToken=unitType=="BeastTamer"and attacker:GetAttribute("RTS_CommandToken")
 local artistBuilding=attacker:GetAttribute("RTS_BuildingType")
 local def=unitType and Constants.Units[unitType]or Constants.Buildings[artistBuilding]
 local splash=def and def.DamageCategory=="Splash"
 local splashRadius=(def and def.SplashRadius or 0)*V9.Kings:modifier(attacker,"SplashRadius")*V9.researchModifier78(V9.ownerPlayerForObject(attacker),def,"SplashRadius")
 local siegeArc=unitType=="Catapult"or unitType=="Trebuchet"
 if not lineOfSight(attacker,target,origin,destination)then return end
 local epoch=V9.RoundEpoch
 local team=getTeamId(attacker)
 local delta=destination-origin;local distance=delta.Magnitude
 if distance<.1 then return end
 local arrow=Instance.new("Part");arrow.Name=siegeArc and"SiegeStone"or"Arrow"
 arrow.Size=siegeArc and Vector3.one*(unitType=="Trebuchet"and 2.4 or 1.8)or unitType=="Ballista"and Vector3.new(.34,.34,5.6)or unitType=="Bola"and Vector3.new(.75,.25,.75)or Vector3.new(.14,.14,2.6)
 if unitType=="BeastTamer"then arrow.Name="MarkingDart";arrow.Size=Vector3.new(.07,.07,1.15);color=Color3.fromRGB(190,178,103)end
 arrow.Shape=siegeArc and Enum.PartType.Ball or Enum.PartType.Block
 arrow.Anchored=true;arrow.CanCollide=false;arrow.CanTouch=false;arrow.CanQuery=false
 arrow.Material=(unitType=="Wizard"or attacker:GetAttribute("RTS_BuildingType")=="WizardTower")and Enum.Material.Neon or siegeArc and Enum.Material.Slate or Enum.Material.Wood
 if unitType=="Wizard"or attacker:GetAttribute("RTS_BuildingType")=="WizardTower"then arrow.Shape=Enum.PartType.Ball;arrow.Size=Vector3.new(.8,.8,.8);color=Color3.fromRGB(236,155,72)end
 if artistBuilding=="Outpost"then
  arrow.Name="PatrolBolt";arrow.Size=Vector3.new(.19,.19,3.6)
  color=Color3.fromRGB(219,177,103)
  local facing=Vector3.new(delta.X,0,delta.Z)
  if facing.Magnitude>.01 then attacker:SetAttribute("RTS_PatrolAim177",facing.Unit)end
 end
 if artistBuilding=="IronboltTower"then
  arrow.Name="HeavyIronbolt";arrow.Size=Vector3.new(.31,.31,4.5);arrow.Material=Enum.Material.Metal
  color=Color3.fromRGB(163,181,193)
  local facing=Vector3.new(delta.X,0,delta.Z)
  if facing.Magnitude>.01 then attacker:SetAttribute("RTS_IronboltAim185",facing.Unit)end
  attacker:SetAttribute("RTS_IronboltReloadAt185",workspace:GetServerTimeNow()+def.AttackCooldown)
 end
 if def and def.NavalWeapon=="Cannon"then arrow.Name="NavalShot";arrow.Shape=Enum.PartType.Ball;arrow.Size=Vector3.one*(def.NavalClass=="Ocean"and .65 or .32);arrow.Material=Enum.Material.Metal;color=Color3.fromRGB(70,77,79)end
 if ammunition=="WarArrows"then color=Color3.fromRGB(236,135,62);arrow.Material=Enum.Material.Neon;arrow.Name="IncendiaryBolt"
 elseif ammunition=="BodkinPractice"then color=Color3.fromRGB(191,207,216);arrow.Name="PenetratingBolt"end
 if V9.FocusResearch145 and not ammunition then local tint,element=V9.FocusResearch145:projectile(attacker);if tint then color=tint;arrow.Material=Enum.Material.Neon;arrow.Name=element.."Shot145"end end
 arrow.Color=color or(siegeArc and Color3.fromRGB(82,83,86)or Color3.fromRGB(105,71,38))
 local trail=ammunition=="WarArrows"and"Ember" or siegeArc and"Boulder" or def and def.NavalWeapon=="Cannon"and"Powder"
 if trail then arrow:SetAttribute("RTS_ProjectileTrail181",trail)end
 arrow.CFrame=siegeArc and CFrame.new(origin)or CFrame.lookAt(origin,destination);arrow.Parent=effectsFolder
 local travel=math.clamp(distance/(speed or 100),.06,.9)
 -- pass 227: siege stones hang in the air long enough to watch (and to dodge): splash lands where it was aimed
 if siegeArc then travel=unitType=="Trebuchet"and math.clamp(.9+distance/45,1.4,2.4)or math.clamp(.7+distance/55,1,1.6)end
 -- Visual lob only (RTSVisualWorld draws it): X peak height, Y server fire time mod 1000 (Vector3 is float32), Z flight time. Hits and timing are unchanged.
 local lob=siegeArc and(unitType=="Trebuchet"and math.clamp(distance*.42,14,32)or math.clamp(distance*.32,9,20))or(unitType=="Bowman"or unitType=="Longbowman")and math.clamp(distance*.16,2.5,7)or unitType=="Crossbowman"and math.clamp(distance*.04,.5,1.5)
 if lob then arrow:SetAttribute("RTS_Arc",Vector3.new(lob,workspace:GetServerTimeNow()%1000,travel))end
 if siegeArc then
  TweenService:Create(arrow,TweenInfo.new(travel,Enum.EasingStyle.Linear),{CFrame=CFrame.new(destination)}):Play()
 else
  if splash then
   TweenService:Create(arrow,TweenInfo.new(travel,Enum.EasingStyle.Linear),{CFrame=CFrame.lookAt(destination,destination+delta.Unit)}):Play()
  else
   -- Track one committed target visually; never transfer a released arrow to another unit.
   task.spawn(function()
    local started=os.clock()
    while arrow.Parent and epoch==V9.RoundEpoch and not matchEnded do
     local alpha=math.clamp((os.clock()-started)/travel,0,1)
     local endpoint=target.Parent and targetPoint(target,origin)or destination
     local at=origin:Lerp(endpoint,alpha)
     arrow.CFrame=(endpoint-at).Magnitude>.01 and CFrame.lookAt(at,endpoint)or CFrame.new(at)
     if alpha>=1 then break end
     task.wait(1/30)
    end
   end)
  end
 end
 task.delay(travel,function()
  if arrow.Parent then arrow:Destroy()end
  if matchEnded or epoch~=V9.RoundEpoch then return end
  local credited=attacker.Parent and attacker or nil
  if not lineOfSight(attacker,target,origin,destination)then return end
  if splash then
   if V9.Development then V9.Development:effect(destination,splashRadius,Color3.fromRGB(211,149,85),.4)end
   if target.Parent and target:GetAttribute("RTS_ObjectType")=="Building"and getTeamId(target)~=team then damageObject(target,damage,credited,"Splash")end
   for _,candidate in ipairs(V9.Spatial:query(destination,splashRadius,"Unit"))do
    if candidate.Parent and candidate:GetAttribute("RTS_Garrisoned")~=true and getTeamId(candidate)>0 and getTeamId(candidate)~=team then
     local pos=getObjectPosition(candidate);local dist=pos and distanceXZ(pos,destination)or math.huge
     if dist<=splashRadius and validAttackTarget(def,candidate)and lineOfSight(attacker,candidate,destination+Vector3.new(0,.2,0),targetPoint(candidate))then
      local raw=unitType and attackDamage(attacker,def,candidate)or damage
      local falloff=1-(1-(def.SplashDamageMultiplier or .45))*math.clamp(dist/splashRadius,0,1)
      damageObject(candidate,raw*falloff,credited,"Splash")
     end
    end
   end
  elseif target.Parent and getTeamId(target)>0 and getTeamId(target)~=team then
   local nowDest=targetPoint(target,origin)
   if nowDest and lineOfSight(attacker,target,origin,nowDest)then
    if V9.TacticalResearch then V9.TacticalResearch:impact(attacker,target,damage,origin,nowDest,ammunition)end
    local primaryProjectileDef = def and def.NeutralDirectAgainstShields and def or nil
    damageObject(target,damage,credited,"Direct",nil,primaryProjectileDef)
    if unitType=="BeastTamer"and V9.Beasts and attacker:GetAttribute("RTS_CommandToken")==markToken then V9.Beasts:mark(attacker,target)end
   end
  end
 end)
end

-- On a blocked building approach, try another actual supported face instead of
-- repeating the same unreachable corner. A bounded retry still owns the order.
V9.BuildingApproach=require(script.Parent.RTSBuildingApproach104).new({
 Valid=tokenValid,Position=getObjectPosition,Bounds=V9.Geometry.bounds,
 Radius=function(unit)return V9.Navigation.Geometry:radius(unit)end,
 SpacingRadius=function(unit)return V9.TroopSpacing123.radius(Constants.TerrainControls,unit)end,
 ReservationIdle=2*(Constants.Pathfinding.StuckTimeout or 2.25),
 Surface=function(point,size)
  local S=require(RTS.RTSBuildSurface)
  local hit=S.sample(map,point,{Rise=8,Drop=28,MinimumNormal=.64})
  if not hit or S.liquidAt(map,hit.Position)then return end
  for _,x in {-size.X*.45,size.X*.45}do for _,z in {-size.Z*.45,size.Z*.45}do
   local edge=S.sample(map,hit.Position+Vector3.new(x,0,z),{Rise=3,Drop=8,MinimumNormal=.64})
   if not edge or S.liquidAt(map,edge.Position)or math.abs(edge.Position.Y-hit.Position.Y)>math.max(1.3,size.X*.65)then return end
  end end
  return CFrame.new(hit.Position)
 end,
 Clear=function(cf,size,unit)return V9.Standing121:clear(cf,size,unit)end,InBounds=V9.PositionOnMap,Distance=attackSurfaceDistance,
 Sight=function(unit,target,at)return lineOfSight(unit,target,at+Vector3.new(0,.4,0),V9.CombatContact111.point(at,target))end,
})
V9.RangedApproach124=require(script.Parent.RTSRangedApproach124).new({
 Valid=tokenValid,Position=getObjectPosition,Target=getObjectPosition,Bounds=V9.Geometry.bounds,
 Radius=function(unit)return V9.Navigation.Geometry:radius(unit)end,
 SpacingRadius=V9.BuildingApproach.O.SpacingRadius,ReservationIdle=V9.BuildingApproach.O.ReservationIdle,
 Surface=V9.BuildingApproach.O.Surface,Clear=V9.BuildingApproach.O.Clear,InBounds=V9.PositionOnMap,
 Distance=V9.RangeRules.distance,
 Sight=function(unit,target,at)
  local now=getObjectPosition(unit);local origin=projectileOrigin(unit)
  if not now or not origin then return false end
  origin=at+(origin-now)
  return lineOfSight(unit,target,origin,targetPoint(target,origin))
 end,
})
function V9.alternateBuildingApproach(unit,target,range,retry)
 local pos=getObjectPosition(unit);if not pos then return nil end
 local cf,size=V9.Geometry.bounds(target);local half=size*.5
 local body=V9.Navigation.Geometry:radius(unit)
 local gap=math.max(body+.3,range-.8);local points={}
 for _,f in {-.7,0,.7}do
  for _,offset in {Vector3.new(half.X+gap,0,half.Z*f),Vector3.new(-half.X-gap,0,half.Z*f),Vector3.new(half.X*f,0,half.Z+gap),Vector3.new(half.X*f,0,-half.Z-gap)}do
   local at=cf:PointToWorldSpace(offset);at=Vector3.new(at.X,pos.Y,at.Z)
   local stand=require(RTS.RTSBuildSurface).resolve(map,CFrame.new(at),Vector3.new(body*2,5,body*2),{AllowNoBuild=true})
   if stand and V9.PositionOnMap(stand.Position)and areaIsClear(stand,Vector3.new(body*2,5,body*2),unit)then
    local rootAt=stand.Position+Vector3.new(0,3,0)
    if attackSurfaceDistance(rootAt,target)<=range-.1 and lineOfSight(unit,target,rootAt+Vector3.new(0,.4,0),V9.Geometry.closest(rootAt,target))then
     points[#points+1]={Point=rootAt,Cost=(rootAt-pos).Magnitude}
    end
   end
  end
 end
 table.sort(points,function(a,b)return a.Cost<b.Cost end)
 local selected=points[math.min(math.max(1,retry or 1),#points)]
 return selected and selected.Point
end
local function attackUnit(player, unit, target, token,policy)
	local unitType = unit:GetAttribute("RTS_UnitType")
	local def = Constants.Units[unitType]
	if not def or not validAttackTarget(def, target) or not isEnemy(unit, target) then return end
 if def.FarmOnly and V9.Development then V9.Development:steal(player,unit,target,token);return end

 -- Ranged attacks use the same centre radius as defensive fire and selected-unit circles.
 -- Melee keeps the oriented surface rule so it can reach actual walls and castle faces.
 local centreRange=def.Ranged==true
 local followingUnit=centreRange and def.CombatClass~="Siege" and not unit:GetAttribute("RTS_MovementLayer")
  and target:GetAttribute("RTS_ObjectType")=="Unit"
 local closingGap=false
 local minimum=def.MinAttackRange or 0
 local function clearRangedShot()
  local from=projectileOrigin(unit)
  return from and lineOfSight(unit,target,from,targetPoint(target,from))
 end
 local function mobileFiringDistance(radius,windup)
  local enemyDef=Constants.Units[target:GetAttribute("RTS_UnitType")]
  local margin=math.clamp((enemyDef and enemyDef.WalkSpeed or 12)*windup+.7,2,5.5)
  return math.max(minimum+.4,radius-margin)
 end
 local function approachDuration(point)
  if target:GetAttribute("RTS_ObjectType")~="Building"then return nil end
  local at=getObjectPosition(unit);local hum=unit:FindFirstChildOfClass("Humanoid")
  if not at then return 3.5 end
  return math.clamp(distanceXZ(at,point)/math.max(4,hum and hum.WalkSpeed or 4)*1.8+2.5,3.5,20)
 end
 local function disengage()
  if not policy or not policy.Anchor then return false end
  local at,to=getObjectPosition(unit),getObjectPosition(target)
  local range=V9.attackRangeForUnit(unit,def)
  -- Targets are chosen by distance to the wall, so leash to the wall too: a Castle's centre is always "too far".
  local away=to and(target:GetAttribute("RTS_ObjectType")=="Building"and attackSurfaceDistance(policy.Anchor,target)or distanceXZ(to,policy.Anchor))
  local outside=not at or not to or distanceXZ(at,policy.Anchor)>policy.Leash
   or away>policy.Leash+range
  if outside and policy.OnDisengage and not policy.Disengaged then policy.Disengaged=true;policy.OnDisengage()end
  return outside
 end
 local function measured(at)
  if centreRange then return V9.RangeRules.distance(at,target)end
  return attackSurfaceDistance(at,target)
 end
 local function approach(at,radius,retry)
  if centreRange and target:GetAttribute("RTS_ObjectType")=="Building"and not unit:GetAttribute("RTS_MovementLayer")then
   return V9.RangedApproach124:claim(unit,target,radius,def.MinAttackRange or 0,token)
  end
  if not centreRange then
   if retry and retry>0 and target:GetAttribute("RTS_ObjectType")=="Building"then
    local alternate=V9.alternateBuildingApproach(unit,target,radius,retry);if alternate then return alternate end
   end
   return attackApproachPoint(at,target,radius)
  end
  local p=getObjectPosition(target);if not p then return nil end
  local away=Vector3.new(at.X-p.X,0,at.Z-p.Z)
  away=away.Magnitude>.01 and away.Unit or Vector3.zAxis
  if retry and retry>0 then
   local angle=math.ceil(retry/2)*(retry%2==1 and 1 or -1)*math.pi/6
   away=CFrame.Angles(0,angle,0):VectorToWorldSpace(away)
  end
  local point=p+away*math.max(1,radius-.6)
  return Vector3.new(point.X,p.Y,point.Z)
 end
 unit:SetAttribute("RTS_Busy", true)
 unit:SetAttribute("RTS_AttackTarget",target:GetAttribute("RTS_NetworkId"))

	task.defer(function()
		local chaseFailures,losFailures=0,0
  local firstCycle121=true
		while tokenValid(unit, token)
			and unit.Parent
			and target.Parent
			and isEnemy(unit, target)
			and validAttackTarget(def, target) do
   if firstCycle121 then firstCycle121=false else task.wait(.03)end
			if not tokenValid(unit, token) then break end
			if not V9.canOwnerSee(player,target)or disengage()then break end

			local unitPos = getObjectPosition(unit)
			if not unitPos then break end

			local surfaceDistance = measured(unitPos)
			local attackRange = V9.attackRangeForUnit(unit, def)
			local stance = unit:GetAttribute("RTS_Stance") or "Defensive"
   -- pass 201: a target the player clicked overrides Hold Position (walk up and attack); Hold still governs idle fighting
   if stance=="Hold"and policy and policy.Manual then stance="Ordered"end
   local assigned,firingAssigned
   local windupForApproach=followingUnit and V9.ActionTiming.windup(unitType,def,attackCooldownFor(unit,def))
   local firingDistance=followingUnit and mobileFiringDistance(attackRange,windupForApproach)or attackRange
   local function reachClearShot(radius)
    if disengage()or not target.Parent or(target:GetAttribute("RTS_Health")or 0)<=0 then return true end
    local at=getObjectPosition(unit)
    local d=at and measured(at)or math.huge
    return d<=radius and d>=minimum and clearRangedShot()
   end
   if centreRange and target:GetAttribute("RTS_ObjectType")=="Building"and not unit:GetAttribute("RTS_MovementLayer")and stance~="Hold"then
    firingAssigned=V9.RangedApproach124:claim(unit,target,attackRange,def.MinAttackRange or 0,token)
    if not firingAssigned then
     chaseFailures+=1
     unit:SetAttribute("RTS_AttackApproachStatus",chaseFailures>=6 and"No clear firing position · reposition"or"Finding clear firing space")
     if chaseFailures>=6 then break end
     task.wait(.2);continue
    end
   elseif not centreRange and target:GetAttribute("RTS_ObjectType")=="Building"and not unit:GetAttribute("RTS_MovementLayer")and stance~="Hold"then
    local reason
    assigned,reason=V9.BuildingApproach:claim(unit,target,attackRange,token,chaseFailures)
    if assigned then unit:SetAttribute("RTS_AttackApproachStatus",nil)
    elseif reason=="Occupied"then
     unit:SetAttribute("RTS_AttackApproachStatus","Waiting for attack space")
     local holding=V9.BuildingApproach:holding(unit,target,attackRange,token)
     if holding and distanceXZ(unitPos,holding)>1.2 then
      local moved=moveDuringOrder(player,unit,holding,token,.6,function()
       return not target.Parent or(target:GetAttribute("RTS_Health")or 0)<=0
      end,approachDuration(holding))
      if not moved and tokenValid(unit,token)then V9.BuildingApproach:reject(unit,target,holding,token)end
     end
     task.wait(.45);continue
    else
     chaseFailures+=1;unit:SetAttribute("RTS_AttackApproachStatus",chaseFailures>=6 and"No clear attack position · reposition"or"Finding an open attack position")
     if chaseFailures>=6 then break end
     task.wait(.15);continue
    end
   end

			if stance=="Hold" and(surfaceDistance>attackRange or surfaceDistance<minimum
                   or centreRange and not clearRangedShot())then
				break
			end

			if unitType == "Trebuchet"
				and surfaceDistance <= attackRange
				and unit:GetAttribute("RTS_Deployed") ~= true then

				unit:SetAttribute("RTS_Deploying", true)
                unit:SetAttribute("RTS_DeployStartedAt",workspace:GetServerTimeNow())
    local deployDuration=(def.DeployTime or 4)*V9.effect(player,"SiegeSetupMultiplier",1,true)
    unit:SetAttribute("RTS_DeployDuration",deployDuration)
    local deployDeadline=os.clock()+deployDuration
    repeat task.wait(.05)until not tokenValid(unit,token)or os.clock()>=deployDeadline

				if not tokenValid(unit, token) or not unit.Parent then
					break
				end

				unit:SetAttribute("RTS_Deploying", false)
				unit:SetAttribute("RTS_Deployed", true)
			end

			if def.MinAttackRange and surfaceDistance < def.MinAttackRange then
				local targetPos = getObjectPosition(target)

				if targetPos then
					local away = Vector3.new(unitPos.X-targetPos.X, 0, unitPos.Z-targetPos.Z)
					if away.Magnitude < 0.1 then
						away = Vector3.new(0,0,1)
					else
						away = away.Unit
					end

					local retreat = unitPos + away * math.max(5, def.MinAttackRange - surfaceDistance + 2)
					moveDuringOrder(player, unit, retreat, token, 2)
				end

			elseif surfaceDistance>attackRange or followingUnit and closingGap and stance~="Hold" and surfaceDistance>firingDistance
    or assigned and distanceXZ(unitPos,assigned)>1.2 or firingAssigned and distanceXZ(unitPos,firingAssigned)>.2 then
				unit:SetAttribute("RTS_Attacking", false)
    if followingUnit then closingGap=true end
				local approachPoint = assigned or firingAssigned or approach(unitPos,firingDistance,chaseFailures)
				if not approachPoint then unit:SetAttribute("RTS_AttackApproachStatus","No clear firing position · reposition");break end

				local moved = moveDuringOrder(
					player,
					unit,
					approachPoint,
					token,
					0.2,
                    function()
                     if followingUnit then return reachClearShot(firingDistance) end
                     local pos=getObjectPosition(unit)
                     if disengage()or not target.Parent or(target:GetAttribute("RTS_Health")or 0)<=0 then return true end
                     if not pos or measured(pos)>attackRange then return false end
                     local from=def.Ranged and projectileOrigin(unit)or pos+Vector3.new(0,.4,0)
                     local aim=def.Ranged and targetPoint(target,from)or(target:GetAttribute("RTS_ObjectType")=="Building"and V9.CombatContact111.point(pos,target)or targetPoint(target))
                     if not lineOfSight(unit,target,from,aim)then return false end
                     if assigned then return distanceXZ(pos,assigned)<=1.2 and V9.BuildingApproach:settle(unit,target,pos,token)end
                     if firingAssigned then return V9.RangedApproach124:contact(unit,target,pos,attackRange,def.MinAttackRange or 0,token)end
                     return true
                    end,
                    followingUnit and 1.35 or approachDuration(approachPoint)
				)

				-- A failed path should not become a zero-delay infinite loop.
				-- Pause briefly and retry from the unit's new/current position.
				local nextPosition = getObjectPosition(unit)
				local nextDistance = nextPosition and measured(nextPosition) or math.huge
				local goal=assigned or firingAssigned
    local arrivedAtFace=nextPosition and(assigned and distanceXZ(nextPosition,assigned)<=1.2
     or firingAssigned and V9.RangedApproach124:contact(unit,target,nextPosition,attackRange,def.MinAttackRange or 0,token)
     or not goal and nextDistance<=firingDistance)
    local progressed=nextPosition and(goal and distanceXZ(nextPosition,goal)<distanceXZ(unitPos,goal)-.15 or not goal and nextDistance<surfaceDistance-.15)
    chaseFailures=(arrivedAtFace or progressed)and 0 or chaseFailures+1
    if not moved and not arrivedAtFace and not progressed and tokenValid(unit,token)then
     if assigned then V9.BuildingApproach:reject(unit,target,assigned,token)
     elseif centreRange then V9.RangedApproach124:reject(unit,target,approachPoint,token)end
    end
				if chaseFailures >= 6 then break end
				if not moved then task.wait(0.35) end
            elseif not lineOfSight(unit,target,def.Ranged and projectileOrigin(unit)or unitPos+Vector3.new(0,.4,0),def.Ranged and targetPoint(target,projectileOrigin(unit))or(target:GetAttribute("RTS_ObjectType")=="Building"and V9.CombatContact111.point(unitPos,target)or targetPoint(target)))then
                unit:SetAttribute("RTS_Attacking",false);losFailures+=1
                if losFailures>=6 then unit:SetAttribute("RTS_AttackApproachStatus","Attack obstructed · reposition");unit:SetAttribute("RTS_NoShotUntil",os.clock()+5);break end
                local point=assigned and V9.BuildingApproach:claim(unit,target,attackRange,token,losFailures)
                if not point and followingUnit then point=V9.RangedApproach124:view(unit,target,firingDistance,minimum,token)or getObjectPosition(target) -- pass 233: only walk where there is a shot; no such spot: close in
                elseif not point then point=approach(unitPos,firingDistance,losFailures)end
                if point then
                 local shotsAvailable=followingUnit and function()return reachClearShot(closingGap and firingDistance or attackRange)end or nil
                 local moved=moveDuringOrder(player,unit,point,token,.2,shotsAvailable,followingUnit and 1.35 or nil)
                 if not moved and tokenValid(unit,token)then
                  if assigned then V9.BuildingApproach:reject(unit,target,point,token)
                  elseif centreRange then V9.RangedApproach124:reject(unit,target,point,token)end
                 end
                end
                task.wait(.12)
			else
				chaseFailures = 0;losFailures=0
                unit:SetAttribute("RTS_AttackApproachStatus",nil)
                local readyAt=unit:GetAttribute("RTS_NextAttackAt")or 0
                if os.clock()<readyAt then task.wait(math.min(.1,readyAt-os.clock()));continue end
                local cycleAt=os.clock()
                local cooldown=attackCooldownFor(unit,def)
                closingGap=false
                unit:SetAttribute("RTS_NextAttackAt",cycleAt+cooldown)
                local windup=V9.ActionTiming.windup(unitType,def,cooldown)
                local stamp=workspace:GetServerTimeNow()
                unit:SetAttribute("RTS_ActionStartedAt",stamp)
                unit:SetAttribute("RTS_ActionImpactAt",stamp+windup)
                unit:SetAttribute("RTS_ActionDuration",cooldown)
                local from,to=getObjectPosition(unit),getObjectPosition(target)
                if from and to and unit.PrimaryPart then
                    local facing=Vector3.new(to.X,from.Y,to.Z)-from
                    if facing.Magnitude>.1 then unit.PrimaryPart.CFrame=CFrame.lookAt(unit.PrimaryPart.Position,unit.PrimaryPart.Position+facing)end
                    local h=unit:FindFirstChildOfClass("Humanoid");if h then h:MoveTo(from)end
                end
				unit:SetAttribute("RTS_Attacking", true)
                local untilAt=cycleAt+windup
                repeat task.wait(math.min(.04,math.max(.001,untilAt-os.clock())))
                until os.clock()>=untilAt or not tokenValid(unit,token) or not target.Parent
                if not tokenValid(unit,token) or not target.Parent or not validAttackTarget(def,target)
                    or not V9.canOwnerSee(player,target) then break end
                local current=getObjectPosition(unit)
                local distance=current and measured(current)or math.huge
                if distance>attackRange+(centreRange and .001 or .35) or(def.MinAttackRange and distance<def.MinAttackRange)then
                    unit:SetAttribute("RTS_Attacking",false)
                    if followingUnit then
                     closingGap=true
                     -- A spoiled windup releases no projectile. Throttle the next aim attempt.
                     unit:SetAttribute("RTS_NextAttackAt",os.clock()+.12)
                    end
                    task.wait(.05)
                    continue
                end
                local damage = attackDamage(unit, def, target)

				if def.Ranged then
					local origin = projectileOrigin(unit)
					local destination = targetPoint(target,origin)

					local siegeArc = unitType == "Catapult" or unitType == "Trebuchet"

					if origin
						and destination
						and lineOfSight(unit, target, origin, destination) then
						fireProjectile(unit, target, damage, def.ProjectileSpeed)
					elseif followingUnit then
      unit:SetAttribute("RTS_Attacking",false)
      unit:SetAttribute("RTS_NextAttackAt",os.clock()+.12)
      continue
					else
						-- Small sidestep/re-approach if a large model or wall blocks the shot.
						local approachPoint = approach(unitPos,math.max(4,attackRange-3))
						if approachPoint then
							moveDuringOrder(player, unit, approachPoint, token, .2)
						end
					end
				else
     local to=getObjectPosition(target)
     if current and to and lineOfSight(unit,target,current+Vector3.new(0,.4,0),target:GetAttribute("RTS_ObjectType")=="Building"and V9.CombatContact111.point(current,target)or to+Vector3.new(0,.5,0))then
      losFailures=0;damageObject(target,damage,unit)
     else
      losFailures+=1
      if losFailures>=6 then break end
      local point
      if assigned then point=V9.BuildingApproach:claim(unit,target,attackRange,token,losFailures)
      else point=approach(current or unitPos,attackRange,losFailures)end
      if point then moveDuringOrder(player,unit,point,token,.2)end
     end
    end

                local cooldownUntil=cycleAt+cooldown
                repeat task.wait(.04)until os.clock()>=cooldownUntil or not tokenValid(unit,token)or not target.Parent
			end
		end

  V9.BuildingApproach:release(unit,token);V9.RangedApproach124:release(unit,token)
		if unit.Parent and tonumber(unit:GetAttribute("RTS_CommandToken"))==token then
   if not target.Parent or(target:GetAttribute("RTS_Health")or 0)<=0 then unit:SetAttribute("RTS_AttackApproachStatus",nil)end
   unit:SetAttribute("RTS_AttackTarget",nil)
			unit:SetAttribute("RTS_Busy", false)
			unit:SetAttribute("RTS_Attacking", false)
			unit:SetAttribute("RTS_Deploying", false)
		end
	end)
end

V9.repairShape104=function(target)
 local kind=target:GetAttribute("RTS_BuildingType")
 local def=kind=="Castle"and Constants.Castle or Constants.Buildings[kind]
 if not def or not def.Size then local _,size=V9.Geometry.bounds(target);return {Size=size}end
 return def
end
V9.Repairs=require(script.Parent.RTSRepairService104).new({
 C=Constants,Valid=tokenValid,Owned=isOwnedByPlayer,Friendly=isFriendlyToPlayer,
 Info=function(owner,text)if typeof(owner)=="Instance"and owner:IsA("Player")then sendInfo(owner,text)end end,
 Cancel=function(unit)V9.Navigation:cancel(unit)end,
 Ready=function(target)return require(RTS.RTSGameplayRules).repairReady(Constants,target)end,
 Efficiency=function(owner)return V9.effect(owner,"RepairEfficiency",1)end,
 Wall=function(owner,target,dt)return V9.Army:repairWall(owner,target,dt)end,
 CanWork=function(unit,target)
  local at=getObjectPosition(unit)
  return at and target.Parent and V9.Construction:outside(target,V9.repairShape104(target),at)
   and attackSurfaceDistance(at,target)<=Constants.Repair.Range
   and lineOfSight(unit,target,at+Vector3.new(0,.6,0),V9.Geometry.closest(at+Vector3.new(0,.6,0),target))
 end,
 WorkPoint=function(unit,target,rejected)
  return V9.Construction:standPoint(target,V9.repairShape104(target),unit,{SurfaceDistance=true,Range=Constants.Repair.Range,Repair=true,Rejected=rejected})
 end,
 Move=function(owner,unit,point,token,arrivalTest,maxSeconds)
  local ok=V9.Navigation:move(unit,point,token,.6,arrivalTest,maxSeconds)
  if tokenValid(unit,token)then unit:SetAttribute("RTS_Busy",true)end
  return ok
 end,
})
local function repairUnit(player,unit,target,token)
 return V9.Repairs:start(player,unit,target,token)
end

function V9.healUnit(player, healer, target, token)
	local healerType = healer:GetAttribute("RTS_UnitType")
	local def = Constants.Units[healerType]

	if not def or def.CanHeal ~= true then return end
	if not isFriendlyToPlayer(player, target) then return end
	if target:GetAttribute("RTS_ObjectType") ~= "Unit" then return end
	if target:GetAttribute("RTS_Garrisoned") == true then return end
	if target == healer then return end
 if(target:GetAttribute("RTS_TargetLayer")or"Ground")~="Ground"then return end

	healer:SetAttribute("RTS_Busy", true)
 healer:SetAttribute("RTS_Healing",false)

	task.spawn(function()
		local failures=0
		while tokenValid(healer, token)
			and healer.Parent
			and target.Parent do
			task.wait(0.08)

			local hp = tonumber(target:GetAttribute("RTS_Health")) or 0
			local maxHP = tonumber(target:GetAttribute("RTS_MaxHealth")) or 0

			if maxHP <= 0 or hp >= maxHP then break end

			local damagedAt = tonumber(target:GetAttribute("RTS_LastDamagedAt")) or 0
			local combatLock = def.CannotHealTargetInCombatFor
				or (Constants.Healing and Constants.Healing.DefaultCombatLockSeconds)
				or 4

			if os.clock() - damagedAt < combatLock then
                healer:SetAttribute("RTS_Healing",false)
				task.wait(0.35)
				continue
			end

			local healerPos = getObjectPosition(healer)
			local targetPos = getObjectPosition(target)
			if not healerPos or not targetPos then break end

			local d=(healerPos-targetPos).Magnitude
			local visible=lineOfSight(healer,target,healerPos,targetPos)
   if d > (def.HealRange or 7)or not visible then
                healer:SetAttribute("RTS_Healing",false)
				if not moveDuringOrder(player,healer,targetPos,token,visible and math.max(.35,(def.HealRange or 7)-.5)or 1.2) then failures+=1;if failures>=6 then break end;task.wait(0.25) else failures=0 end
			else
                healer:SetAttribute("RTS_Healing",true) -- drives the heal pose + hand glow on clients
                local facing=Vector3.new(targetPos.X,healerPos.Y,targetPos.Z)-healerPos -- tend the patient, not the horizon
                if facing.Magnitude>.1 and healer.PrimaryPart then healer.PrimaryPart.CFrame=CFrame.lookAt(healer.PrimaryPart.Position,healer.PrimaryPart.Position+facing)end
                task.wait(0.25)
                -- Damage, cancellation, death or movement can occur during the healing windup.
                if tokenValid(healer,token) and healer.Parent and target.Parent
                    and (healer:GetAttribute("RTS_Health")or 0)>0
                    and target:GetAttribute("RTS_Garrisoned")~=true then
                    local current=tonumber(target:GetAttribute("RTS_Health"))or 0
                    local maximum=tonumber(target:GetAttribute("RTS_MaxHealth"))or 0
                    local damaged=tonumber(target:GetAttribute("RTS_LastDamagedAt"))or 0
                    local from,to=getObjectPosition(healer),getObjectPosition(target)
                    if current>0 and maximum>0 and current<maximum
                        and os.clock()-damaged>=combatLock
                        and from and to and (from-to).Magnitude<=(def.HealRange or 7)+0.1 and lineOfSight(healer,target,from,to) then
                        local healed=math.min(maximum,current+(def.HealPerSecond or 0)*0.25*(V9.Development and V9.Development:research(player,def,"Heal")or 1))
                        target:SetAttribute("RTS_Health",healed)
                        local humanoid=target:FindFirstChildOfClass("Humanoid")
                        if humanoid then humanoid.Health=healed end
                    end
                end
			end
		end

		if tokenValid(healer, token) then
			healer:SetAttribute("RTS_Busy", false)
            healer:SetAttribute("RTS_Healing",false)
		end
	end)
end

function V9.setUnitHidden(unit, hidden)
	for _, object in ipairs(unit:GetDescendants()) do
		if object:IsA("BasePart") then
			if object:GetAttribute("RTS_GarrisonOriginalTransparency") == nil then
				object:SetAttribute("RTS_GarrisonOriginalTransparency", object.Transparency)
			end
			if object:GetAttribute("RTS_GarrisonOriginalCanCollide") == nil then
				object:SetAttribute("RTS_GarrisonOriginalCanCollide", object.CanCollide)
			end
			if object:GetAttribute("RTS_GarrisonOriginalCanQuery") == nil then
				object:SetAttribute("RTS_GarrisonOriginalCanQuery", object.CanQuery)
			end

			if hidden then
				object.Transparency = 1
				object.CanCollide = false
				object.CanQuery = false
			else
				object.Transparency = tonumber(object:GetAttribute("RTS_GarrisonOriginalTransparency")) or 0
				object.CanCollide = object:GetAttribute("RTS_GarrisonOriginalCanCollide") == true
				object.CanQuery = object:GetAttribute("RTS_GarrisonOriginalCanQuery") ~= false
			end

		elseif object:IsA("BillboardGui") then
			object.Enabled = not hidden
		end
	end
end

function V9.garrisonRuleForBuilding(building)
	local buildingType = building:GetAttribute("RTS_BuildingType")
	-- units can carry a garrison too (War Wagon: Constants.Garrison.Units)
	return Constants.Garrison
		and (Constants.Garrison.Buildings and Constants.Garrison.Buildings[buildingType]
			or Constants.Garrison.Units and Constants.Garrison.Units[building:GetAttribute("RTS_UnitType")])
end

function V9.garrisonCount(building)
 return V9.Garrisons and V9.Garrisons:count(building) or 0
end

function V9.garrisonAllowed(unit, building)
 if unit:GetAttribute("RTS_MovementLayer")or unit:GetAttribute("RTS_Transported")==true then return false end
 if unit:GetAttribute("RTS_OutpostGuard")==true then return false end
	local rule = V9.garrisonRuleForBuilding(building)
	if not rule then return false end

	local unitType = unit:GetAttribute("RTS_UnitType")
	local def = Constants.Units[unitType]
	if not def or def.NoGarrison or unitType == "King" then return false end

	if rule.Allowed=="Hornbearer"then return unitType=="Hornbearer"
 elseif rule.Allowed == "Ranged" then
		return def.Ranged == true and def.CombatClass == "Ranged"

	elseif rule.Allowed == "HealEligible" then
		local hp = tonumber(unit:GetAttribute("RTS_Health")) or 0
		local maxHP = tonumber(unit:GetAttribute("RTS_MaxHealth")) or 0
		return maxHP > 0 and hp < maxHP and def.CombatClass ~= "Siege"

	elseif rule.Allowed == "AnyMilitary" then
		return def.CombatClass ~= "Worker"
			and def.CombatClass ~= "Support"
			and def.CombatClass ~= "Siege"
   and not V9.unitIsCavalry(def)
	end

	return false
end

V9.Garrisons=require(script.Parent.RTSGarrisonService).new({
 ByUnit=V9.GarrisonBuildingByUnit,ByBuilding=V9.GarrisonUnitsByBuilding,Units=unitsFolder,
 Position=getObjectPosition,Planner=function()return V9.FormationPlacement end,
 Config=Constants.Garrison.Exit,Epoch=function()return V9.RoundEpoch end,
 ClearExit=function(building,origin,destination)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.RespectCanCollide=true
  local ignored={unitsFolder,effectsFolder};if building then ignored[#ignored+1]=building end;params.FilterDescendantsInstances=ignored
  local from=origin+Vector3.new(0,3,0);local to=destination+Vector3.new(0,3,0)
  if (to-from).Magnitude<.05 then return true end
  return workspace:Spherecast(from,Constants.Pathfinding.AgentRadius,to-from,params)==nil
 end,
 Stop=function(unit)V9.OrderQueues[unit]=nil;nextToken(unit)end,Hide=V9.setUnitHidden,
 Lost=function(unit)
  local player=Players:GetPlayerByUserId(unit:GetAttribute("RTS_OwnerUserId")or 0)
  if player then sendInfo(player,"A garrison was lost: no safe ground remained beside its destroyed shelter.")end
 end,
})

V9.GarrisonAdmission144=require(script.Parent.RTSGarrisonAdmission144).new({
 Owned=isOwnedByPlayer,Friendly=isFriendlyToPlayer,Allowed=V9.garrisonAllowed,
 Rule=V9.garrisonRuleForBuilding,Count=V9.garrisonCount,Position=getObjectPosition,Valid=tokenValid,Info=sendInfo,
 Enter=function(player,unit,building,silent)return V9.enterGarrison(player,unit,building,silent)end,
})

function V9.enterGarrison(player, unit, building, silent)
	if not unit or not building or not unit.Parent or not building.Parent then return end
 if (unit:GetAttribute("RTS_Health")or 0)<=0 or(building:GetAttribute("RTS_Health")or 0)<=0 or V9.Garrisons.Pending[building]then return end
	if not isOwnedByPlayer(player, unit) then return end
	if not isFriendlyToPlayer(player, building) then return end
	if building:GetAttribute("RTS_UnderConstruction") == true then return end
	if unit:GetAttribute("RTS_Garrisoned") == true then return end

	local rule = V9.garrisonRuleForBuilding(building)
	if not rule or not V9.garrisonAllowed(unit, building) then
  if not silent then sendInfo(player, "That unit cannot enter this building.")end
		return
	end

 local pending=V9.GarrisonAdmission144.Tickets[unit]
 if V9.GarrisonAdmission144:current(unit,pending)and pending.Building==building then return true end
	if V9.garrisonCount(building)+V9.GarrisonAdmission144:pending(building) >= (rule.Capacity or 0) then
  if not silent then sendInfo(player, "That building's garrison is full or reserved by approaching troops.")end
		return
	end

	local position = getObjectPosition(building)
	if not position then return end

	local token = nextToken(unit)
	manualLockUntil[unit] = os.clock() + 2
 local ticket=V9.GarrisonAdmission144:reserve(player,unit,building,token)

	task.spawn(function()
  local ok,err=xpcall(function()
		local origin=getObjectPosition(unit)
		local entry=origin and attackApproachPoint(origin,building,3)
		local function withinGarrisonReach()
   local current = getObjectPosition(unit)
   return current and attackSurfaceDistance(current, building) <= 8
  end
  -- Reaching the exterior is enough; a model's collision hull can make an
  -- exact doorway point impossible even when the unit is already beside it.
  local moved = withinGarrisonReach() or (entry and moveUnitAlongPath(player, unit, entry, token, 2, withinGarrisonReach))
		if not moved
			or not tokenValid(unit, token)
			or not unit.Parent
			or not building.Parent
   or not isOwnedByPlayer(player,unit) or not isFriendlyToPlayer(player,building)
   or building:GetAttribute("RTS_UnderConstruction")==true
   or (building:GetAttribute("RTS_Health")or 0)<=0
   or not V9.garrisonAllowed(unit,building) or V9.Garrisons.Pending[building] then
   return
  end

  if V9.garrisonCount(building) >= (rule.Capacity or 0) then
   unit:SetAttribute("RTS_Busy",false)
   if rateLimit(player,"GarrisonFilledNotice",2)then sendInfo(player,"The garrison filled while troops approached. The remaining troops are outside.")end
			return
		end

		V9.Garrisons:attach(unit,building)
  unit:SetAttribute("RTS_Busy",false)

		V9.setUnitHidden(unit, true)

		local root = unit:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = true
			unit:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
		end

		building:SetAttribute("RTS_GarrisonCount", V9.garrisonCount(building))
  end,debug.traceback)
  V9.GarrisonAdmission144:releaseUnit(unit,ticket)
  if tokenValid(unit,token)then unit:SetAttribute("RTS_Busy",false)end
  if not ok then warn("[RTS Garrison entry] "..tostring(err))end
	end)
 return true
end

function V9.exitGarrison(unit)
 return V9.Garrisons:exit(unit)
end

function V9.releaseGarrisonFromBuilding(building,destroying)
 return V9.Garrisons:release(building,destroying)
end

V9.GarrisonRequested.OnServerEvent:Connect(function(player, action, unit, building)
	if not V9.CanPlay(player) then return end
	if not rateLimit(player, "Garrison", 0.08) then return end
 building=V9.Stream:resolve(building)
 if action=="EnterGroup"then
  if typeof(unit)~="table"or #unit>200 then return end
  local resolved={}
  for i=1,#unit do local object=V9.Stream:resolve(unit[i]);if object then resolved[#resolved+1]=object end end
  V9.GarrisonAdmission144:group(player,resolved,building);return
 end
 unit=V9.Stream:resolve(unit)

	if action == "Enter" then
		V9.enterGarrison(player, unit, building)

	elseif action == "Exit"
		and unit
		and isOwnedByPlayer(player, unit) then
		V9.exitGarrison(unit)

	elseif action == "ExitAll"
		and building
		and isFriendlyToPlayer(player, building) then

		local set = V9.GarrisonUnitsByBuilding[building]
		if set then
			local release = {}

			for garrisoned in pairs(set) do
				if garrisoned
					and garrisoned.Parent
					and isOwnedByPlayer(player, garrisoned) then
					table.insert(release, garrisoned)
				end
			end

			for _, garrisoned in ipairs(release) do
				V9.exitGarrison(garrisoned)
			end
		end
	end
end)

function V9.nearestEnemyForAttackMove(unit, range, ignored)
 local def=Constants.Units[unit:GetAttribute("RTS_UnitType")]
 if not def then return nil end
	local origin = getObjectPosition(unit)
	if not origin then return nil end

	local best, bestDistance
 local owner=V9.ownerPlayerForObject(unit)
 local allowedRange=unit:GetAttribute("RTS_Stance")=="Hold"and math.min(range,V9.attackRangeForUnit(unit,def))or range

	local function consider(candidate)
  if ignored and candidate and ignored[candidate]then
   if ignored[candidate]>os.clock()then return else ignored[candidate]=nil end
  end
		if not candidate
			or not candidate.Parent
			or not isEnemy(unit, candidate)
			or candidate:GetAttribute("RTS_Garrisoned") == true
   or not validAttackTarget(def,candidate) then
			return
		end

  -- Reject range and farther candidates before the expensive visibility query.
  -- A hidden candidate never updates bestDistance, so the closest visible target still wins.
		local p = getObjectPosition(candidate)
		local d = p and attackSurfaceDistance(origin, candidate)
  if not d or d>allowedRange or(bestDistance and d>=bestDistance)then return end
  if owner and not V9.canOwnerSee(owner,candidate)then return end
  -- a first-timer's army goes for the weakened Castle before huts, or its arrows wear them down
  best=candidate;bestDistance=candidate:GetAttribute("RTS_CampShare")and -1 or d
	end

	for _, candidate in ipairs(V9.Spatial:query(origin,range+36)) do
		if candidate:GetAttribute("RTS_UnderConstruction")~=true then consider(candidate) end
	end

	return best
end

-- unit -> token of its running attack-move. It is not Busy between steps, but idle aggro must not take it over.
V9.Marching = setmetatable({}, { __mode = "k" })
function V9.attackMove(player, unit, destination, token)
	local def = Constants.Units[unit:GetAttribute("RTS_UnitType")]
	if not def then return end

	unit:SetAttribute("RTS_Busy", true)
	V9.Marching[unit] = token

	task.defer(function()
		local failedMoves = 0
		local pos0=getObjectPosition(unit)
		local route={destination}
		if pos0 and unit:GetAttribute("RTS_CanCrossWater")~=true and segmentCrossesWater(pos0,destination) then route=V9.Navigation:bridgeRoute(unit,pos0,destination) end
		-- pass189 route fix: no bridge crossing -> walk there by pathfinding (it avoids water/lava footprints)
		if not route then route={destination} end
		local waypoint=1
  local pendingEnemy,nextScan=nil,0
  local ignored=setmetatable({},{__mode="k"})
  local acquisitionRange=math.max(def.AggroRange or 18,V9.attackRangeForUnit(unit,def),18)
  local firstScan77=true
		while tokenValid(unit, token) and unit.Parent do
   if firstScan77 then firstScan77=false else task.wait(.08)end
			local pos = getObjectPosition(unit)
			if not pos then break end
			while waypoint<#route and distanceXZ(pos,route[waypoint])<=2 do waypoint+=1 end
			if waypoint==#route and distanceXZ(pos,destination)<=3 then break end
			unit:SetAttribute("RTS_Busy",true)

			local enemy = pendingEnemy or V9.nearestEnemyForAttackMove(unit,acquisitionRange,ignored)
   pendingEnemy=nil

			if enemy and validAttackTarget(def, enemy) then
				unit:SetAttribute("RTS_Busy", false)
				attackUnit(player,unit,enemy,token,{Anchor=pos,Leash=math.max(12,acquisitionRange),OnDisengage=function()ignored[enemy]=os.clock()+4 end})

				while tokenValid(unit, token)
					and unit.Parent
					and unit:GetAttribute("RTS_Busy") == true do
					task.wait(0.15)
				end
			else
				-- Walk to the real waypoint; the arrival test below already stops for enemies every 0.2 s.
				-- (A straight-line 22-stud hop here kept the unit's height, so on ramps it never "arrived", and toward a cliff it landed on top.)
				local segment=route[waypoint]
				unit:SetAttribute("RTS_Busy", false)
				local moved = moveUnitAlongPath(player, unit, segment, token, 1,function()
     if os.clock()>=nextScan then
      nextScan=os.clock()+.2
      pendingEnemy=V9.nearestEnemyForAttackMove(unit,acquisitionRange,ignored)
     end
     return pendingEnemy~=nil
    end)
				failedMoves = moved and 0 or failedMoves + 1
				if failedMoves >= 3 then break end

				while tokenValid(unit, token)
					and unit.Parent
					and unit:GetAttribute("RTS_Busy") == true do
					task.wait(0.10)
				end
			end
		end

		if tokenValid(unit, token) then
			unit:SetAttribute("RTS_Busy", false)
			V9.Marching[unit] = nil
		end
	end)
end

function V9.followTarget(player, unit, target, token, offset)
 local nextGuardScan=0
	unit:SetAttribute("RTS_Busy", true)

	task.spawn(function()
		while tokenValid(unit, token)
			and unit.Parent
			and target
			and target.Parent and(target:GetAttribute("RTS_Health")or 0)>0 do
			task.wait(0.1)

			local up = getObjectPosition(unit)
			local tp = getObjectPosition(target)
			if not up or not tp then break end

   if unit:GetAttribute("RTS_GuardTarget115")and nextGuardScan<=os.clock()then
    nextGuardScan=os.clock()+.5
    local d=Constants.Units[unit:GetAttribute("RTS_UnitType")]or{}
    if d.CanAttackUnits then
     for _,enemy in V9.Spatial:query(up,math.min(d.AggroRange or 18,22))do
      if enemy~=unit and isEnemy(unit,enemy)and validAttackTarget(d,enemy)and V9.Stream:canSee(player,enemy)then
       attackUnit(player,unit,enemy,token,{Anchor=tp,Leash=18})
       while tokenValid(unit,token)and unit:GetAttribute("RTS_Busy")==true do task.wait(.12)end
       break
      end
     end
    end
    if not tokenValid(unit,token)then break end;unit:SetAttribute("RTS_Busy",true)
   end
			local desired = (Constants.Follow and Constants.Follow.DefaultDistance) or 8
   if offset then
    local anchor=target:GetPivot():PointToWorldSpace(offset)-Vector3.new(0,4,0)
    local points=V9.FormationPlacement:plan({unit},anchor,function()return Vector3.zero end,{MaxSurfaceProbes=24,Accept=function(p)return distanceXZ(p,tp)<=12 end})
    if points[1]then tp=points[1]+Vector3.new(0,4,0);desired=2 end
   end
			if distanceXZ(up, tp) > desired + 2 then
    local followedAt=getObjectPosition(target)
				moveDuringOrder(player, unit, tp, token, desired,function()local at=getObjectPosition(target);return at and followedAt and distanceXZ(at,followedAt)>4 end)
			else
				task.wait(0.25)
			end
		end

		if tokenValid(unit, token) then
			unit:SetAttribute("RTS_Busy", false)
   if unit:GetAttribute("RTS_GuardTarget115")then unit:SetAttribute("RTS_GuardTarget115",nil);unit:SetAttribute("RTS_DeliberateDefense115",nil)end
		end
	end)
end

function V9.patrolUnit(player, unit, pointA, pointB, token)
	unit:SetAttribute("RTS_Busy", true)

	task.spawn(function()
		local current = pointA

		while tokenValid(unit, token) and unit.Parent do
			unit:SetAttribute("RTS_Busy", false)
			V9.attackMove(player, unit, current, token)

			while tokenValid(unit, token)
				and unit.Parent
				and unit:GetAttribute("RTS_Busy") == true do
				task.wait(0.1)
			end

			task.wait(0.15)
			current = current == pointA and pointB or pointA
		end

		if tokenValid(unit, token) then
			unit:SetAttribute("RTS_Busy", false)
		end
	end)
end

function V9.executeQueuedOrder(player, unit, order)
 if not unit or not unit.Parent or not order then return end
 V9.Construction:cancelQueued(unit)
 unit:SetAttribute("RTS_DeliberateDefense115",nil);unit:SetAttribute("RTS_DefendAnchor115",nil);unit:SetAttribute("RTS_GuardTarget115",nil);unit:SetAttribute("RTS_AssistAnchor115",nil)
 if V9.Beasts and(order.Command=="Move"or order.Command=="AttackMove"or order.Command=="Follow")then V9.Beasts:recall(unit)end

	local token = nextToken(unit)
 V9.publishQueuedOrders(unit)
 unit:SetAttribute("RTS_ManualCommand101",order.Command);unit:SetAttribute("RTS_ManualReceipt101",order.ReceiptId)
 unit:SetAttribute("RTS_GroupSlot101",order.GroupSlot);unit:SetAttribute("RTS_GroupSize101",order.GroupSize)

	if order.Command == "Move" and typeof(order.Position) == "Vector3" then
		moveUnitAlongPath(player, unit, order.Position, token, nil)

	elseif order.Command == "AttackMove" and typeof(order.Position) == "Vector3" then
		V9.attackMove(player, unit, order.Position, token)

	elseif order.Command == "Attack"
		and typeof(order.Target) == "Instance"
		and order.Target.Parent
		and isEnemy(unit, order.Target) then
		attackUnit(player, unit, order.Target, token, {Manual=true})

	elseif order.Command == "Repair"
		and typeof(order.Target) == "Instance"
		and order.Target.Parent then
		repairUnit(player, unit, order.Target, token)

	elseif order.Command == "Heal"
		and typeof(order.Target) == "Instance"
		and order.Target.Parent then
		V9.healUnit(player, unit, order.Target, token)

	elseif order.Command == "Follow"
		and typeof(order.Target) == "Instance"
		and order.Target.Parent then
		V9.followTarget(player, unit, order.Target, token)
	end

	while unit.Parent
		and tokenValid(unit, token)
		and unit:GetAttribute("RTS_Busy") == true do
		task.wait(0.12)
	end
end

function V9.publishQueuedOrders(unit)
  local details={}
  for _,order in ipairs(V9.OrderQueues[unit]or{})do
   local p=order.Position
   details[#details+1]={Id=order.Id115,Command=order.Command,Position=typeof(p)=="Vector3"and{p.X,p.Y,p.Z}or nil}
  end
  unit:SetAttribute("RTS_QueuedOrders115",#details>0 and game.HttpService:JSONEncode(details)or nil)

 unit:SetAttribute("RTS_QueuedOrderCount101",#(V9.OrderQueues[unit]or{}))
 local points={}
 for _,order in ipairs(V9.OrderQueues[unit]or{})do
  if typeof(order.Position)=="Vector3"then local p=order.Position;points[#points+1]={p.X,p.Y,p.Z}end
 end
 unit:SetAttribute("RTS_QueuedDestinations",#points>0 and game:GetService("HttpService"):JSONEncode(points)or nil)
end
function V9.runOrderQueue(player, unit)
	if V9.OrderQueueRunning[unit] then return end
	V9.OrderQueueRunning[unit] = true

	task.spawn(function()
		while unit.Parent do
			-- Shift-queued orders wait for the unit's current explicit order to finish.
			while unit.Parent and unit:GetAttribute("RTS_Busy") == true do
				task.wait(0.10)
			end

			local queue = V9.OrderQueues[unit]
			if not queue or #queue == 0 then break end

			local order = table.remove(queue, 1)
   V9.publishQueuedOrders(unit)
			V9.executeQueuedOrder(player, unit, order)
		end

		V9.OrderQueueRunning[unit] = nil
	end)
end

function V9.enqueueOrder(player, unit, order,insertNext)
	local queue = V9.OrderQueues[unit]

	if not queue then
		queue = {}
		V9.OrderQueues[unit] = queue
	end

	local maxOrders = (Constants.OrderQueue and Constants.OrderQueue.MaxOrdersPerUnit) or 10
	if #queue >= maxOrders then return false end

 V9.OrderSerial115=(V9.OrderSerial115 or 0)+1;order.Id115=V9.OrderSerial115
 if insertNext then table.insert(queue,1,order)else table.insert(queue,order)end
 V9.publishQueuedOrders(unit)
	V9.runOrderQueue(player, unit)
 return true
end

V9.ManualPlanning121=require(script.Parent.RTSManualPlanning121)
-- Manual commands from clients. Server validates ownership and target state.
V9.Army=require(script.Parent.RTSArmyService).new({
 Constants=Constants,Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.CastleSpace,Queues=productionQueues,
 State=ensurePlayerState,Playing=function()return not matchEnded end,Owner=function(b)return V9.ownerPlayerForObject(b)end,
 Team=function(p)return ensurePlayerState(p).TeamId end,
 HousingAvailable=function(p)return housingCap(p)-housingUsed(p)-ensurePlayerState(p).PendingHousing end,
 HasUpgrade=function(p,id)return V9.hasUpgrade(p,id)end,
 GarrisonBuilding=function(u)return V9.GarrisonBuildingByUnit[u]end,
 -- Idle rank correction must give way to Stop, direct orders and queued movement.
 Follow=function(u,goal)
  if (manualLockUntil[u] or 0) > os.clock() or (V9.OrderQueues[u] and #V9.OrderQueues[u] > 0) then return end
  local owner = V9.ownerPlayerForObject(u)
  if owner then task.spawn(moveUnitAlongPath, owner, u, goal, nextToken(u), 2) end
 end,
})
V9.Selling=require(script.Parent.RTSSellingService).new({C=Constants,RTS=RTS,State=ensurePlayerState,Info=sendInfo,Send=sendAllStates,Exit=V9.exitGarrison,Unload=V9.releaseGarrisonFromBuilding,Stop=nextToken})
-- Validated orders share one dispatch path. Planning may yield; stale requests cannot issue an order.
function V9.sameManual116(unit,order,command,target)
 return order~=nil and order.Token==unit:GetAttribute("RTS_CommandToken")
  and unit:GetAttribute("RTS_ManualCommand101")==command
  and order.Command==command and order.Target==target and unit:GetAttribute("RTS_Busy")==true
  and not(V9.PendingMoves100 and V9.PendingMoves100[unit])
end
function V9.issueManualOrder100(player,unit,command,destination,target,queued,anchor,receipt,groupSlot,groupSize,insertNext,planningToken)
 if not V9.CanPlay(player)or not unit.Parent or not isOwnedByPlayer(player,unit)
  or(unit:GetAttribute("RTS_Health")or 0)<=0 or unit:GetAttribute("RTS_Garrisoned")==true then return false end
 manualLockUntil[unit]=os.clock()+2
 if command=="Attack"then local d=Constants.Units[unit:GetAttribute("RTS_UnitType")];if not d or not target or not target.Parent or not isEnemy(unit,target)or not validAttackTarget(d,target)then return false end end
 if queued then return V9.enqueueOrder(player,unit,{Command=command,Position=destination,Target=target,ReceiptId=receipt and receipt.Id,GroupSlot=groupSlot,GroupSize=groupSize},insertNext)end
 unit:SetAttribute("RTS_DeliberateDefense115",nil);unit:SetAttribute("RTS_DefendAnchor115",nil);unit:SetAttribute("RTS_GuardTarget115",nil);unit:SetAttribute("RTS_AssistAnchor115",nil);V9.Construction:cancelQueued(unit)
 V9.LastManualOrders=V9.LastManualOrders or setmetatable({},{__mode="k"})
 local previous=V9.LastManualOrders[unit]
 if V9.sameManual116(unit,previous,command,target)
  and(typeof(destination)~="Vector3"or(typeof(previous.Position)=="Vector3"and(destination-previous.Position).Magnitude<.8))then return true end
 V9.OrderQueues[unit]=nil
 if V9.Beasts and(command=="Move"or command=="Follow"or command=="AttackMove")then V9.Beasts:recall(unit)end
 V9.LastManualOrders[unit]={Command=command,Target=target,Position=destination,Anchor=anchor,Formation=unit:GetAttribute("RTS_Formation"),At=os.clock()}
 local token=planningToken or nextToken(unit,command=="Move"or command=="AttackMove")
 if planningToken then if not tokenValid(unit,planningToken)then return false end;V9.PendingMoves100[unit]=nil end
 V9.LastManualOrders[unit].Token=token
 unit:SetAttribute("RTS_ManualCommand101",command);unit:SetAttribute("RTS_ManualReceipt101",receipt and receipt.Id)
 unit:SetAttribute("RTS_GroupSlot101",groupSlot);unit:SetAttribute("RTS_GroupSize101",groupSize)
 if command=="Move"and typeof(destination)=="Vector3"then task.defer(moveUnitAlongPath,player,unit,destination,token,nil)
 elseif command=="AttackMove"and typeof(destination)=="Vector3"then V9.attackMove(player,unit,destination,token)
 elseif command=="Attack"and typeof(target)=="Instance"and target.Parent and isEnemy(unit,target)then attackUnit(player,unit,target,token,{Manual=true})
 elseif command=="Repair"and typeof(target)=="Instance"and target.Parent then repairUnit(player,unit,target,token)
 elseif command=="Heal"and typeof(target)=="Instance"and target.Parent then V9.healUnit(player,unit,target,token)
 elseif command=="Follow"and typeof(target)=="Instance"and target.Parent then V9.followTarget(player,unit,target,token)end
 return true
end
V9.QOL115=require(script.Parent.RTSQOLService115).new({
 C=Constants,Units=unitsFolder,Queues=productionQueues,Rally=rallyPoints,OrderQueues=V9.OrderQueues,Construction=V9.Construction,
 Train=function(player,...)
  local ok, why = V9.tryTrain115(player,...)
  if not ok and V9.CanPlay(player) then V9.FirstMatch149.mark(player,"Blocked","Recruitment") end
  return ok, why
 end,Speed=V9.productionSpeedMultiplier,TrainingList=trainingList,OwnsProducer=ownsProductionBuilding,
 Owned=isOwnedByPlayer,Info=sendInfo,Send=sendAllStates,Publish=V9.publishQueuedOrders,
 Stop=nextToken,Follow=V9.followTarget,
})
CommandRequested.OnServerEvent:Connect(function(player,command,objects,position,target,requestId)
 local receipt=V9.OrderReceipts101:begin(player,requestId,command)
 if not V9.CanPlay(player)or matchEnded then V9.OrderReceipts101:reply(receipt,false,0,"Orders are available during gameplay.");return end
 if not rateLimit(player,command=="Stop"and"StopCommand121"or"Command",command=="Stop"and .05 or .035)then V9.OrderReceipts101:reply(receipt,false,0,"Please wait a moment between orders.");return end
 if typeof(command)~="string"or #command>32 or typeof(objects)~="table"or #objects>Constants.Selection.MaxUnitsPerOrder then V9.OrderReceipts101:reply(receipt,false,0,"Invalid order.");return end
	objects = V9.Stream:resolveList(objects)
	if typeof(target) == "string" and command ~= "SetStance" and command ~= "SetFormation" and command ~= "SetGateMode" then target = V9.Stream:resolve(target) end
 if typeof(target)=="Instance"and not V9.Stream:canSee(player,target)then V9.OrderReceipts101:reply(receipt,false,0,"That order is unavailable.");return end
 if position~=nil and not V9.PositionOnMap(position)then V9.OrderReceipts101:reply(receipt,false,0,"Choose a location inside the battlefield.");return end
 if V9.QOL115:handle(player,command,objects,position,target)then return end

 if command=="UnlinkWall"then
  if #objects<1 or #objects>2 or not rateLimit(player,"LinkWall",.25)then return end
  for _,node in objects do
   if not node:IsDescendantOf(buildingsFolder)or not isOwnedByPlayer(player,node)
    or(node:GetAttribute("RTS_Health")or 0)<=0 then sendInfo(player,"Select your wall or Tower.");return end
  end
  local removed=0;local wanted={}
  if #objects==2 then
   local wall=V9.WallRules108.find(buildingsFolder,objects[1],objects[2]);if wall then wanted[1]=wall end
  elseif objects[1]:GetAttribute("RTS_BuildingType")=="LinkedWall"then wanted[1]=objects[1]
  elseif V9.WallRules108.isNode(objects[1]:GetAttribute("RTS_BuildingType"))then
   local id=wallTowerId(objects[1])
   for _,w in buildingsFolder:GetChildren()do
    if w:GetAttribute("RTS_BuildingType")=="LinkedWall"and(w:GetAttribute("RTS_TowerAId")==id or w:GetAttribute("RTS_TowerBId")==id)then wanted[#wanted+1]=w end
   end
  end
  for _,wall in wanted do
   if wall.Parent and isOwnedByPlayer(player,wall)then
    local key=V9.WallRules108.key(wall:GetAttribute("RTS_TowerAId"),wall:GetAttribute("RTS_TowerBId"))
    if key then V9.DisabledWallPairs108[key]=true end
    wall:Destroy();removed+=1
   end
  end
  V9.OrderReceipts101:reply(receipt,removed>0,removed,removed==0 and"No connected wall selected."or nil)
  sendInfo(player,removed>0 and"Wall disconnected."or"No connected wall selected.")
  return
 end
 if command=="LinkWall"then
  if #objects~=2 or not rateLimit(player,"LinkWall",.35)then return end
  for _,node in objects do
   if not node:IsDescendantOf(buildingsFolder)or not isOwnedByPlayer(player,node)
    or(node:GetAttribute("RTS_Health")or 0)<=0 or node:GetAttribute("RTS_UnderConstruction")==true then
    sendInfo(player,"Select two completed Towers that you own.");return
   end
  end
  local wall,message=createLinkedWall(player,objects[1],objects[2],true)
  sendInfo(player,wall and"Wall connected."or message or"These fortifications cannot connect. Check range and gate alignment.")
  return
 end
 if command=="AssignSquad"then
  local commander
  for _,u in objects do if u:GetAttribute("RTS_UnitType")=="Commander"and isOwnedByPlayer(player,u)then commander=u;break end end
  local _,message=V9.Army:assign(player,commander,objects);sendInfo(player,message);return
 end
 -- One click with only the Commander selected: the nearest free troops (not in a squad, not builders) join.
 if command=="AssignNearby"then
  local commander=objects[1]
  if not commander or not isOwnedByPlayer(player,commander)or commander:GetAttribute("RTS_UnitType")~="Commander"or not rateLimit(player,"AssignNearby",.5)then return end
  local at=commander:GetPivot().Position;local found={}
  for _,u in unitsFolder:GetChildren()do
   local d=Constants.Units[u:GetAttribute("RTS_UnitType")]or{}
   if isOwnedByPlayer(player,u)and u:GetAttribute("RTS_CommanderId")==nil and u:GetAttribute("RTS_Garrisoned")~=true and not d.CanBuild and u:GetAttribute("RTS_UnitType")~="Builder"then
    local range=(u:GetPivot().Position-at).Magnitude
    if range<=(Constants.Army.SquadGatherRadius or 40)then found[#found+1]={U=u,R=range}end
   end
  end
  table.sort(found,function(a,b)return a.R<b.R end)
  local list={};for i,f in found do list[i]=f.U end
  if #list==0 then sendInfo(player,"No free troops near your Commander. Bring troops closer, or select them with the Commander and use Add selected to squad.");return end
  local _,message=V9.Army:assign(player,commander,list);sendInfo(player,message);return
 end
 if command=="DetachSquad"then
  for _,u in objects do if isOwnedByPlayer(player,u)then u:SetAttribute("RTS_CommanderId",nil)end end;return
 end
 if command=="SoundHorn"then local _,message=V9.Army:sound(player,objects[1]);sendInfo(player,message);return end
 if command=="OperateHorn"then if objects[1]and target and isOwnedByPlayer(player,objects[1])then V9.enterGarrison(player,objects[1],target)end;return end
 local regroupCommander
 if command=="RegroupSquad"then
  local commander=objects[1]
  if not commander or not isOwnedByPlayer(player,commander)or commander:GetAttribute("RTS_UnitType")~="Commander"then return end
  regroupCommander = commander
  position=commander:GetPivot().Position;command="Move"
 end
 if ({Move=true,Attack=true,AttackMove=true,Stop=true,SetFormation=true,SetStance=true,Follow=true,Patrol=true,QueueMove=true,QueueAttack=true,QueueAttackMove=true,QueueFollow=true,NextMove=true,NextAttack=true,NextAttackMove=true,NextFollow=true})[command]then objects=V9.Army:expand(objects);if V9.Beasts then objects=V9.Beasts:resolve(objects)end end
 if command=="CancelConstruction"then
  if #objects==1 and rateLimit(player,"CancelConstruction",.25)then V9.cancelConstruction(player,objects[1],Constants.Building.RefundOnCancel)end
  return
 end
 if command=="CancelResearch"then
  if #objects==1 and rateLimit(player,"CancelResearch",.25)and V9.cancelResearch then V9.cancelResearch(player,objects[1])end
  return
 end
 if command=="SetRally"or command=="RallyCommander"or command=="ClearRally"or command=="ClearRallyGroup"then return end
 if command=="SetGateMode" then
  if #objects~=1 or not rateLimit(player,"GateMode",0.25) then return end
  if V9.Gates and V9.Gates:setMode(player,objects[1],target) then
   sendInfo(player,"Gate: "..Constants.GateControls.Modes[target].DisplayName..".")
  end
  return
 end

	if command=="Sell"then V9.Selling:sell(player,objects);return end
 local validUnits = {};local seenUnits={}
	for _, unit in ipairs(objects) do
		if typeof(unit) == "Instance"
			and unit:IsA("Model")
			and unit:IsDescendantOf(unitsFolder)
   and unit:GetAttribute("RTS_OutpostGuard")~=true
			and unit:GetAttribute("RTS_ObjectType") == "Unit"
			and unit:GetAttribute("RTS_Garrisoned") ~= true
			and isOwnedByPlayer(player, unit)
   and(unit:GetAttribute("RTS_Health")or 0)>0 then
			if not seenUnits[unit]then seenUnits[unit]=true;table.insert(validUnits,unit)end
		end
	end

 if command=="AssistBuild"then
  if not target or target.Parent~=buildingsFolder or not isOwnedByPlayer(player,target)or target:GetAttribute("RTS_UnderConstruction")~=true then return end
  local assigned=0
  for _,unit in ipairs(validUnits)do if V9.Construction:assist(player,unit,target)then assigned+=1 end end
  sendInfo(player,assigned>0 and("Assigned "..assigned.." Builder(s) to construction.")or"Select a Builder and clear space beside the site.")
  return
 end
 if receipt then receipt.Controlled=#validUnits end
 if command=="ClearQueue"then
  for _,unit in validUnits do V9.OrderQueues[unit]=nil;V9.publishQueuedOrders(unit)end
  V9.OrderReceipts101:reply(receipt,#validUnits>0,#validUnits,#validUnits==0 and"No controllable troops selected."or nil)
  return
 end
 if command == "SetFormation" then
		if typeof(target)~="string" or not Constants.Formations[target] then return end
		for _,unit in ipairs(validUnits) do unit:SetAttribute("RTS_Formation",target) end
		return
	end
	if command == "Stop" then
		for _,unit in ipairs(validUnits) do
   unit:SetAttribute("RTS_DeliberateDefense115",nil);unit:SetAttribute("RTS_DefendAnchor115",nil);unit:SetAttribute("RTS_GuardTarget115",nil);unit:SetAttribute("RTS_AssistAnchor115",nil)
   V9.Construction:cancelQueued(unit);V9.OrderQueues[unit]=nil;if V9.Beasts then V9.Beasts:recall(unit)end;nextToken(unit);manualLockUntil[unit]=os.clock()+2
			local hum=unit:FindFirstChildOfClass("Humanoid");local root=unit.PrimaryPart
			if hum and root then hum:MoveTo(root.Position) end
			unit:SetAttribute("RTS_Busy",false)
   unit:SetAttribute("RTS_NavigationState","Stopped");unit:SetAttribute("RTS_LastMoveSucceeded",nil)
   unit:SetAttribute("RTS_ManualCommand101","Stop")
		end
  V9.OrderReceipts101:reply(receipt,#validUnits>0,#validUnits,#validUnits==0 and"No controllable troops selected."or nil)
		return
	end
	if command == "SetStance" then
		if typeof(target) ~= "string" then return end
		if not Constants.Stances or not Constants.Stances[target] then return end

		for _, unit in ipairs(validUnits) do
   if target=="Hold"then
    V9.OrderQueues[unit]=nil;V9.Construction:cancelQueued(unit);nextToken(unit)
    local hum=unit:FindFirstChildOfClass("Humanoid");if hum then hum:MoveTo(unit:GetPivot().Position)end
    unit:SetAttribute("RTS_Busy",false)
   end
   unit:SetAttribute("RTS_DeliberateDefense115",target=="Hold"or nil)
   unit:SetAttribute("RTS_DefendAnchor115",nil);unit:SetAttribute("RTS_GuardTarget115",nil)
   unit:SetAttribute("RTS_Stance", target)
		end
		return
	end

	if command == "Patrol" then
		if not V9.PositionOnMap(position) or not V9.PositionOnMap(target) then return end

		for _, unit in ipairs(validUnits) do
			V9.OrderQueues[unit] = nil
			local token = nextToken(unit)
			manualLockUntil[unit] = os.clock() + 2
			if V9.Beasts then V9.Beasts:recall(unit)end
   V9.patrolUnit(player, unit, position, target, token)
		end
		return
	end

 local insertNext=string.sub(command,1,4)=="Next"
 local queued=insertNext or string.sub(command,1,5)=="Queue"
 local baseCommand=insertNext and string.sub(command,5)or(queued and string.sub(command,6)or command)
 if not({Move=true,Attack=true,Repair=true,Heal=true,AttackMove=true,Follow=true})[baseCommand]then return end

	if (
		baseCommand == "Move"
			or baseCommand == "Attack"
			or baseCommand == "Repair"
			or baseCommand == "Heal"
			or baseCommand == "AttackMove"
			or baseCommand == "Follow"
		) and #validUnits == 0 then
		sendInfo(player, "Order ignored: no controllable units were received.")
  V9.OrderReceipts101:reply(receipt,false,0,"Order ignored: no controllable units were received.")
		return
	end

 local planned;local accepted=0
 if(baseCommand=="Move"or baseCommand=="AttackMove")and typeof(position)=="Vector3"then
  local originForLeader
  if queued then
   originForLeader = function(leader)
    local queue = V9.OrderQueues[leader]
    if queue and not insertNext then
     for i = #queue, 1, -1 do
      local at = queue[i].Position
      if typeof(at) == "Vector3" then return at end
     end
    end
    local current = leader:GetAttribute("RTS_OrderDestination")
    return typeof(current) == "Vector3" and current or nil
   end
  end
  local preferredPositions = V9.Army:moveRankPositions(validUnits, position, regroupCommander, originForLeader)
  if not queued then
   -- Ignore repeated clicks on the same order before running the expensive formation planner.
   local filtered={}
   for _,unit in validUnits do
    local old=V9.LastManualOrders and V9.LastManualOrders[unit]
    local pending=V9.PendingMoves100 and V9.PendingMoves100[unit]
    local samePending=V9.ManualPlanning121.same(unit,pending,player.UserId,baseCommand,position,tokenValid)
    if not(samePending or V9.sameManual116(unit,old,baseCommand,target)
     and old.Formation==unit:GetAttribute("RTS_Formation")and typeof(old.Anchor)=="Vector3"and(old.Anchor-position).Magnitude<.8)then filtered[#filtered+1]=unit end
   end
   validUnits=filtered;if #validUnits==0 then V9.OrderReceipts101:reply(receipt,true,receipt and receipt.Controlled or 0,nil,true);return end
  end
  local selected={};for _,u in validUnits do selected[u]=true end
  local reserved={}
  for _,other in unitsFolder:GetChildren()do
   if not selected[other]and other:GetAttribute("RTS_TeamId")==validUnits[1]:GetAttribute("RTS_TeamId")and(other:GetAttribute("RTS_Health")or 0)>0 and not other:GetAttribute("RTS_Garrisoned")then
    local at=other:GetAttribute("RTS_OrderDestination")
    if typeof(at)~="Vector3"and not other:GetAttribute("RTS_Busy")then at=getObjectPosition(other)end
    if typeof(at)=="Vector3"then reserved[#reserved+1]={Position=at,Radius=V9.Navigation.Geometry:radius(other)}end
   end
  end
  local details
  if queued then planned,details=V9.FormationPlacement:plan(validUnits,position,formationOffset,{
   ReservedPositions=reserved,PreferredPositions=preferredPositions,
  })
  else
   V9.PendingMoves100=V9.PendingMoves100 or setmetatable({},{__mode="k"})
   local request={Owner=player.UserId,Command=baseCommand,Anchor=position,Tokens={},Formations={}}
   V9.ManualPlanning121.begin(request,validUnits,nextToken,function(unit)
    V9.OrderQueues[unit]=nil;V9.Construction:cancelQueued(unit)
    unit:SetAttribute("RTS_DeliberateDefense115",nil);unit:SetAttribute("RTS_DefendAnchor115",nil);unit:SetAttribute("RTS_GuardTarget115",nil);unit:SetAttribute("RTS_AssistAnchor115",nil)
    V9.PendingMoves100[unit]=request;manualLockUntil[unit]=os.clock()+2
    unit:SetAttribute("RTS_Busy",true);unit:SetAttribute("RTS_NavigationState","Planning")
    unit:SetAttribute("RTS_ManualReceipt101",receipt and receipt.Id);unit:SetAttribute("RTS_ManualCommand101",baseCommand)
   end)
   planned,details=V9.FormationPlacement:plan(validUnits,position,formationOffset,{
    ReservedPositions=reserved,PreferredPositions=preferredPositions,Yield=true,
    Valid=function(unit)return V9.PendingMoves100[unit]==request and V9.CanPlay(player)and tokenValid(unit,request.Tokens[unit])end,
    OnReady=function(unit,at,index)
     if V9.PendingMoves100[unit]==request and V9.issueManualOrder100(player,unit,baseCommand,at,target,false,position,receipt,index,#validUnits,nil,request.Tokens[unit])then accepted+=1 end
    end,
   })
   for _,unit in validUnits do if V9.PendingMoves100[unit]==request then
    V9.PendingMoves100[unit]=nil
    if tokenValid(unit,request.Tokens[unit])then unit:SetAttribute("RTS_Busy",false);unit:SetAttribute("RTS_NavigationState","Blocked");unit:SetAttribute("RTS_MoveFailure","No clear formation space · choose another point")end
   end end
  end
  if details.Failed>0 then sendInfo(player,details.Failed==#validUnits and"Choose clear ground in a pass, on a ramp or on a reachable crest."or("There isn't room for "..details.Failed.." troop(s) here. Choose a wider clearing."))end
  if not queued then
   if accepted>0 then V9.FirstMatch149.mark(player,"FirstOrder")
   else V9.FirstMatch149.mark(player,"Blocked","Order") end
   V9.OrderReceipts101:reply(receipt,accepted>0,accepted,accepted==0 and"Choose clear, reachable ground."or nil)
   return
  end
 end
 for index,unit in validUnits do
  if not unit.Parent or(planned and not planned[index])then continue end
  local destination=planned and planned[index]or(typeof(position)=="Vector3"and(position+formationOffset(index,#validUnits,unit:GetAttribute("RTS_Formation")))or position)
  if typeof(destination)=="Vector3"and not V9.PositionOnMap(destination)then destination=position end
  if V9.issueManualOrder100(player,unit,baseCommand,destination,target,queued,position,receipt,index,#validUnits,insertNext)then accepted+=1 end
 end
 if accepted>0 then V9.FirstMatch149.mark(player,"FirstOrder")
 else V9.FirstMatch149.mark(player,"Blocked","Order") end
 V9.OrderReceipts101:reply(receipt,accepted>0,accepted,accepted==0 and"These troops cannot use that order."or nil)
end)

-- Idle human Repairmen automatically look for nearby damaged friendly buildings.
-- Manual orders always win because manualLockUntil prevents auto-repair for a short period.
task.spawn(function()
	while true do
		task.wait(0.75)
		if matchEnded then continue end

		if not matchEnded then
			for _, player in ipairs(Players:GetPlayers()) do
				for _, repairman in ipairs(unitsFolder:GetChildren()) do
					if repairman:IsA("Model")
						and repairman.Parent
						and(Constants.Units[repairman:GetAttribute("RTS_UnitType")]or{}).CanRepair==true
						and isOwnedByPlayer(player, repairman)
						and repairman:GetAttribute("RTS_Busy") ~= true
						and (manualLockUntil[repairman] or 0) <= os.clock()
      and (repairman:GetAttribute("RTS_RepairRetryAfter")or 0)<=os.clock()
      and(not V9.OrderQueues[repairman]or#V9.OrderQueues[repairman]==0) then

						local rp = getObjectPosition(repairman)
						if rp then
							local bestTarget = nil
							local bestDistance = nil
							local maxRadius = Constants.Units.Repairman.AutoRepairRadius or 28

							-- Player-built structures.
							for _, building in ipairs(buildingsFolder:GetChildren()) do
								if building:IsA("Model")
									and building.Parent
									and isFriendlyToPlayer(player, building)
									and building:GetAttribute("RTS_ObjectType") == "Building"
									and building:GetAttribute("RTS_UnderConstruction") ~= true then

									local hp = tonumber(building:GetAttribute("RTS_Health")) or 0
									local maxHP = tonumber(building:GetAttribute("RTS_MaxHealth")) or 0

									if maxHP > 0 and hp < maxHP then
										local d = attackSurfaceDistance(rp, building)
										if d <= maxRadius and (not bestDistance or d < bestDistance) then
											bestTarget = building
											bestDistance = d
										end
									end
								end
							end

							-- Authored Castles live in the map, not RTSBuildings.
							for _, castle in pairs(slotCastles) do
								if castle
									and castle.Parent
									and isFriendlyToPlayer(player, castle)
									and castle:GetAttribute("RTS_ObjectType") == "Building"
									and castle:GetAttribute("RTS_UnderConstruction") ~= true then

									local hp = tonumber(castle:GetAttribute("RTS_Health")) or 0
									local maxHP = tonumber(castle:GetAttribute("RTS_MaxHealth")) or 0

									if maxHP > 0 and hp < maxHP then
										local d = attackSurfaceDistance(rp, castle)
										if d <= maxRadius and (not bestDistance or d < bestDistance) then
											bestTarget = castle
											bestDistance = d
										end
									end
								end
							end

							if bestTarget then
								local token = nextToken(repairman)
								repairUnit(player, repairman, bestTarget, token)
							end
						end
					end
				end
			end
		end
	end
end)

-- Pending muster work is tied to the recruit's original token, never a delayed override.
V9.Reinforcements=require(script.Parent.RTSReinforcementService104).new({
 Units=unitsFolder,Planner=V9.FormationPlacement,Epoch=function()return V9.RoundEpoch end,NewToken=nextToken,
 Active=function(owner)return not matchEnded and owner and(typeof(owner)~="Instance"or owner.Parent==Players and V9.CanPlay(owner))end,
 Info=function(owner,text)if typeof(owner)=="Instance"and owner:IsA("Player")then sendInfo(owner,text)end end,
 Clear=function(unit,a,b)return V9.Navigation:clearSegment(unit,a,b)end,
 Move=function(owner,unit,at,token,refresh)
  if refresh then return V9.Navigation:move(unit,at,token,nil,refresh,6)end
  return moveUnitAlongPath(owner,unit,at,token)
 end,
})
task.spawn(function()
 while true do task.wait(.2);if not matchEnded then V9.Reinforcements:step()end end
end)

-- =========================================================
-- V9 SUPPORT BUILDINGS / MEDICAL / GATES
-- =========================================================

task.spawn(function()
	while true do
		task.wait(0.75)

		if not matchEnded then
			for _, player in ipairs(Players:GetPlayers()) do
				for _, surgeon in ipairs(unitsFolder:GetChildren()) do
					if surgeon:IsA("Model")
						and surgeon.Parent
						and surgeon:GetAttribute("RTS_UnitType") == "Surgeon"
						and surgeon:GetAttribute("RTS_Garrisoned") ~= true
						and isOwnedByPlayer(player, surgeon)
						and surgeon:GetAttribute("RTS_Busy") ~= true
						and (manualLockUntil[surgeon] or 0) <= os.clock() then

						local def = Constants.Units.Surgeon
						local pos = getObjectPosition(surgeon)
						local best, bestDistance

						if pos then
							for _, target in ipairs(unitsFolder:GetChildren()) do
								if target:IsA("Model")
									and target ~= surgeon
									and target.Parent
									and target:GetAttribute("RTS_Garrisoned") ~= true
									and isFriendlyToPlayer(player, target) then

									local hp = tonumber(target:GetAttribute("RTS_Health")) or 0
									local maxHP = tonumber(target:GetAttribute("RTS_MaxHealth")) or 0
									local tp = getObjectPosition(target)
									local d = tp and distanceXZ(pos, tp)

									if maxHP > 0
										and hp < maxHP
										and d
										and d <= (def.AutoHealRadius or 20)
										and (not bestDistance or d < bestDistance) then
										best = target
										bestDistance = d
									end
								end
							end
						end

						if best then
							local token = nextToken(surgeon)
							V9.healUnit(player, surgeon, best, token)
						end
					end
				end
			end
		end
	end
end)

-- Hospitals heal garrisoned wounded units and release them at full health.
task.spawn(function()
	while true do
		task.wait(0.25)
		if matchEnded then continue end

		for building, set in pairs(V9.GarrisonUnitsByBuilding) do
			if building
				and building.Parent
				and building:GetAttribute("RTS_BuildingType") == "Hospital" then

				local def = Constants.Buildings.Hospital
				local release = {}
				local hospitalPos = getObjectPosition(building)
				local contested = false

				if hospitalPos then
					for _, enemy in ipairs(unitsFolder:GetChildren()) do
						if enemy:IsA("Model")
							and enemy.Parent
							and enemy:GetAttribute("RTS_Garrisoned") ~= true
							and isEnemy(building, enemy) then

							local enemyPos = getObjectPosition(enemy)
							if enemyPos and (enemyPos-hospitalPos).Magnitude <= 24 then
								contested = true
								break
							end
						end
					end
				end

				building:SetAttribute("RTS_HospitalContested", contested)

				for unit in pairs(set) do
					if unit
						and unit.Parent
						and unit:GetAttribute("RTS_Garrisoned") == true then

						local hp = tonumber(unit:GetAttribute("RTS_Health")) or 0
						local maxHP = tonumber(unit:GetAttribute("RTS_MaxHealth")) or 0

						if not contested and maxHP > 0 and hp < maxHP then
							local newHP = math.min(maxHP, hp + (def.HealPerSecond or 16) * 0.25)
							unit:SetAttribute("RTS_Health", newHP)

							local humanoid = unit:FindFirstChildOfClass("Humanoid")
							if humanoid then humanoid.Health = newHP end
						end

						if maxHP > 0
							and (tonumber(unit:GetAttribute("RTS_Health")) or 0)
							>= maxHP * (def.AutoReleaseHealthFraction or 1) then
							table.insert(release, unit)
						end
					end
				end

				for _, unit in ipairs(release) do
					V9.Garrisons:exit(unit,nil,false,true)
				end
			end
		end
	end
end)

-- Wells give slow out-of-combat healing.
task.spawn(function()
	while true do
		task.wait(0.5)
		if matchEnded then continue end
        local healedThisTick={}

		for _, well in ipairs(buildingsFolder:GetChildren()) do
			if well:IsA("Model")
				and well.Parent
				and well:GetAttribute("RTS_BuildingType") == "Well"
				and well:GetAttribute("RTS_UnderConstruction") ~= true then

				local def = Constants.Buildings.Well
				local pos = getObjectPosition(well)

				if pos then
					for _, unit in ipairs(unitsFolder:GetChildren()) do
						if unit:IsA("Model")
							and unit.Parent
							and unit:GetAttribute("RTS_Garrisoned") ~= true
							and getTeamId(unit) == getTeamId(well) then

							local up = getObjectPosition(unit)
							local hp = tonumber(unit:GetAttribute("RTS_Health")) or 0
							local maxHP = tonumber(unit:GetAttribute("RTS_MaxHealth")) or 0
							local damagedAt = tonumber(unit:GetAttribute("RTS_LastDamagedAt")) or 0

							if not healedThisTick[unit] and up
								and maxHP > 0
								and hp < maxHP
								and V9.RangeRules.distance(up,pos) <= (def.HealingRadius or 24)
        and lineOfSight(well,unit,pos+Vector3.new(0,3,0),up)
								and os.clock() - damagedAt >= (def.CombatLockSeconds or 5) then

								healedThisTick[unit]=true
								local newHP = math.min(maxHP, hp + (def.HealingPerSecond or 3) * 0.5)
								unit:SetAttribute("RTS_Health", newHP)

								local humanoid = unit:FindFirstChildOfClass("Humanoid")
								if humanoid then humanoid.Health = newHP end
							end
						end
					end
				end
			end
		end
	end
end)

-- Gate controls share one authoritative policy for units and player avatars.
V9.Gates=require(script.Parent.RTSGateService).new({
 Buildings=buildingsFolder,Units=unitsFolder,Players=Players,
 Config=Constants.Buildings.Gatehouse,Modes=Constants.GateControls.Modes,
 Position=getObjectPosition,Team=getTeamId,
 PlayerTeam=function(player)return ensurePlayerState(player).TeamId end,
 CanPlay=function(player)return V9.CanPlay(player)end,
 Playing=function()return not matchEnded and V9.Match and V9.Match.Phase=="Playing"end,
})
task.spawn(function()
 while true do task.wait(0.2);V9.Gates:step()end
end)

function V9.autoStanceAttack(unit, target, owner)
	local stance = unit:GetAttribute("RTS_Stance")
		or (Constants.Stances and Constants.Stances.Default)
		or "Defensive"

	local origin = unit:GetAttribute("RTS_DefendAnchor115")or getObjectPosition(unit)
	local token = nextToken(unit)
 local d=Constants.Units[unit:GetAttribute("RTS_UnitType")]or{}
 local mult=(Constants.Stances.Defensive and Constants.Stances.Defensive.ChaseMultiplier)or .65
 local policy=stance=="Defensive"and origin and{Anchor=origin,Leash=math.max(6,(d.AggroRange or 18)*mult)}or nil
 attackUnit(owner,unit,target,token,policy)

	if stance == "Defensive" and origin then
		task.spawn(function()
			while unit.Parent
				and tokenValid(unit, token)
				and unit:GetAttribute("RTS_Busy") == true do
				task.wait(0.12)
			end

			if unit.Parent
				and tokenValid(unit, token)
				and (manualLockUntil[unit] or 0) <= os.clock() then
				moveUnitAlongPath(owner, unit, origin, token, 2.5)
			end
		end)
	end
end

-- =========================================================
-- AUTOMATIC DEFENSE + IDLE UNIT AGGRO
-- =========================================================

local function nearestEnemyUnit(source, range, accept, priority)
 local origin=getObjectPosition(source);if not origin then return nil end
 local nearest,nearestD,bestPriority
 local owner=V9.ownerPlayerForObject(source)
 for _,unit in V9.Spatial:query(origin,range,"Unit")do
  if unit:IsA("Model")and unit:GetAttribute("RTS_ObjectType")=="Unit"and unit:GetAttribute("RTS_Garrisoned")~=true
   and(unit:GetAttribute("RTS_Health")or 0)>0 and isEnemy(source,unit)then
   local unitDef=Constants.Units[source:GetAttribute("RTS_UnitType")]
   local sd=unitDef or Constants.Buildings[source:GetAttribute("RTS_BuildingType")]or Constants.Castle
   if unitDef then if not validAttackTarget(unitDef,unit)then continue end
   elseif not require(RTS.RTSExpansionDefinitions).canTarget(sd,unit)then continue end
   local d=V9.RangeRules.distance(source,unit)
   local rank=priority and priority(unit) or 0
   if d<=range and(not nearestD or rank>bestPriority or rank==bestPriority and d<nearestD)and(not owner or V9.canOwnerSee(owner,unit))
    and(not accept or accept(unit))then nearest,nearestD,bestPriority=unit,d,rank end
  end
 end
 return nearest
end

function V9.defenseStats(b)
 local kind=b:GetAttribute("RTS_BuildingType");local def=kind=="Castle"and Constants.Castle or Constants.Buildings[kind]
 if not def then return nil end
 local owner=V9.ownerPlayerForObject(b)
 local multiplier=V9.Kings:modifier(b,"Damage")
 if kind~="WizardTower"then multiplier*=V9.effect(owner,"TowerDamage",1)end
 multiplier*=b:GetAttribute("RTS_CampShare")or 1
 local damage=((def.Damage or 0)+(b:GetAttribute("RTS_ExtraDamage")or 0))*multiplier
 local siegeDamage=def.SiegeDamage and def.SiegeDamage*multiplier
 if siegeDamage then b:SetAttribute("RTS_EffectiveSiegeDamage185",siegeDamage)end
 local cooldown=(def.AttackCooldown or 1)/(siegeDamage and 1 or V9.effect(owner,"TowerFireRate",1))
 if kind=="Keep"or kind=="Castle"then cooldown/=1+math.min(.2,V9.garrisonCount(b)*(def.AttackSpeedBonusPerGarrison or .04))end
 local range=def.AttackRange or 0
 b:SetAttribute("RTS_EffectiveProductionSpeed",owner and V9.productionSpeedMultiplier(owner,b)or 1);b:SetAttribute("RTS_EffectiveDamage",damage);b:SetAttribute("RTS_EffectiveCooldown",cooldown);b:SetAttribute("RTS_EffectiveRange",range)
 if def.AttackRange or kind=="Watchtower"or kind=="WallTower"or kind=="LinkedWall"then
  local base=kind=="LinkedWall"and Constants.Buildings.WallTower.WallMaxHealth or def.MaxHealth
  for i=1,(b:GetAttribute("RTS_Level")or 1)-1 do local row=Constants.BuildingLevels[kind]and Constants.BuildingLevels[kind][i];if row then base+=(row.HP or 0)end end
  if kind=="Keep"and V9.hasUpgrade(owner,"KeepMuster2")then base+=Constants.Buildings.Keep.MusterHealthBonus or 500 end
  base*=b:GetAttribute("RTS_CampShare")or 1
  local max=math.floor(base*(kind=="WizardTower"and 1 or V9.effect(owner,"DefenseHealth",1)));local old=b:GetAttribute("RTS_MaxHealth")or max
  if max~=old then local hp=b:GetAttribute("RTS_Health")or old;b:SetAttribute("RTS_MaxHealth",max);b:SetAttribute("RTS_Health",hp/math.max(1,old)*max)end
 end
 return {Damage=damage,SiegeDamage=siegeDamage,Cooldown=cooldown,Range=range}
end
local function siegePriority(unit)return targetCombatClass(unit)=="Siege"and 1 or 0 end
local defenseLastShot = setmetatable({}, { __mode = "k" })
task.spawn(function()
	while true do
		task.wait(0.2)
		if matchEnded then continue end
		local now = os.clock()
		-- Armed defenses
		for _, b in ipairs(buildingsFolder:GetChildren()) do
			local buildingType = b:IsA("Model") and b:GetAttribute("RTS_BuildingType") or nil
   local stats101
   if buildingType and b:GetAttribute("RTS_UnderConstruction")~=true then stats101=V9.defenseStats(b)end
			if b:IsA("Model")
				and b:GetAttribute("RTS_UnderConstruction") ~= true
				and (
					buildingType == "WallTower"
						or buildingType == "Keep"
      or buildingType=="Outpost"or buildingType=="WizardTower"or buildingType=="SkywardTower"or buildingType=="IronboltTower"or buildingType=="SentryTower"or buildingType=="CoastalBattery"
				) then

				local def = Constants.Buildings[buildingType]
                local effective=stats101
                local cooldown=effective and effective.Cooldown or 1

				if def and def.AttackRange and now - (defenseLastShot[b] or 0) >= cooldown then
     local ironbolt=buildingType=="IronboltTower"
     local origin=not ironbolt and projectileOrigin(b)
     local function clearShot(enemy)
      local shotOrigin=ironbolt and projectileOrigin(b,enemy)or origin
      return shotOrigin and lineOfSight(b,enemy,shotOrigin,targetPoint(enemy,shotOrigin))
     end
     local requireClear=ironbolt or buildingType=="Outpost"or buildingType=="SentryTower"or buildingType=="CoastalBattery"
     local target=nearestEnemyUnit(b,effective.Range,requireClear and clearShot or nil,ironbolt and siegePriority or nil)
     if target and (requireClear or clearShot(target))then
      defenseLastShot[b]=now
      local amount=ironbolt and siegePriority(target)==1 and effective.SiegeDamage or effective.Damage
      fireProjectile(b,target,amount,def.ProjectileSpeed)
     end
				end
			end
		end
		-- Castles use the same authoritative targeting and projectile path, including aircraft.
		for _, castle in pairs(V9.SandboxRun and {} or slotCastles) do -- pass 211: castles hold fire in the sandbox
			local effective=castle and castle.Parent and V9.defenseStats(castle)
			if effective and now - (defenseLastShot[castle] or 0) >= effective.Cooldown then
				local target = nearestEnemyUnit(castle, effective.Range)
				if target then
					local o, t = projectileOrigin(castle), targetPoint(target)
					if o and t and lineOfSight(castle, target, o, t) then
						defenseLastShot[castle] = now
						fireProjectile(castle, target, effective.Damage, Constants.Castle.ProjectileSpeed, Color3.fromRGB(135, 90, 50))
					end
				end
			end
		end
	end
end)

-- War Wagons: passengers ride along (hidden, kept at the wagon) and step out when it is destroyed.
task.spawn(function()
	while true do
		task.wait(0.25)
		for wagon, riders in pairs(V9.GarrisonUnitsByBuilding) do
			if wagon:GetAttribute("RTS_ObjectType") == "Unit" and next(riders) then
				if not wagon.Parent or (wagon:GetAttribute("RTS_Health") or 0) <= 0 then
					V9.releaseGarrisonFromBuilding(wagon, true)
				else
					local at = CFrame.new(wagon:GetPivot().Position + Vector3.new(0, 3, 0))
					for rider in pairs(riders) do if rider.Parent then rider:PivotTo(at) end end
				end
			end
		end
	end
end)

-- Idle combat troops acquire visible, eligible enemies promptly; deliberate orders retain priority.
task.spawn(function()
	while true do
		task.wait(0.25)
		if matchEnded then continue end
		for _, unit in ipairs(unitsFolder:GetChildren()) do
			if unit:IsA("Model") and unit.Parent and unit:GetAttribute("RTS_OutpostGuard")~=true and unit:GetAttribute("RTS_Busy") ~= true
				and not (V9.Marching[unit] and tokenValid(unit, V9.Marching[unit]))
				and (manualLockUntil[unit] or 0)-1.65 <= os.clock()
    and(not V9.OrderQueues[unit]or #V9.OrderQueues[unit]==0)and(not V9.PendingMoves100 or not V9.PendingMoves100[unit])then
				local unitType = unit:GetAttribute("RTS_UnitType")
				local def = Constants.Units[unitType]

				if def
					and unit:GetAttribute("RTS_Garrisoned") ~= true
					and def.CanAttackUnits~=false
					and (def.AggroRange or 0) > 0
					and (def.AttackDamage or 0) > 0
					and (not def.WagonCapacity or V9.garrisonCount(unit) > 0) then -- an empty War Wagon has nothing to shoot with

					local stance = unit:GetAttribute("RTS_Stance")
						or (Constants.Stances and Constants.Stances.Default)
						or "Defensive"

					local stanceDef = Constants.Stances and Constants.Stances[stance]
					local chaseMultiplier = stanceDef and stanceDef.ChaseMultiplier or 1
					local range = (def.AggroRange or 0) * chaseMultiplier

					if stance == "Hold" then
						range = V9.attackRangeForUnit(unit, def)
					end

					if range>0 then
      local target
      local prefersClearShot=def.Ranged and def.CombatClass~="Siege" and not unit:GetAttribute("RTS_MovementLayer")
      if prefersClearShot then
       local origin=projectileOrigin(unit)
       if origin then
        target=nearestEnemyUnit(unit,V9.attackRangeForUnit(unit,def),function(enemy)
         return lineOfSight(unit,enemy,origin,targetPoint(enemy,origin))
        end)
       end
      end
      -- pass 233: after giving up on a blocked shot, stand still a moment instead of trying the same enemy again
      if not target and (stance~="Hold" or not prefersClearShot) and os.clock()>=(unit:GetAttribute("RTS_NoShotUntil")or 0) then target=nearestEnemyUnit(unit,range)end

						if target and validAttackTarget(def, target) then
							local owner = V9.ownerPlayerForObject(unit)
							V9.autoStanceAttack(unit, target, owner)
						end
					end
				end
			end
		end
	end
end)

-- =========================================================
-- VICTORY CONDITION
-- =========================================================

local function liveCastleCount(teamId)
	local count = 0
	for slot = 1, requiredSlots do
		if modeInfo.Teams[slot] == teamId then
			local castle = slotCastles[slot]
			if castle and castle.Parent and (tonumber(castle:GetAttribute("RTS_Health")) or 0) > 0 then count += 1 end
		end
	end
	return count
end

local function checkVictory()
	if matchEnded or not castleEverDestroyed then return end
	local standing, winner = 0, nil
	local seen = {}
	for slot = 1, requiredSlots do
		local team = modeInfo.Teams[slot]
		if team and not seen[team] then
			seen[team] = true
			if liveCastleCount(team) > 0 then standing += 1; winner = team end
		end
	end
	if standing ~= 1 then return end
	if V9.Match then V9.Match:finish(winner, modeInfo.FreeForAll and "Last castle standing." or "All enemy castles destroyed.") end
end

-- Castle destruction listeners are rebound for each loaded match map.

-- =========================================================
-- STARTING KINGS + STRATEGIC SINGLEPLAYER AI
-- =========================================================

local AI = {Brains={}}
V9.AIControllers={}

-- One closure owns one bot. Yielding build/movement jobs never share another bot\'s state.
function AI.createBrain(botSlot)
 local AI={}
	local singleplayerStarted = false
	local aiController = {
		UserId = (Constants.SingleplayerAI.OwnerUserId or -900001)-(botSlot or 0),
		Name = "Bot P"..tostring(botSlot or 0),
  DisplayName="Bot P"..tostring(botSlot or 0),
		Parent = nil,
	}


	local aiBrain = {
		StartedAt = 0,
		Slot = 0,
		TeamId = 0,
		HumanPlayer = nil,
		BuildBusy = false,
		TrainingBuildings = setmetatable({}, { __mode = "k" }),
		LastBuildDecision = 0,
		LastTrainDecision = 0,
		LastCommand = 0,
		LastEconomy = 0,
		AttackWave = 0,
		BuildSerial = 0,
	}
 -- pass 210: a scripted side (a siege's attackers) borrows this brain's vision without starting its strategy loop
 function AI.bindTeam(slot,team,human)aiBrain.Slot=slot;aiBrain.TeamId=team;aiBrain.HumanPlayer=human end
 -- pass 209: this bot's difficulty. In a boss chapter only the enemy bots are the Boss; allies play at Hard.
 function AI.level()
  local id=V9.Difficulty or"Normal"
  if id=="Boss"and aiBrain.Ally then id="Hard"end
  -- pass 216: a player's first matches face a rookie bot that attacks sooner with a smaller wave (RTSBalance214)
  local rookie=Constants.SingleplayerAI.Rookie and Constants.SingleplayerAI.Rookie[id]
  local human=aiBrain.HumanPlayer
  local played=human and human.Parent and human:GetAttribute("RTS_Matches")
  if rookie and typeof(played)=="number"and played<(Constants.SingleplayerAI.RookieMatches or 0)then return rookie end
  return Constants.SingleplayerAI.Difficulties[id]or Constants.SingleplayerAI.Difficulties.Normal
 end

	function AI.hasOwnedUnitType(ownerUserId, unitType)
		for _, unit in ipairs(unitsFolder:GetChildren()) do
			if unit:IsA("Model")
				and unit:GetAttribute("RTS_ObjectType") == "Unit"
				and unit:GetAttribute("RTS_UnitType") == unitType
				and tonumber(unit:GetAttribute("RTS_OwnerUserId")) == ownerUserId
				and (tonumber(unit:GetAttribute("RTS_Health")) or 0) > 0 then
				return true
			end
		end
		return false
	end

	function AI.spawnCFForSlot(slot, lateralOffset)
		local spawn = slotSpawns[slot]
		if spawn and spawn.Parent then
			return spawn.CFrame * CFrame.new(lateralOffset or 0, 2.5, -5)
		end

		local castle = slotCastles[slot]
		local pos = castle and getObjectPosition(castle)
		if pos then
			return CFrame.new(pos + Vector3.new(lateralOffset or 0, 3, -12))
		end

		return CFrame.new(0, 3, 0)
	end

	function AI.ensureStartingKing(player)
		local state = ensurePlayerState(player)
		if state.PlayerSlot <= 0 then return nil end
		if AI.hasOwnedUnitType(player.UserId, "King") then return nil end

		local king = createUnit(player, "King", AI.spawnCFForSlot(state.PlayerSlot, 0))
		if king then
			king:SetAttribute("RTS_IsUniqueKing", true)
			print(string.format("[RTS KING] Spawned King for %s (P%d)", player.Name, state.PlayerSlot))
		end
		return king
	end

	function AI.findOpponentSlotForPlayer(player)
		local state = ensurePlayerState(player)
		if state.TeamId <= 0 then return nil end

		for slot = 1, 6 do
			local castle = slotCastles[slot]
			if castle and castle.Parent then
				local castleTeam = tonumber(castle:GetAttribute("RTS_TeamId"))
				if castleTeam and castleTeam > 0 and castleTeam ~= state.TeamId then
					return slot
				end
			end
		end

		for slot = 1, 6 do
			local castle = slotCastles[slot]
			local teamForSlot = modeInfo and modeInfo.Teams and modeInfo.Teams[slot]
			if castle and castle.Parent and teamForSlot and teamForSlot ~= state.TeamId then
				return slot
			end
		end

		local obviousOpponent = state.PlayerSlot == 1 and 2 or 1
		if slotCastles[obviousOpponent] and slotCastles[obviousOpponent].Parent then
			return obviousOpponent
		end

		return nil
	end


	function AI.configureAICastle(slot, teamId)
		local castle = slotCastles[slot]
		if not castle or not castle.Parent then return false end

		castle:SetAttribute("RTS_OwnerUserId", aiController.UserId)
		castle:SetAttribute("RTS_PlayerSlot", slot)
		castle:SetAttribute("RTS_TeamId", teamId)
		castle:SetAttribute("RTS_Team", "Team" .. teamId)
		castle:SetAttribute("RTS_AIControlled", true)
		castle:SetAttribute("RTS_CampShare", V9.Newcomer and V9.Newcomer.CastleShare or nil) -- applied with the other defense stats

		for _, d in ipairs(castle:GetDescendants()) do
			if d:IsA("BasePart") then d.CanQuery = true end
		end
		ensureBuildingClickTarget(castle, Vector3.new(2, 2, 2))
		return true
	end

	function AI.aiUnits(filterType)
		local result = {}
		for _, unit in ipairs(unitsFolder:GetChildren()) do
			if unit:IsA("Model")
				and unit.Parent
				and tonumber(unit:GetAttribute("RTS_OwnerUserId")) == aiController.UserId
    and unit:GetAttribute("RTS_OutpostGuard")~=true
				and unit:GetAttribute("RTS_ObjectType") == "Unit"
				and (tonumber(unit:GetAttribute("RTS_Health")) or 0) > 0 then

				local unitType = unit:GetAttribute("RTS_UnitType")
				local include = filterType == nil
					or filterType == "All"
					or (filterType == "Combat"
						and unit:GetAttribute("RTS_Garrisoned") ~= true
						and unit:GetAttribute("RTS_MovementLayer") ~= "Sea"
						and unitType ~= "Builder"
						and unitType ~= "Repairman"
						and unitType ~= "Surgeon"
      and unitType~="Thief"and unitType~="Hornbearer"and unitType~="WarHound"
						and unitType ~= "King")
					or (filterType == "Builder" and unitType == "Builder")
					or (filterType == "Repairman" and unitType == "Repairman")
					or (filterType == "King" and unitType == "King")
					or filterType == unitType

				if include then table.insert(result, unit) end
			end
		end
		return result
	end

	function AI.aiBuildings(buildingType, completedOnly)
		local result = {}
		for _, building in ipairs(buildingsFolder:GetChildren()) do
			if building:IsA("Model")
				and building.Parent
				and tonumber(building:GetAttribute("RTS_OwnerUserId")) == aiController.UserId
				and (not buildingType or building:GetAttribute("RTS_BuildingType") == buildingType)
				and (not completedOnly or building:GetAttribute("RTS_UnderConstruction") ~= true) then
				table.insert(result, building)
			end
		end
		return result
	end

	function AI.aiCountBuilding(buildingType)
		return #AI.aiBuildings(buildingType, false)
	end

	function AI.aiCompletedBuilding(buildingType)
		return #AI.aiBuildings(buildingType, true)
	end

	function AI.aiCastle()
		local castle = slotCastles[aiBrain.Slot]
		if castle and castle.Parent then return castle end
		return nil
	end

	function AI.aiKing()
		local kings = AI.aiUnits("King")
		return kings[1]
	end

	function AI.nearestObject(origin, list)
		local best, bestDistance
		for _, object in ipairs(list) do
			if object and object.Parent then
				local pos = getObjectPosition(object)
				if pos then
					local distance = (origin - pos).Magnitude
					if not bestDistance or distance < bestDistance then
						best = object
						bestDistance = distance
					end
				end
			end
		end
		return best, bestDistance
	end

	function AI.canSee(target)
        local pos=getObjectPosition(target);if not pos then return false end
        if require(RTS.RTSTerritory).contains(map,aiBrain.TeamId,pos)then return true end
        local extra=target:GetAttribute("RTS_VisibilityRadius") or 0
        for _,source in ipairs(V9.Spatial:query(pos,160))do
         if source.Parent and getTeamId(source)==aiBrain.TeamId
          and source:GetAttribute("RTS_Garrisoned")~=true and source:GetAttribute("RTS_UnderConstruction")~=true then
          local sp=getObjectPosition(source);local radius=(source:GetAttribute("RTS_VisionRadius") or 35)+extra
          if sp and distanceXZ(sp,pos)<=radius and require(RTS.RTSTerrainRules).clearSight(map,sp,pos)then return true end
         end
        end
        return false
    end


	function AI.aiEnemyUnits()
		local result = {}
		for _, unit in ipairs(unitsFolder:GetChildren()) do
			if unit:IsA("Model") and unit.Parent
				and unit:GetAttribute("RTS_ObjectType") == "Unit"
				and getTeamId(unit) > 0
				and getTeamId(unit) ~= aiBrain.TeamId
				and (tonumber(unit:GetAttribute("RTS_Health")) or 0) > 0 and AI.canSee(unit) then
				table.insert(result, unit)
			end
		end
		return result
	end

	function AI.aiEnemyBuildings()
		local result = {}

		-- Authored enemy Castles live in the map rather than RTSBuildings.
		for slot, castle in pairs(slotCastles) do
			if castle and castle.Parent
				and getTeamId(castle) > 0
				and getTeamId(castle) ~= aiBrain.TeamId
				and (tonumber(castle:GetAttribute("RTS_Health")) or 0) > 0 then
				table.insert(result, castle)
			end
		end

		for _, building in ipairs(buildingsFolder:GetChildren()) do
			if building:IsA("Model") and building.Parent
				and building:GetAttribute("RTS_ObjectType") == "Building"
				and getTeamId(building) > 0
				and getTeamId(building) ~= aiBrain.TeamId
				and (tonumber(building:GetAttribute("RTS_Health")) or 0) > 0 then
				table.insert(result, building)
			end
		end

		return result
	end

	function AI.aiGroundPoint(x, z, fallbackY)
		-- Use authored support so a tree canopy cannot become the proposed build height.
		local hit = require(RTS.RTSBuildSurface).sample(map, Vector3.new(x, fallbackY or 0, z), {Rise=96, Drop=170})
		return hit and hit.Position
	end

	function AI.aiChooseBuilder()
		local builders = AI.aiUnits("Builder")
		local castle = AI.aiCastle()
		local castlePos = castle and getObjectPosition(castle)

		local best, bestScore
		for _, builder in ipairs(builders) do
			if builder:GetAttribute("RTS_AIConstructionOrder") ~= true then
				local pos = getObjectPosition(builder)
				if pos then
					local score = castlePos and (pos - castlePos).Magnitude or 0
					if not bestScore or score < bestScore then
						best = builder
						bestScore = score
					end
				end
			end
		end
		return best
	end

	function AI.aiFindEmptyFarmSpot()
		if not farmSpots or not farmSpots.Parent then return nil end
		local castle = AI.aiCastle()
		local castlePos = castle and getObjectPosition(castle)
		if not castlePos then return nil end
		-- pass 193: the opening farm is the contested central plot (the King escorts the Builder there)
		local claim = aiBrain.CentreClaim
		if claim and not claim.Done then
			claim.Tries = (claim.Tries or 0) + 1
			if claim.Spot.Parent and V9.FarmOccupancy[claim.Spot] ~= true and V9.plotBurnt(claim.Spot) <= 0 and claim.Tries <= 8 then return claim.Spot end
			claim.Done = true
		end

		local candidates = {}
		for _, spot in ipairs(farmSpots:GetChildren()) do
			if spot:IsA("BasePart") and V9.FarmOccupancy[spot] ~= true and V9.plotBurnt(spot) <= 0 then
				local distance = (Vector3.new(spot.Position.X, 0, spot.Position.Z) - Vector3.new(castlePos.X, 0, castlePos.Z)).Magnitude
				table.insert(candidates, { Spot = spot, Distance = distance })
			end
		end
		table.sort(candidates, function(a,b) return a.Distance < b.Distance end)
		return candidates[1] and candidates[1].Spot or nil
	end

	function AI.aiFindBuildCF(buildingType, builder)
		local def = Constants.Buildings[buildingType]
		local castle = AI.aiCastle()
		local castlePos = castle and getObjectPosition(castle)
		if not def or not castlePos then return nil end
  if def.NavalOnly then
   if map:GetAttribute("RTS_NavalEnabled")~=true then return nil end
   local candidates={}
   local rules=require(RTS.RTSNavalRules)
   local waterClass=rules.dockWater(buildingType,true)
   local waters={}
   for _,water in map:GetDescendants() do
    if water:IsA("BasePart") and water:GetAttribute("RTS_MapObjectType")=="Water" and rules.matchesDockWater(rules.classify(water),waterClass) then
     waters[#waters+1]=water
    end
   end
   table.sort(waters,function(a,b)return distanceXZ(a.Position,castlePos)<distanceXZ(b.Position,castlePos)end)
   for i=1,math.min(18,#waters)do local w=waters[i];local reach=math.max(def.Size.X,def.Size.Z)/2+5
    for _,offset in {Vector3.new(w.Size.X/2+reach,0,0),Vector3.new(-w.Size.X/2-reach,0,0),Vector3.new(0,0,w.Size.Z/2+reach),Vector3.new(0,0,-w.Size.Z/2-reach)}do
     local at=w.Position+offset;candidates[#candidates+1]={Position=Vector3.new(at.X,castlePos.Y,at.Z)}
    end
   end
   table.sort(candidates,function(a,b)return distanceXZ(a.Position,castlePos)<distanceXZ(b.Position,castlePos)end)
   for _,site in candidates do
    for _,offset in {Vector3.zero,Vector3.new(0,0,10),Vector3.new(0,0,-10)}do
     local cf=require(RTS.RTSBuildSurface).resolve(map,CFrame.new(site.Position+offset),def.Size)
     if cf and areaIsClear(cf,def.Size,builder,buildingType)and V9.Expansion:canBuild(buildingType,cf)then return cf end
    end
   end
   return nil
  end

		aiBrain.BuildSerial += 1
		local baseAngle = (aiBrain.BuildSerial * 57) % 360
		local enemyCastle = aiBrain.HumanPlayer and slotCastles[ensurePlayerState(aiBrain.HumanPlayer).PlayerSlot]
		local enemyPos = enemyCastle and getObjectPosition(enemyCastle)

		-- Defensive towers are deliberately placed toward the enemy approach.
		-- Shooting towers stand in a line across the enemy approach; Wall Towers a bit further out so they link into a wall.
		local frontDistance = ({Watchtower=25,SentryTower=24,IronboltTower=20,WallTower=34})[buildingType]
  -- pass 230: towers and walls guard the choke point from just behind its mouth; traps go in the narrow part itself
  local choke=aiBrain.Choke
  if choke and(frontDistance or def.Trap)then
   local f=choke.Facing;local right=Vector3.new(-f.Z,0,f.X)
   local spots=def.Trap and{{0,0},{0,4},{0,-4},{-5,2},{-5,-2},{5,0}}or{{-8,9},{-8,-9},{-12,13},{-12,-13},{-16,5},{-16,-5},{-20,12},{-20,-12}}
   local base=def.Trap and choke.Point or choke.Anchor
   for _,o in spots do
    local raw=base+f*o[1]+right*o[2]
    local ground=AI.aiGroundPoint(raw.X,raw.Z,base.Y)
    local taken=false -- flat traps don't block each other's footprint: spread them across the choke
    if ground and def.Trap then for _,b in AI.aiBuildings(buildingType)do local bp=getObjectPosition(b);if bp and distanceXZ(bp,ground)<3.5 then taken=true;break end end end
    if ground and not taken and math.abs(ground.Y-base.Y)<=6 and not pointInsideWater(ground)and areaIsClear(CFrame.new(ground),def.Size,builder,buildingType)then return CFrame.new(ground)end
   end
  end
  -- pass 234: the patrol tower, a second barracks and range, the Hospital and the Keep stand just behind the front line
  if choke and AI.fortTier()>=2 and(buildingType=="Outpost"or buildingType=="Hospital"or buildingType=="Keep"
   or(buildingType=="Barracks"or buildingType=="ArcheryRange")and AI.aiCountBuilding(buildingType)>=1)then
   local f=choke.Facing;local right=Vector3.new(-f.Z,0,f.X)
   for _,o in {{-36,18},{-36,-18},{-48,20},{-48,-20},{-44,32},{-44,-32},{-60,18},{-60,-18},{-62,34},{-62,-34}}do
    local raw=choke.Anchor+f*o[1]+right*o[2]
    local ground=AI.aiGroundPoint(raw.X,raw.Z,choke.Anchor.Y)
    if ground and math.abs(ground.Y-choke.Anchor.Y)<=8 and not pointInsideWater(ground)and areaIsClear(CFrame.new(ground),def.Size,builder,buildingType)then return CFrame.new(ground)end
   end
  end
		if frontDistance and enemyPos then
			local direction = Vector3.new(enemyPos.X - castlePos.X, 0, enemyPos.Z - castlePos.Z)
			if direction.Magnitude > 1 then
				direction = direction.Unit
				for _, lateral in ipairs({0, 12, -12, 24, -24, 36, -36}) do
					local right = Vector3.new(-direction.Z, 0, direction.X)
					local raw = castlePos + direction * frontDistance + right * lateral
					local ground = AI.aiGroundPoint(raw.X, raw.Z, castlePos.Y)
					if not ground then continue end
					local cf = CFrame.new(ground)
					if not pointInsideWater(ground) and areaIsClear(cf, def.Size, builder, buildingType) then
						return cf
					end
				end
			end
		end

		-- General base layout: search concentric rings around the Castle.
		for _, radius in ipairs({22, 30, 38, 46, 54, 64, 76, 90, 105}) do -- pass 190: wider rings so larger buildings fit on cramped maps
			for step = 0, 15 do
				local angle = math.rad(baseAngle + step * 22.5)
				local raw = castlePos + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
				local ground = AI.aiGroundPoint(raw.X, raw.Z, castlePos.Y)
				if not ground then continue end
				local cf = CFrame.new(ground) -- AI uses the same continuous placement as players.
				if not pointInsideWater(cf.Position) and areaIsClear(cf, def.Size, builder, buildingType) then
					return cf
				end
			end
		end

		return nil
	end

	function AI.aiCanPayBuilding(buildingType)
		local def = Constants.Buildings[buildingType]
		if not def or V9.Newcomer and not V9.Newcomer.Builds[buildingType] then return false end
  if V9.Development and not V9.Development:allowed(aiController,"Building",buildingType)then return false end
		local state = ensurePlayerState(aiController)
		local reserve = Constants.SingleplayerAI.MinimumGoldReserve or 0

		if state.Gold < (def.GoldCost or 0) + reserve then return false end
		if currentBuildWeight(aiController) + (def.BuildWeight or 0) > buildCapacityCap(aiController) + 0.001 then
			return buildingType == "BuildHut"
		end
		return true
	end

	function AI.aiCreateBuilding(buildingType, target, builder, fort)
		local lock=fort and"FortBusy"or"BuildBusy" -- pass 233: towers and walls have their own crew
		if aiBrain[lock] or not builder or not builder.Parent then return false end
		local def = Constants.Buildings[buildingType]
		local factory = def and FACTORIES[buildingType]
		if not def or def.Hidden or not factory then return false end
		if def.RequiresBuilding and AI.aiCompletedBuilding(def.RequiresBuilding) < 1 then return false end
		if not AI.aiCanPayBuilding(buildingType) then return false end

		local cf, farmSpot
		if def.RequiresFarmSpot then
			farmSpot = target
			if typeof(farmSpot) ~= "Instance"
				or not farmSpot:IsA("BasePart")
				or not farmSpots
				or not farmSpot:IsDescendantOf(farmSpots)
				or V9.FarmOccupancy[farmSpot] == true
				or V9.plotBurnt(farmSpot) > 0 then
				return false
			end
			local FarmSizes=require(RTS.RTSFarmPlots68)
   if not FarmSizes.validPlot(farmSpot)then return false end
   def=table.clone(def);def.Size=FarmSizes.footprint(farmSpot,def.Size)
   cf = farmSpot.CFrame
		else
			cf = target
			if typeof(cf) ~= "CFrame" then return false end
		end

		if not def.RequiresFarmSpot then
   local supported,support=require(RTS.RTSPlacementGeometry130).resolve(map,buildingType,ensurePlayerState(aiController).TeamId,cf,def.Size);if not supported then return false end;cf=supported
   -- The shared placement resolver checks liquid height across the footprint.
  end
  if require(RTS.RTSPlacementGeometry130).noBuild(map,buildingType,ensurePlayerState(aiController).TeamId,cf,def.Size)then return false end
  if not V9.Army:canBuild(aiController,cf,def.Size,buildingType)then return false end
  if V9.Expansion and not V9.Expansion:canBuild(buildingType,cf)then return false end
  aiBrain[lock] = true
  builder:SetAttribute("RTS_AIConstructionOrder", true)

		task.spawn(function()
			local destination = cf.Position
			local token = nextToken(builder)
			local arrived = moveUnitAlongPath(aiController, builder, destination, token, math.max(5, Constants.Building.BuildRange - 5))

			if not builder.Parent or not arrived or not builderCloseEnough(builder, destination) then
				if builder.Parent then builder:SetAttribute("RTS_AIConstructionOrder", false) end
				aiBrain[lock] = false
				return
			end

			local clear, overlappingTrees = areaIsClear(cf, def.Size, builder, buildingType)
			if not clear then
				builder:SetAttribute("RTS_AIConstructionOrder", false)
				aiBrain[lock] = false
				return
			end

			if not V9.Army:canBuild(aiController,cf,def.Size,buildingType)then builder:SetAttribute("RTS_AIConstructionOrder",false);aiBrain[lock]=false;return end
   local lavaBerth
   if def.NavalOnly and V9.Expansion then
    local validDock,_,needsLavaResearch=V9.Expansion:canBuild(buildingType,cf)
    if not validDock then builder:SetAttribute("RTS_AIConstructionOrder",false);aiBrain[lock]=false;return end
    lavaBerth=needsLavaResearch
   end
   local state = ensurePlayerState(aiController)
   if state.Gold < (def.GoldCost or 0) then
				builder:SetAttribute("RTS_AIConstructionOrder", false)
				aiBrain[lock] = false
				return
			end

			if currentBuildWeight(aiController) + (def.BuildWeight or 0) > buildCapacityCap(aiController) + 0.001
				and buildingType ~= "BuildHut" then
				builder:SetAttribute("RTS_AIConstructionOrder", false)
				aiBrain[lock] = false
				return
			end

			-- Navigation yields; another builder may have claimed the contested plot meanwhile.
   if farmSpot and(not farmSpot.Parent or V9.FarmOccupancy[farmSpot]==true or V9.plotBurnt(farmSpot)>0)then
    builder:SetAttribute("RTS_AIConstructionOrder",false);aiBrain[lock]=false;return
   end
			state.Gold -= def.GoldCost or 0

			if farmSpot then
				V9.FarmOccupancy[farmSpot] = true
				-- Farm ownership stays in server state.
				setFarmSpotVisual(farmSpot, true)
			end

			local building = factory(aiController, def.RequiresFarmSpot and farmSpot or cf)
			if not building then
				state.Gold += def.GoldCost or 0
				if farmSpot then
					V9.FarmOccupancy[farmSpot] = nil
					-- No replicated occupancy.
					setFarmSpotVisual(farmSpot, false)
				end
				builder:SetAttribute("RTS_AIConstructionOrder", false)
				aiBrain[lock] = false
				return
			end

			building:SetAttribute("RTS_AIControlled", true)
			if fort and fort.Side then building:SetAttribute("RTS_FortSide",fort.Side..(aiBrain.LineStage or 0)) end -- walls of two front lines never link either
   if buildingType=="Dock" or buildingType=="OceanDock" then building:SetAttribute("RTS_BuildSurfaceY",cf.Position.Y) end
   if lavaBerth then building:SetAttribute("RTS_DockLavaBerth",true) end
			building.Parent = buildingsFolder
			V9.clearSiteTrees(building,buildingType,state.TeamId,cf,def.Size,overlappingTrees)
			ensureBuildingClickTarget(building, Vector3.new(1, 1, 1))

			building.Destroying:Connect(function()
				if buildingType == "Farm" then releaseFarmSpot(building) end
				if buildingType == "WallTower" or buildingType == "Gatehouse" then removeWallLinksForTower(building) end
				if V9.releaseGarrisonFromBuilding then V9.releaseGarrisonFromBuilding(building,true) end
				task.defer(sendAllStates)
			end)

			constructBuilding(aiController, building, def, builder)
			print(string.format("[RTS AI] Building %s", buildingType))

			while building.Parent and building:GetAttribute("RTS_UnderConstruction") == true do
				task.wait(0.4)
			end

			if builder.Parent then builder:SetAttribute("RTS_AIConstructionOrder", false) end
			aiBrain[lock] = false
		end)

		return true
	end

	-- pass 233: the fortress (RTSBotTactics.Fort). One entry at a time, by its own Builder, at normal cost and build time.
	function AI.fortFrame(at)
		local own,foe=AI.aiCastle(),AI.humanCastle()
		local a,b=own and getObjectPosition(own),foe and getObjectPosition(foe)
		if not a or not b then return nil end
		local facing=Vector3.new(b.X-a.X,0,b.Z-a.Z);facing=facing.Magnitude>1 and facing.Unit or Vector3.zAxis
		if at=="Castle"then return a,facing end
		local c=aiBrain.Choke
		if c then return c.Anchor,c.Facing end
		return a+facing*34,facing
	end
	function AI.fortTier()
		local level=AI.level()
		return require(RTS.RTSBotTactics).fortTier(level==Constants.SingleplayerAI.Difficulties.Boss and"Boss"or level==Constants.SingleplayerAI.Difficulties.Hard and"Hard"or level==Constants.SingleplayerAI.Difficulties.Easy and"Easy"or"Normal",
			V9.Newcomer~=nil or Constants.SingleplayerAI.Rookie~=nil and table.find({Constants.SingleplayerAI.Rookie.Easy,Constants.SingleplayerAI.Rookie.Normal},level)~=nil)
	end
	function AI.claimLand(tier,phase,enemies)
		local T=require(RTS.RTSBotTactics)
		local castle,line=AI.aiCastle(),aiBrain.Choke
		local home=castle and getObjectPosition(castle)
		if not home or not line or phase=="Early" or aiBrain.FortBusy then return false end
		local builder=AI.aiChooseBuilder();if not builder then return false end
		local function quiet(p)for _,q in enemies do if distanceXZ(p,q)<=35 then return false end end;return true end
		local reach=distanceXZ(home,line.Anchor)+15
		if AI.aiCountBuilding("Farm")<T.LandFarms[tier]and AI.aiCanPayBuilding("Farm")then
			local plot=AI.aiFindEmptyFarmSpot()
			if plot and distanceXZ(plot.Position,home)<=reach and quiet(plot.Position)and AI.aiCreateBuilding("Farm",plot,builder,{})then return true end
		end
		if not AI.aiCanPayBuilding("SentryTower")then return false end
		aiBrain.FarmGuardSkip=aiBrain.FarmGuardSkip or setmetatable({},{__mode="k"})
		local guards,todo=0,{}
		local towers=AI.aiBuildings("SentryTower")
		for _,farm in AI.aiBuildings("Farm")do
			local p=getObjectPosition(farm)
			if p and distanceXZ(p,home)>50 then
				local covered=false
				for _,b in towers do local q=getObjectPosition(b);if q and distanceXZ(p,q)<=22 then covered=true;break end end
				if covered then guards+=1 elseif os.clock()>=(aiBrain.FarmGuardSkip[farm]or 0)and quiet(p)then todo[#todo+1]=farm end
			end
		end
		if guards>=T.FarmGuards[tier]or #todo==0 then return false end
		local farm=todo[1];local p=getObjectPosition(farm);local _,facing=AI.fortFrame("Castle")
		aiBrain.FarmGuardSkip[farm]=os.clock()+60
		if not facing then return false end
		local size=Constants.Buildings.SentryTower.Size
		for _,far in {11,14,17}do for _,turn in {0,45,-45,90,-90}do
			local raw=p+CFrame.Angles(0,math.rad(turn),0):VectorToWorldSpace(facing)*far
			local ground=AI.aiGroundPoint(raw.X,raw.Z,p.Y)
			if ground and math.abs(ground.Y-p.Y)<=6 and not pointInsideWater(ground)then
				local cf=CFrame.lookAt(ground,ground+facing)
				if areaIsClear(cf,size,builder,"SentryTower")and AI.aiCreateBuilding("SentryTower",cf,builder,{})then return true end
			end
		end end
		return false
	end
	function AI.fortify()
		aiBrain.FortNeed=nil
		local tier=AI.fortTier()
		if tier<2 or AI.aiCompletedBuilding("Barracks")+AI.aiCompletedBuilding("ArcheryRange")<1 or AI.aiCountBuilding("Farm")<2 then return end
		local T=require(RTS.RTSBotTactics)
		local _,phase=AI.aiDesiredPlan()
		-- research comes first until the army has its weapons: only the opening defences until then
		if aiBrain.AttackWave==0 and (AI.level().TechBeforeAttack or 0)>AI.techDone() then phase="Early" end
		local size=T.fortSize(tier,phase)
		aiBrain.FortSkip=aiBrain.FortSkip or{}
		local now=os.clock()
		local enemies,siege={},false
		for _,e in AI.aiEnemyUnits()do if AI.canSee(e)then
			local p=getObjectPosition(e);if p then enemies[#enemies+1]=p end
			if e:GetAttribute("RTS_CombatClass")=="Siege"then siege=true end
		end end
		local function spot(e,f,l)
			local base,facing=AI.fortFrame(e.At);if not base then return nil end
			return base+facing*(e.F+(f or 0))+Vector3.new(-facing.Z,0,facing.X)*(e.L+(l or 0)*math.sign(e.L)),base
		end
		-- a standing tower fills the nearest free entry of its kind, so nothing is counted twice
		local filled={}
		for _,kind in {"SentryTower","WallTower","IronboltTower","WizardTower"}do for _,b in AI.aiBuildings(kind)do
			local bp=getObjectPosition(b);local best,bestD
			if bp then for i,e in T.Fort do if e.Kind==kind and not filled[i]then local p=spot(e);local d=p and distanceXZ(p,bp);if d and d<=10 and(not bestD or d<bestD)then best,bestD=i,d end end end end
			if best then filled[best]=true end
		end end
		local index=T.nextFort(size,function(i)return filled[i]end,function(i,e)
			if (aiBrain.FortSkip[i]or 0)>now then return true end
			local limit=Constants.BuildingLimits[e.Kind];if limit and AI.aiCountBuilding(e.Kind)>=limit then return true end
			local p=spot(e);if not p then return true end
			for _,q in enemies do if distanceXZ(p,q)<=35 then return true end end -- no Builder walks into a fight
			return false
		end,siege)
		-- pass 234: once the line stands, take the land behind it: every free plot, and a tower beside the far ones
		if (not index or index>4)and AI.claimLand(tier,phase,enemies)then return end
		if not index then return end
		local entry=T.Fort[index];local def=Constants.Buildings[entry.Kind]
		if V9.Development and not V9.Development:allowed(aiController,"Building",entry.Kind)then aiBrain.FortSkip[index]=now+60;return end
		local builder=AI.aiChooseBuilder()
		if currentBuildWeight(aiController)+(def.BuildWeight or 0)>buildCapacityCap(aiController)+0.001 then
			-- more room first
			if builder and AI.aiCountBuilding("BuildHut")<8 and AI.aiCanPayBuilding("BuildHut")and not aiBrain.BuildBusy then
				local cf=AI.aiFindBuildCF("BuildHut",builder);if cf then AI.aiCreateBuilding("BuildHut",cf,builder)end
			end
			return
		end
		aiBrain.FortNeed=(def.GoldCost or 0)+(Constants.SingleplayerAI.MinimumGoldReserve or 0)
		if aiBrain.FortBusy or not builder or not AI.aiCanPayBuilding(entry.Kind)then return end
		for _,o in {{0,0},{-3,0},{0,3},{-3,3},{3,0},{-6,2},{0,6},{-6,6}}do
			local raw,base=spot(entry,o[1],o[2])
			local ground=raw and AI.aiGroundPoint(raw.X,raw.Z,base.Y)
			if ground and math.abs(ground.Y-base.Y)<=6 and not pointInsideWater(ground)then
				local _,facing=AI.fortFrame(entry.At)
				local cf=CFrame.lookAt(ground,ground+facing)
				if areaIsClear(cf,def.Size,builder,entry.Kind)and AI.aiCreateBuilding(entry.Kind,cf,builder,entry)then
					aiBrain.FortSkip[index]=now+45;aiBrain.LastFortAt=now;aiBrain.FortNeed=nil
					return
				end
			end
		end
		aiBrain.FortSkip[index]=now+90;aiBrain.FortNeed=nil -- no room here: go on with the rest of the plan
	end

	function AI.aiDesiredPlan()
		local elapsed = os.clock() - aiBrain.StartedAt
		if elapsed < Constants.SingleplayerAI.PlanTimes.EarlyUntil then
			return Constants.SingleplayerAI.Early, "Early"
		elseif elapsed < Constants.SingleplayerAI.PlanTimes.MidUntil then
			return Constants.SingleplayerAI.Mid, "Mid"
		else
			return Constants.SingleplayerAI.Late, "Late"
		end
	end

	function AI.aiNeedHousingSoon()
		return housingUsed(aiController) + 2 >= housingCap(aiController)
	end

	function AI.aiChooseBuildOrder()
		local plan = AI.aiDesiredPlan()
		local builder = AI.aiChooseBuilder()
		if not builder then return end

		-- Never allow capacity/housing to deadlock the AI.
		if currentBuildWeight(aiController) + 2 > buildCapacityCap(aiController)
			and AI.aiCountBuilding("BuildHut") < (plan.BuildHuts or 1) then
			local cf = AI.aiFindBuildCF("BuildHut", builder)
			if cf then AI.aiCreateBuilding("BuildHut", cf, builder) end
			return
		end

		-- a navy-first story bot builds its Dockyard first once a Farm stands (it waits for the gold)
		if AI.navalFocus() and map:GetAttribute("RTS_NavalEnabled") and AI.aiCountBuilding("OceanDock") < 1 and AI.aiCompletedBuilding("Farm") >= 1 then
			if AI.aiCanPayBuilding("OceanDock") then local cf = AI.aiFindBuildCF("OceanDock", builder); if cf then AI.aiCreateBuilding("OceanDock", cf, builder) end end
			return
		end

		if AI.aiNeedHousingSoon() and AI.aiCountBuilding("House") < math.max(plan.Houses or 1, 1) then
			local cf = AI.aiFindBuildCF("House", builder)
			if cf then AI.aiCreateBuilding("House", cf, builder) end
			return
		end

		-- Economy first.
		if AI.aiCountBuilding("Farm") < (plan.Farms or 0) then
			local spot = AI.aiFindEmptyFarmSpot()
			if spot and AI.aiCanPayBuilding("Farm") then
				AI.aiCreateBuilding("Farm", spot, builder)
				return
			end
   if spot then return end -- Wait for the farm budget instead of spending it on a later building.
		end

		if AI.aiCountBuilding("BuildHut") < (plan.BuildHuts or 0) then
			local cf = AI.aiFindBuildCF("BuildHut", builder)
			-- pass 190: no site found -> move on to the next planned building instead of stalling the whole order
			if cf then if AI.aiCanPayBuilding("BuildHut") then AI.aiCreateBuilding("BuildHut", cf, builder) end;return end
		end

		if AI.aiCountBuilding("House") < (plan.Houses or 0) then
			local cf = AI.aiFindBuildCF("House", builder)
			if cf then if AI.aiCanPayBuilding("House") then AI.aiCreateBuilding("House", cf, builder) end;return end
		end

		-- pass 193: research is part of the attack plan, so a Blacksmith follows the first producers while tech is missing
		local level193=AI.level()
		local needTech=aiBrain.AttackWave==0 and (level193.TechBeforeAttack or 0)>AI.techDone()
		local roomShort=needTech and AI.aiCountBuilding("Blacksmith")<1
			and currentBuildWeight(aiController)+(Constants.Buildings.Blacksmith.BuildWeight or 0)>buildCapacityCap(aiController)+0.001
		if needTech and AI.aiCompletedBuilding("Blacksmith")>0 then return end -- the forge stands: leave the gold to research
		-- Ironbolt Towers answer siege the AI has actually seen.
		local siegeSeen = false
		for _, enemy in AI.aiEnemyUnits() do if enemy:GetAttribute("RTS_CombatClass") == "Siege" and AI.canSee(enemy) then siegeSeen = true; break end end
		local ordered = {
   -- Affordable counter production takes priority over long-payback economic support.
			{"Barracks", plan.Barracks or 0},
			{"ArcheryRange", plan.ArcheryRanges or 0},
			{"SentryTower", (AI.aiCountBuilding("Barracks") + AI.aiCountBuilding("ArcheryRange") > 0) and math.min(1, plan.SentryTowers or 0) or 0}, -- the first shooting tower comes right after the first producers
			{"IronboltTower", siegeSeen and 1 or 0},
   {"SentryTower", (aiBrain.Choke and AI.aiCompletedBuilding("Barracks")>0 and ensurePlayerState(aiController).Gold>=220) and math.max(2,plan.SentryTowers or 0) or 0}, -- pass 230: a second tower on the choke when gold allows
			{"Blacksmith", AI.aiCountBuilding("Farm")>=2 and 1 or 0}, -- pass 201: every bot arms its troops, on every difficulty
			{"BuildHut", roomShort and AI.aiCountBuilding("BuildHut")+1 or 0}, -- make room for the Blacksmith
			{"Blacksmith", needTech and 1 or 0},
   {"Chapel",(plan.Farms or 0)>=3 and 1 or 0},
   {"WizardTower",(plan.Farms or 0)>=3 and 1 or 0},
			{"Stable", plan.Stables or 0},
			{"SiegeWorkshop", plan.SiegeWorkshops or 0},
   {"Market",plan.Markets or 0},
   {"SpellFactory",(plan.Farms or 0)>=6 and 1 or 0},
   {"Hospital",plan.Hospitals or 0},

			{"Blacksmith", plan.Blacksmiths or 0},
			{"Armory", plan.Armories or 0},
			{"Chapel", ((plan.Farms or 0)>=4 and V9.Kings:king(aiController))and 1 or 0},
			{"TrebuchetWorkshop", plan.TrebuchetWorkshops or 0},
			{"TrainingYard", (((plan.Barracks or 0) + (plan.ArcheryRanges or 0)) >= 2) and 1 or 0},
			{"StableYard", ((plan.Stables or 0) >= 1) and 1 or 0},

			{"Outpost", plan.Outposts or 0},
			{"Watchtower", plan.Watchtowers or 0},
			{"SentryTower", plan.SentryTowers or 0},
			{"WallTower", plan.WallTowers or 0},
			{"Keep", plan.Keeps or 0},
		}

		local fortified=AI.fortTier()>=2
		for _, entry in ipairs(ordered) do
			local buildingType, desired = entry[1], entry[2]
   desired=math.min(desired,Constants.BuildingLimits[buildingType]or math.huge)
   if fortified and (buildingType=="SentryTower"or buildingType=="WallTower"or buildingType=="IronboltTower"or buildingType=="WizardTower")then continue end -- pass 233: AI.fortify places these
			if AI.aiCountBuilding(buildingType) < desired and AI.aiCanPayBuilding(buildingType) then
				local cf = AI.aiFindBuildCF(buildingType, builder)
				if cf then
					AI.aiCreateBuilding(buildingType, cf, builder)
					return
				end
			elseif buildingType == "Blacksmith" and needTech and AI.aiCountBuilding("Blacksmith") < 1 then
				return -- pass 193: save for the Blacksmith instead of buying cheaper buildings further down the list
			end
		end

		-- Late-game adaptation: extra economy/capacity when resources allow.
		local state = ensurePlayerState(aiController)
		if state.Gold > 500 then
			if AI.aiCountBuilding("Farm") < 6 then
				local spot = AI.aiFindEmptyFarmSpot()
				if spot then AI.aiCreateBuilding("Farm", spot, builder); return end
			end
			if AI.aiCountBuilding("House") < 5 then
				local cf = AI.aiFindBuildCF("House", builder)
				if cf then AI.aiCreateBuilding("House", cf, builder); return end
			end
		end
	end

	function AI.aiProductionBuildingFor(unitType)
  for _,b in AI.aiBuildings(nil,true)do
   local def=Constants.Buildings[b:GetAttribute("RTS_BuildingType")]
   if def and table.find(def.Trains or{},unitType)and not aiBrain.TrainingBuildings[b]then return b end
  end
		if unitType == "Builder"
			or unitType == "Swordsman"
			or unitType == "Bowman"
			or unitType == "Repairman" then

			local castle = AI.aiCastle()
			if castle and castle.Parent then return castle end
		end

		local neededType

		if unitType=="Wizard"then local b=AI.aiBuildings("Chapel",true);return b[1]end
  if unitType=="Thief"then local b=AI.aiBuildings("Barracks",true);return b[1]end
  if unitType == "Swordsman"
			or unitType == "Spearman"
			or unitType == "Shieldman"
			or unitType == "Halberdier" then
			neededType = "Barracks"

		elseif unitType == "Bowman"
			or unitType == "Crossbowman"
			or unitType == "Longbowman" then
			neededType = "ArcheryRange"

		elseif unitType == "Scout"
			or unitType == "LightCavalry"
			or unitType == "Knight"
			or unitType == "MountedArcher" then
			neededType = "Stable"

		elseif unitType == "BatteringRam"
			or unitType == "Catapult" then
			neededType = "SiegeWorkshop"

		elseif unitType == "Trebuchet" then
			neededType = "TrebuchetWorkshop"

		elseif unitType == "Surgeon" then
			neededType = "Hospital"
		end

		if neededType then
			local buildings = AI.aiBuildings(neededType, true)
			return buildings[1]
		end

		return nil
	end

	function AI.aiCanTrain(unitType)
  if not V9.Army:canRecruit(aiController.UserId,unitType)then return false end
  if V9.Development and not V9.Development:allowed(aiController,"Unit",unitType)then return false end
		local def = Constants.Units[unitType]
		local building = def and AI.aiProductionBuildingFor(unitType)
		if not def or not building or aiBrain.TrainingBuildings[building] then return false end
  if def.MovementLayer=="Sea"and map:GetAttribute("RTS_NavalEnabled")~=true then return false end
		if def.RequiresBuilding and AI.aiCompletedBuilding(def.RequiresBuilding) < 1 then return false end

		local state = ensurePlayerState(aiController)
		local reserve = Constants.SingleplayerAI.MinimumGoldReserve or 0
  -- Fund the current economy plan before optional recruits consume every income tick.
  local plan=AI.aiDesiredPlan()
  if AI.aiCountBuilding("Farm")<(plan.Farms or 0)then reserve+=Constants.Buildings.Farm.GoldCost or 0 end
  if unitType=="Builder"and #AI.aiUnits("Builder")==0 then reserve=0 end
		if state.Gold < V9.unitQuote(aiController,unitType).GoldCost + reserve then return false end
		if housingUsed(aiController) + state.PendingHousing + (def.Housing or 1) > housingCap(aiController) then return false end

		return true, building
	end

	function AI.aiTrain(unitType)
		local canTrain, building = AI.aiCanTrain(unitType)
		if not canTrain then return false end
		local def = Constants.Units[unitType]
		local state = ensurePlayerState(aiController)

		local quote=V9.unitQuote(aiController,unitType)
  state.Gold -= quote.GoldCost
        state.PendingHousing+=def.Housing or 1
        local epoch,generation=V9.RoundEpoch,aiBrain.Generation
		aiBrain.TrainingBuildings[building] = true
		building:SetAttribute("RTS_TrainingType", unitType)
		building:SetAttribute("RTS_TrainingProgress", 0)

		task.spawn(function()
			local elapsed = 0
			local trainTime = quote.TrainTime

			while building.Parent and elapsed < trainTime and singleplayerStarted and not matchEnded and epoch==V9.RoundEpoch and generation==aiBrain.Generation do
				task.wait(0.2)
				elapsed += 0.2*V9.productionSpeedMultiplier(aiController,building)
				building:SetAttribute("RTS_TrainingProgress", math.clamp(elapsed / trainTime, 0, 1))
			end

			local spawnCF
   while building.Parent and singleplayerStarted and not matchEnded and epoch==V9.RoundEpoch and generation==aiBrain.Generation do
    spawnCF=productionSpawnCF(building,unitType)
    if spawnCF then break end
    building:SetAttribute("RTS_ProductionStatus","Exit blocked")
    task.wait(.5)
   end
   state.PendingHousing=math.max(0,state.PendingHousing-(def.Housing or 1))
            if building.Parent and singleplayerStarted and not matchEnded and epoch==V9.RoundEpoch and generation==aiBrain.Generation then
				local unit = spawnCF and createUnit(aiController, unitType, spawnCF, nil, building)
				if unit then
					unit:SetAttribute("RTS_AIControlled", true)
     unit:SetAttribute("RTS_PurchaseGold",quote.GoldCost)
     V9.Reinforcements:prepare(aiController,unit,building)
					print("[RTS AI] Trained", unitType)
				end
			else
				state.Gold += math.floor(quote.GoldCost * Constants.Production.CancelRefund)
			end

			if building.Parent then
				building:SetAttribute("RTS_TrainingType", nil)
    building:SetAttribute("RTS_ProductionStatus",nil)
				building:SetAttribute("RTS_TrainingProgress", nil)
			end
			aiBrain.TrainingBuildings[building] = nil
		end)

		return true
	end

	function AI.humanUnitComposition()
		local counts = {
			Ranged = 0,
			Cavalry = 0,
			HeavyInfantry = 0,
			ShieldInfantry = 0,
			Siege = 0,
			Spearman = 0,
			Buildings = 0,
			Fortifications = 0,
		}

		for _, unit in ipairs(unitsFolder:GetChildren()) do
			if unit:IsA("Model")
				and unit.Parent
				and unit:GetAttribute("RTS_Garrisoned") ~= true
				and getTeamId(unit) > 0
				and getTeamId(unit) ~= aiBrain.TeamId and AI.canSee(unit) then

				local class = unit:GetAttribute("RTS_CombatClass")

				if class == "RangedCavalry" then
					counts.Ranged += 1
					counts.Cavalry += 1
				elseif class == "HeavyPolearm" then
					counts.Spearman += 1
					counts.HeavyInfantry += 1
				elseif counts[class] ~= nil then
					counts[class] += 1
				end
			end
		end

		for _, building in ipairs(AI.aiEnemyBuildings()) do
			counts.Buildings += 1
			if building:GetAttribute("RTS_CombatClass") == "Fortification" then
				counts.Fortifications += 1
			end
		end

		return counts
	end

	function AI.aiChooseUnitToTrain()
		local combat = AI.aiUnits("Combat")
		if #combat >= (V9.Newcomer and V9.Newcomer.ArmyCap or Constants.SingleplayerAI.MaxArmySize or 28) then return nil end

		if #AI.aiUnits("Builder") < (AI.fortTier()>=2 and AI.aiCountBuilding("Farm")>=2 and 3 or 2) then return "Builder" end
		-- Repairmen: one once the base has a producer or a tower to keep up, a second while something is damaged.
		-- Checked before the saving rules below, so a burning base always gets its repair crew.
		do
			local defended = AI.aiCompletedBuilding("Barracks") + AI.aiCompletedBuilding("SentryTower") + AI.aiCompletedBuilding("WallTower") + AI.aiCompletedBuilding("Watchtower") > 0
			local damaged = false
			for _, building in ipairs(AI.aiBuildings(nil, true)) do
				local maxHP = tonumber(building:GetAttribute("RTS_MaxHealth")) or 0
				if maxHP > 0 and (tonumber(building:GetAttribute("RTS_Health")) or 0) < maxHP * 0.8 then damaged = true; break end
			end
			local want = defended and (damaged and 2 or 1) or 0
			if want>0 and AI.fortTier()>=3 then want+=1 end
			if #AI.aiUnits("Repairman") < want and AI.aiCanTrain("Repairman") then return "Repairman" end
		end
		-- pass 233: put the next tower aside when it is due (at most one every 20 s) and no attack is under way
		if aiBrain.FortNeed and not aiBrain.FortBusy and not aiBrain.HoldFight and #combat>=4 and os.clock()-(aiBrain.LastFortAt or 0)>=20
			and ensurePlayerState(aiController).Gold<aiBrain.FortNeed+20 then return nil end
		-- a navy-first story bot saves for its harbour (Dockyard, then water works) once it has a Farm and a few troops
		if AI.navalSaving() and AI.aiCompletedBuilding("Farm") >= 1 and #combat >= 3 then return nil end
		do -- pass 193: with the core army built and tech missing, bank gold for research instead of more troops
			local level=AI.level()
			if aiBrain.AttackWave==0 and require(RTS.RTSBotTactics).saveForTech(AI.techDone(),level.TechBeforeAttack,#combat,math.ceil((level.AttackSize or 6)*.6),ensurePlayerState(aiController).Gold,250)then return nil end
		end
		-- pass 190: the AI used to spend every coin on Swordsmen and never afford the production buildings
		-- in its own plan (one unit type all game). Once a small guard exists, save for the next planned building.
		do
			local plan=AI.aiDesiredPlan();local state=ensurePlayerState(aiController)
			if #combat>=3 then
				for _,entry in ipairs({{"BuildHut",plan.BuildHuts},{"House",plan.Houses},{"Barracks",plan.Barracks},{"ArcheryRange",plan.ArcheryRanges}})do
					local kind,want=entry[1],entry[2]or 0
					if want>0 and AI.aiCountBuilding(kind)<math.min(want,1)then
						local cost=(Constants.Buildings[kind]and Constants.Buildings[kind].GoldCost or 0)+(Constants.SingleplayerAI.MinimumGoldReserve or 0)+15
						if state.Gold<cost then return nil end
						break
					end
				end
			end
		end

		if AI.aiCompletedBuilding("Hospital") > 0
			and #AI.aiUnits("Surgeon") < 1 then
			return "Surgeon"
		end

		local enemy = AI.humanUnitComposition()
  if enemy.ShieldInfantry >= 2 then
   if #AI.aiUnits("Wizard") < 3 and AI.aiCanTrain("Wizard") then return "Wizard" end
   if #AI.aiUnits("Catapult") < 2 and AI.aiCanTrain("Catapult") then return "Catapult" end
  end
  if enemy.Ranged>=3 and #AI.aiUnits("BeastTamer")<2 and AI.aiCanTrain("BeastTamer")then return "BeastTamer"end
  if #AI.aiUnits("Thief")<1 and #combat>=5 and AI.aiCanTrain("Thief")then return "Thief"end
  if enemy.Cavalry>=2 and #AI.aiUnits("Wizard")<3 and AI.aiCanTrain("Wizard")then return "Wizard"end
  if enemy.Siege>=1 and #AI.aiUnits("LightCavalry")<2 and AI.aiCanTrain("LightCavalry")then return "LightCavalry"end

		if enemy.Cavalry>=2 and #AI.aiUnits("Bola")<2 and AI.aiCanTrain("Bola")then return "Bola"end
  if (enemy.HeavyInfantry>=4 or enemy.HeavyInfantry>=6)and #AI.aiUnits("Ballista")<1 and AI.aiCanTrain("Ballista")then return "Ballista"end
  if enemy.Cavalry >= 2 then
			if AI.aiProductionBuildingFor("Halberdier")
				and AI.aiCompletedBuilding("Armory") > 0 then
				return "Halberdier"
			elseif AI.aiProductionBuildingFor("Spearman") then
				return "Spearman"
			end
		end

		if enemy.Ranged >= 3 and AI.aiCanTrain("Knight") then
			return "Knight"
		end

		if enemy.HeavyInfantry >= 3 then
			if AI.aiProductionBuildingFor("Crossbowman") then
				return "Crossbowman"
			end
		end

		if enemy.Fortifications >= 2 or enemy.Buildings >= 6 then
			if AI.aiProductionBuildingFor("Trebuchet")
				and AI.aiCompletedBuilding("Armory") > 0 then
				return "Trebuchet"
			elseif AI.aiProductionBuildingFor("BatteringRam") then
				return "BatteringRam"
			end
		end

		if #combat >= 10 and AI.aiProductionBuildingFor("Catapult") then
			local catapults = 0
			for _, unit in ipairs(combat) do
				if unit:GetAttribute("RTS_UnitType") == "Catapult" then
					catapults += 1
				end
			end
			if catapults < 2 then return "Catapult" end
		end

  local covenant=Constants.King.Perks[V9.getSecret(aiController,"RTS_KingPerk_1")]
  if covenant and math.random()<.55 then
   local preferred,best=nil,math.huge
   for _,kind in ipairs(covenant.AIPreference or{})do
    local count=#AI.aiUnits(kind)
    if count<best and AI.aiCanTrain(kind)then preferred,best=kind,count end
   end
   if preferred then return preferred end
  end
		local counts = {}
		for _, unit in ipairs(combat) do
			local unitType = unit:GetAttribute("RTS_UnitType")
			counts[unitType] = (counts[unitType] or 0) + 1
		end

		-- Answer arrow-heavy armies with Shieldmen.
		if enemy.Ranged >= 3 and (counts.Shieldman or 0) < math.ceil(#combat * 0.3)
			and AI.aiProductionBuildingFor("Shieldman") then
			return "Shieldman"
		end

		if (counts.Shieldman or 0) < math.max(1, math.floor(#combat * 0.18))
			and AI.aiProductionBuildingFor("Shieldman") then
			return "Shieldman"
		end

		if (counts.Swordsman or 0) <= (counts.Bowman or 0) then
			return AI.aiProductionBuildingFor("Swordsman") and "Swordsman" or "Bowman"
		end

		if (counts.Bowman or 0) < math.ceil(#combat * 0.30) then
			return AI.aiProductionBuildingFor("Bowman") and "Bowman" or "Swordsman"
		end

		if AI.aiProductionBuildingFor("Spearman")
			and (counts.Spearman or 0) < 2 then
			return "Spearman"
		end

		return "Swordsman"
	end

	function AI.aiRetreatWorkersFromThreats()
		local enemies = AI.aiEnemyUnits()
		if #enemies == 0 then return end
		local castle = AI.aiCastle()
		local castlePos = castle and getObjectPosition(castle)
		if not castlePos then return end

		for _, builder in ipairs(AI.aiUnits("Builder")) do
			if builder:GetAttribute("RTS_AIConstructionOrder") ~= true then
				local pos = getObjectPosition(builder)
				local nearest, distance = pos and AI.nearestObject(pos, enemies)
				if nearest and distance and distance < 18 then
					local token = nextToken(builder)
					task.spawn(moveUnitAlongPath, aiController, builder, castlePos, token, 10)
				end
			end
		end
	end

	function AI.aiRepairDamagedBuilding()
		local repairmen = AI.aiUnits("Repairman")
		if #repairmen == 0 then return end

		local damaged = {}
		for _, building in ipairs(AI.aiBuildings(nil, true)) do
			local hp = tonumber(building:GetAttribute("RTS_Health")) or 0
			local maxHP = tonumber(building:GetAttribute("RTS_MaxHealth")) or 0
			if maxHP > 0 and hp < maxHP * 0.95 then table.insert(damaged, building) end
		end

		local castle = AI.aiCastle()
		if castle then
			local hp = tonumber(castle:GetAttribute("RTS_Health")) or 0
			local maxHP = tonumber(castle:GetAttribute("RTS_MaxHealth")) or 0
			if maxHP > 0 and hp < maxHP * 0.9 then table.insert(damaged, castle) end
		end

		if #damaged == 0 then return end

		for _, repairman in ipairs(repairmen) do
			if repairman:GetAttribute("RTS_Busy") ~= true then
				local rp = getObjectPosition(repairman)
				local target = rp and AI.nearestObject(rp, damaged)
				if target then
					local token = nextToken(repairman)
					repairUnit(aiController, repairman, target, token)
				end
			end
		end
	end

	function AI.aiHealArmy()
		local surgeons = AI.aiUnits("Surgeon")
		if #surgeons == 0 then return end

		local damaged = {}
		for _, unit in ipairs(AI.aiUnits("All")) do
			if unit:GetAttribute("RTS_Garrisoned") ~= true
				and unit:GetAttribute("RTS_UnitType") ~= "Surgeon" then

				local hp = tonumber(unit:GetAttribute("RTS_Health")) or 0
				local maxHP = tonumber(unit:GetAttribute("RTS_MaxHealth")) or 0

				if maxHP > 0 and hp < maxHP * 0.85 then
					table.insert(damaged, unit)
				end
			end
		end

		if #damaged == 0 then return end

		for _, surgeon in ipairs(surgeons) do
			if surgeon:GetAttribute("RTS_Busy") ~= true
				and surgeon:GetAttribute("RTS_Garrisoned") ~= true then

				local pos = getObjectPosition(surgeon)
				local target = pos and AI.nearestObject(pos, damaged)

				if target then
					local token = nextToken(surgeon)
					V9.healUnit(aiController, surgeon, target, token)
				end
			end
		end
	end

	function AI.aiUseHospital()
		local hospitals = AI.aiBuildings("Hospital", true)
		if #hospitals == 0 then return end

		local hospital = hospitals[1]

		for _, unit in ipairs(AI.aiUnits("Combat")) do
			if unit.Parent
				and unit:GetAttribute("RTS_Garrisoned") ~= true
				and unit:GetAttribute("RTS_Busy") ~= true then

				local hp = tonumber(unit:GetAttribute("RTS_Health")) or 0
				local maxHP = tonumber(unit:GetAttribute("RTS_MaxHealth")) or 1

				local unitDef = Constants.Units[unit:GetAttribute("RTS_UnitType")]

				if unitDef
					and unitDef.CombatClass ~= "Siege"
					and hp / math.max(1, maxHP) <= 0.35
					and V9.garrisonCount(hospital) < (Constants.Buildings.Hospital.GarrisonCapacity or 6) then

					V9.enterGarrison(aiController, unit, hospital)
					return
				end
			end
		end
	end

	function AI.humanCastle()
  -- Allied bots must target the opposing team, never the human who started the session.
  local own=AI.aiCastle();local origin=own and getObjectPosition(own)
  local best,distance
  for _,candidate in pairs(slotCastles)do
   if candidate and candidate.Parent and getTeamId(candidate)>0 and getTeamId(candidate)~=aiBrain.TeamId
    and(tonumber(candidate:GetAttribute("RTS_Health"))or 0)>0 then
    local pos=getObjectPosition(candidate)
    local d=origin and pos and distanceXZ(origin,pos)or 0
    if not distance or d<distance then best,distance=candidate,d end
   end
  end
  return best
 end

	function AI.aiChooseStrategicTarget()
		-- Every bot pursues a living enemy Castle; surviving allied/enemy Castles keep the match alive.
		-- Enemy units are only temporary tactical targets when they threaten the army/base.
		return AI.humanCastle()
	end

 function AI.aiScreenUnit(unit,target)
  -- Passive shields accompany a living fighting unit; they never assault a Castle alone.
  if not unit.Parent or unit:GetAttribute("RTS_Busy")==true then return false end
  local origin=getObjectPosition(unit);local toward=target and getObjectPosition(target)
  if not origin or not toward then return false end
  local ally,score
  for _,candidate in AI.aiUnits("Combat")do
   local d=Constants.Units[candidate:GetAttribute("RTS_UnitType")]
   local at=getObjectPosition(candidate)
   if candidate~=unit and at and d and(d.AttackDamage or 0)>0 and not d.MovementLayer then
    local distance=distanceXZ(at,toward)
    if not score or distance<score then ally,score=candidate,distance end
   end
  end
  if not ally then return false end
  local at=getObjectPosition(ally);local delta=Vector3.new(toward.X-at.X,0,toward.Z-at.Z)
  local goal=at+(delta.Magnitude>1 and delta.Unit*2.5 or Vector3.zero)
  if distanceXZ(origin,goal)<2 then return false end
  unit:SetAttribute("RTS_AIObjective","Screen")
  unit:SetAttribute("RTS_AIRetryAfter",os.clock()+3)
  local token=nextToken(unit)
  task.spawn(moveUnitAlongPath,aiController,unit,goal,token,1.25)
  return true
 end

	function AI.aiDefendIfNeeded()
		local castle = AI.aiCastle()
		local castlePos = castle and getObjectPosition(castle)
		if not castlePos then return false end

		local threats = {}
  local own=AI.aiBuildings(nil,true)
		for _, enemy in ipairs(AI.aiEnemyUnits()) do
			local pos = getObjectPosition(enemy)
   local info=Constants.Units[enemy:GetAttribute("RTS_UnitType")]
   -- pass 234: a lone worker near a forward tower is no attack; the towers deal with it
   if info and info.CanBuild and pos and distanceXZ(pos,castlePos)>70 then continue end
			local near = pos and (pos - castlePos).Magnitude <= (Constants.SingleplayerAI.DefenseRadius or 70)+((aiBrain.HitAt and(aiBrain.HitAt[castle]or 0)>os.clock())and 25 or 0)
   -- pass 192: farms and other buildings are defended too, not only the Castle
   -- pass 230: a building that just lost health is under fire from further out (archers, siege): look wider around it
   if pos and not near then for _,b in own do local bp=getObjectPosition(b);if bp and distanceXZ(bp,pos)<=((aiBrain.HitAt and(aiBrain.HitAt[b]or 0)>os.clock())and 75 or 30)then near=true;break end end end
			if near then
				table.insert(threats, enemy)
			end
		end
  aiBrain.LastHP=aiBrain.LastHP or setmetatable({},{__mode="k"});aiBrain.HitAt=aiBrain.HitAt or setmetatable({},{__mode="k"})
  for _,b in own do local hp=tonumber(b:GetAttribute("RTS_Health"))or 0
   if hp<(aiBrain.LastHP[b]or hp)then aiBrain.HitAt[b]=os.clock()+8 end
   aiBrain.LastHP[b]=hp
  end
  if castle then local hp=tonumber(castle:GetAttribute("RTS_Health"))or 0;if hp<(aiBrain.LastHP[castle]or hp)then aiBrain.HitAt[castle]=os.clock()+8 end;aiBrain.LastHP[castle]=hp end

		if #threats == 0 then return false end

  -- pass 230: home answers; an army that is out comes back only when home cannot win alone
  AI.defendOrders(threats,castlePos)

		-- King stays close enough to buff defenders, but does not charge the nearest enemy.
		local king = AI.aiKing()
		if king and king.Parent then
			local kingPos = getObjectPosition(king)
			local hp = tonumber(king:GetAttribute("RTS_Health")) or 0
			local maxHP = tonumber(king:GetAttribute("RTS_MaxHealth")) or 1
			local targetPos = castlePos

			if hp / maxHP > (Constants.SingleplayerAI.KingRetreatHealth or 0.38) then
				local threat = AI.nearestObject(castlePos, threats)
				local threatPos = threat and getObjectPosition(threat)
				if threatPos then
					local direction = Vector3.new(threatPos.X - castlePos.X, 0, threatPos.Z - castlePos.Z)
					if direction.Magnitude > 1 then
						targetPos = castlePos + direction.Unit * 15
					end
				end
			end

			if kingPos and (kingPos - targetPos).Magnitude > 5 then
				local token = nextToken(king)
				task.spawn(moveUnitAlongPath, aiController, king, targetPos, token, 3)
			end
		end

		return true
	end

	function AI.bridgeEndpoints(bridge)
		if not bridge or not bridge.Parent or not bridge:IsA("BasePart") then
			return nil, nil
		end

		-- The long dimension is the direction the bridge crosses the obstacle.
		local halfLength
		local localA
		local localB

		if bridge.Size.X >= bridge.Size.Z then
			halfLength = math.max(2, bridge.Size.X * 0.5 - 2)
			localA = Vector3.new(-halfLength, 0, 0)
			localB = Vector3.new(halfLength, 0, 0)
		else
			halfLength = math.max(2, bridge.Size.Z * 0.5 - 2)
			localA = Vector3.new(0, 0, -halfLength)
			localB = Vector3.new(0, 0, halfLength)
		end

		return bridge.CFrame:PointToWorldSpace(localA),
			bridge.CFrame:PointToWorldSpace(localB)
	end

	function AI.bestBridgeRoute(startPosition, targetPosition)
		local best = nil
		local bestScore = nil

		for _, bridge in ipairs(bridgeParts) do
			if bridge and bridge.Parent and bridge:IsA("BasePart") then
				local a, b = AI.bridgeEndpoints(bridge)

				if a and b then
					-- Try both directions across the bridge and take the cheaper route.
					local scoreAB =
						(Vector3.new(startPosition.X,0,startPosition.Z) - Vector3.new(a.X,0,a.Z)).Magnitude
						+ (Vector3.new(targetPosition.X,0,targetPosition.Z) - Vector3.new(b.X,0,b.Z)).Magnitude

					local scoreBA =
						(Vector3.new(startPosition.X,0,startPosition.Z) - Vector3.new(b.X,0,b.Z)).Magnitude
						+ (Vector3.new(targetPosition.X,0,targetPosition.Z) - Vector3.new(a.X,0,a.Z)).Magnitude

					local entry, exit, score
					if scoreAB <= scoreBA then
						entry, exit, score = a, b, scoreAB
					else
						entry, exit, score = b, a, scoreBA
					end

					if not bestScore or score < bestScore then
						bestScore = score
						best = {
							Bridge = bridge,
							Entry = entry,
							Center = bridge.Position,
							Exit = exit,
						}
					end
				end
			end
		end

		return best
	end

	function AI.forceMoveStage(unit, destination, token, stopDistance, stageName)
		if not unit or not unit.Parent then return false end

		local startPosition = getObjectPosition(unit)
		if not startPosition then return false end

		local moved = moveUnitAlongPath(nil, unit, destination, token, stopDistance or 2.5)

		if moved then
			return true
		end

		if not singleplayerStarted or matchEnded or not tokenValid(unit,token)then return false end

		-- Last-resort direct movement is only allowed when this exact segment is water-safe.
		-- This prevents the AI from cheating by walking across the river on the hidden Ground.
		local humanoid = unit:FindFirstChildOfClass("Humanoid")
		local root = unit:FindFirstChild("HumanoidRootPart")

		if humanoid and root and root:IsA("BasePart")
			and not segmentCrossesWater(root.Position, destination)
			and not pointInsideWater(destination, Constants.Pathfinding.WaterPadding) then

			return moveDirectSmooth(
				unit,
				humanoid,
				root,
				destination,
				token,
				stopDistance or 2.5
			)
		end

		return false
	end

	function AI.runCastleAssault(unit)
  local special=Constants.Units[unit:GetAttribute("RTS_UnitType")];if special and special.MovementLayer then return false end
  if not singleplayerStarted or matchEnded or not unit or not unit.Parent then return false end
  local now=os.clock()
  if unit:GetAttribute("RTS_Busy")==true or now<(unit:GetAttribute("RTS_AIRetryAfter")or 0)then return false end
  local castle=AI.humanCastle();local def=Constants.Units[unit:GetAttribute("RTS_UnitType")]
  if not castle or not castle.Parent or not def then return false end
  if def.CombatClass=="ShieldInfantry"and(def.AttackDamage or 0)<=0 then return AI.aiScreenUnit(unit,castle)end
  if not(def.CanAttackBuildings or def.CanAttackUnits)then return false end
  local origin=getObjectPosition(unit)
  local goal=origin and attackApproachPoint(origin,castle,math.max(3,def.AttackRange or 0))
  if not goal then return false end
  local token=nextToken(unit)
  unit:SetAttribute("RTS_AIObjective","DestroyCastle")
  unit:SetAttribute("RTS_AITargetSlot",ensurePlayerState(aiBrain.HumanPlayer).PlayerSlot)
  unit:SetAttribute("RTS_AIRetryAfter",now+8)
  -- Castle spawn locations are authored map objectives; actual targets are still
  -- acquired through AI vision. The shared navigator owns bridges and detours.
  V9.attackMove(aiController,unit,goal,token)
  return true
 end

function AI.aiExpansion()
  if not V9.Expansion then return end
  local state=ensurePlayerState(aiController);local reserve=65
  local enemyAir=false;for _,u in AI.aiEnemyUnits()do if u:GetAttribute("RTS_TargetLayer")=="Air"and AI.canSee(u)then enemyAir=true;break end end
  local function build(kind)
   if AI.aiCompletedBuilding(kind)>0 or state.Gold<Constants.Buildings[kind].GoldCost+reserve then return end
   local builder=AI.aiChooseBuilder();if not builder then return end
   local cf=AI.aiFindBuildCF(kind,builder)
   if cf and V9.Expansion:canBuild(kind,cf)then AI.aiCreateBuilding(kind,cf,builder)end
  end
  if enemyAir then build("SkywardTower")end
  if AI.aiCountBuilding("Farm")>=3 and #AI.aiUnits("Combat")>=5 then build("Aviary")end
  if AI.aiCountBuilding("Farm")>=4 and state.Gold>=300 then build("Bank")end
  if AI.aiCountBuilding("Farm")>=2 and #AI.aiUnits("Combat")>=4 and AI.aiCompletedBuilding("Barracks")>0 then -- pass 190: traps only after production exists
   local cavalry=0;for _,enemy in AI.aiEnemyUnits()do if AI.canSee(enemy)and(enemy:GetAttribute("RTS_CombatClass")=="Cavalry"or enemy:GetAttribute("RTS_CombatClass")=="RangedCavalry")then cavalry+=1 end end
   local trap=cavalry>=3 and"CaltropTrap"or"SnareTrap"
   if AI.aiCountBuilding(trap)<(aiBrain.Choke and 3 or 2)then -- pass 230: one more in the choke
    local builder=AI.aiChooseBuilder();local cf=builder and AI.aiFindBuildCF(trap,builder);if cf then AI.aiCreateBuilding(trap,cf,builder)end
   end
  end
  if map:GetAttribute("RTS_NavalEnabled")and AI.aiCountBuilding("Farm")>=(AI.navalFocus()and 1 or 2)then
   local first,second="OceanDock","Dock" -- the Dockyard trains ships; the Shipyard (Dock) only repairs them
   build(first)
   if AI.aiCompletedBuilding(first)>0 or AI.aiCountBuilding(first)==0 and state.Gold>=Constants.Buildings[second].GoldCost+reserve+60 then build(second)end
   if(AI.aiCompletedBuilding("Dock")>0 or AI.aiCompletedBuilding("OceanDock")>0)and AI.aiCountBuilding("NavalResearch")<1 then build("NavalResearch")end
  end
  local chartHouse=AI.aiBuildings("NavalResearch",true)[1]
  if chartHouse and not chartHouse:GetAttribute("RTS_Researching")then
   for _,id in Constants.NavyResearchOrder76 do local r=Constants.Upgrades[id]
    local ok=require(RTS.RTSNavyResearch76).researchAllowed(Constants,id,function(k)return V9.hasUpgrade(aiController,k)end)
    if not V9.hasUpgrade(aiController,id)and ok and state.Gold>=r.GoldCost+reserve then V9.beginResearch(aiController,id,chartHouse);break end
   end
  end
  if AI.aiCompletedBuilding("Aviary")>0 then AI.aiTrain(#AI.aiUnits("Gryphon")<2 and"Gryphon"or"Wyvern")end
  if AI.aiCompletedBuilding("Dock")>0 then
   local island=not AI.landReachable()
   local ferries=#AI.aiUnits("Ferry")
   if island and ferries<2 then AI.aiTrain("Ferry")
   elseif #AI.aiUnits("FishingBoat")<2 then AI.aiTrain("FishingBoat")
   elseif ferries<1 and #AI.aiUnits("Combat")>=6 then AI.aiTrain("Ferry")
   elseif #AI.aiUnits("RiverScout")<1 then AI.aiTrain("RiverScout")
   elseif #AI.aiUnits("ArrowGalley")<(island and 3 or 2)and #AI.aiUnits("Combat")>=4 then AI.aiTrain("ArrowGalley")end
  end
  if AI.aiCompletedBuilding("OceanDock")>0 then
   if #AI.aiUnits("PatrolShip")<2 then AI.aiTrain("PatrolShip")elseif #AI.aiUnits("Destroyer")<2 then AI.aiTrain("Destroyer")elseif #AI.aiUnits("Cruiser")<1 then AI.aiTrain("Cruiser")elseif #AI.aiUnits("Battleship")<1 then AI.aiTrain("Battleship")end
  end
  local sites=map:FindFirstChild("NavalSites")
  for _,u in AI.aiUnits("FishingBoat")do if u:GetAttribute("RTS_Busy")~=true and(u:GetAttribute("RTS_FishingIncome")or 0)==0 then
   local selected,score
   for _,spot in sites and sites:GetChildren()or{}do if spot:GetAttribute("RTS_FishingSpot")then
    local occupied=false;for _,other in unitsFolder:GetChildren()do if other~=u and other:GetAttribute("RTS_UnitType")=="FishingBoat"and(other:GetPivot().Position-spot.Position).Magnitude<6 then occupied=true;break end end
    local distance=distanceXZ(u:GetPivot().Position,spot.Position)
    if not occupied and(not score or distance<score)then selected=spot;score=distance end
   end end
   if selected then task.spawn(moveUnitAlongPath,aiController,u,selected.Position,nextToken(u),2)end
  end end
  for _,id in {"NetWeaving","HullBracing","ObsidianHulls","SkyHarness"}do local r=Constants.Upgrades[id];local b=AI.aiBuildings(r.Building,true)[1]
   if b and not b:GetAttribute("RTS_Researching")and not V9.hasUpgrade(aiController,id)and state.Gold>=r.GoldCost+reserve then V9.beginResearch(aiController,id,b);break end
  end
  local bank=AI.aiBuildings("Bank",true)[1]
  if bank then
   local loan=V9.Expansion.Loans[aiController.UserId]
   if loan and state.Gold>=loan.Owed+reserve then V9.Expansion:repay(aiController)
   elseif not loan and state.Gold<90 and AI.aiCountBuilding("Farm")>=3 and #AI.aiUnits("Combat")>=3 then V9.Expansion:borrow(aiController,100)end
  end
  AI.runFleet()
 end
 -- Navy for bots. A story chapter can ask for a navy-first bot (RTSCampaign NavalFocus).
 function AI.navalFocus()
  local chapter=V9.Match and V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
  return chapter~=nil and chapter.NavalFocus==true
 end
 -- While true the navy-first bot banks gold for its Dockyard.
 function AI.navalSaving()
  return AI.navalFocus()and map:GetAttribute("RTS_NavalEnabled")==true and AI.aiCountBuilding("OceanDock")<1
 end
 -- Places a water structure like a player's build order (same placement, cost and capacity checks)
 -- and hands it to the Work Boat; the construction service sails the boat to clear water in range.
 -- free: a story chapter pre-pays it (the raiders already hold the bay).
 function AI.aiWaterWork(kind,cf,boat,queued,free)
  local def=Constants.Buildings[kind];local factory=FACTORIES[kind]
  if not def or not factory or not boat or not boat.Parent or not(free or AI.aiCanPayBuilding(kind))then return false end
  local team=ensurePlayerState(aiController).TeamId
  local supported
  if def.WaterPlacement or def.WaterTrap107 then supported=require(RTS.RTSNavalFeatures107).waterPlacement(map,cf,def.Size)
  else supported=require(RTS.RTSPlacementGeometry130).resolve(map,kind,team,cf,def.Size)end
  if not supported then return false end
  cf=supported
  if require(RTS.RTSPlacementGeometry130).noBuild(map,kind,team,cf,def.Size)then return false end
  if V9.Expansion and not V9.Expansion:canBuild(kind,cf)then return false end
  if not V9.Army:canBuild(aiController,cf,def.Size,kind)then return false end
  if currentBuildWeight(aiController)+(def.BuildWeight or 0)>buildCapacityCap(aiController)+.001 then return false end
  local clear,trees=areaIsClear(cf,def.Size,nil,kind)
  if not clear then return false end
  local state=ensurePlayerState(aiController);local cost=free and 0 or(def.GoldCost or 0)
  state.Gold-=cost
  local building=factory(aiController,cf)
  if not building then state.Gold+=cost;return false end
  building:SetAttribute("RTS_AIControlled",true);building:SetAttribute("RTS_BuildSurfaceY",cf.Position.Y);building:SetAttribute("RTS_PurchaseGold",cost)
  building.Parent=buildingsFolder
  V9.clearSiteTrees(building,kind,team,cf,def.Size,trees)
  ensureBuildingClickTarget(building,Vector3.new(1,1,1))
  building.Destroying:Connect(function()task.defer(sendAllStates)end)
  constructBuilding(aiController,building,def,boat,queued==true)
  print(string.format("[RTS AI] Water works: %s",kind))
  return true
 end
 -- Level spots on a ring around a point (placement resolves the real height).
 function AI.ring(center,radii,count)
  local list={}
  for _,r in radii do for i=0,count-1 do local a=i/count*math.pi*2;list[#list+1]=CFrame.new(center+Vector3.new(math.cos(a)*r,0,math.sin(a)*r))end end
  return list
 end
 -- Two dry bank spots facing each other across the narrowest water near a point, within chain span.
 -- Rivers are built from many small water tiles, so it walks out from a water point in several
 -- directions until it reaches land on both sides and keeps the shortest crossing.
 function AI.chainSites(near)
  local span=(Constants.Buildings.HarborChainPost.ChainMaxSpan or 70)-4
  local nav=V9.Expansion and V9.Expansion.Nav;if not nav then return {}end
  local waters={}
  for _,w in map:GetDescendants()do if w:IsA("BasePart")and w:GetAttribute("RTS_MapObjectType")=="Water"and not w:GetAttribute("RTS_Lava63")and distanceXZ(w.Position,near)<=140 then waters[#waters+1]=w end end
  table.sort(waters,function(a,b)return distanceXZ(a.Position,near)<distanceXZ(b.Position,near)end)
  local function bank(from,dir)for s=2,span,2 do if not nav:waterAt(from+dir*s,0)then return from+dir*(s+3)end end end
  local crossings={}
  for i=1,math.min(12,#waters)do
   local c=waters[i].Position
   for k=0,7 do
    local angle=k/8*math.pi;local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
    local a,b=bank(c,dir),bank(c,-dir)
    if a and b and distanceXZ(a,b)<=span then crossings[#crossings+1]={CFrame.new(a),CFrame.new(b),Span=distanceXZ(a,b)}end
   end
  end
  table.sort(crossings,function(x,y)return x.Span<y.Span end)
  return crossings -- shortest crossings first
 end
 -- A Work Boat builds a Fishing Harbor beside a working skiff, a Coastal Battery by the Dockyard once
 -- enemy ships are about, and a Harbor Chain across the nearest channel. Fire Ships answer an enemy
 -- fleet or chain. A navy-first story bot does all of it early.
 function AI.aiNavalWorks()
  if map:GetAttribute("RTS_NavalEnabled")~=true or AI.aiCompletedBuilding("OceanDock")<1 then return end
  local state=ensurePlayerState(aiController);local focus=AI.navalFocus()
  local seen,enemyChain=0,nil
  for _,e in AI.aiEnemyUnits()do
   local d=Constants.Units[e:GetAttribute("RTS_UnitType")]
   if e:GetAttribute("RTS_TargetLayer")=="Sea"and d and d.CanAttackUnits and AI.canSee(e)then seen+=1 end
  end
  for _,c in require(script.Parent.RTSHarborChain).Active do if c.Team~=aiBrain.TeamId then enemyChain=c end end
  if #AI.aiUnits("WorkBoat")<1 then AI.aiTrain("WorkBoat")end
  if(seen>=2 or enemyChain)and #AI.aiUnits("FireShip")<2 then AI.aiTrain("FireShip")end
  for _,f in AI.aiUnits("FireShip")do if f:GetAttribute("RTS_Busy")~=true and os.clock()>=(f:GetAttribute("RTS_AIRetryAfter")or 0)then
   local goal,best
   for _,e in AI.aiEnemyUnits()do if e:GetAttribute("RTS_TargetLayer")=="Sea"and AI.canSee(e)then
    local d=distanceXZ(f:GetPivot().Position,e:GetPivot().Position);if not best or d<best then best,goal=d,e:GetPivot().Position end
   end end
   if not goal and enemyChain then goal=(enemyChain.A+enemyChain.B)/2 end
   if goal then f:SetAttribute("RTS_AIRetryAfter",os.clock()+6);task.spawn(moveUnitAlongPath,aiController,f,goal,nextToken(f),1)end
  end end
  if os.clock()<(aiBrain.NextWaterWork or 0)then return end
  local boat;for _,b in AI.aiUnits("WorkBoat")do if b:GetAttribute("RTS_Busy")~=true then boat=b;break end end
  if not boat then return end
  aiBrain.NextWaterWork=os.clock()+6
  local reserve=focus and 30 or 80
  local function afford(kind,n)return state.Gold>=Constants.Buildings[kind].GoldCost*(n or 1)+reserve end
  if Constants.BuildingLimits.FishingHarbor~=0 and AI.aiCountBuilding("FishingHarbor")<1 and afford("FishingHarbor")then -- 0: removed from the game
   for _,s in AI.aiUnits("FishingBoat")do if(s:GetAttribute("RTS_FishingIncome")or 0)>0 then
    for _,cf in AI.ring(s:GetPivot().Position,{10,16},8)do if AI.aiWaterWork("FishingHarbor",cf,boat)then return end end
   end end
  end
  local dock=AI.aiBuildings("OceanDock",true)[1]
  if not dock or(seen==0 and not focus)then return end
  -- the navy-first story bot's first battery and first two chain posts are pre-paid by the chapter
  local storyBattery=focus and not aiBrain.StoryBattery
  if AI.aiCountBuilding("CoastalBattery")<(focus and 2 or 1)and(storyBattery or afford("CoastalBattery"))then
   for _,cf in AI.ring(dock:GetPivot().Position,{14,20},10)do
    if AI.aiWaterWork("CoastalBattery",cf,boat,false,storyBattery)then aiBrain.StoryBattery=aiBrain.StoryBattery or focus;return end
   end
  end
  local posts=AI.aiBuildings("HarborChainPost",false)
  local storyChain=focus and(aiBrain.StoryPosts or 0)<2
  if #posts<2 and(storyChain or afford("HarborChainPost",2-#posts))then
   -- place what is missing at the shortest crossing that takes it (a post already standing counts)
   for n,pair in AI.chainSites(dock:GetPivot().Position)do
    if n>5 then break end
    local placed=0
    for _,site in {pair[1],pair[2]}do
     local taken=false;for _,p in posts do if distanceXZ(p:GetPivot().Position,site.Position)<8 then taken=true end end
     if not taken and AI.aiWaterWork("HarborChainPost",site,boat,placed>0,storyChain)then
      placed+=1;if storyChain then aiBrain.StoryPosts=(aiBrain.StoryPosts or 0)+1 end
     end
    end
    if placed>0 then return end
   end
  end
 end
function AI.aiDevelopment()
  AI.aiNavalWorks() -- water works claim gold before new ships
  AI.aiExpansion()
  local state=ensurePlayerState(aiController)
  -- Price-aware discretionary budget: keep two counters and a replacement worker funded.
  local reserve=math.max(45,(Constants.Units.Spearman.GoldCost or 20)*2+(Constants.Units.Builder.GoldCost or 10))
  local mature=AI.aiCountBuilding("Farm")>=3
  local forge=AI.aiCountBuilding("Farm")>=2 and AI.aiCompletedBuilding("Blacksmith")>0 -- pass 201: weapons and armour come early
  if mature or forge then
   -- Each producer can work; eligibility and doctrine exclusions use the same shared rules as humans.
   local candidates={}
   local units=AI.aiUnits("All")
   local focusActors=table.clone(units);for _,b in buildingsFolder:GetChildren()do if isOwnedByPlayer(aiController,b)then focusActors[#focusActors+1]=b end end;local focusCastle=AI.aiCastle();if focusCastle then focusActors[#focusActors+1]=focusCastle end
   local tactical=V9.TacticalResearch and V9.TacticalResearch:aiChoices(units,AI.aiEnemyUnits())or{}
   for order,id in ipairs(Constants.UpgradeOrder)do local r=Constants.Upgrades[id]
    local ok=V9.ResearchRules78.allowed(Constants,id,function(k)return V9.hasUpgrade(aiController,k)end,function(k)
     for _,b in buildingsFolder:GetChildren()do if isOwnedByPlayer(aiController,b)and b:GetAttribute("RTS_Researching")==k then return true end end
     return false
    end)
    ok=ok and require(RTS.RTSForge36).botWants(r,function(k)return V9.hasUpgrade(aiController,k)end,aiBrain.ForgeStyle)
    if ok and state.Gold>=r.GoldCost+reserve then
     local relevance=0
     for _,u in units do local ud=Constants.Units[u:GetAttribute("RTS_UnitType")]
      for _,m in r.Modifiers78 or{}do if(m.Units and table.find(m.Units,u:GetAttribute("RTS_UnitType")))or(ud and m.Group==ud.CombatClass)then relevance+=1;break end end
     end
     local focusScore=V9.FocusResearch145 and V9.FocusResearch145:aiScore(id,focusActors)
     local smithy=r.Building=="Blacksmith"and 50 or 0 -- Blacksmith upgrades lead the research list
     if(mature or smithy>0)and tactical[id]~=false and(not focusScore or focusScore>=0)and(not r.Modifiers78 or relevance>0)then candidates[#candidates+1]={Id=id,Score=(tactical[id]or focusScore or relevance*10)+smithy-order*.01}end
    end
   end
   table.sort(candidates,function(a,b)return a.Score>b.Score end)
   local started=0
   for _,entry in candidates do
    local r=Constants.Upgrades[entry.Id]
    for _,b in buildingsFolder:GetChildren()do
     if isOwnedByPlayer(aiController,b)and b:GetAttribute("RTS_UnderConstruction")~=true and not b:GetAttribute("RTS_Researching")and not b:GetAttribute("RTS_UpgradeFinishes")and V9.ResearchRules78.supports(r,b:GetAttribute("RTS_BuildingType"))and state.Gold>=r.GoldCost+reserve then
      local completed=V9.beginResearch(aiController,entry.Id,b);if completed or b:GetAttribute("RTS_Researching")==entry.Id then started+=1;print("[RTS AI] Researching "..(r.DisplayName or entry.Id).." at the "..b:GetAttribute("RTS_BuildingType"))end;break
     end
    end
    if started>=2 then break end
   end
  end
  local D=V9.Development;if not D then return end
  if mature and #AI.aiUnits("Combat")>=4 then
   for _,farm in ipairs(AI.aiBuildings("Farm",true))do
    local level=farm:GetAttribute("RTS_Level")or 1
    local upgrade=Constants.BuildingLevels.Farm[level]
    if level<Constants.Buildings.Farm.MaxLevel and upgrade and state.Gold>=upgrade.Cost+reserve then
     if D:upgrade(aiController,farm)then break end
    end
   end
   local markets=AI.aiBuildings("Market",true);local principal=Constants.Investments.Amounts[1]
   if markets[1]and state.Gold>=principal+reserve+Constants.Units.Wizard.GoldCost then D:invest(aiController,markets[1],principal)end
   -- Producer research is selected above with shared prerequisite and doctrine checks.
  end
  local targets={}
  for _,b in ipairs(AI.aiEnemyBuildings())do if b:GetAttribute("RTS_BuildingType")=="Farm"and AI.canSee(b)then targets[#targets+1]=b end end
  for _,u in ipairs(AI.aiUnits("Thief"))do
   if u:GetAttribute("RTS_Busy")~=true and(u:GetAttribute("RTS_TheftCooldownUntil")or 0)<=workspace:GetServerTimeNow()then
    local f=AI.nearestObject(u:GetPivot().Position,targets)
    if f then attackUnit(aiController,u,f,nextToken(u))end
   end
  end
  for _,b in ipairs(AI.aiBuildings("SpellFactory",true))do
   local j=D.Spells[b];local enemy=nearestEnemyUnit(b,80)
   local wounded,missing;local ally
   for _,u in AI.aiUnits("All")do
    local pos=getObjectPosition(u);local gap=(u:GetAttribute("RTS_MaxHealth")or 0)-(u:GetAttribute("RTS_Health")or 0)
    if pos and distanceXZ(pos,b:GetPivot().Position)<=80 and u:GetAttribute("RTS_Garrisoned")~=true then
     if gap>25 and(not missing or gap>missing)then wounded,missing=u,gap end
     if(Constants.Units[u:GetAttribute("RTS_UnitType")].AttackDamage or 0)>0 then ally=ally or u end
    end
   end
   if j then
    local healing=j.Id=="HealingAura"or j.Id=="Mending"
    local offensiveBuff=j.Id=="BattleCry"or j.Id=="Rally"
    local target
    if healing then target=wounded elseif offensiveBuff then target=ally else target=enemy end
    if j.Id=="SiegeBreaker"and not(enemy and enemy:GetAttribute("RTS_CombatClass")=="Siege")then target=nil end -- pass 226: wait for siege
    if target and AI.canSee(target)then D:cast(aiController,b,target:GetPivot().Position)end
   else
    local id
    if wounded and missing>=65 then id="HealingAura"
    elseif enemy and AI.canSee(enemy)then
     local n=0;for _,u in V9.Spatial:query(enemy:GetPivot().Position,11,"Unit")do if isEnemy(b,u)and V9.canOwnerSee(aiController,u)then n+=1 end end
     if enemy:GetAttribute("RTS_CombatClass")=="Siege"then id="SiegeBreaker" -- pass 226
     elseif n>=5 then id="Meteor"
     elseif n>=3 then id="FrostNova"
     elseif enemy:GetAttribute("RTS_CombatClass")=="Cavalry"then id="Lightning"
     elseif ally then id="BattleCry"else id="Cinder"end
    end
    if id and ensurePlayerState(aiController).Gold>=Constants.Spells[id].Cost+45 then D:prepareSpell(aiController,b,id)end
   end
  end
 end
 function AI.guidedOpening149(combat, elapsed, defending)
  if not V9.Match or not V9.Match.Guided or elapsed >= 155 then return false end
  local field = require(RTS.RTSOpeningGround160).field(map)
  if not field then return false end
  local probe = aiBrain.OpeningProbe149
  if probe then
   local unit = probe.Unit
   if not unit.Parent or (unit:GetAttribute("RTS_Health") or 0)<=0 then return true end
   if defending or not tokenValid(unit, probe.Token) then return true end
   local position = getObjectPosition(unit)
   if not position then return true end
   if probe.Stage=="Approach" and elapsed>=probe.At+12 and (position-field.Position).Magnitude<18 then
    local castle = AI.humanCastle()
    local toward = castle and getObjectPosition(castle)
    if toward then
     probe.Stage, probe.At, probe.Token = "Skirmish", elapsed, nextToken(unit)
     V9.attackMove(aiController,unit,field.Position:Lerp(toward,V9.FightFirst and 0.85 or 0.28),probe.Token)
    end
   elseif (probe.Stage=="Approach" and elapsed>=probe.At+27) or (probe.Stage=="Skirmish" and elapsed>=probe.At+20) then
    local castle = AI.aiCastle()
    local home = castle and getObjectPosition(castle)
    if home then
     probe.Stage, probe.Token = "Retreat", nextToken(unit)
     local fallback = field.Position:Lerp(home,0.78)
     local retreatToken = probe.Token
     task.spawn(function() AI.forceMoveStage(unit,fallback,retreatToken,4,"OpeningRetreat") end)
    end
   end
   return true
  end
  -- pass 231: fight-first scouts leave as the prologue (about 29 s) ends; the player already has troops
  if defending or elapsed<(V9.FightFirst and 28 or 56) then return true end
  local human = aiBrain.HumanPlayer
  if elapsed<80 and not V9.FightFirst then
   if countCompletedBuilding(human,"Farm")<1 then return true end
   local hasTroop = false
   for _, unit in unitsFolder:GetChildren() do
    local kind = unit:GetAttribute("RTS_UnitType")
    local def = Constants.Units[kind]
    if unit:GetAttribute("RTS_OwnerUserId")==human.UserId and (unit:GetAttribute("RTS_Health") or 0)>0
     and def and def.CanAttackUnits and (def.AttackDamage or 0)>0 and kind~="King" and kind~="Commander" then
     hasTroop = true
     break
    end
   end
   if not hasTroop then return true end
  end
  local choice
  for _, unit in combat do
   local def = Constants.Units[unit:GetAttribute("RTS_UnitType")]
   if def and def.CanAttackUnits and not def.MovementLayer and (def.AttackDamage or 0)>0
    and not unit:GetAttribute("RTS_Busy") then
    choice = choice or unit
    if def.CombatClass=="Cavalry" then choice=unit;break end
   end
  end
  if choice then
   local token = nextToken(choice)
   aiBrain.OpeningProbe149 = {Unit=choice, Token=token, At=elapsed, Stage="Approach"}
   choice:SetAttribute("RTS_AIObjective","OpeningPatrol")
   V9.attackMove(aiController,choice,field.Position,token)
  end
  return true
 end

 -- pass 192: the army gathers at a rally point, marches as one wave to a staging point, then
 -- assaults; a beaten wave falls back to regroup, and fast troops raid enemy farms.
 local Tactics=require(RTS.RTSBotTactics)
 local function facts(list)
  local out={}
  for _,u in list do local d=Constants.Units[u:GetAttribute("RTS_UnitType")]
   out[#out+1]={Health=tonumber(u:GetAttribute("RTS_Health"))or 0,Damage=d and d.AttackDamage or 0}
  end
  return out
 end
 local function centre(list)
  local sum,n=Vector3.zero,0
  for _,u in list do local p=getObjectPosition(u);if p then sum+=p;n+=1 end end
  return n>0 and sum/n or nil
 end
 -- pass 193: research finished so far (the first wave waits for TechBeforeAttack of these)
 function AI.techDone()
  local n=0
  for _,id in Constants.UpgradeOrder do if V9.hasUpgrade(aiController,id)then n+=1 end end
  return n
 end
 -- Strength of every enemy fighter the bot has seen and that is still alive (no peeking through fog).
 function AI.enemySeenStrength()
  aiBrain.Seen=aiBrain.Seen or setmetatable({},{__mode="k"})
  for _,e in AI.aiEnemyUnits()do local d=Constants.Units[e:GetAttribute("RTS_UnitType")]
   if d and(d.AttackDamage or 0)>0 and not d.CanBuild and AI.canSee(e)then aiBrain.Seen[e]=true end
  end
  local list={}
  for e in aiBrain.Seen do if e.Parent and(tonumber(e:GetAttribute("RTS_Health"))or 0)>0 then list[#list+1]=e else aiBrain.Seen[e]=nil end end
  return Tactics.strength(facts(list))
 end
 -- Where the King stands guard in the opening: the claimed central farm, until the first wave leaves
 -- or the enemy took the plot.
 function AI.kingPost()
  local claim=aiBrain.CentreClaim
  if not claim or aiBrain.AttackWave>0 or aiBrain.Wave or not claim.Spot.Parent then return nil end
  if V9.FarmOccupancy[claim.Spot]==true then
   local ours=false
   for _,b in buildingsFolder:GetChildren()do if isOwnedByPlayer(aiController,b)and b:GetAttribute("RTS_BuildingType")=="Farm"and distanceXZ(b:GetPivot().Position,claim.Spot.Position)<8 then ours=true;break end end
   if not ours then aiBrain.CentreClaim=nil;return nil end
  elseif claim.Done then return nil end
  -- guard beside the plot, on our side: a King standing on it blocks the Farm's footprint ("Clear site") forever
  local spot=claim.Spot.Position;local own=AI.aiCastle();local o=own and getObjectPosition(own)
  local d=o and Vector3.new(o.X-spot.X,0,o.Z-spot.Z)
  return d and d.Magnitude>20 and AI.landPoint(spot+d.Unit*16,d.Unit)or spot
 end
 function AI.kingOpening()
  local king=AI.aiKing();local post=AI.kingPost()
  if not post or not king or not king.Parent or king:GetAttribute("RTS_Busy")==true then return end
  local hp=(tonumber(king:GetAttribute("RTS_Health"))or 0)/math.max(1,tonumber(king:GetAttribute("RTS_MaxHealth"))or 1)
  if hp<=(Constants.SingleplayerAI.KingRetreatHealth or .38)then return end -- aiCommandArmy brings a hurt King home
  local p=getObjectPosition(king)
  if p and distanceXZ(p,post)>14 and os.clock()>=(aiBrain.CentreClaim.NextOrder or 0)then
   aiBrain.CentreClaim.NextOrder=os.clock()+4
   local token=nextToken(king);king:SetAttribute("RTS_AIObjective","CentreClaim")
   task.spawn(function()AI.forceMoveStage(king,post,token,10,"Centre claim")end)
  end
 end
 -- pass 230: with a choke point on our side the army gathers just behind the guard holding its mouth
 function AI.rallyPoint()
  local c=aiBrain.Choke
  if c then return AI.landPoint(c.Anchor-c.Facing*12,-c.Facing)end
  return AI.homeRally()
 end
 function AI.homeRally()
  local own=AI.aiCastle();local enemy=AI.humanCastle()
  local a=own and getObjectPosition(own);local b=enemy and getObjectPosition(enemy)
  if not a or not b then return a end
  local d=Vector3.new(b.X-a.X,0,b.Z-a.Z)
  return d.Magnitude>1 and AI.landPoint(a+d.Unit*math.min(30,d.Magnitude*.2),-d.Unit)or a
 end
 -- A clear standing spot on dry floor near p, stepping back along `back` (toward home) past water, cliffs and props.
 function AI.landPoint(p,back)
  for i=0,8 do local q=p+back*(i*8)
   local at=V9.Construction.Options.StandClear(Vector3.new(q.X,p.Y,q.Z))
   if at and not pointInsideWater(at,1)then return at-Vector3.new(0,3,0)end
  end
  return p
 end
 function AI.stagingPoint()
  local own=AI.aiCastle();local enemy=AI.humanCastle()
  local a=own and getObjectPosition(own);local b=enemy and getObjectPosition(enemy)
  if not a or not b then return nil end
  local d=Vector3.new(b.X-a.X,0,b.Z-a.Z)
  return d.Magnitude>1 and AI.landPoint(b-d.Unit*math.min(70,d.Magnitude*.4),-d.Unit)or nil
 end
 local function send(unit,point,attack,objective)
  if not unit.Parent or not point then return end
  local token=nextToken(unit);unit:SetAttribute("RTS_AIObjective",objective)
  unit:SetAttribute("RTS_AIRetryAfter",os.clock()+4)
  if attack then V9.attackMove(aiController,unit,point,token)else task.spawn(moveUnitAlongPath,aiController,unit,point,token,4)end
 end
 -- Can our troops walk to the enemy at all (bridges count, water does not)? Measured once per match, in the background.
 function AI.landReachable()
  if aiBrain.LandReach~=nil then return aiBrain.LandReach end
  local a,b=AI.rallyPoint(),AI.stagingPoint()
  if not a or not b then return true end
  aiBrain.LandReach=true
  task.spawn(function()
   local reach=AI.landPath(a,b)~=nil
   aiBrain.LandReach=reach;print("[RTS AI] Land route to the enemy: "..(reach and"yes"or"no, ferrying troops"))
  end)
  return true
 end
 -- Walkable waypoints from a to b (ramps and bridges yes, water and mountains no), or nil. Yields.
 function AI.landPath(a,b)
  local costs=table.clone(Constants.Pathfinding.Costs or{});costs.Water=math.huge;costs.SnowMountain157=math.huge;costs.LockedGate=math.huge
  local path=PathfindingService:CreatePath({AgentRadius=Constants.Pathfinding.AgentRadius,AgentHeight=Constants.Pathfinding.AgentHeight,AgentCanJump=Constants.Pathfinding.AgentCanJump,Costs=costs})
  local ok=pcall(function()path:ComputeAsync(a,b)end)
  local points=ok and path.Status==Enum.PathStatus.Success and{}or nil
  if points then local prev=a;for _,w in path:GetWaypoints()do if segmentCrossesWater(prev,w.Position)then points=nil;break end;points[#points+1]=w.Position;prev=w.Position end end
  path:Destroy()
  return points
 end
 -- A sea landing for this wave: idle empty ferries, water near our rally and water near the enemy's staging ground.
 -- With a land route, every second wave lands behind the lines instead of walking.
 function AI.planLanding()
  if map:GetAttribute("RTS_NavalEnabled")~=true or not V9.Expansion then return nil end
  if AI.landReachable()and aiBrain.AttackWave%2==0 then return nil end
  local ferries={}
  for _,f in AI.aiUnits("Ferry")do if V9.Expansion:passengerCount(f)==0 then ferries[#ferries+1]=f end end
  if #ferries==0 then return nil end
  local nav,def=V9.Expansion.Nav,Constants.Units.Ferry
  local rally,staging=AI.rallyPoint(),AI.stagingPoint()
  local entry=rally and nav:nearest("Sea",rally,90,nil,false,def)
  local exit=staging and nav:nearest("Sea",staging,110,nil,false,def)
  if not entry or not exit or distanceXZ(entry,exit)<40 then return nil end
  local home=Vector3.new(rally.X-entry.X,0,rally.Z-entry.Z);home=home.Magnitude>1 and home.Unit or Vector3.zAxis
  return{Ferries=ferries,Entry=entry,Exit=exit,Shore=AI.landPoint(entry+home*12,home)}
 end
 local function sail(boat,at)
  local token=nextToken(boat);boat:SetAttribute("RTS_AIObjective","Landing")
  task.spawn(moveUnitAlongPath,aiController,boat,at,token,3)
 end
 -- Embark -> Sail -> (unload) -> the wave's normal Assault/March from the beachhead.
 function AI.runLanding(wave,alive)
  local L=wave.Landing;local now=os.clock()
  local ferries={};for _,f in L.Ferries do if f.Parent and(tonumber(f:GetAttribute("RTS_Health"))or 0)>0 then ferries[#ferries+1]=f end end
  local function finish(why)
   for _,f in ferries do if V9.Expansion:passengerCount(f)==0 then sail(f,L.Entry)end end
   wave.Landing=nil;wave.Stage=wave.Staging and not wave.Plots and"March"or"Assault";wave.At=now
   for _,u in alive do u:SetAttribute("RTS_AIRetryAfter",0)end
   print("[RTS AI] Landing: "..why)
  end
  if #ferries==0 then return finish("ferries lost")end
  if wave.Stage=="Embark"then
   local ready=true
   for _,f in ferries do local p=getObjectPosition(f)
    if p and distanceXZ(p,L.Entry)>14 then ready=false;if f:GetAttribute("RTS_Busy")~=true then sail(f,L.Entry)end end
   end
   local onShore=0
   for _,u in alive do local p=getObjectPosition(u) -- troops wait on the shore by the ferries
    if p and distanceXZ(p,L.Shore)<=30 then onShore+=1 end
    if p and u:GetAttribute("RTS_Garrisoned")~=true and distanceXZ(p,L.Shore)>20 and u:GetAttribute("RTS_Busy")~=true and now>=(u:GetAttribute("RTS_AIRetryAfter")or 0)then send(u,L.Shore,false,"Embark")end
   end
   if ready and not L.BoardAt and(onShore>=math.ceil(#alive*.6)or now-wave.At>45)then
    local ids={};for _,u in alive do if u:GetAttribute("RTS_Garrisoned")~=true then ids[#ids+1]=u:GetAttribute("RTS_NetworkId")end end
    for _,f in ferries do V9.Expansion:board(aiController,f,ids)end
    L.BoardAt=now
   end
   if not L.BoardAt and now-wave.At>75 then return finish("ferries could not reach the shore, marching instead")end
   if L.BoardAt and now-L.BoardAt>=14 then
    local aboard=0;for _,f in ferries do aboard+=V9.Expansion:passengerCount(f)end
    if aboard==0 then return finish("nobody boarded, marching instead")end
    for _,u in alive do if u:GetAttribute("RTS_Garrisoned")~=true then wave.Units[u]=nil;send(u,AI.rallyPoint(),false,"Rally")end end -- the rest wait for the next wave
    for _,f in ferries do if V9.Expansion:passengerCount(f)>0 then sail(f,L.Exit)end end
    wave.Stage="Sail";wave.At=now;L.SailAt=now
    print(string.format("[RTS AI] Landing: %d troops aboard, sailing.",aboard))
   end
   return
  end
  -- Sail: unload at the far shore, then fight from there
  local aboard=0
  for _,f in ferries do local n=V9.Expansion:passengerCount(f)
   if n>0 then
    aboard+=n;local p=getObjectPosition(f)
    if p and distanceXZ(p,L.Exit)<=18 then
     if not V9.Expansion:unload(aiController,f)and f:GetAttribute("RTS_Busy")~=true then
      -- no clear bank here: try water a little along the shore toward the enemy
      local foe=AI.humanCastle();local fp=foe and getObjectPosition(foe)
      local nudge=fp and V9.Expansion.Nav:nearest("Sea",p:Lerp(fp,.15),40,nil,false,Constants.Units.Ferry)
      if nudge then L.Exit=nudge;sail(f,nudge)end
     end
    elseif f:GetAttribute("RTS_Busy")~=true then sail(f,L.Exit)end
   end
  end
  if aboard==0 then
   local landed=0;for _,u in alive do if u.Parent then landed+=1 end end
   return finish(string.format("%d troops ashore",landed))
  end
  if now-L.SailAt>120 then for _,f in ferries do V9.Expansion:unload(aiController,f)end end
 end
 -- Warships: escort a landing, hit what they can see, else bombard enemy buildings standing by the water.
 function AI.runFleet()
  local landing=aiBrain.Wave and aiBrain.Wave.Landing
  local nav=V9.Expansion and V9.Expansion.Nav
  for _,u in AI.aiUnits("All")do
   local def=Constants.Units[u:GetAttribute("RTS_UnitType")]
   if def and def.MovementLayer=="Sea"and def.CanAttackUnits and u:GetAttribute("RTS_Busy")~=true then
    local p=getObjectPosition(u);local target,best
    for _,enemy in AI.aiEnemyUnits()do local ep=getObjectPosition(enemy)
     if ep and p and validAttackTarget(def,enemy)and AI.canSee(enemy)then local d=distanceXZ(p,ep);if d<=90 and(not best or d<best)then target,best=enemy,d end end
    end
    if not target and p and nav and os.clock()>=(u:GetAttribute("RTS_AIRetryAfter")or 0)then
     u:SetAttribute("RTS_AIRetryAfter",os.clock()+8)
     if landing then sail(u,landing.Stage=="Embark"and landing.Entry or landing.Exit)
     else -- a building we have seen whose walls the ship can reach from water
      for _,b in AI.aiEnemyBuildings()do local bp=getObjectPosition(b)
       if bp and AI.canSee(b)and validAttackTarget(def,b)and nav:nearest("Sea",bp,(def.AttackRange or 20)-2,nil,false,def)then local d=distanceXZ(p,bp);if not best or d<best then target,best=b,d end end
      end
     end
    end
    if target then attackUnit(aiController,u,target,nextToken(u))end
   end
  end
 end
 function AI.enemyFarmPlots()
  local enemy=AI.humanCastle();local own=AI.aiCastle()
  local ep=enemy and getObjectPosition(enemy);local op=own and getObjectPosition(own)
  local list={}
  if not ep or not op then return list end
  for _,plot in farmSpots:GetChildren()do if plot:IsA("BasePart")then
   local p=plot.Position;local toEnemy=distanceXZ(p,ep)
   -- stay outside the Castle's own arrows: early troops die to it in two shots
   if toEnemy<distanceXZ(p,op)and toEnemy>(Constants.Buildings.Castle and Constants.Buildings.Castle.AttackRange or 30)+20 then list[#list+1]={Position=p,Distance=toEnemy}end
  end end
  -- a plot with an enemy Farm we have seen is worth the trip; an empty one is not
  aiBrain.SeenFarms=aiBrain.SeenFarms or setmetatable({},{__mode="k"})
  for _,b in buildingsFolder:GetChildren()do if b:GetAttribute("RTS_BuildingType")=="Farm"and b:GetAttribute("RTS_TeamId")~=aiBrain.TeamId and AI.canSee(b)then aiBrain.SeenFarms[b]=true end end
  for _,e in list do for b in aiBrain.SeenFarms do if b.Parent and distanceXZ(getObjectPosition(b)or Vector3.zero,e.Position)<8 then e.Farm=true end end end
  table.sort(list,function(a,b)if a.Farm~=b.Farm then return a.Farm==true end;return a.Distance<b.Distance end)
  return list
 end
 local function inWave(unit)return aiBrain.Wave and aiBrain.Wave.Units[unit]or aiBrain.Raid and aiBrain.Raid.Units[unit]or aiBrain.Guard and aiBrain.Guard[unit]or aiBrain.Hold and aiBrain.Hold[unit]end
 -- pass 200: battle sense. A wave keeps a formation (shields in front, archers behind, horses on the wings),
 -- sizes up every fight with counters before it commits, holds or falls back when it would lose,
 -- and its ranged troops step back from melee and focus the enemies they counter.
 local Counters=require(RTS.RTSCounters190)
 local function unitDef(u)return Constants.Units[u:GetAttribute("RTS_UnitType")]end
 local function battleFacts(list)
  local out={}
  for _,u in list do local d=unitDef(u);if d then out[#out+1]={Health=tonumber(u:GetAttribute("RTS_Health"))or 0,Damage=d.AttackDamage or 0,Def=d}end end
  return out
 end
 -- Send every free troop to its formation slot around anchor; returns how many already stand there.
 function AI.formationOrders(alive,anchor,facing,attack,skip)
  local roles={};for i,u in alive do roles[i]=Tactics.role(unitDef(u))end
  local slots=Tactics.slots(roles)
  local right=facing:Cross(Vector3.yAxis)
  local now,settled=os.clock(),0
  local up=Vector3.new(0,12,0)
  local base=V9.Navigation.Geometry:floor(anchor+up);base=base and base.Position or anchor
  for i,u in alive do
   -- Slots sit on the floor; one that falls off a ramp onto another level (or into water) closes up on the anchor.
   local slot=V9.Navigation.Geometry:floor(base+right*slots[i].X+facing*slots[i].Z+up)
   local goal=slot and math.abs(slot.Position.Y-base.Y)<=6 and not pointInsideWater(slot.Position,.5)and slot.Position or base
   local p=getObjectPosition(u)
   if p and distanceXZ(p,goal)<=7 then settled+=1
   elseif not(skip and skip[u])and u:GetAttribute("RTS_Busy")~=true and now>=(u:GetAttribute("RTS_AIRetryAfter")or 0)then
    send(u,goal,attack,"Formation");u:SetAttribute("RTS_AIRetryAfter",now+2.5)
   end
  end
  return settled
 end
 -- March the formation toward goal in steps, waiting for stragglers; true once the formation stands on goal.
 function AI.waveAdvance(wave,alive,goal)
  local mid=centre(alive);if not mid or not goal then return false end
  wave.Anchor=wave.Anchor or mid
  -- The anchor walks the troops' own path (up ramps, over bridges), not the straight line, which runs into cliffs and lakes.
  if wave.PathGoal~=goal then wave.PathGoal=goal;wave.Path=AI.landPath(wave.Anchor,goal)or{goal};wave.PathIndex=1 end
  while wave.PathIndex<#wave.Path and distanceXZ(wave.Anchor,wave.Path[wave.PathIndex])<=2 do wave.PathIndex+=1 end
  local target=wave.Path[wave.PathIndex]
  local to=Vector3.new(target.X-wave.Anchor.X,0,target.Z-wave.Anchor.Z)
  if to.Magnitude>2 then wave.Facing=to.Unit end
  local facing=wave.Facing or Vector3.new(0,0,-1)
  local settled=AI.formationOrders(alive,wave.Anchor,facing,true)
  if wave.PathIndex==#wave.Path and to.Magnitude<=2 then return true end
  if settled>=math.ceil(#alive*.6)or os.clock()-(wave.StepAt or 0)>10 then
   -- 16 studs along the path, through as many waypoints as that takes
   local at,left,i=wave.Anchor,16,wave.PathIndex
   while left>0 do
    local p=wave.Path[i];local d=distanceXZ(at,p)
    if d<=left then at,left=p,left-d;if i==#wave.Path then break end;i+=1
    else local f=V9.Navigation.Geometry:floor(at+Vector3.new(p.X-at.X,0,p.Z-at.Z).Unit*left+Vector3.new(0,12,0));at=f and f.Position or p;left=0 end
   end
   wave.Anchor,wave.PathIndex,wave.StepAt=at,i,os.clock()
  end
  return false
 end
 -- Enemies near the wave: decide Attack / Hold / Retreat and give the micro orders. True when it handled the tick.
 function AI.waveBattle(wave,alive,near)
  if #near==0 then wave.HoldSince=nil;return false end
  local mid,foe=centre(alive),centre(near);if not mid or not foe then return false end
  local ours,theirs=Tactics.matchup(battleFacts(alive),battleFacts(near),Counters.isCounter)
  local call=Tactics.engage(ours,theirs)
  local closest=math.huge
  for _,e in near do local ep=getObjectPosition(e);if ep then for _,u in alive do local q=getObjectPosition(u);if q then closest=math.min(closest,distanceXZ(ep,q))end end end end
  if call=="Hold"and closest<10 then call="Attack"end -- blades already crossed: turning around only feeds them free hits
  local why="Outmatched"
  if call=="Hold"then
   wave.HoldSince=wave.HoldSince or os.clock()
   if os.clock()-wave.HoldSince>30 then call,why="Retreat","Stand-off"end -- stalemate: go home and grow the next wave
  else wave.HoldSince=nil end
  if call=="Retreat"then
   for _,u in alive do send(u,AI.rallyPoint(),false,"Regroup")end
   aiBrain.Wave=nil;aiBrain.AttackWave+=1;aiBrain.RegroupUntil=os.clock()+25
   print(string.format("[RTS AI] %s (%.0f vs %.0f with counters): pulling back to regroup.",why,ours,theirs))
   return true
  end
  if wave.LastCall~=call then wave.LastCall=call;print(string.format("[RTS AI] Battle call: %s (%.0f vs %.0f with counters).",call,ours,theirs))end
  local facing=Vector3.new(foe.X-mid.X,0,foe.Z-mid.Z);facing=facing.Magnitude>1 and facing.Unit or(wave.Facing or Vector3.new(0,0,-1))
  wave.Facing=facing
  wave.Anchor=call=="Hold"and(wave.Anchor or mid)or foe-facing*4
  local hasFront=false
  for _,u in alive do if Tactics.role(unitDef(u))=="Front"then hasFront=true;break end end
  local handled,now={},os.clock()
  for _,u in alive do
   local d=unitDef(u);local p=getObjectPosition(u);local role=Tactics.role(d)
   if d and p and d.Ranged and(role=="Back"or role=="Siege"or role=="Support")then
    local nearest,nearestAt,list=nil,nil,{}
    for _,e in near do local ep,ed=getObjectPosition(e),unitDef(e);if ep and ed then
     local dist=distanceXZ(p,ep)
     if not ed.Ranged and(not nearest or dist<nearest)then nearest,nearestAt=dist,ep end
     list[#list+1]={Distance=dist,Health=tonumber(e:GetAttribute("RTS_Health"))or 0,MaxHealth=tonumber(e:GetAttribute("RTS_MaxHealth"))or 1,Countered=Counters.isCounter(d,ed),Unit=e}
    end end
    if Tactics.shouldKite(nearest,hasFront,d.AttackRange)and now>=(u:GetAttribute("RTS_AIKiteAfter")or 0)then
     local away=Vector3.new(p.X-nearestAt.X,0,p.Z-nearestAt.Z);away=away.Magnitude>.1 and away.Unit or -facing
     u:SetAttribute("RTS_AIKiteAfter",now+2.5)
     send(u,p+away*9-facing*3,false,"Kite");u:SetAttribute("RTS_AIRetryAfter",now+1.6);handled[u]=true
    elseif now>=(u:GetAttribute("RTS_AIFocusAfter")or 0)then
     local i=Tactics.focusTarget(list,(d.AttackRange or 0)+4)
     if i then
      u:SetAttribute("RTS_AIFocusAfter",now+1.5);u:SetAttribute("RTS_AIObjective","Focus")
      attackUnit(aiController,u,list[i].Unit,nextToken(u));handled[u]=true
     end
    else handled[u]=true end -- keep shooting the focus target
   elseif d and p and role=="Flank"and call=="Attack"and now>=(u:GetAttribute("RTS_AIFocusAfter")or 0)then
    -- horses ride around the line for the archers and siege
    local best,bestD
    for _,e in near do local ed,ep=unitDef(e),getObjectPosition(e)
     if ed and ep and ed.Ranged then local dist=distanceXZ(p,ep);if not bestD or dist<bestD then best,bestD=e,dist end end
    end
    if best then u:SetAttribute("RTS_AIFocusAfter",now+2);u:SetAttribute("RTS_AIObjective","Flank");attackUnit(aiController,u,best,nextToken(u));handled[u]=true end
   end
  end
  AI.formationOrders(alive,wave.Anchor,facing,true,handled)
  return true
 end
-- pass 209: the middle farms are fought over all game. A guard squad (level.CentreGuard troops, kept out of the
 -- waves) defends a middle farm we hold, retakes one the enemy holds when it can win that fight, claims a free one
 -- (the build order then plants it, see aiFindEmptyFarmSpot), or stands on ours.
 function AI.centrePlots()
  if aiBrain.CentrePlots then return aiBrain.CentrePlots end
  local list={}
  local ownC,foeC=AI.aiCastle(),AI.humanCastle();local own,foe=ownC and getObjectPosition(ownC),foeC and getObjectPosition(foeC)
  if farmSpots and own then for _,spot in farmSpots:GetChildren()do if spot:IsA("BasePart")then
   -- tagged central plots, or (untagged maps) any plot about as far from both Castles
   local middle=spot:GetAttribute("RTS_CentralContested")==true or spot:GetAttribute("RTS_FarmPlanRole153")=="central"
   if not middle and foe and spot:GetAttribute("RTS_HomePlayerSlot")==nil then
    middle=math.abs(distanceXZ(spot.Position,own)-distanceXZ(spot.Position,foe))<=distanceXZ(own,foe)*.15
   end
   if middle then list[#list+1]=spot end
  end end end
  aiBrain.CentrePlots=list
  return list
 end
 function AI.runCentre(combat,level)
  local want=level.CentreGuard or 0
  local plots=want>0 and AI.centrePlots()or{}
  local own=AI.aiCastle();local op=own and getObjectPosition(own)
  if #plots==0 or #combat<want+2 or not op then aiBrain.Guard=nil;return end -- a small army fights as one
  aiBrain.Guard=aiBrain.Guard or{}
  local guard={}
  for u in aiBrain.Guard do if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then guard[#guard+1]=u else aiBrain.Guard[u]=nil end end
  for _,u in combat do
   if #guard>=want then break end
   if not inWave(u)and u:GetAttribute("RTS_UnitType")~="King"then aiBrain.Guard[u]=true;guard[#guard+1]=u end
  end
  local info={}
  for i,spot in plots do
   local ours,theirs=false,false
   for _,b in buildingsFolder:GetChildren()do if b:GetAttribute("RTS_BuildingType")=="Farm"and distanceXZ(b:GetPivot().Position,spot.Position)<8 then
    if isOwnedByPlayer(aiController,b)then ours=true elseif b:GetAttribute("RTS_TeamId")~=aiBrain.TeamId then theirs=true end
   end end
   local near={}
   for _,e in AI.aiEnemyUnits()do local d,p=unitDef(e),getObjectPosition(e)
    if d and not d.CanBuild and p and distanceXZ(p,spot.Position)<=32 and AI.canSee(e)then near[#near+1]=e end
   end
   info[i]={Ours=ours,Theirs=theirs,Empty=not ours and not theirs and V9.FarmOccupancy[spot]~=true and V9.plotBurnt(spot)<=0,Threat=Tactics.strength(facts(near)),Distance=distanceXZ(spot.Position,op)}
  end
  local i,job=Tactics.centreTask(info,Tactics.strength(facts(guard)))
  if not i then return end
  local spot=plots[i]
  if job=="Claim"and(not aiBrain.CentreClaim or aiBrain.CentreClaim.Spot~=spot or aiBrain.CentreClaim.Done)then aiBrain.CentreClaim={Spot=spot}end
  if job~=aiBrain.GuardJob or spot~=aiBrain.GuardSpot then
   aiBrain.GuardJob,aiBrain.GuardSpot=job,spot
   print(string.format("[RTS AI] Middle farms: %s with %d troops.",job,#guard))
  end
  local now=os.clock()
  for _,u in guard do local p=getObjectPosition(u)
   if p and u:GetAttribute("RTS_Busy")~=true and now>=(u:GetAttribute("RTS_AIRetryAfter")or 0)and distanceXZ(p,spot.Position)>(job=="Hold"and 14 or 6)then
    send(u,spot.Position,true,"Centre"..job)
   end
  end
 end
 -- pass 230: defence. Find the choke point (bridge, ramp, mountain pass, gate) on our half of the walking route to the
 -- enemy, once per match in the background: walk the route the troops would take and measure how wide the walkable
 -- ground is every 6 studs, using the same floor/cliff/water/obstacle test as unit movement.
 function AI.corridorWidth(probe,p,side)
  local total=0
  for s=-1,1,2 do
   local last=p
   for i=1,8 do
    local q=p+side*(s*i*3)
    if not V9.Navigation.Geometry:trace(probe,last,q)then break end
    last=q;total+=3
   end
  end
  return total
 end
 function AI.findChoke()
  if aiBrain.Choke~=nil then return aiBrain.Choke end
  aiBrain.Choke=false -- false: measuring, or an open map
  local a,b=AI.homeRally(),AI.stagingPoint()
  local probe=AI.aiKing()or AI.aiUnits("Combat")[1]
  if not a or not b or not probe then aiBrain.Choke=nil;return false end
  task.spawn(function()
   local route=AI.landPath(a,b)
   if not route or #route<2 then print("[RTS AI] Choke point: no land route.");return end
   table.insert(route,1,a)
   local samples,along,carry={},0,0
   for k=2,#route do
    local p0,p1=route[k-1],route[k];local seg=distanceXZ(p0,p1)
    local dir=Vector3.new(p1.X-p0.X,0,p1.Z-p0.Z)
    if dir.Magnitude>=.1 then
     dir=dir.Unit
     local t=carry
     while t<=seg do
      if not probe.Parent then return end
      local p=p0:Lerp(p1,t/math.max(seg,.01))
      samples[#samples+1]={Along=along+t,Width=AI.corridorWidth(probe,p,Vector3.new(-dir.Z,0,dir.X)),Position=p,Facing=dir}
      t+=6
      if #samples%6==0 then task.wait()end
     end
     carry=t-seg;along+=seg
    end
   end
   local i=Tactics.chokePoint(samples,along)
   local tier=AI.fortTier()
   if tier>=2 then -- pass 234: Normal and harder bots start well up the road and push on from there (AI.frontTick)
    aiBrain.Road={Samples=samples,Total=along}
    if not i or samples[i].Along<along*.3 then i=Tactics.linePick(samples,along,Tactics.FrontFrac[tier][1])or i end
    if i then AI.setLine(i,1);return end
   end
   if not i then print(string.format("[RTS AI] Choke point: none (open ground, %d samples over %.0f studs).",#samples,along));return end
   local m=samples[Tactics.chokeMouth(samples,i)]
   aiBrain.Choke={Point=samples[i].Position,Anchor=m.Position,Facing=samples[i].Facing,Width=samples[i].Width,Along=samples[i].Along}
   print(string.format("[RTS AI] Choke point: %d studs wide, %.0f studs from home along the road (route %.0f). Holding its mouth at (%.0f, %.0f).",
    samples[i].Width,samples[i].Along,along,m.Position.X,m.Position.Z))
  end)
  return false
 end
 -- pass 234: fortress, guard, rally point and traps all follow aiBrain.Choke, so moving it moves the whole front.
 function AI.setLine(i,stage)
  local road=aiBrain.Road;local s=road.Samples[i]
  local m=road.Samples[s.Width<=30 and Tactics.chokeMouth(road.Samples,i)or i]
  aiBrain.Choke={Point=s.Position,Anchor=m.Position,Facing=s.Facing,Width=s.Width,Along=s.Along}
  aiBrain.Lines=aiBrain.Lines or{};aiBrain.Lines[stage]=i
  aiBrain.LineStage=stage;aiBrain.LineAt=os.clock();aiBrain.FortSkip=nil;aiBrain.NextFrontTick=nil
  print(string.format("[RTS AI] Front line %d: %.0f%% of the way to the enemy, %d studs wide, at (%.0f, %.0f).",stage,s.Along/math.max(1,road.Total)*100,s.Width,m.Position.X,m.Position.Z))
 end
 function AI.frontTick(combat)
  local road,c,now=aiBrain.Road,aiBrain.Choke,os.clock()
  if not road or not c or now<(aiBrain.NextFrontTick or 0)then return end
  aiBrain.NextFrontTick=now+2
  local stage=aiBrain.LineStage or 1
  local fracs=Tactics.FrontFrac[AI.fortTier()];if not fracs then return end
  local near,ours={},{}
  for _,e in AI.aiEnemyUnits()do local d,p=unitDef(e),getObjectPosition(e)
   if d and not d.CanBuild and not d.MovementLayer and p and distanceXZ(p,c.Anchor)<=50 and AI.canSee(e)then near[#near+1]=e end end
  for _,u in combat do local p=getObjectPosition(u);if p and distanceXZ(p,c.Anchor)<=50 then ours[#ours+1]=u end end
  local core=0
  for _,kind in {"SentryTower","WallTower"}do for _,b in AI.aiBuildings(kind,true)do local p=getObjectPosition(b);if p and distanceXZ(p,c.Anchor)<=22 then core+=1 end end end
  -- while the first research is still running, two lines are enough: the gold belongs to the forge
  local max=aiBrain.AttackWave==0 and(AI.level().TechBeforeAttack or 0)>AI.techDone()and math.min(2,#fracs)or #fracs
  local step=Tactics.frontMove({Stage=stage,Max=max,Since=now-(aiBrain.LineAt or now),Core=core,Army=#combat,
   Ours=Tactics.strength(facts(combat)),Seen=AI.enemySeenStrength(),Near=Tactics.strength(facts(near)),Local=Tactics.strength(facts(ours))})
  if step==0 then return end
  if step<0 then -- back to the last line we fortified; its towers still stand there
   for k=stage-1,1,-1 do if aiBrain.Lines[k]then AI.setLine(aiBrain.Lines[k],k);return end end
   return
  end
  local i=Tactics.linePick(road.Samples,road.Total,fracs[stage+step])
  -- the first line may be a choke beyond the next stage's spot: never step "forward" to somewhere behind us
  if not i or road.Samples[i].Along<=c.Along+8 then aiBrain.LineStage=stage+1;return end
  AI.setLine(i,stage+1)
 end
 -- The line the home guard holds: the choke's mouth, else the old rally point facing the enemy.
 function AI.holdLine()
  local c=aiBrain.Choke
  if c then return c.Anchor,c.Facing end
  local own,foe=AI.aiCastle(),AI.humanCastle();local a,b=own and getObjectPosition(own),foe and getObjectPosition(foe)
  local r=AI.homeRally()
  if not r or not a or not b then return nil end
  local d=Vector3.new(b.X-a.X,0,b.Z-a.Z)
  return r,d.Magnitude>1 and d.Unit or Vector3.zAxis
 end
 -- A small guard (shields, spears and archers, not horses or siege) keeps the line while waves are out.
 -- Enemies reaching the line are fought there by the guard and by every troop at home. True while fighting.
 function AI.runHold(combat)
  AI.findChoke()
  local anchor,facing=AI.holdLine()
  if not anchor then return false end
  aiBrain.Hold=aiBrain.Hold or{}
  local want=Tactics.homeGuard(#combat,AI.fortTier())
  local hold={}
  for u in aiBrain.Hold do if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 and #hold<want then hold[#hold+1]=u else aiBrain.Hold[u]=nil end end
  for _,u in combat do
   if #hold>=want then break end
   local role=Tactics.role(unitDef(u))
   if not inWave(u)and u:GetAttribute("RTS_UnitType")~="King"and role~="Flank"and role~="Siege"then aiBrain.Hold[u]=true;hold[#hold+1]=u end
  end
  local near={}
  for _,e in AI.aiEnemyUnits()do local d,p=unitDef(e),getObjectPosition(e)
   if d and not d.CanBuild and not d.MovementLayer and p and distanceXZ(p,anchor)<=45 and AI.canSee(e)then near[#near+1]=e end
  end
  if #near==0 then
   if aiBrain.HoldFight then aiBrain.HoldFight=nil;print("[RTS AI] Choke held: the attackers are gone.")end
   if #hold>0 then AI.formationOrders(hold,anchor,facing,true)end
   return false
  end
  -- the fight at the line: the guard and everyone at home (not out on a wave or raid) hold it together
  local fighters={};for _,u in hold do fighters[#fighters+1]=u end
  for _,u in combat do if not aiBrain.Hold[u]and not(aiBrain.Guard and aiBrain.Guard[u])and not(aiBrain.Wave and aiBrain.Wave.Units[u]or aiBrain.Raid and aiBrain.Raid.Units[u])and u:GetAttribute("RTS_UnitType")~="King"then fighters[#fighters+1]=u end end
  if not aiBrain.HoldFight then aiBrain.HoldFight=true;print(string.format("[RTS AI] Holding the line: %d enemies at the choke, %d defenders.",#near,#fighters))end
  local now,handled=os.clock(),{}
  for _,u in fighters do
   local d,p=unitDef(u),getObjectPosition(u);local role=Tactics.role(d)
   if d and p and(role=="Front"or role=="Line"or role=="Flank")and now>=(u:GetAttribute("RTS_AIRetryAfter")or 0)then
    -- melee steps out to block; it does not chase past the choke
    local target=AI.nearestObject(p,near)
    if target then u:SetAttribute("RTS_AIObjective","HoldLine");u:SetAttribute("RTS_AIRetryAfter",now+2.5)
     attackUnit(aiController,u,target,nextToken(u),{Anchor=anchor,Leash=28});handled[u]=true end
   elseif u:GetAttribute("RTS_Busy")==true then handled[u]=true end
  end
  AI.formationOrders(fighters,anchor,facing,true,handled) -- archers keep their place behind the line and shoot
  return true
 end
 -- pass 230: an attack on the base. Every troop at home answers; a wave or raid that is out is called back only when
 -- home cannot win alone (nearest group first).
 function AI.defendOrders(threats,castlePos)
  local threat=Tactics.strength(facts(threats))
  local foe=centre(threats)or castlePos
  local home={}
  for _,u in AI.aiUnits("Combat")do if not(aiBrain.Wave and aiBrain.Wave.Units[u]or aiBrain.Raid and aiBrain.Raid.Units[u])then home[#home+1]=u end end
  local groups,lists={{Home=true,Strength=Tactics.strength(facts(home))}},{home}
  for _,g in {aiBrain.Wave,aiBrain.Raid}do
   if g and not g.Landing then local list={};for u in g.Units do if u.Parent then list[#list+1]=u end end
    local mid=centre(list);if mid then groups[#groups+1]={Strength=Tactics.strength(facts(list)),Distance=distanceXZ(mid,foe),Group=g};lists[#lists+1]=list end
   end
  end
  local pick=Tactics.responders(groups,threat)
  local responders={}
  for i,g in groups do if pick[i]then
   for _,u in lists[i]do responders[#responders+1]=u end
   if g.Group then
    if g.Group==aiBrain.Wave then aiBrain.Wave=nil;aiBrain.RegroupUntil=os.clock()+15 else aiBrain.Raid=nil;aiBrain.NextRaid=os.clock()+60 end
    print(string.format("[RTS AI] Base under attack (%.0f vs %.0f at home): calling the army back to defend.",threat,groups[1].Strength))
   end
  end end
  local now=os.clock()
  for _,unit in responders do
   local pos=unit.Parent and getObjectPosition(unit)
   local target=pos and AI.nearestObject(pos,threats)
   local d=unitDef(unit)
   -- one order per answer: re-ordering every tick resets the swing
   if target and d and not(unit:GetAttribute("RTS_AIObjective")=="Defend"and unit:GetAttribute("RTS_Busy")==true and now<(unit:GetAttribute("RTS_AIRetryAfter")or 0))then
    if d.CombatClass=="ShieldInfantry"and(d.AttackDamage or 0)<=0 then AI.aiScreenUnit(unit,target)
    else
     unit:SetAttribute("RTS_AIObjective","Defend");unit:SetAttribute("RTS_AIRetryAfter",now+3)
     attackUnit(aiController,unit,target,nextToken(unit))
    end
   end
  end
 end
 function AI.runRaid(combat,elapsed,level)
  local raid=aiBrain.Raid
  if raid then
   local alive=0
   for u in raid.Units do
    if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then
     alive+=1
     local hp=(tonumber(u:GetAttribute("RTS_Health"))or 0)/math.max(1,tonumber(u:GetAttribute("RTS_MaxHealth"))or 1)
     if hp<.4 then raid.Units[u]=nil;send(u,AI.rallyPoint(),false,"RaidReturn")
     elseif u:GetAttribute("RTS_Busy")~=true then send(u,raid.Target,true,"Raid")end
    else raid.Units[u]=nil end
   end
   if alive==0 or os.clock()-raid.At>75 then
    for u in raid.Units do send(u,AI.rallyPoint(),false,"RaidReturn")end
    aiBrain.Raid=nil;aiBrain.NextRaid=os.clock()+(AI.fortTier()>=3 and 50 or 90)
   end
   return
  end
  if not level.RaidAfter or elapsed<level.RaidAfter or os.clock()<(aiBrain.NextRaid or 0)then return end
  -- Farm plots are public map layout: raid the enemy-side plot closest to the enemy Castle (not under its walls).
  local plots=AI.enemyFarmPlots()
  local target=plots[1]and plots[1].Position
  if not target then return end
  local fast={}
  for _,u in combat do local d=Constants.Units[u:GetAttribute("RTS_UnitType")]
   if not inWave(u)and d and(d.CombatClass=="Cavalry"or d.CombatClass=="RangedCavalry")then fast[#fast+1]=u end
  end
  if #fast==0 then for _,u in combat do
   if not inWave(u)and u:GetAttribute("RTS_UnitType")=="Swordsman"then fast[#fast+1]=u end
  end end
  if #fast<2 or #combat<6 then return end
  aiBrain.Raid={Units={},Target=target,At=os.clock()}
  for i=1,math.min(AI.fortTier()>=3 and 4 or 3,#fast)do aiBrain.Raid.Units[fast[i]]=true;send(fast[i],target,true,"Raid")end
  print("[RTS AI] Raid launched on an enemy farm plot.")
 end
 function AI.runWave(combat,elapsed,level)
  AI.runRaid(combat,elapsed,level)
  local wave=aiBrain.Wave
  if wave then
   local alive={}
   for u in wave.Units do if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then alive[#alive+1]=u else wave.Units[u]=nil end end
   if #alive==0 then aiBrain.Wave=nil;aiBrain.AttackWave+=1;return end
   local mid=centre(alive)
   local near,fighters={},{}
   for _,e in AI.aiEnemyUnits()do local p=getObjectPosition(e);if p and mid and distanceXZ(p,mid)<=75 and AI.canSee(e)then
    near[#near+1]=e
    local d=unitDef(e);if d and not d.CanBuild and d.CombatClass~="King"then fighters[#fighters+1]=e end -- shield walls count too
   end end
   if wave.Landing then AI.runLanding(wave,alive);return end -- troops aboard can't retreat; the landing finishes or gives up first
   local ours=Tactics.strength(facts(alive))
   if Tactics.shouldRetreat(wave.Start,ours,Tactics.strength(facts(near)),level.RetreatAt)then
    for _,u in alive do send(u,AI.rallyPoint(),false,"Regroup")end
    aiBrain.Wave=nil;aiBrain.AttackWave+=1;aiBrain.RegroupUntil=os.clock()+20
    print(string.format("[RTS AI] Wave beaten (%d left): falling back to regroup.",#alive))
    return
   end
   -- pass 200: an enemy army in sight is fought with formation, counters and micro, not run into
   if AI.waveBattle(wave,alive,fighters)then return end
   if wave.Stage=="March"then
    local arrived=0
    for _,u in alive do local p=getObjectPosition(u);if p and wave.Staging and distanceXZ(p,wave.Staging)<=25 then arrived+=1 end end
    -- the formation marches slower than a loose crowd: give it twice the old 30 s before forcing the assault
    if Tactics.marchDone(arrived,#alive,(os.clock()-wave.At)/2)then
     wave.Stage="Assault";wave.At=os.clock()
     for _,u in alive do u:SetAttribute("RTS_AIRetryAfter",0)end
    else
     AI.waveAdvance(wave,alive,wave.Staging)
     return
    end
   end
   if wave.Plots then
    -- Economy sweep: clear one farm plot after another, then come home and grow the next wave.
    local goal=wave.Plots[wave.PlotIndex]
    if not goal then for _,u in alive do send(u,AI.rallyPoint(),false,"Regroup")end;aiBrain.Wave=nil;aiBrain.AttackWave+=1;return end
    local arrived=0
    for _,u in alive do local p=getObjectPosition(u);if p and distanceXZ(p,goal)<=20 then arrived+=1 end end
    if #near==0 and arrived>=math.ceil(#alive*.5)then
     wave.Clear=wave.Clear or os.clock()
     if os.clock()-wave.Clear>=6 then wave.PlotIndex+=1;wave.Clear=nil end
    else wave.Clear=nil end
    AI.waveAdvance(wave,alive,goal) -- pass 200: sweep in formation too
    return
   end
   for _,u in alive do if u:GetAttribute("RTS_Busy")~=true then AI.runCastleAssault(u)end end
   return
  end
  local rally=AI.rallyPoint();if not rally then return end
  local free,atRally={},0
  for _,u in combat do if not inWave(u)then
   free[#free+1]=u
   local p=getObjectPosition(u)
   if p and distanceXZ(p,rally)<=24 then atRally+=1
   elseif u:GetAttribute("RTS_Busy")~=true and os.clock()>=(u:GetAttribute("RTS_AIRetryAfter")or 0)then send(u,rally,false,"Rally")end
  end end
  local size=Tactics.waveSize(level,aiBrain.AttackWave,Constants.SingleplayerAI.MaxArmySize)
  if aiBrain.Role=="Guard"then size=math.min(size+4,(Constants.SingleplayerAI.MaxArmySize or 28)-2)end
  local counter=os.clock()<(aiBrain.CounterUntil or 0)and Tactics.counterAttack(Tactics.strength(facts(free)),AI.enemySeenStrength(),#free)
  -- pass 234: far stronger than anything we have seen: strike before they rebuild
  if not counter and AI.fortTier()>=2 and elapsed>=level.AssaultDelay*.6 and os.clock()>=(aiBrain.RegroupUntil or 0)
   and Tactics.pressAdvantage(Tactics.strength(facts(free)),AI.enemySeenStrength(),#free,size)then counter=true;print("[RTS AI] Far ahead: pressing the advantage.")
  end
  if counter then aiBrain.CounterUntil=nil;print("[RTS AI] Striking now.")
  elseif elapsed<level.AssaultDelay or os.clock()<(aiBrain.RegroupUntil or 0)or not Tactics.readyToLaunch(atRally,#free,size)then return end
  -- pass 193: the first wave waits for its research; every wave needs an army that outclasses what we have seen
  if not counter and aiBrain.AttackWave==0 and not Tactics.techReady(AI.techDone(),level.TechBeforeAttack,elapsed,level.TechWaitCap)then return end
  if not counter and not Tactics.armyReady(Tactics.strength(facts(free)),AI.enemySeenStrength(),level.StrengthMargin,#free,size,Constants.SingleplayerAI.MaxArmySize)then return end
  local staging=AI.stagingPoint()
  local siege=false
  for _,u in free do local d=Constants.Units[u:GetAttribute("RTS_UnitType")];if d and d.CombatClass=="Siege"then siege=true end end
  local plots=AI.enemyFarmPlots()
  local sweep=(aiBrain.Role=="Raider"or not Tactics.hitCastle(siege,#free))and #plots>0
  local route={};for i=1,math.min(3,#plots)do route[i]=plots[i].Position end
  local landing=AI.planLanding()
  aiBrain.Wave={Units={},Start=Tactics.strength(facts(free)),Stage=landing and"Embark"or(staging and not sweep)and"March"or"Assault",Staging=staging,At=os.clock(),Plots=sweep and route or nil,PlotIndex=1,Landing=landing}
  if landing then for _,u in free do aiBrain.Wave.Units[u]=true end;print(string.format("[RTS AI] Wave %d launched with %d troops -> by sea.",aiBrain.AttackWave+1,#free));return end
  for _,u in free do aiBrain.Wave.Units[u]=true;if sweep then send(u,route[1],true,"Sweep")elseif staging then send(u,staging,true,"March")else AI.runCastleAssault(u)end end
  print(string.format("[RTS AI] Wave %d launched with %d troops -> %s (research done: %d).",aiBrain.AttackWave+1,#free,sweep and"enemy farms"or"enemy Castle",AI.techDone()))
 end

 -- Story beats (RTSCampaign Beat): a warned raid or charge the player can see coming. It runs as an
 -- ordinary wave, so formation, battle calls, retreat and regroup still apply.
 function AI.chapterBeat()
  local chapter=V9.Match and V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
  local beat=chapter and chapter.Beat;local human=aiBrain.HumanPlayer
  if not beat or aiBrain.BeatDone or not human or aiBrain.TeamId==ensurePlayerState(human).TeamId then return end
  local elapsed=os.clock()-(aiBrain.ControlAt or os.clock())
  if not aiBrain.BeatWarned and elapsed>=beat.At-beat.Warn then aiBrain.BeatWarned=true
   if beat.Speaker then V9.storyLine(human,beat.Speaker,beat.Warning)else sendInfo(human,beat.Warning)end -- pass 212: a character warns you
  end
  if elapsed<beat.At then return end
  aiBrain.BeatDone=true
  if aiBrain.Wave then return end
  local units={}
  if beat.Units then
   for i,kind in beat.Units do
    local d=Constants.Units[kind];local cf=AI.spawnCFForSlot(aiBrain.Slot,(i-2)*4)
    if d and d.MovementLayer=="Sea"then -- ships launch from the bot's Dockyard, or not at all
     local dock=AI.aiBuildings("OceanDock",true)[1]
     local p,heading
     if dock and V9.Expansion then p,heading=V9.Expansion:spawn(dock,kind)end
     cf=p and(heading and CFrame.lookAt(p,p+heading)or CFrame.new(p))or nil
    end
    local u=cf and createUnit(aiController,kind,cf);if u then u:SetAttribute("RTS_AIControlled",true);units[#units+1]=u end
   end
  else
   for _,u in AI.aiUnits("Combat")do if u:GetAttribute("RTS_ChapterVanguard")==true and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then units[#units+1]=u end end
  end
  if #units==0 then return end
  local route
  if beat.Target=="Field"then
   local field=require(RTS.RTSOpeningGround160).field(map)
   local own,foe=AI.aiCastle(),AI.humanCastle()
   local a,b=own and getObjectPosition(own),foe and getObjectPosition(foe)
   local point=field and field.Position or(a and b and a:Lerp(b,.5))
   route=point and{point}or nil
  elseif beat.Target=="Harbour"then -- the player's Dockyard or Shipyard, else their Castle
   local goal
   for _,b in buildingsFolder:GetChildren()do local k=b:GetAttribute("RTS_BuildingType")
    if(k=="OceanDock"or k=="Dock")and isOwnedByPlayer(human,b)then goal=getObjectPosition(b);break end
   end
   local castle=AI.humanCastle()
   goal=goal or(castle and getObjectPosition(castle))
   route=goal and{goal}or nil
  end
  aiBrain.Wave={Units={},Start=Tactics.strength(facts(units)),Stage="Assault",At=os.clock(),Plots=route,PlotIndex=1}
  for _,u in units do aiBrain.Wave.Units[u]=true;u:SetAttribute("RTS_AIRetryAfter",0);if route then send(u,route[1],true,"Sweep")else AI.runCastleAssault(u)end end
  if beat.Launch then if beat.LaunchSpeaker or beat.Speaker then V9.storyLine(human,beat.LaunchSpeaker or beat.Speaker,beat.Launch)else sendInfo(human,beat.Launch)end end
  print(string.format("[RTS AI] Story beat: %d troops -> %s.",#units,beat.Target=="Harbour"and"the harbour"or route and"the field"or"the Castle"))
 end

 function AI.aiCommandArmy()
		local humanCastle = AI.humanCastle()
		if not humanCastle then
			print("[RTS AI] Cannot assault: human Castle reference is missing.")
			return
		end

		local combat = AI.aiUnits("Combat")
		if #combat == 0 then
			-- Wait for the economy to recruit an army.
			return
		end

		-- Defend immediately, including during the opening preparation period.
		local defending = AI.aiDefendIfNeeded()
  if aiBrain.WasDefending and not defending then aiBrain.CounterUntil=os.clock()+25 end -- attack beaten off: a short window to strike back
  aiBrain.WasDefending=defending
		local elapsed = os.clock() - aiBrain.StartedAt
  if AI.guidedOpening149(combat,elapsed,defending) then return end
		local level = AI.level()
  AI.runCentre(combat,level) -- pass 209
  AI.frontTick(combat) -- pass 234: push the front line on, or fall back to the one behind
  local holding=not defending and AI.runHold(combat) -- pass 230: guard the choke point; a fight there comes first
  -- pass 234: an army already out keeps fighting while home deals with raiders (AI.defendOrders calls it back when needed)
  if not defending and not holding or aiBrain.Wave then AI.runWave(combat,elapsed,level) end

		-- King follows the combat group but is not counted as an attacking unit.
		local king = AI.aiKing()
		if king and king.Parent and king:GetAttribute("RTS_Busy") ~= true then
			local hp = tonumber(king:GetAttribute("RTS_Health")) or 0
			local maxHP = tonumber(king:GetAttribute("RTS_MaxHealth")) or 1
			local kingTarget

			if hp / maxHP <= (Constants.SingleplayerAI.KingRetreatHealth or 0.38) then
				local ownCastle = AI.aiCastle()
				kingTarget = ownCastle and getObjectPosition(ownCastle)
			else
				local center = Vector3.zero
				local count = 0

				for _, unit in ipairs(combat) do
					local pos = getObjectPosition(unit)
					if pos then
						center += pos
						count += 1
					end
				end

				if count > 0 then
					kingTarget = center / count
				end
				kingTarget = AI.kingPost() or kingTarget -- pass 193: guard the central farm until the first wave
			end

			if kingTarget then
				local token = nextToken(king)
				task.spawn(function()
					AI.forceMoveStage(
						king,
						kingTarget,
						token,
						Constants.SingleplayerAI.KingFollowDistance or 18,
						"King follow"
					)
				end)
			end
		end
	end

	function AI.aiMovementWatchdog()
		for _, unit in ipairs(AI.aiUnits("Combat")) do
			if unit.Parent then
				local root = unit:FindFirstChild("HumanoidRootPart")
				local now = os.clock()

				if root and root:IsA("BasePart") then
					local lastX = tonumber(unit:GetAttribute("RTS_AILastX"))
					local lastY = tonumber(unit:GetAttribute("RTS_AILastY"))
					local lastZ = tonumber(unit:GetAttribute("RTS_AILastZ"))
					local lastMovedAt = tonumber(unit:GetAttribute("RTS_AILastMovedAt")) or now

					if lastX and lastY and lastZ then
						local lastPos = Vector3.new(lastX, lastY, lastZ)
						if (root.Position - lastPos).Magnitude >= 0.75 then
							unit:SetAttribute("RTS_AILastMovedAt", now)
						elseif unit:GetAttribute("RTS_Attacking") == true or(unit:GetAttribute("RTS_RootedUntil")or 0)>workspace:GetServerTimeNow()then
							unit:SetAttribute("RTS_AILastMovedAt", now)
						elseif unit:GetAttribute("RTS_Busy") == true and now - lastMovedAt > 12 then
							-- Whatever order owned this unit has stalled. Cancel it and let the
							-- next AI command tick issue a fresh Castle assault.
							nextToken(unit)
							unit:SetAttribute("RTS_Busy", false)
							unit:SetAttribute("RTS_AILastMovedAt", now)

							unit:SetAttribute("RTS_AIRetryAfter",now+6)
						end
					else
						unit:SetAttribute("RTS_AILastMovedAt", now)
					end

					unit:SetAttribute("RTS_AILastX", root.Position.X)
					unit:SetAttribute("RTS_AILastY", root.Position.Y)
					unit:SetAttribute("RTS_AILastZ", root.Position.Z)
				end
			end
		end
	end

	function AI.aiEconomyTick(elapsedSeconds)
  if not singleplayerStarted or matchEnded then return end
		local state = ensurePlayerState(aiController)
		local income = farmIncomeForPlayer(aiController)*(AI.level().IncomeBonus or 1) -- pass 209: the story boss out-earns you
		state.Gold += income*(elapsedSeconds or Constants.Economy.IncomeInterval)
	end

	function AI.stopSingleplayerAI()
		singleplayerStarted = false
		aiBrain.Generation = (aiBrain.Generation or 0) + 1
		aiBrain.BuildBusy = false
		aiBrain.TrainingBuildings = setmetatable({}, { __mode = "k" })
	end

	function AI.startSingleplayerAI(humanPlayer,forcedSlot,role)
		if singleplayerStarted then return end
  aiBrain.Role=role -- "Guard" holds its rally point for bigger waves; "Raider" goes for Farms

		local humanState = ensurePlayerState(humanPlayer)
		local aiSlot = forcedSlot or AI.findOpponentSlotForPlayer(humanPlayer)
		if not aiSlot then
			sendInfo(humanPlayer, "Singleplayer AI could not start: no enemy Castle was recognized on this saved map.")
			return
		end

		local aiCastleObject = slotCastles[aiSlot]
		local aiTeamId = modeInfo.Teams[aiSlot] or(aiCastleObject and tonumber(aiCastleObject:GetAttribute("RTS_TeamId")))
		if not aiTeamId then
			aiTeamId = (humanState.TeamId == 1) and 2 or 1
		end

		singleplayerStarted = true
		local generation = aiBrain.Generation or 0
		aiBrain.StartedAt = os.clock()
		aiBrain.Slot = aiSlot
		aiBrain.TeamId = aiTeamId
		aiBrain.Ally = aiTeamId==humanState.TeamId
		aiBrain.HumanPlayer = humanPlayer
		local styles=require(RTS.RTSForge36).Elements;aiBrain.ForgeStyle=styles[math.random(#styles)] -- the damage type this bot plays
		aiBrain.BuildBusy = false
		aiBrain.FortBusy=nil;aiBrain.FortSkip=nil;aiBrain.FortNeed=nil;aiBrain.LastFortAt=nil;aiBrain.LastFortDecision=nil
		aiBrain.LastBuildDecision = 0
		aiBrain.LastTrainDecision = 0
		aiBrain.LastCommand = 0
		aiBrain.LastEconomy = os.clock()
		aiBrain.AttackWave = 0

		local aiState = ensurePlayerState(aiController)
		aiState.PlayerSlot = aiSlot
		aiState.TeamId = aiTeamId
		aiState.Gold = Constants.SingleplayerAI.StartingGold or Constants.Economy.StartingGold
		V9.Secrets[aiController.UserId] = {}
  local covenants=Constants.King.PerkOrder
  V9.setSecret(aiController,"RTS_KingPerk_1",covenants[math.random(1,#covenants)])
  V9.setSecret(aiController,"RTS_PerkLocked",true)
  -- story chapters give enemy bots a free vanguard; normal bots pay for their starting units
  local chapter=V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
  if chapter and chapter.EnemyGold and aiTeamId~=humanState.TeamId then aiState.Gold+=chapter.EnemyGold end -- story head start (e.g. raiders who already hold a harbour)
  local vanguard=chapter and chapter.EnemyUnits and aiTeamId~=humanState.TeamId and chapter.EnemyUnits or nil
  if chapter and chapter.Boss and chapter.Boss.Covenant and aiTeamId~=humanState.TeamId then V9.setSecret(aiController,"RTS_KingPerk_1",chapter.Boss.Covenant)end -- pass 209
  local startingUnits=vanguard or AI.level().StartingUnits
  -- pass 209: a boss gets its starting army for free
  if not vanguard and not AI.level().FreeStart then for _,kind in ipairs(startingUnits) do aiState.Gold-=V9.unitQuote(aiController,kind).GoldCost end end
  -- story cutscenes film the enemy Castle, which fog hides from the client; its authored spot is public map layout
  local intro=chapter and chapter.Intro or V9.Match.Guided and require(RTS.RTSStoryCast).Prologue.Intro -- pass 212: the tutorial's prologue films it too
  if intro and aiTeamId~=humanState.TeamId and aiCastleObject and not RTS:GetAttribute("RTS_StoryEnemyCastle")then
   RTS:SetAttribute("RTS_StoryEnemyCastle",getObjectPosition(aiCastleObject))
   -- show the real Castle (not a placeholder) while the intro films it
   RTS:SetAttribute("RTS_StoryRevealUntil",workspace:GetServerTimeNow()+require(RTS.RTSCutscene).length(#intro)+8)
  end
		aiState.PendingHousing = 0

		slotPlayers[aiSlot] = aiController
		AI.configureAICastle(aiSlot, aiTeamId)
  aiBrain.Wave=nil;aiBrain.Raid=nil;aiBrain.RegroupUntil=nil;aiBrain.NextRaid=nil;aiBrain.Seen=nil;aiBrain.CentreClaim=nil;aiBrain.Guard=nil;aiBrain.CentrePlots=nil;aiBrain.GuardJob=nil;aiBrain.GuardSpot=nil
  aiBrain.ControlAt=nil;aiBrain.BeatWarned=nil;aiBrain.BeatDone=nil;aiBrain.NextWaterWork=nil;aiBrain.StoryBattery=nil;aiBrain.StoryPosts=nil
  aiBrain.Choke=nil;aiBrain.Road=nil;aiBrain.Lines=nil;aiBrain.LineStage=nil;aiBrain.LineAt=nil;aiBrain.NextFrontTick=nil;aiBrain.FarmGuardSkip=nil;aiBrain.Hold=nil;aiBrain.HoldFight=nil;aiBrain.LastHP=nil;aiBrain.HitAt=nil -- pass 230
  if AI.level().CentreRush and farmSpots and aiCastleObject then
   local plots={}
   for _,spot in AI.centrePlots()do plots[#plots+1]={Position=spot.Position,Spot=spot,Taken=V9.FarmOccupancy[spot]==true}end
   local pick=require(RTS.RTSBotTactics).centrePlot(plots,getObjectPosition(aiCastleObject))
   if pick then aiBrain.CentreClaim={Spot=pick.Spot};print("[RTS AI] Opening: the King escorts a Builder to claim the central farm.")end
  end

		if not AI.hasOwnedUnitType(aiController.UserId, "King") then
			local king = createUnit(aiController, "King", AI.spawnCFForSlot(aiSlot, 0))
			if king then
				king:SetAttribute("RTS_IsUniqueKing", true)
				king:SetAttribute("RTS_AIControlled", true)
			end
		end

		-- The AI starts viable but not overloaded: two workers and a tiny defensive force.
		for index, unitType in ipairs(startingUnits) do
			local unit = createUnit(aiController, unitType, AI.spawnCFForSlot(aiSlot, (index - 2.5) * 4))
			if unit then unit:SetAttribute("RTS_AIControlled", true);if vanguard then unit:SetAttribute("RTS_ChapterVanguard",true)end end
		end
		if V9.FightFirst then -- one free scout for the opening fight (AI.guidedOpening149)
			local scout = createUnit(aiController, "Swordsman", AI.spawnCFForSlot(aiSlot, 4))
			if scout then scout:SetAttribute("RTS_AIControlled", true) end
		end



		print(string.format(
			"[RTS AI] SMART AI STARTED • slot P%d • team %d • castle=%s • farm spots=%d",
			aiSlot,
			aiTeamId,
			tostring(aiCastleObject ~= nil),
			farmSpots and #farmSpots:GetChildren() or 0
			))

		local objectiveCastle = AI.humanCastle()
		local objectivePosition = objectiveCastle and getObjectPosition(objectiveCastle)
		local aiCastlePosition = aiCastleObject and getObjectPosition(aiCastleObject)

		print(string.format(
			"[RTS AI] PRIMARY OBJECTIVE • enemy Castle found=%s • target slot=P%d • combat units=%d • bridges=%d",
			tostring(objectiveCastle ~= nil),
			objectiveCastle and(objectiveCastle:GetAttribute("RTS_PlayerSlot")or 0)or 0,
			#AI.aiUnits("Combat"),
			#bridgeParts
			))

		if objectivePosition and aiCastlePosition then
			print(string.format(
				"[RTS AI] Castle distance %.1f studs • direct route crosses water=%s",
				(Vector3.new(objectivePosition.X,0,objectivePosition.Z) - Vector3.new(aiCastlePosition.X,0,aiCastlePosition.Z)).Magnitude,
				tostring(segmentCrossesWater(aiCastlePosition, objectivePosition))
				))
		end

		-- Do not wait for an economy/build cycle before the first military order.
		task.delay(AI.level().AssaultDelay, function()
			if singleplayerStarted and not matchEnded and generation == (aiBrain.Generation or 0) then
				AI.aiCommandArmy()
			end
		end)

		task.spawn(function()
   -- story chapters open with a cutscene: bots wait it out so the player loses no time
   if intro then task.wait(require(RTS.RTSCutscene).length(#intro))end -- the tutorial's prologue too (pass 212)
   aiBrain.ControlAt=os.clock()
			while singleplayerStarted and not matchEnded and generation == (aiBrain.Generation or 0) do
				local think = AI.level().ThinkInterval
				task.wait(think)

				local castle = AI.aiCastle()
				if not castle or not castle.Parent or (tonumber(castle:GetAttribute("RTS_Health")) or 0) <= 0 then
     if generation~=(aiBrain.Generation or 0)or matchEnded or #AI.aiUnits("Combat")==0 then break end
     -- A team may still have living Castles: surviving bot troops keep fighting.
     AI.aiMovementWatchdog();AI.aiHealArmy();AI.aiUseHospital()
     local now=os.clock()
     if now-aiBrain.LastCommand>=(Constants.SingleplayerAI.CommandInterval or 2.25)then aiBrain.LastCommand=now;AI.aiCommandArmy()end
     continue
				end

				if generation ~= (aiBrain.Generation or 0) or matchEnded then break end
				local now = os.clock()				if #V9.Kings:choices(aiController)==0 then V9.setSecret(aiController,"RTS_KingPerk_1","WarDrums");V9.setSecret(aiController,"RTS_PerkLocked",true)end


    -- Income is paid by the shared match heartbeat, on the same tick as human players.

    if now-(aiBrain.LastDevelopment or 0)>=8 then aiBrain.LastDevelopment=now;AI.aiDevelopment()end
				AI.aiMovementWatchdog()
				AI.kingOpening()
				AI.chapterBeat()
				AI.aiRetreatWorkersFromThreats()
				AI.aiRepairDamagedBuilding()
				AI.aiHealArmy()
				AI.aiUseHospital()

				if not aiBrain.BuildBusy
					and now - aiBrain.LastBuildDecision >= (Constants.SingleplayerAI.BuildDecisionInterval or 2) then
					aiBrain.LastBuildDecision = now
					AI.aiChooseBuildOrder()
				end
				if now-(aiBrain.LastFortDecision or 0)>=2 then aiBrain.LastFortDecision=now;AI.fortify()end

				if now - aiBrain.LastTrainDecision >= (Constants.SingleplayerAI.TrainDecisionInterval or 1.25) then
					aiBrain.LastTrainDecision = now
					local unitType = AI.aiChooseUnitToTrain()
					if unitType then AI.aiTrain(unitType) end
				end

				if now - aiBrain.LastCommand >= (Constants.SingleplayerAI.CommandInterval or 2.25) then
					aiBrain.LastCommand = now
					AI.aiCommandArmy()
				end
			end

			print("[RTS AI] Strategic loop ended.")
		end)
	end

 return AI,aiController
end

-- The helper only supplies stateless spawn/King helpers; active brains are per-slot.
local aiHelper=AI.createBrain(0)
AI.ensureStartingKing=aiHelper.ensureStartingKing
V9.AIVisible=function(owner,target)
 local brain=owner and AI.Brains[owner.UserId]
 return brain and brain.canSee(target)or false
end
function AI.stopSingleplayerAI()
 RTS:SetAttribute("RTS_StoryEnemyCastle",nil);RTS:SetAttribute("RTS_StoryRevealUntil",nil)
 for _,brain in pairs(AI.Brains)do brain.stopSingleplayerAI()end
 table.clear(AI.Brains);table.clear(V9.AIControllers);RTS:SetAttribute("RTS_BotCount",0)
end
-- humans: every human of a co-op match. Enemy bots split them as targets and share a plan:
-- the first guards its approach for bigger waves, the second raids exposed Farms.
function AI.startSingleplayerAI(humanPlayer,humans)
 AI.stopSingleplayerAI()
 humans=humans or{humanPlayer}
 local allies,enemies=0,0
 local humanTeam=ensurePlayerState(humanPlayer).TeamId
 local chapter=V9.Match and V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
 for slot=1,requiredSlots do
  if not slotPlayers[slot]then
   assert(slotCastles[slot]and slotSpawns[slot],"Missing bot slot "..slot)
   local brain,controller=AI.createBrain(slot)
   AI.Brains[controller.UserId]=brain;V9.AIControllers[controller.UserId]=controller
   local enemy=modeInfo.Teams[slot]~=humanTeam
   local role=enemy and(#humans>1 and(enemies==0 and"Guard"or"Raider")or chapter and chapter.Role)or nil
   -- pass 212: in a story chapter each bot is a character (RTSStoryCast): their name, and an ally's own Covenant
   local who=chapter and(enemy and chapter.Foes or chapter.Allies or{})[(enemy and enemies or allies)+1]
   local person=require(RTS.RTSStoryCast).get(who)
   if person then controller.Character=who;controller.Name=person.Name;controller.DisplayName=person.Name end
   brain.startSingleplayerAI(enemy and humans[enemies%#humans+1]or humanPlayer,slot,role)
   if person and person.Covenant and not enemy then V9.setSecret(controller,"RTS_KingPerk_1",person.Covenant)end
   if enemy then enemies+=1 else allies+=1 end
  end
 end
 RTS:SetAttribute("RTS_BotCount",allies+enemies)
 for _,human in humans do
  sendInfo(human,#humans>1 and string.format("%s: you and your ally against %d bots. One guards its approach, the other raids Farms.",modeName,enemies)
   or string.format("%s: %d allied bot%s and %d opponent%s.",modeName,allies,allies==1 and""or"s",enemies,enemies==1 and""or"s"))
 end
end
function AI.aiEconomyTick(elapsedSeconds)
 for _,brain in pairs(AI.Brains)do brain.aiEconomyTick(elapsedSeconds)end
end

-- =========================================================
-- PLAYER ASSIGNMENT
-- =========================================================

local function freeSlot()
	for slot = 1, requiredSlots do if not slotPlayers[slot] then return slot end end
	return nil
end

local function configureCastleOwner(player, slot)
	local castle = slotCastles[slot]
	if not castle or not castle.Parent then return end
	castle:SetAttribute("RTS_OwnerUserId", player.UserId)
	castle:SetAttribute("RTS_PlayerSlot", slot)
	castle:SetAttribute("RTS_TeamId", modeInfo.Teams[slot])
	castle:SetAttribute("RTS_Team", "Team" .. modeInfo.Teams[slot])
	castle:SetAttribute("RTS_VisionRadius", Constants.Castle.VisionRadius or 70)
	for _, d in ipairs(castle:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery = true end end
	ensureBuildingClickTarget(castle, Vector3.new(2, 2, 2))
end

local function findSpawnForSlot(slot)
	local cached = slotSpawns[slot]
	if cached and cached.Parent and cached:IsA("BasePart") then
		return cached
	end

	-- Re-scan the live map in case it was loaded/replaced after server startup.
	for _, object in ipairs(map:GetDescendants()) do
		if object:IsA("BasePart")
			and tonumber(object:GetAttribute("RTS_PlayerSlot")) == slot then

			local mapType = object:GetAttribute("RTS_MapObjectType")
			if mapType == "PlayerSpawn" or string.find(string.lower(object.Name), "spawn", 1, true) then
				slotSpawns[slot] = object
				return object
			end
		end
	end

	return nil
end

local function moveAvatarToSpawn(player, character)
	local state = ensurePlayerState(player)
	local spawn = findSpawnForSlot(state.PlayerSlot)
	if not spawn then
		warn(string.format("[RTS SPAWN] No PlayerSpawn found for P%d", state.PlayerSlot))
		return false
	end

	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		local target = spawn.CFrame * CFrame.new(0, 3.5, 0)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = target
		avatarLastSafeCFrame[player.UserId] = target
  if V9.AvatarMotion then V9.AvatarMotion:reset(player,target)end
		print(string.format("[RTS SPAWN] %s moved to P%d spawn pad", player.Name, state.PlayerSlot))
		return true
	end

	return false
end

local function assignSlot(player)
	local state = ensurePlayerState(player)
	if state.PlayerSlot > 0 then return end
	local slot = freeSlot()
	if not slot then
		player.Neutral = true
		player:SetAttribute("RTS_PlayerSlot", 0)
		player:SetAttribute("RTS_TeamId", 0)
		return
	end
	local teamId = modeInfo.Teams[slot]
	state.PlayerSlot, state.TeamId = slot, teamId
	slotPlayers[slot] = player
	player:SetAttribute("RTS_PlayerSlot", slot)
	player:SetAttribute("RTS_TeamId", teamId)
	player:SetAttribute("RTS_GameMode", modeName)
	player.Team = robloxTeams[teamId]
	player.Neutral = false
	configureCastleOwner(player, slot)
	print(string.format("[RTS] %s -> P%d Team %d (%s)", player.Name, slot, teamId, modeName))
end

local function clearArrayTable(t)
	for k in pairs(t) do
		t[k] = nil
	end
end

local function refreshLiveMapReferences(requestedMode)
	-- Re-bind folders because the map may have been replaced after voting.
	farmSpots = map:FindFirstChild("FarmSpots")
	if not farmSpots then
		farmSpots = Instance.new("Folder")
		farmSpots.Name = "FarmSpots"
		farmSpots.Parent = map
	end

	-- Use the selected map's authored mode whenever possible.
	local authoredMode = map:GetAttribute("RTS_GameMode")
	local requestedFormat = MatchModes.battlefield(requestedMode)
	local requestedInfo = requestedFormat and Constants.Match.Modes[requestedFormat]
	if requestedInfo and requestedInfo.MapMode and requestedInfo.MapMode == authoredMode then
		modeName = requestedFormat -- Swiftplay FFA seats one team per castle of a 3v3 layout
	elseif Constants.Match.Modes[authoredMode] then
		modeName = authoredMode
	elseif Constants.Match.Modes[requestedMode] then
		modeName = requestedMode
	else
		modeName = Constants.Match.DefaultMode
	end
	modeInfo = Constants.Match.Modes[modeName]
	requiredSlots = modeInfo.RequiredPlayers
	map:SetAttribute("RTS_FreeForAll", modeInfo.FreeForAll == true or nil)

	clearArrayTable(waterParts)
	clearArrayTable(roadParts)
	clearArrayTable(bridgeParts)
	clearArrayTable(slotCastles)
	clearArrayTable(slotSpawns)

	-- Rebuild map navigation references and authored slot references.
	for _, object in ipairs(map:GetDescendants()) do
		if object:IsA("BasePart") then
			local mapType = object:GetAttribute("RTS_MapObjectType")

			if mapType == "Water" then
				object.CanCollide = false
				object.CanTouch = false
				object.CanQuery = true
				object:SetAttribute("RTS_BlocksGroundUnits", true)

				local nav = object:FindFirstChild("RTS_WaterNavVolume")
				if not nav then
					nav = Instance.new("Part")
					nav.Name = "RTS_WaterNavVolume"
					nav.Parent = object
				end
				nav.Size = Vector3.new(object.Size.X + 1.5, 8, object.Size.Z + 1.5)
				nav.CFrame = object.CFrame * CFrame.new(0, 3.7, 0)
				nav.Anchored = true
				nav.CanCollide = false
				nav.CanTouch = false
				nav.CanQuery = false
				nav.Transparency = 1
				require(RTS.RTSNavalArchitecture76).clipWaterNavigation(map, object, nav)
				ensurePathModifier(nav, "Water", false)
				table.insert(waterParts, object)

			elseif mapType == "Road" then
				object.CanCollide = map:GetAttribute("RTS_HandAuthored55")==true and object:GetAttribute("RTS_WalkSurface")==true
				object.CanTouch = false
				ensurePathModifier(object, "Road", false)
				table.insert(roadParts, object)

			elseif mapType == "Bridge" or object:GetAttribute("RTS_BridgeWalkable") == true then
				object.CanCollide = true
				object.CanTouch = false
				ensurePathModifier(object, "Bridge", false)
				table.insert(bridgeParts, object)
			end
		end

		local slot = tonumber(object:GetAttribute("RTS_PlayerSlot"))
		if slot and slot >= 1 and slot <= 6 then
			local mapType = object:GetAttribute("RTS_MapObjectType")
			local buildingType = object:GetAttribute("RTS_BuildingType")

			if mapType == "Castle" or buildingType == "Castle" then
				slotCastles[slot] = topAuthoredObject(object)
			elseif object:IsA("BasePart") and mapType == "PlayerSpawn" then
				slotSpawns[slot] = object
			end
		end
	end

	-- Prepare every authored Castle that exists. In Singleplayer we do NOT delete
	-- extra castles; the AI can pick a valid opposing team castle from the map.
	for slot = 1, 6 do
		local castle = slotCastles[slot]
		if castle and castle.Parent then
			local authoredTeam = not modeInfo.FreeForAll and tonumber(castle:GetAttribute("RTS_TeamId")) or nil
			local teamId = authoredTeam or (modeInfo.Teams and modeInfo.Teams[slot]) or (slot == 1 and 1 or 2)

			setBuildingCoreAttributes(
				castle,
				0,
				slot,
				teamId,
				"Castle",
				Constants.Castle.MaxHealth,
				0,
				"Fortification"
			)
			castle:SetAttribute("RTS_UnderConstruction", false)
			local previous = V9.CastleConnections[slot]
			if previous then previous:Disconnect() end
			V9.CastleConnections[slot] = castle.Destroying:Connect(function()
				if not matchEnded then castleEverDestroyed = true; task.defer(checkVictory) end
			end)

			for _, d in ipairs(castle:GetDescendants()) do
				if d:IsA("BasePart") then d.CanQuery = true end
			end

			ensureBuildingClickTarget(castle, Vector3.new(2, 2, 2))
			if castle:IsA("Model") then
				decorateCastleModel(castle, teamId)
			end
		end
	end

	for _, spot in ipairs(farmSpots:GetChildren()) do
		if spot:IsA("BasePart") then
			spot.Anchored = true
			spot.CanCollide = false
			spot.CanTouch = false
			spot.CanQuery = true
			spot:SetAttribute("RTS_ObjectType", "FarmSpot")
			spot:SetAttribute("RTS_BurntUntil", nil)
			if V9.FarmOccupancy[spot] == nil then V9.FarmOccupancy[spot] = nil end
			setFarmSpotVisual(spot, V9.FarmOccupancy[spot] == true)
		end
	end

	print(string.format(
		"[RTS MAP] Refreshed live map '%s' • mode %s • castles P1=%s P2=%s • spawns P1=%s P2=%s",
		tostring(map:GetAttribute("RTS_MapName") or map.Name),
		modeName,
		tostring(slotCastles[1] ~= nil),
		tostring(slotCastles[2] ~= nil),
		tostring(slotSpawns[1] ~= nil),
		tostring(slotSpawns[2] ~= nil)
		))
end

local function loadSelectedSavedMap(selectedMapName, requestedMode)
	selectedMapName = tostring(selectedMapName or "")
	if selectedMapName == "" then
		refreshLiveMapReferences(requestedMode)
		return false
	end

	local mapsFolder = ServerStorage:FindFirstChild("RTSMaps")
	local template = mapsFolder and mapsFolder:FindFirstChild(selectedMapName)

	if not template then
		warn("[RTS MAP] Voted map not found in ServerStorage.RTSMaps:", selectedMapName)
		refreshLiveMapReferences(requestedMode)
		return false
	end

	-- A prototype match starts fresh. Remove units/buildings from the previous
	-- lobby/runtime map before replacing the authored map.
	for _, child in ipairs(unitsFolder:GetChildren()) do child:Destroy() end
	for _, child in ipairs(buildingsFolder:GetChildren()) do child:Destroy() end
	for _, child in ipairs(effectsFolder:GetChildren()) do child:Destroy() end

	local oldMap = map
	local clone = require(script.Parent.RTSRuntimeFlood).clone(template)
 if clone:GetAttribute("RTS_HandAuthored55")~=true then
 require(ServerStorage.RTSExpansionMapBuilder48).apply(clone,Constants)
 local farmLayoutOK,farmLayoutReason=require(ServerStorage.RTSFarmLayout49).apply(clone)
 if not farmLayoutOK then warn("[RTS MAP] "..tostring(farmLayoutReason))end
 local terrainOK,terrainReason=require(ServerStorage.RTSTerrainMapBuilder50).apply(clone)
 if not terrainOK then warn("[RTS MAP] "..tostring(terrainReason))end
 local duelOK,duelReason=require(ServerStorage.RTSDuelMapScale51).apply(clone)
 if not duelOK then warn("[RTS MAP] "..tostring(duelReason))end
 end
	clone.Name = "RTSMap"
 clone:SetAttribute("RTS_RuntimeBattlefield",true)
 clone.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 clone:SetAttribute("RTS_MapName", selectedMapName)

	if oldMap and oldMap.Parent then
		oldMap:Destroy()
	end

 require(RTS.RTSNavalRules).removeLegacyHarborLabels(clone)
 V9.SnowMountainBarriers.apply(clone)
 require(script.Parent.RTSAvatarWater161).apply(clone)
 pcall(function()require(RTS.RTSMedievalStyle95).studCastles(clone)end) -- pass189 stud castles
	clone.Parent = workspace
	map = clone

	refreshLiveMapReferences(requestedMode)
	print("[RTS MAP] Loaded voted map for match:", selectedMapName)
	return true
end

function V9.applyUpgradeToExistingUnits(player)
	for _, unit in ipairs(unitsFolder:GetChildren()) do
		if unit:IsA("Model") and isOwnedByPlayer(player, unit) then
			local def = Constants.Units[unit:GetAttribute("RTS_UnitType")]
			if def then
				local hp=V9.unitMaxHealth(player,def,unit:GetAttribute("RTS_OutpostGuard")==true)
                unit:SetAttribute("RTS_BaseMaxHealth",hp)
				V9.applyVeterancy(unit)
			end
		end
	end
end

V9.Research=setmetatable({},{__mode="k"})
function V9.cancelResearch(player,building)
 local job=building and V9.Research[building]
 if not job or job.Owner~=player.UserId or not ownsProductionBuilding(player,building)then return false end
 job.Cancelled=true;V9.Research[building]=nil
 local def=Constants.Upgrades[job.Id]
 local refund=math.floor((def.GoldCost or 0)*Constants.Research.CancelRefund)
 ensurePlayerState(player).Gold+=refund
 building:SetAttribute("RTS_Researching",nil);building:SetAttribute("RTS_ResearchProgress",nil)
 sendInfo(player,"Research cancelled. Refunded "..refund.." Gold.");sendState(player)
 return true
end
function V9.canResearch(player)
 if matchEnded then return false end
 if typeof(player) == "Instance" then
  return player:IsA("Player") and player.Parent == Players and V9.CanPlay(player)
 end
 if typeof(player) ~= "table" or V9.AIControllers[player.UserId] ~= player then return false end
 if not V9.Match or V9.Match.Phase ~= "Playing" then return false end
 local state = playerState[player.UserId]
 local castle = state and slotCastles[state.PlayerSlot]
 return castle ~= nil and castle.Parent ~= nil and (castle:GetAttribute("RTS_Health") or 0) > 0
end

-- A new damage type or armour at the Blacksmith replaces the old one in that slot.
function V9.ownUpgrade(player,upgradeId)
 for _,other in Constants.Upgrades[upgradeId].Swaps or{}do V9.setSecret(player,"RTS_Upgrade_"..other,nil)end
 V9.setSecret(player,"RTS_Upgrade_"..upgradeId,true)
end
function V9.beginResearch(player,upgradeId,building)
 if not V9.canResearch(player) then return end
 if typeof(player)=="Instance"then building=V9.Stream:resolve(building)end
 local def=typeof(upgradeId)=="string"and Constants.Upgrades[upgradeId]
 if not def then return end
 local navyOK,navyReason=V9.ResearchRules78.allowed(Constants,upgradeId,function(id)return V9.hasUpgrade(player,id)end,function(id)
  for _,other in buildingsFolder:GetChildren()do if isOwnedByPlayer(player,other)and other:GetAttribute("RTS_Researching")==id then return true end end
  return false
 end)
 if not navyOK then sendInfo(player,navyReason);return end
 for _,need in ipairs(def.RequiresUpgrades or{})do
  if not V9.hasUpgrade(player,need)then sendInfo(player,"Requires "..Constants.Upgrades[need].DisplayName..".");return end
 end
 if V9.hasUpgrade(player,upgradeId)then sendInfo(player,"Upgrade already researched.");return end
 if not building or not ownsProductionBuilding(player,building)or (building:GetAttribute("RTS_BuildingType")~=def.Building and not table.find(def.Buildings or{},building:GetAttribute("RTS_BuildingType"))) or building:GetAttribute("RTS_UpgradeFinishes")then sendInfo(player,"Select your "..tostring(def.Building).." first.");return end
 if building:GetAttribute("RTS_Researching")then sendInfo(player,"That building is already researching.");return end
 for _,other in ipairs(buildingsFolder:GetChildren())do
  if isOwnedByPlayer(player,other)and other:GetAttribute("RTS_Researching")==upgradeId then sendInfo(player,"That upgrade is already being researched.");return end
 end
 local state=ensurePlayerState(player)
 if state.Gold<def.GoldCost then sendInfo(player,"Not enough Gold.");return end
 state.Gold-=def.GoldCost
 -- Commit before notifications/visual updates: repeats cannot purchase or refund twice.
 if (def.ResearchTime or 0)<=0 then
  V9.ownUpgrade(player,upgradeId)
  if V9.Profiles then V9.Profiles:challengeEvent(player,"ResearchCompleted",1,upgradeId)end
  V9.applyUpgradeToExistingUnits(player)
  sendInfo(player,(def.DisplayName or upgradeId).." completed.");sendAllStates();return true
 end
 local epoch=V9.RoundEpoch
 local job={Id=upgradeId,Owner=player.UserId};V9.Research[building]=job
 building:SetAttribute("RTS_Researching",upgradeId);building:SetAttribute("RTS_ResearchProgress",0)
 sendAllStates()
 task.spawn(function()
  local elapsed,total=0,def.ResearchTime or 10
  while building.Parent and elapsed<total and epoch==V9.RoundEpoch and not matchEnded and V9.Research[building]==job do
   task.wait(.25)
   if V9.Research[building]~=job then return end
   elapsed+=.25;building:SetAttribute("RTS_ResearchProgress",math.clamp(elapsed/total,0,1))
  end
  if V9.Research[building]~=job then return end
  V9.Research[building]=nil
  if not building.Parent then return end
  building:SetAttribute("RTS_Researching", nil)
  building:SetAttribute("RTS_ResearchProgress", nil)
  if epoch == V9.RoundEpoch and elapsed >= total and V9.canResearch(player) and ownsProductionBuilding(player, building) then
   V9.ownUpgrade(player,upgradeId)
   if V9.Profiles then V9.Profiles:challengeEvent(player, "ResearchCompleted", 1, upgradeId) end
   V9.applyUpgradeToExistingUnits(player)
   sendInfo(player, (def.DisplayName or upgradeId).." completed.")
  end
  sendAllStates()
 end)
end
-- Shared research purchases are instant; ownership, costs and doctrine checks remain authoritative.
V9.UpgradeRequested.OnServerEvent:Connect(function(player,id,building)
 if V9.CanPlay(player)and rateLimit(player,"Upgrade",.15)then V9.beginResearch(player,id,building)end
end)

V9.KingPerkRequested.OnServerEvent:Connect(function(player,id)
 if not V9.CanPlay(player)or not rateLimit(player,"KingPerk",0.5)then return end
 local ok,message=V9.Kings:choose(player,id)
 V9.KingPerkRequested:FireClient(player,{Ok=ok,Message=message,Status=V9.Kings:status(player)})
 if ok then sendAllStates()end
end)
V9.KingPathRequested.OnServerEvent:Connect(function(player)
 if V9.CanPlay(player)and rateLimit(player,"KingPath",1)then sendInfo(player,"Choose royal perks from the KING button.")end
end)

local function applyAvatarWalkSpeed(player, character)
	local targetSpeed = tonumber(player:GetAttribute("RTS_AvatarWalkSpeed"))
		or (Constants.Avatar and Constants.Avatar.DefaultWalkSpeed)
		or 16

	local minSpeed = (Constants.Avatar and Constants.Avatar.MinWalkSpeed) or 8
	local maxSpeed = (Constants.Avatar and Constants.Avatar.MaxWalkSpeed) or 30
	targetSpeed = math.clamp(targetSpeed, minSpeed, maxSpeed)

	player:SetAttribute("RTS_AvatarWalkSpeed", targetSpeed)

	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = targetSpeed
	end
end

AvatarSpeedRequested.OnServerEvent:Connect(function(player, requestedSpeed)
	if typeof(requestedSpeed) ~= "number"or requestedSpeed~=requestedSpeed or not rateLimit(player,"AvatarSpeed",.15)then return end

	local minSpeed = (Constants.Avatar and Constants.Avatar.MinWalkSpeed) or 8
	local maxSpeed = (Constants.Avatar and Constants.Avatar.MaxWalkSpeed) or 30
	local step = (Constants.Avatar and Constants.Avatar.Step) or 2

	-- Snap to the configured increments and clamp server-side.
	local speed = math.clamp(requestedSpeed, minSpeed, maxSpeed)
	speed = math.floor((speed / step) + 0.5) * step
	speed = math.clamp(speed, minSpeed, maxSpeed)

	player:SetAttribute("RTS_AvatarWalkSpeed", speed)
	if player.Character then
		applyAvatarWalkSpeed(player, player.Character)
	end
end)

function V9.enterLobby(player)
	local state = ensurePlayerState(player)
	state.Gold, state.PendingHousing, state.PlayerSlot, state.TeamId = Constants.Economy.StartingGold, 0, 0, 0
	player.Neutral = true
	player:SetAttribute("RTS_PlayerSlot", 0)
	player:SetAttribute("RTS_TeamId", 0)
	player:SetAttribute("RTS_LobbyReady", false)
	V9.setSecret(player, "RTS_KingDead", false)
	V9.setSecret(player, "RTS_KingPath", nil)
	for slot=1,Constants.King.MaxPerks do V9.setSecret(player,"RTS_KingPerk_"..slot,nil)end
	V9.setSecret(player,"RTS_KingSecondPerkUnlocked",false)
	for upgradeId in pairs(Constants.Upgrades or {}) do V9.setSecret(player, "RTS_Upgrade_" .. upgradeId, nil) end
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.WalkSpeed = Constants.Avatar.DefaultWalkSpeed or 16 end
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
   -- The lobby is ~1200 studs from the battlefield, past the streaming radius: moving there before it has streamed
   -- in makes Roblox show "Gameplay Paused". Hold the avatar still, stream the lobby in, then move (per player, so
   -- the round reset loop is not held up).
   local spawnAt=require(script.Parent.RTSLobbyWorld).spawnFor(player)
   local token={};V9.LobbyMoves=V9.LobbyMoves or setmetatable({},{__mode="k"});V9.LobbyMoves[player]=token
   root.Anchored=true
   task.spawn(function()
    pcall(player.RequestStreamAroundAsync,player,spawnAt.Position,4)
    if V9.LobbyMoves[player]~=token or root.Parent~=character or player.Character~=character then return end
    root.Anchored=false
    if player:GetAttribute("RTS_PlayerSlot")~=0 then return end -- joined a match while loading
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = spawnAt
			avatarLastSafeCFrame[player.UserId] = root.CFrame
    if V9.AvatarMotion then V9.AvatarMotion:reset(player,root.CFrame)end
   end)
		end
	end
end

function V9.resetRound()
 RTS:SetAttribute("RTS_AdminAssisted131",false)
 if V9.Feedback then V9.Feedback:reset()end
	matchEnded, castleEverDestroyed = true, false
 if V9.Development then V9.Development:reset()end
 if V9.Expansion then V9.Expansion:reset()end
 if V9.Beasts then V9.Beasts:reset()end
 if V9.Outposts then V9.Outposts:reset()end
	V9.RoundEpoch += 1
 if V9.GarrisonAdmission144 then V9.GarrisonAdmission144:reset()end
 if V9.Garrisons then V9.Garrisons:reset()end
 RTS:SetAttribute("RTS_BattlePrepared",false)
 if V9.BuildingApproach then V9.BuildingApproach:reset()end
 if V9.RangedApproach124 then V9.RangedApproach124:reset()end
 if V9.Reinforcements then V9.Reinforcements:reset()end
 if V9.Repairs then V9.Repairs:reset()end
 if V9.Construction then V9.Construction:reset()end
	if AI.stopSingleplayerAI then AI.stopSingleplayerAI() end
	if V9.Stream then
		for _, castle in ipairs(V9.CastleSpace:GetChildren()) do castle:Destroy() end
		V9.Stream:reset(V9.RoundEpoch)
	end
	for _, connection in pairs(V9.CastleConnections) do connection:Disconnect() end
	table.clear(V9.CastleConnections)
	for _, unit in ipairs(unitsFolder:GetChildren()) do
		if unit:IsA("Model") then nextToken(unit) end
		unit:Destroy()
	end
	for _, building in ipairs(buildingsFolder:GetChildren()) do building:Destroy() end
	for _, effect in ipairs(effectsFolder:GetChildren()) do effect:Destroy() end
	for _, collection in ipairs({
		productionQueues, rallyPoints, manualLockUntil, wallLinksByTowerId, V9.DisabledWallPairs108, rateTimes, V9.Research,
		V9.GarrisonBuildingByUnit, V9.GarrisonUnitsByBuilding, V9.OrderQueues, V9.OrderQueueRunning, defenseLastShot, V9.Secrets, V9.FarmOccupancy,
		playerState, slotPlayers, avatarLastSafeCFrame,
	}) do table.clear(collection) end
	nextWallTowerId = 0
	if V9.Gates then V9.Gates:reset()end
	V9.Spatial.Cells = {};V9.Spatial.At = -math.huge
	for _, player in ipairs(Players:GetPlayers()) do V9.enterLobby(player) end
end

-- Swiftplay: a small army in rows in front of the spawn, beside the King.
-- Story chapters may hand the player a small force instead (RTSCampaign PlayerUnits).
function V9.spawnStartingArmy(player, slot)
	local rules = V9.ModeRules
	local chapter = V9.Match and V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
	local units = chapter and chapter.PlayerUnits or rules and rules.StartingUnits or V9.FightFirst and V9.FightFirstUnits
	local spawn = slotSpawns[slot]
	if not units or not spawn then return 0 end
	local spawned, index = 0, 0
	for _, entry in ipairs(units) do
		for _ = 1, entry.Count or 0 do
			local column, row = index % 5, math.floor(index / 5)
			index += 1
			local cf = spawn.CFrame * CFrame.new((column - 2) * 4, 2.5, -11 - row * 4.5)
			if createUnit(player, entry.Type, cf) then spawned += 1 end
		end
	end
	return spawned
end

function V9.prepareMatch(participants, requestedMode, selectedMapName, roundId, difficulty)
	RTS:SetAttribute("RTS36_PrepareAt",workspace:GetServerTimeNow())
 local assetDeadline=os.clock()+Constants.Loading.AssetTimeout
 while RTS:GetAttribute("RTS_CombatAssetsReady")~=true do
  if RTS:GetAttribute("RTS_AssetError")or os.clock()>assetDeadline then error("Combat assets could not prepare.")end
  task.wait(.05)
 end
 V9.Difficulty = difficulty or "Normal"
 V9.resetRound()
	local authoredMode = MatchModes.battlefield(requestedMode)
	V9.ModeRules = MatchModes.isSwift(requestedMode) and Constants.Match.Swiftplay or nil
	V9.FightFirst = V9.Match.Guided == true and participants[1]:GetAttribute("RTS_TutorialVariant216") == "FightFirst"
	RTS:SetAttribute("RTS_FightFirst", V9.FightFirst)
	V9.Newcomer = V9.Match.Guided == true and (participants[1]:GetAttribute("RTS_Wins") or 0) == 0 and Constants.SingleplayerAI.Newcomer or nil
	RTS:SetAttribute("RTS_TrainTimeMultiplier", V9.ModeRules and V9.ModeRules.TrainTimeMultiplier or Constants.Match.BattleTrainTimeMultiplier) -- pass 196
	RTS:SetAttribute("RTS_IncomeMultiplier", V9.ModeRules and V9.ModeRules.IncomeMultiplier or nil)
	assert(loadSelectedSavedMap(selectedMapName, requestedMode), "Selected map was not loaded.")
	assert(modeName == authoredMode, "Map and match mode disagree.")
	-- Free-for-all teams 3-6 need their own coloured blueprints before anyone can see them.
	for _, team in ipairs(modeInfo.Teams) do
		if team > 2 then V9.warmTeamBlueprints(team) end
	end
	local startingGold = Constants.Economy.StartingGold * (V9.ModeRules and V9.ModeRules.StartingGoldMultiplier or 1)
	local storyChapter = V9.Match and V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
	startingGold += storyChapter and storyChapter.PlayerGold or 0 -- a story chapter may fund a fleet
	for slot, player in ipairs(participants) do
		assert(player.Parent == Players and slotCastles[slot] and slotSpawns[slot], "Participant or map slot is missing.")
		local state = ensurePlayerState(player)
		state.Gold, state.PendingHousing, state.PlayerSlot, state.TeamId = startingGold, 0, slot, modeInfo.Teams[slot]
		slotPlayers[slot] = player
		player:SetAttribute("RTS_PlayerSlot", slot)
		player:SetAttribute("RTS_TeamId", state.TeamId)
		player:SetAttribute("RTS_GameMode", requestedMode)
		player:SetAttribute("RTS_SelectedMap", selectedMapName)
		player.Team, player.Neutral = robloxTeams[state.TeamId], false
		configureCastleOwner(player, slot)
		if player.Character then
   moveAvatarToSpawn(player,player.Character)
   local root=player.Character:FindFirstChild("HumanoidRootPart");if root then root.Anchored=true end
  end
		AI.ensureStartingKing(player)
		V9.spawnStartingArmy(player, slot)
  V9.Development:lock(player)
	end
	castleEverDestroyed = false
 if V9.Feedback then V9.Feedback:begin(participants)end
	V9.Stream:bindCastles(slotCastles)
	V9.Stream:reset(V9.RoundEpoch)
	RTS:SetAttribute("RTS_ActiveMap", selectedMapName)
	RTS:SetAttribute("RTS_RoundEpoch", V9.RoundEpoch)
 local partCount=0;for _,p in map:GetDescendants()do if p:IsA("BasePart")then partCount+=1 end end
 map:SetAttribute("RTS_MapEpoch",V9.RoundEpoch);map:SetAttribute("RTS_ExpectedParts",partCount)
 RTS:SetAttribute("RTS36_PreparedAt",workspace:GetServerTimeNow())
end

-- pass 210: Beat This Siege (RTSSieges). The player gets a fixed army and a Spell Maker holding a ready spell, and no
-- gold; a scripted attacker (no bot brain) sends timed waves at the player's Castle. Hold until the clock runs out.
V9.Sieges=require(RTS.RTSSieges)
V9.Leaderboards=require(script.Parent.RTSLeaderboards).new()
function V9.siege()local s=V9.Match and V9.Match.Campaign and V9.Sieges.ById[V9.Match.Campaign];return s and not s.Sandbox and s or nil end
-- A scripted opponent for a solo challenge: the free slot gets a controller with a Castle and vision, but no bot brain
-- thinking for it (sieges and the sandbox give its troops their orders). Returns brain, controller, slot.
function V9.soloEnemy(player)
 AI.stopSingleplayerAI()
 local enemySlot;for slot=1,requiredSlots do if not slotPlayers[slot]then enemySlot=slot;break end end
 if not enemySlot then return end
 local brain,ctrl=AI.createBrain(enemySlot)
 AI.Brains[ctrl.UserId]=brain;V9.AIControllers[ctrl.UserId]=ctrl;RTS:SetAttribute("RTS_BotCount",1)
 local es=ensurePlayerState(ctrl);es.Gold,es.PlayerSlot,es.TeamId=0,enemySlot,modeInfo.Teams[enemySlot];V9.Secrets[ctrl.UserId]={}
 slotPlayers[enemySlot]=ctrl;brain.configureAICastle(enemySlot,es.TeamId);brain.bindTeam(enemySlot,es.TeamId,player)
 return brain,ctrl,enemySlot
end
function V9.startSiege(player,siege)
 local state=ensurePlayerState(player);state.Gold=siege.StartGold or 0 -- pass 197: Survival starts with gold to recruit at the Castle
 local castle=slotCastles[state.PlayerSlot];local cpos=castle and getObjectPosition(castle)
 local brain,ctrl,enemySlot=V9.soloEnemy(player)
 if not ctrl or not cpos then warn("[RTS SIEGE] map has no free enemy slot or Castle");return end
 local foe=slotCastles[enemySlot]and getObjectPosition(slotCastles[enemySlot])
 local dir=foe and Vector3.new(foe.X-cpos.X,0,foe.Z-cpos.Z).Unit or Vector3.new(1,0,0)
 local run={Id=siege.Id,Player=player,Army={},Enemy={},Spawned=0,Epoch=V9.RoundEpoch,Released={},WaveAt={}}
 V9.SiegeRun=run
 -- the army: shields in front, crossbows behind, ahead of the Castle toward the river
 local front=cpos+dir*20;local right=dir:Cross(Vector3.yAxis)
 local rows={}
 for _,entry in siege.Army do for _=1,entry[2]do local r=entry[1]=="Shieldman"and 1 or 2;rows[r]=rows[r]or{};table.insert(rows[r],entry[1])end end
 for r,list in rows do for i,kind in list do
  local at=front-dir*(r-1)*5+right*((i-(#list+1)/2)*4)
  local u=createUnit(player,kind,CFrame.lookAt(Vector3.new(at.X,cpos.Y+2.5,at.Z),Vector3.new(at.X+dir.X,cpos.Y+2.5,at.Z+dir.Z)))
  if u then run.Army[u]=true end
 end end
 -- the Spell Maker, its spell already prepared
 local mp=siege.MakerAt and Vector3.new(siege.MakerAt[1],0,siege.MakerAt[2])or cpos+dir*16+right*14
 local maker=FACTORIES.SpellFactory(player,CFrame.lookAt(Vector3.new(mp.X,0,mp.Z),Vector3.new(mp.X+dir.X,0,mp.Z+dir.Z)))
 if maker then
  maker.Parent=buildingsFolder;ensureBuildingClickTarget(maker,Vector3.new(1,1,1))
  maker:SetAttribute("RTS_UnderConstruction",false);maker:SetAttribute("RTS_ConstructionProgress",1);setConstructionVisual(maker,false)
  local mh=tonumber(maker:GetAttribute("RTS_MaxHealth"));if mh then maker:SetAttribute("RTS_Health",mh)end
  local now=workspace:GetServerTimeNow()
  V9.Development.Spells[maker]={Owner=player.UserId,Id=siege.Spell,Ready=now,Epoch=V9.RoundEpoch,Paid=0}
  maker:SetAttribute("RTS_SpellPreparedAt",now);maker:SetAttribute("RTS_PreparedSpell",siege.Spell);maker:SetAttribute("RTS_SpellReadyAt",now)
 end
 local start=workspace:GetServerTimeNow()
 RTS:SetAttribute("RTS_SiegeId",siege.Id);RTS:SetAttribute("RTS_SiegeEndsAt",siege.Survival and start or start+siege.Seconds);RTS:SetAttribute("RTS_SiegeKills",0);RTS:SetAttribute("RTS_SiegeWave",0)
 local espawn=slotSpawns[enemySlot]
 task.spawn(function()
  local nextWave=1
  while V9.SiegeRun==run and V9.RoundEpoch==run.Epoch and not matchEnded do
   local t=workspace:GetServerTimeNow()-start
   local w=siege.Survival and V9.Sieges.survivalWave(nextWave)or siege.Waves[nextWave] -- pass 197: Survival never runs out
   if w and t>=w.At and espawn then
    local i=0
    for _,entry in w.Units do for _=1,entry[2]do
     local cf=espawn.CFrame*CFrame.new((i%6-2.5)*4,2.5,-8-math.floor(i/6)*4.5);i+=1
     local u=createUnit(ctrl,entry[1],cf)
     if u then u:SetAttribute("RTS_AIControlled",true);u:SetAttribute("RTS_SiegeWaveNo",nextWave);run.Enemy[u]=true;run.Spawned+=1 end
    end end
    RTS:SetAttribute("RTS_SiegeWave",nextWave);run.WaveAt[nextWave]=t
    sendInfo(player,siege.Survival and string.format("Wave %d is coming!",nextWave)or string.format("Wave %d of %d is coming!",nextWave,#siege.Waves))
    nextWave+=1
   end
   -- muster: a wave waits at the far bridgehead until most of it is there (or 35 s passed), then crosses together
   local route=siege.Route or{};local muster=siege.Muster and route[siege.Muster]and Vector3.new(route[siege.Muster][1],0,route[siege.Muster][2])
   if muster then
    local alivePer,waiting={},{}
    for u in run.Enemy do if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then
     local w=u:GetAttribute("RTS_SiegeWaveNo")or 0;alivePer[w]=(alivePer[w]or 0)+1
     local up=getObjectPosition(u);if up and distanceXZ(up,muster)<16 then waiting[w]=(waiting[w]or 0)+1 end
    end end
    for w,n in alivePer do
     if not run.Released[w]and((waiting[w]or 0)>=math.ceil(n*.8)or t-(run.WaveAt[w]or t)>=35)then run.Released[w]=true end
    end
   end
   local alive,byWave=0,{}
   for u in run.Enemy do
    if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then
     alive+=1;local wn=u:GetAttribute("RTS_SiegeWaveNo")or 0;byWave[wn]=(byWave[wn]or 0)+1
     if u:GetAttribute("RTS_Busy")~=true then
      -- follow the siege's route leg by leg (each leg is a clear straight line), then a reachable point beside the
      -- Castle (its centre is inside the building, which no path can reach)
      local def,up=Constants.Units[u:GetAttribute("RTS_UnitType")],getObjectPosition(u)
      local leg=u:GetAttribute("RTS_SiegeLeg")or 1
      local released=run.Released[u:GetAttribute("RTS_SiegeWaveNo")or 0]
      while up and route[leg]and distanceXZ(up,Vector3.new(route[leg][1],0,route[leg][2]))<10 and(leg~=siege.Muster or released)do leg+=1 end
      -- a new order only for a new leg, or to refresh a stalled one: re-ordering cancels a route still being planned
      if leg~=u:GetAttribute("RTS_SiegeLeg")or os.clock()>=(u:GetAttribute("RTS_SiegeOrderAt")or 0)then
      u:SetAttribute("RTS_SiegeLeg",leg)
      local goal=route[leg]and Vector3.new(route[leg][1],cpos.Y,route[leg][2])
       or up and castle.Parent and attackApproachPoint(up,castle,math.max(3,def and def.AttackRange or 3))or cpos
      u:SetAttribute("RTS_SiegeOrderAt",os.clock()+12);V9.attackMove(ctrl,u,goal,nextToken(u))
      end
     end
    end
   end
   RTS:SetAttribute("RTS_SiegeKills",run.Spawned-alive)
   -- pass 197: Survival pays gold for each wave wiped out, in order; cleared waves are the score
   if siege.Survival then
    run.Cleared=run.Cleared or 0
    while run.Cleared<nextWave-1 and not byWave[run.Cleared+1]do
     run.Cleared+=1;local g=V9.Sieges.survivalGold(run.Cleared);state.Gold+=g
     RTS:SetAttribute("RTS_SurvivalCleared",run.Cleared)
     sendInfo(player,string.format("Wave %d cleared! +%d gold: train more troops at your Castle.",run.Cleared,g))
    end
   end
   if not siege.Survival and t>=siege.Seconds then V9.Match:finish(state.TeamId,"You held "..siege.Title.."!");break end
   task.wait(.5)
  end
 end)
 print(string.format("[RTS SIEGE] %s started: %d troops, %s ready, %s",siege.Title,V9.Sieges.armySize(siege),siege.Spell,siege.Survival and"endless waves"or(#siege.Waves.." waves")))
end
-- The finished run: score, best, leaderboard, and the result card for the player (RTS_SiegeResult).
function V9.finishSiege(winner)
 local run=V9.SiegeRun;V9.SiegeRun=nil
 RTS:SetAttribute("RTS_SiegeEndsAt",nil);RTS:SetAttribute("RTS_SiegeId",nil)
 if not run or run.Player.Parent~=Players then return end
 local siege=V9.Sieges.ById[run.Id];local p=run.Player
 local won=ensurePlayerState(p).TeamId==winner
 local saved,alive=0,0
 for u in run.Army do if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then saved+=1 end end
 for u in run.Enemy do if u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 then alive+=1 end end
 local c=playerCastle(p);local share=c and(tonumber(c:GetAttribute("RTS_Health"))or 0)/math.max(1,tonumber(c:GetAttribute("RTS_MaxHealth"))or 1)or 0
 local kills=run.Spawned-alive
 local score=siege.Survival and(run.Cleared or 0)or V9.Sieges.score(won,saved,share,kills) -- pass 197: Survival scores waves cleared
 local best,newBest=V9.Profiles:recordSiege(p,run.Id,score)
 V9.Leaderboards:submit(siege.Survival and"Survival_"..run.Id or"Siege_"..run.Id,p.UserId,score)
 p:SetAttribute("RTS_SiegeResult",game:GetService("HttpService"):JSONEncode({Id=run.Id,Title=siege.Title,Won=won,Score=score,Best=best,NewBest=newBest,
  Saved=saved,Army=V9.Sieges.armySize(siege),Castle=math.floor(share*100+.5),Kills=kills,Enemies=V9.Sieges.enemyCount(siege),Round=V9.Match.Round,Survival=siege.Survival}))
end

-- pass 211: Army Sandbox (RTSSandbox). Army A is the player's, army B the scripted opponent's; both are ordinary troops
-- (createUnit), so targeting, movement, damage, counters and research are the normal ones. Nothing is recorded.
V9.Sandbox=require(RTS.RTSSandbox)
function V9.sandbox()return V9.Match and V9.Match.Campaign==V9.Sandbox.Def.Id end
local function sandboxAlive(u)return u.Parent and(tonumber(u:GetAttribute("RTS_Health"))or 0)>0 end
local function sandboxCount(set)local n=0;for u in set do if sandboxAlive(u)then n+=1 end end;return n end
function V9.publishSandbox(run)
 run.Alive={A=sandboxCount(run.Units.A),B=sandboxCount(run.Units.B)}
 RTS:SetAttribute("RTS_Sandbox",game:GetService("HttpService"):JSONEncode({Phase=run.Phase,Setup=run.Setup,Alive=run.Alive,Army={A=V9.Sandbox.count(run.Setup.A),B=V9.Sandbox.count(run.Setup.B)},Winner=run.Winner,Serial=run.Serial}))
end
-- Clears both armies and every combat effect, then lines the selected setup up again.
function V9.resetSandbox(run)
 run.Serial+=1;run.Phase,run.Winner="Setup",nil
 for _,u in unitsFolder:GetChildren()do
  local owner=u:GetAttribute("RTS_OwnerUserId")
  if(owner==run.Player.UserId or owner==run.Ctrl.UserId)and u:GetAttribute("RTS_UnitType")~="King"then V9.OrderQueues[u]=nil;nextToken(u);u:Destroy()end
 end
 effectsFolder:ClearAllChildren()
 run.Units={A={},B={}}
 local layout=V9.Sandbox.Layouts[run.Setup.Layout]
 for _,side in {"A","B"}do
  local s=layout[side];local owner=side=="A"and run.Player or run.Ctrl
  local face=Vector3.new(s[3],0,s[4]).Unit;local right=face:Cross(Vector3.yAxis)
  local center=Vector3.new(s[1],run.GroundY,s[2])
  for _,slot in V9.Sandbox.place(run.Setup[side])do
   local at=center+right*slot.X+face*slot.Z+Vector3.new(0,2.5,0)
   local u=createUnit(owner,slot.Type,CFrame.lookAt(at,at+face))
   if u then if side=="B"then u:SetAttribute("RTS_AIControlled",true)end;run.Units[side][u]=true end
  end
 end
 -- a new layout: walk the player's avatar behind their own army, where both armies are in view
 local root=run.Player.Character and run.Player.Character:FindFirstChild("HumanoidRootPart")
 if root and run.ViewLayout~=run.Setup.Layout then
  run.ViewLayout=run.Setup.Layout
  local s=layout.A;local back=Vector3.new(s[1],run.GroundY+4,s[2])-Vector3.new(s[3],0,s[4]).Unit*(24+math.ceil(V9.Sandbox.count(run.Setup.A)/10)*4.2) -- behind the last rank of a big army
  local target=CFrame.lookAt(back,back+Vector3.new(s[3],0,s[4]))
  root.AssemblyLinearVelocity=Vector3.zero;root.CFrame=target -- moved the way the spawn pad moves avatars
  avatarLastSafeCFrame[run.Player.UserId]=target
  if V9.AvatarMotion then V9.AvatarMotion:reset(run.Player,target)end
 end
 V9.publishSandbox(run)
end
-- Both armies march on each other; every troop that is not already fighting heads for its nearest enemy.
function V9.fightSandbox(run)
 if run.Phase~="Setup"or sandboxCount(run.Units.A)==0 or sandboxCount(run.Units.B)==0 then return end
 run.Serial+=1;run.Phase="Fighting";local serial,start,nextOrder=run.Serial,os.clock(),{}
 V9.publishSandbox(run)
 task.spawn(function()
  while V9.SandboxRun==run and run.Serial==serial and not matchEnded do
   local a,b=sandboxCount(run.Units.A),sandboxCount(run.Units.B)
   if a==0 or b==0 or os.clock()-start>=V9.Sandbox.TimeLimit then
    run.Phase,run.Winner="Done",a>0 and b==0 and"A"or b>0 and a==0 and"B"or"Draw"
    V9.publishSandbox(run);return
   end
   for side,set in run.Units do
    local foes=run.Units[side=="A"and"B"or"A"];local owner=side=="A"and run.Player or run.Ctrl
    for u in set do
     if sandboxAlive(u)and u:GetAttribute("RTS_Busy")~=true and os.clock()>=(nextOrder[u]or 0)then
      local up,best,bestD=getObjectPosition(u),nil,math.huge
      for f in foes do local fp=sandboxAlive(f)and getObjectPosition(f);if up and fp and distanceXZ(up,fp)<bestD then best,bestD=fp,distanceXZ(up,fp)end end
      -- a fresh order cancels a route still being planned, so a troop keeps its order a few seconds
      if best then nextOrder[u]=os.clock()+4;V9.attackMove(owner,u,best,nextToken(u))end
     end
    end
   end
   V9.publishSandbox(run)
   task.wait(.5)
  end
 end)
end
function V9.startSandbox(player)
 local state=ensurePlayerState(player);state.Gold=0;V9.NextIncomeAt=math.huge -- no economy in the sandbox
 local castle=slotCastles[state.PlayerSlot];local cpos=castle and getObjectPosition(castle)
 local _,ctrl=V9.soloEnemy(player)
 if not ctrl or not cpos then warn("[RTS SANDBOX] map has no free enemy slot or Castle");return end
 for _,u in unitsFolder:GetChildren()do -- the starting army stays home: only the sandbox armies fight
  if u:GetAttribute("RTS_OwnerUserId")==player.UserId and u:GetAttribute("RTS_UnitType")~="King"then nextToken(u);u:Destroy()end
 end
 local run={Player=player,Ctrl=ctrl,Setup=V9.Sandbox.clean(V9.Sandbox.Preset),Units={A={},B={}},Serial=0,GroundY=cpos.Y}
 V9.SandboxRun=run
 V9.resetSandbox(run)
 print(string.format("[RTS SANDBOX] ready on %s: %d vs %d",tostring(map:GetAttribute("RTS_MapName")),V9.Sandbox.count(run.Setup.A),V9.Sandbox.count(run.Setup.B)))
end
V9.SandboxAction=eventsFolder:FindFirstChild("SandboxAction")or Instance.new("RemoteFunction")
V9.SandboxAction.Name="SandboxAction";V9.SandboxAction.Parent=eventsFolder
V9.SandboxAction.OnServerInvoke=function(player,action,value)
 local run=V9.SandboxRun
 if not run or run.Player~=player or matchEnded or not V9.CanPlay(player)then return {Ok=false,Message="No sandbox is running."}end
 if os.clock()-(run.LastAction or 0)<.25 then return {Ok=false,Message="One moment…"}end
 run.LastAction=os.clock()
 if action=="Set"then
  local setup,err=V9.Sandbox.clean(value);if not setup then return {Ok=false,Message=err}end
  run.Setup=setup;V9.resetSandbox(run)
 elseif action=="Start"then
  if V9.Sandbox.count(run.Setup.A)==0 or V9.Sandbox.count(run.Setup.B)==0 then return {Ok=false,Message="Both armies need at least one troop."}end
  if run.Phase~="Setup"then V9.resetSandbox(run)end
  V9.fightSandbox(run)
 elseif action=="Reset"then V9.resetSandbox(run)
 else return {Ok=false,Message="Unknown action."}end
 return {Ok=true}
end

-- pass 212: the characters speak during a story battle. Start lines once the intro hands back control, then
-- RTSStoryDirector watches every Castle and picks the moment (an ally under attack, an enemy Castle falling...).
V9.StoryDirector=require(script.Parent.RTSStoryDirector)
function V9.directStory(player,chapter)
 local Campaign=require(RTS.RTSCampaign)
 local epoch,state=V9.RoundEpoch,V9.StoryDirector.new()
 local function say(list)for _,l in list or{}do V9.storyLine(player,l[1],l[2])end end
 task.spawn(function()
  task.wait(require(RTS.RTSCutscene).length(#chapter.Intro)+1.5)
  if V9.RoundEpoch~=epoch or matchEnded then return end
  say(chapter.Lines and chapter.Lines.Start)
  local team=ensurePlayerState(player).TeamId
  while V9.RoundEpoch==epoch and not matchEnded and player.Parent==Players do
   local list={}
   for _,castle in slotCastles do
    local owner=tonumber(castle:GetAttribute("RTS_OwnerUserId"));local hp=tonumber(castle:GetAttribute("RTS_Health"))or 0
    local ctrl=owner and V9.AIControllers[owner]
    list[#list+1]={Side=owner==player.UserId and"Mine"or castle:GetAttribute("RTS_TeamId")==team and"Ally"or"Enemy",
     Share=hp/math.max(1,tonumber(castle:GetAttribute("RTS_MaxHealth"))or 1),Alive=castle.Parent~=nil and hp>0,Who=ctrl and ctrl.Character}
   end
   for _,e in V9.StoryDirector.events(state,list)do
    say(Campaign.lines(chapter,e.Key,e.Who or e.Key=="EnemyDown"and chapter.Allies and chapter.Allies[1]or"Brenna"))
   end
   task.wait(1.5)
  end
 end)
end

-- Pass 236: the guided match pays gold for its first four steps, each once, judged here and never by the client.
function V9.runTutorial(player)
 local rewards=require(RTS.RTSOpeningGuide).Rewards
 local round,paid,foughtAt=V9.Match.Round,{},nil
 local function pay(step,text)
  if paid[step]then return end
  paid[step]=true;ensurePlayerState(player).Gold+=rewards[step];sendInfo(player,text.." +"..rewards[step].." gold.");sendAllStates()
 end
 local function raidersNear()
  local mine,theirs={},{}
  for _,unit in unitsFolder:GetChildren()do
   local at=getObjectPosition(unit)
   if at and(unit:GetAttribute("RTS_Health")or 0)>0 then table.insert(isOwnedByPlayer(player,unit)and mine or theirs,at)end
  end
  for _,a in mine do for _,b in theirs do if(a-b).Magnitude<45 then return true end end end
  return false
 end
 task.spawn(function()
  while true do
   task.wait(1)
   if player.Parent~=Players or matchEnded or not V9.Match or V9.Match.Round~=round then return end
   if not paid[1]and player:GetAttribute("RTS_GuideFight149")==V9.Match.StartedAt then
    foughtAt=foughtAt or os.clock()
    -- beaten, driven off, or 25 seconds of fighting: the lesson is over either way
    if os.clock()-foughtAt>=25 or os.clock()-foughtAt>=4 and not raidersNear()then
     player:SetAttribute("RTS_GuideBeaten36",V9.Match.StartedAt);pay(1,"The raiders are beaten!")
    end
   end
   if countCompletedBuilding(player,"Farm")>=2 then pay(2,"Two Farms are working.")end
   if countCompletedBuilding(player,"Blacksmith")>=1 then pay(3,"The Blacksmith is open.")end
   for _,id in Constants.UpgradeOrder do if id:sub(1,5)=="Forge"and V9.hasUpgrade(player,id)then pay(4,"Your first upgrade is ready!");break end end
  end
 end)
end

function V9.startMatch(participants, requestedMode)
	matchEnded = false
 if not V9.sandbox()then V9.Profiles:beginChallenges(participants,V9.Profiles.Session..":"..V9.Match.Round)end -- pass 211: sandbox battles count for nothing
	V9.NextIncomeAt = os.clock() + Constants.Economy.IncomeInterval
	for _,player in ipairs(participants)do if player.Character then
  local root=player.Character:FindFirstChild("HumanoidRootPart");if root then root.Anchored=false end
  applyAvatarWalkSpeed(player,player.Character)
 end end
	local siege=V9.siege() -- pass 210
	if siege then V9.startSiege(participants[1],siege)
	elseif V9.sandbox()then V9.startSandbox(participants[1])
	elseif MatchModes.hasBots(requestedMode)then AI.startSingleplayerAI(participants[1],MatchModes.isCoop(requestedMode)and participants or nil)end
	local chapter=not siege and V9.Match.Campaign and require(RTS.RTSCampaign).ById[V9.Match.Campaign]
	if chapter then V9.directStory(participants[1],chapter)end
 if not siege and not V9.sandbox()and not chapter then V9.Hill:start(map,participants)end -- maybe a King's Hill this match
	if V9.Match.Guided then V9.runTutorial(participants[1])end
	sendAllStates()
	print(string.format("[RTS MATCH] Round %d playing %s on %s", V9.Match.Round, requestedMode, tostring(map:GetAttribute("RTS_MapName"))))
end

function V9.eliminatePlayer(player)
	if not V9.sandbox()then V9.Profiles:addMatch(player, false, V9.Match.Mode, V9.Profiles.Session .. ":" .. V9.Match.Round,false)end
	local state = ensurePlayerState(player)
	for _, unit in ipairs(unitsFolder:GetChildren()) do
		if isOwnedByPlayer(player, unit) then nextToken(unit); unit:Destroy() end
	end
	for _, building in ipairs(buildingsFolder:GetChildren()) do if isOwnedByPlayer(player, building) then building:Destroy() end end
	-- Resolve by authoritative ownership: PlayerRemoving handlers may already have cleared playerState.
	for _, castle in ipairs(V9.CastleSpace:GetChildren()) do
		if isOwnedByPlayer(player, castle) then castle:SetAttribute("RTS_Health", 0); castle:Destroy() end
	end
	state.PendingHousing = 0
	castleEverDestroyed = true
	checkVictory()
end

-- pass 193: ranked 1v1/2v2/3v3. Each player moves by Elo against the other team's average rating; the board keeps
-- the current rating. A player who left is scored too while their profile is still loaded (a loss for the losing side).
V9.Ranked=require(RTS.RTSRanked193)
function V9.scoreRanked(winner,participants,sandbox)
 local mode=V9.Match and V9.Match.Mode
 if sandbox or not V9.Ranked.isRanked(mode)or not winner then return end
 local teams={}
 for _,p in participants do
  local team=ensurePlayerState(p).TeamId
  if team then local e=V9.Profiles:ranked(p,mode);teams[team]=teams[team]or{Sum=0,N=0};teams[team].Sum+=e.R;teams[team].N+=1 end
 end
 local avg={};for team,t in teams do avg[team]=t.Sum/t.N end
 for _,p in participants do
  local team=ensurePlayerState(p).TeamId
  local other;for t,a in avg do if t~=team then other=other and math.max(other,a)or a end end
  if team and other then
   local e=V9.Profiles:ranked(p,mode);local won=team==winner
   local d=V9.Ranked.delta(e.R,e.W+e.L,avg[team],other,won)
   local saved=V9.Profiles:setRanked(p,mode,e.R+d,won)
   if saved then
    V9.Leaderboards:set("Ranked_"..mode,p.UserId,saved.R)
    if p.Parent==Players then sendInfo(p,string.format("Ranked %s: %s%d  →  %s",mode,d>=0 and"+"or"",d,V9.Ranked.label(saved)))end
   end
  end
 end
end
function V9.finishMatch(winner, participants)
	matchEnded = true
 V9.finishSiege(winner) -- pass 210: score the siege before the field is frozen
 local sandbox=V9.sandbox();V9.SandboxRun=nil;RTS:SetAttribute("RTS_Sandbox",nil) -- pass 211: leaving the sandbox records nothing
	V9.RoundEpoch += 1
	AI.stopSingleplayerAI()
	for _, unit in ipairs(unitsFolder:GetChildren()) do
		if unit:IsA("Model") then
			nextToken(unit)
			unit:SetAttribute("RTS_Busy", false)
			local humanoid = unit:FindFirstChildOfClass("Humanoid")
			local root = unit:FindFirstChild("HumanoidRootPart")
			if humanoid then humanoid.WalkSpeed = 0; if root then humanoid:MoveTo(root.Position) end end
		end
	end
	V9.scoreRanked(winner,participants,sandbox) -- pass 193
	for _, player in ipairs(participants) do
		if player.Parent == Players and not sandbox then
			local won = ensurePlayerState(player).TeamId == winner
   local resultReason=V9.Match.ResultReason or""
   local surrendered=resultReason==player.DisplayName.." surrendered."
   local quit=surrendered or resultReason==player.DisplayName.." disconnected."
   -- a surrender after a real fight still pays the loss rewards (the 3-minute and action checks still apply)
   local paid=not quit or surrendered and workspace:GetServerTimeNow()-(V9.Match.StartedAt or 0)>=(Constants.Match.SurrenderRewardSeconds or math.huge)
			V9.Profiles:addMatch(player, won, V9.Match.Mode, V9.Profiles.Session .. ":" .. V9.Match.Round,paid)
   if won and not quit and not MatchModes.isSolo(V9.Match.Mode)then V9.Leaderboards:submit("Wins",player.UserId,1,true)end -- pass 210
   local clanTag=player:GetAttribute("RTS_ClanTag") -- pass 197: multiplayer wins count for the player's clan
   if won and not quit and clanTag and not MatchModes.hasBots(V9.Match.Mode)then V9.Leaderboards:addClanWin(clanTag);task.spawn(function()require(script.Parent.RTSClans197).shared():addWin(clanTag)end)end
   if won and not quit and V9.Match.Campaign then
    local note=V9.Profiles:completeChapter(player,V9.Match.Campaign)
    if note then sendInfo(player,note) end
   end
			ensurePlayerState(player).PendingHousing = 0
			local ffa = modeInfo.FreeForAll == true
			GameMessage:FireClient(player, won and "VICTORY" or "DEFEAT", ffa and (won and "Your kingdom is the last one standing." or "Your kingdom has fallen.") or (won and "Your team won the match." or "Your team lost the match."))
		end
	end
	sendAllStates()
end

V9.TacticalResearch=require(script.Parent.RTSTacticalResearch142).new({
 Focus145=function()return V9.FocusResearch145 end,
 C=Constants,Now=function()return workspace:GetServerTimeNow()end,Epoch=function()return V9.RoundEpoch end,
 Owner=V9.ownerPlayerForObject,Team=getTeamId,Has=V9.hasUpgrade,Playing=function(p)return p and not matchEnded and(typeof(p)=="table"or V9.CanPlay(p))end,
 Valid=function(a,t)return validAttackTarget(Constants.Units.Crossbowman,t)end,CanSee=V9.canOwnerSee,
 Query=function(at,radius,kind)return V9.Spatial:query(at,radius,kind)end,Point=function(t)return targetPoint(t)end,
 Sight=lineOfSight,Damage=damageObject,RawDamage=function(a,t)return attackDamage(a,Constants.Units.Crossbowman,t)end,
 Trace=function(from,to)
  local d=to-from;if d.Magnitude<.1 then return end
  local p=Instance.new("Part");p.Name="PenetratingBolt";p.Size=Vector3.new(.1,.1,math.min(d.Magnitude,3))
  p.CFrame=CFrame.lookAt((from+to)*.5,to);p.Color=Color3.fromRGB(191,207,216);p.Material=Enum.Material.Metal
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Transparency=.15;p.Parent=effectsFolder
  game:GetService("Debris"):AddItem(p,.25)
 end,
})
V9.FocusResearch145=require(script.Parent.RTSFocusResearch145).new({
 C=Constants,Tactical=V9.TacticalResearch,Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.CastleSpace,Effects=effectsFolder,
 Now=function()return workspace:GetServerTimeNow()end,Epoch=function()return V9.RoundEpoch end,
 Owner=V9.ownerPlayerForObject,Team=getTeamId,Has=V9.hasUpgrade,
 Playing=function(p)return p and not matchEnded and(typeof(p)=="table"or V9.CanPlay(p))end,
 Point=getObjectPosition,Distance=attackSurfaceDistance,CanSee=V9.canOwnerSee,Sight=lineOfSight,Damage=damageObject,
 Query=function(at,radius,kind)return V9.Spatial:query(at,radius,kind)end,
 Valid=function(a,t)local d=Constants.Units[a:GetAttribute("RTS_UnitType")]or Constants.Buildings[a:GetAttribute("RTS_BuildingType")]or(a:GetAttribute("RTS_BuildingType")=="Castle"and Constants.Castle);return d and validAttackTarget(d,t)end,
})
V9.Development=require(script.Parent.RTSDevelopmentService).new({
 FocusResearch145=V9.FocusResearch145,TacticalResearch=V9.TacticalResearch,
 C=Constants,Events=eventsFolder,Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.CastleSpace,Effects=effectsFolder,
 OwnsPerk=function(p,id)return typeof(p)=="table"or(V9.Profiles and V9.Profiles:ownsPlaystyle(p,id))end,
 SelectPerk=function(p,id)return typeof(p)=="table"or(V9.Profiles and V9.Profiles:selectPlaystyle(p,id))end,
 Phase=function()return V9.Match and V9.Match.Phase or "Lobby"end,
 Playing=function(p)return not matchEnded and(typeof(p)=="table"or V9.CanPlay(p))end,
 State=ensurePlayerState,Epoch=function()return V9.RoundEpoch end,Owner=V9.ownerPlayerForObject,
 Team=getTeamId,Get=V9.getSecret,Set=V9.setSecret,HasUpgrade=V9.hasUpgrade,
 Resolve=function(x)return V9.Stream:resolve(x)end,Info=sendInfo,Send=sendAllStates,Damage=damageObject,
 OnMap=V9.PositionOnMap,CanSee=V9.canOwnerSee,Move=moveDuringOrder,Approach=attackApproachPoint,Valid=tokenValid,
 SeePoint=function(p,pos)
  if require(RTS.RTSTerritory).contains(map,ensurePlayerState(p).TeamId,pos)then return true end
  if typeof(p)=="table"then
   for _,u in V9.Spatial:query(pos,160)do if getTeamId(u)==ensurePlayerState(p).TeamId and u:GetAttribute("RTS_Garrisoned")~=true then local q=getObjectPosition(u);if q and distanceXZ(q,pos)<=(u:GetAttribute("RTS_VisionRadius")or 34)and require(RTS.RTSTerrainRules).clearSight(map,q,pos)then return true end end end;return false
  end
  local sources=V9.Stream:buildSources(p);local cell=32
  for _,source in ipairs(sources.Grid[math.floor(pos.X/cell)..":"..math.floor(pos.Z/cell)]or{})do
   if distanceXZ(source.Position,pos)<=source.Radius and require(RTS.RTSTerrainRules).clearSight(map,source.Position,pos)then return true end
  end;return false
 end,
 Ground=function(pos)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map};params.IgnoreWater=false
  local hit=workspace:Raycast(pos+Vector3.new(0,8,0),Vector3.new(0,-25,0),params)
  return hit and hit.Material~=Enum.Material.Water and hit.Position or nil
 end,
})
V9.Beasts=require(script.Parent.RTSBeastService).new({
 C=Constants,Create=createUnit,Epoch=function()return V9.RoundEpoch end,Playing=function()return not matchEnded end,
 Team=getTeamId,CanSee=V9.canOwnerSee,
 Research=function(p)return V9.Development:research(p,Constants.Units.BeastTamer,"MarkSeconds")end,
 Stop=function(u)local t=nextToken(u);local h=u:FindFirstChildOfClass("Humanoid");if h and u.PrimaryPart then h:MoveTo(u.PrimaryPart.Position)end;u:SetAttribute("RTS_Busy",false);return t end,
 Attack=function(p,u,t)attackUnit(p,u,t,nextToken(u))end,
 Follow=function(p,u,t,offset)V9.followTarget(p,u,t,nextToken(u),offset)end,
 Spawn=function(handler,index,hounds)
  local pivot=handler:GetPivot();local anchor=(pivot*CFrame.new(index==1 and -3 or 3,-4,3)).Position
  local reserved={};for _,h in hounds do if h.Parent then reserved[#reserved+1]=h:GetPivot().Position end end
  local points=V9.FormationPlacement:plan({handler},anchor,function()return Vector3.zero end,{MaxSurfaceProbes=32,ReservedPositions=reserved,Accept=function(p)return distanceXZ(p,pivot.Position)<=12 end})
  return points[1]and CFrame.new(points[1]+Vector3.new(0,4,0))*pivot.Rotation or nil
 end,
})
V9.Elevation=require(script.Parent.RTSElevationVision).new({C=Constants,Map=function()return map end})
V9.Outposts=require(script.Parent.RTSOutpostService).new({
 C=Constants,Units=unitsFolder,Buildings=buildingsFolder,Owner=V9.ownerPlayerForObject,Team=getTeamId,
 Epoch=function()return V9.RoundEpoch end,Playing=function()return not matchEnded end,
 Create=createUnit,CanSee=V9.canOwnerSee,Elevation=V9.Elevation,
 Resolve=function(id)return V9.Stream and V9.Stream:resolve(id)end,
 Enemies=function(at,radius)return V9.Spatial:query(at,radius,"Unit")end,
 Stop=function(u)
  if not u.Parent then return end
  V9.OrderQueues[u]=nil;nextToken(u);u:SetAttribute("RTS_Busy",false);u:SetAttribute("RTS_GuardAttacking",false)
  local h=u:FindFirstChildOfClass("Humanoid");if h and u.PrimaryPart then h:MoveTo(u.PrimaryPart.Position)end
 end,
 Attack=function(p,u,t)u:SetAttribute("RTS_GuardAttacking",true);attackUnit(p,u,t,nextToken(u))end,
 Move=function(p,u,at)
  local token=nextToken(u);u:SetAttribute("RTS_Busy",true);u:SetAttribute("RTS_GuardAttacking",false)
  task.spawn(function()moveUnitAlongPath(p,u,at,token,2);if tokenValid(u,token)then u:SetAttribute("RTS_Busy",false)end end)
 end,
 Spawn=function(post,kind,index,slots)
  local stub=Instance.new("Model");stub:SetAttribute("RTS_CombatClass",Constants.Units[kind].CombatClass)
  local root=post.PrimaryPart;local pivot=post:GetPivot()
  local y=root.Position.Y-root.Size.Y/2
  local reserved={};for _,slot in slots do if slot.Unit and slot.Unit.Parent then reserved[#reserved+1]=slot.Unit:GetPivot().Position end end
  local chosen
  for _,angle in {0,math.pi/2,-math.pi/2,math.pi}do
   local front=(pivot*CFrame.Angles(0,angle,0)*CFrame.new(index==1 and -5 or index==2 and 5 or 0,0,-14)).Position
   local anchor=Vector3.new(front.X,y,front.Z)
   local points=V9.FormationPlacement:plan({stub},anchor,function()return Vector3.zero end,{ReservedPositions=reserved,MaxSurfaceProbes=32,Accept=function(p)return distanceXZ(p,pivot.Position)<=23 end})
   if points[1]then chosen=CFrame.new(points[1]+Vector3.new(0,4,0))*pivot.Rotation;break end
  end
  stub:Destroy();return chosen
 end,
})
V9.AvatarMotion=require(script.Parent.RTSAvatarMotion).new({
 Config=Constants.Avatar,Playing=function(p)return not matchEnded and V9.CanPlay(p)end,
 Ground=function()return map and map:FindFirstChild("Ground")end,
})
V9.Expansion=require(script.Parent.RTSExpansionService).new({
 C=Constants,Events=eventsFolder,Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.CastleSpace,
 Map=function()return map end,Epoch=function()return V9.RoundEpoch end,
 Playing=function(p)return not matchEnded and(not p or typeof(p)=="table"or V9.CanPlay(p))end,
 Resolve=function(id)return V9.Stream and V9.Stream:resolve(id)end,
 Owner=V9.ownerPlayerForObject,Team=getTeamId,State=ensurePlayerState,Info=sendInfo,Send=sendAllStates,HasUpgrade=V9.hasUpgrade,
 Damage=damageObject,Valid=tokenValid,MoveGround=moveDuringOrder,
 Speed=function(u,d)return(u:GetAttribute("RTS_RootedUntil")or 0)>workspace:GetServerTimeNow()and 0 or math.min(d.WalkSpeed*1.4,d.WalkSpeed*V9.moveSpeedMultiplierForUnit(u))end,
 Stop=function(u)V9.OrderQueues[u]=nil;local t=nextToken(u);u:SetAttribute("RTS_Busy",false);return t end,
 GroundSlot=function(u,at,reserved)
  local points=V9.FormationPlacement:plan({u},at,function()return Vector3.zero end,{MaxSurfaceProbes=48,ReservedPositions=reserved or{}})
  return points[1]and points[1]+Vector3.new(0,4,0)or nil
 end,
 Sight=function(a,b)return lineOfSight(a,b,getObjectPosition(a)+Vector3.new(0,2,0),getObjectPosition(b)+Vector3.new(0,1,0))end,
 Enemies=function(at,r)return V9.Spatial:query(at,r,"Unit")end,
 Effect=function(at,r,col,time)V9.Development:effect(at,r,col,time)end,
})
V9.Profiles = require(script.Parent.RTSProfileService).new({RTS=RTS,BeforeClose=function(p)
 if V9.Match and V9.Match.Phase=="Playing"and V9.Match:isParticipant(p)and not V9.sandbox()then
  V9.Profiles:addMatch(p,false,V9.Match.Mode,V9.Profiles.Session..":"..V9.Match.Round,false)
 end
end})
V9.Stream = require(script.Parent.RTSWorldStream).new({
	RTS = RTS, Units = unitsFolder, Buildings = buildingsFolder, Castles = V9.CastleSpace, Effects = effectsFolder, FarmOccupancy = V9.FarmOccupancy,
 TrapVisible=function(p,m)return V9.Expansion:trapVisible(p,m)end,
	Map = function() return map end,
	Participant = function(player) return V9.Match and V9.Match:isParticipant(player) end,
	Phase = function() return V9.Match and V9.Match.Phase or "Lobby" end,
})
-- Every public blueprint warms independently of enemy production, behind the usable lobby.
-- Builds every unit, building and castle blueprint for one team colour. Teams 1-2 warm at
-- server start; Swiftplay free-for-all warms teams 3-6 the first time a match seats them.
V9.WarmedTeams={}
function V9.warmTeamBlueprints(team, preparedTemplate)
	if V9.WarmedTeams[team] then return end
	V9.WarmedTeams[team]=true
	preparedTemplate = preparedTemplate or function() end
	local prototype = { UserId = 0, Name = "Blueprint", Parent = nil }
	local prototypeState = ensurePlayerState(prototype)
	local spot = Instance.new("Part"); spot.Name = "BlueprintFarm"; spot.CFrame = CFrame.new()
	do
		prototypeState.TeamId, prototypeState.PlayerSlot = team, team
		for unitType in pairs(Constants.Units) do
			local model = createUnit(prototype, unitType, CFrame.new(0, 30, 0))
			if model then V9.Stream:addTemplate("Unit", unitType, team, model); model:Destroy() end
   preparedTemplate()
			task.wait()
		end
		for buildingType in pairs(Constants.Buildings) do
			local factory = FACTORIES[buildingType]
			local model
			if factory then model = factory(prototype, buildingType == "Farm" and spot or CFrame.new())
			elseif buildingType == "LinkedWall" then model = createWallModel(prototype, CFrame.new()) end
			if model then V9.Stream:addTemplate("Building", buildingType, team, model); model:Destroy() end
   preparedTemplate()
			task.wait()
		end
		local sourceMap
  for _,candidate in ServerStorage.RTSMaps:GetChildren()do if candidate:GetAttribute("RTS_LaunchReady")==true and candidate:FindFirstChildWhichIsA("Model",true)then sourceMap=candidate;break end end
  local castle=sourceMap and sourceMap:FindFirstChild("Castle_P1",true)
  if not castle and sourceMap then for _,o in sourceMap:GetDescendants()do if o:IsA("Model")and o:GetAttribute("RTS_MapObjectType")=="Castle"then castle=o;break end end end
  if castle and castle:GetAttribute("RTS_CastleStyle76")=="Pirate"then
   castle=nil
   for _,candidate in ServerStorage.RTSMaps:GetChildren()do for _,o in candidate:GetDescendants()do
    if o:IsA("Model")and o:GetAttribute("RTS_MapObjectType")=="Castle"and o:GetAttribute("RTS_CastleStyle76")~="Pirate"then castle=o;break end
   end;if castle then break end end
  end
  if castle then
            local clone = castle:Clone()
			decorateCastleModel(clone, team)
   clone:SetAttribute("RTS_TeamId",team)
   pcall(function()require(RTS.RTSMedievalStyle95).studCastle(clone)end) -- pass189: clients draw castles from this template
			V9.Stream:addTemplate("Castle", "Castle", team, clone)
			clone:Destroy()
		end
	end
	spot:Destroy(); playerState[0] = nil
end

function V9.warmBlueprints()
 RTS:SetAttribute("RTS36_BlueprintsAt",workspace:GetServerTimeNow())
 local prepared,total=0,0
 for _ in Constants.Units do total+=2 end
 for _ in Constants.Buildings do total+=2 end
 local function preparedTemplate()prepared+=1;RTS:SetAttribute("RTS_LoadProgress",math.clamp(prepared/math.max(1,total),0,1))end
	for team = 1, 2 do V9.warmTeamBlueprints(team, preparedTemplate) end
 RTS:SetAttribute("RTS_CombatAssetsReady",true);RTS:SetAttribute("RTS36_BlueprintsDoneAt",workspace:GetServerTimeNow())
end
V9.Stream:bindCastles(slotCastles)
V9.Stream:start()

-- Each player's share of their castles' health, for the open surrender prompt in RTSMatchClient.
task.spawn(function()
 while true do
  task.wait(2)
  local hp,max={},{}
  if not matchEnded then
   for _,castle in V9.CastleSpace:GetChildren()do
    local owner=V9.ownerPlayerForObject(castle)
    if owner then hp[owner]=(hp[owner]or 0)+math.max(0,castle:GetAttribute("RTS_Health")or 0);max[owner]=(max[owner]or 0)+(castle:GetAttribute("RTS_MaxHealth")or 1)end
   end
  end
  for _,p in Players:GetPlayers()do p:SetAttribute("RTS_CastleShare",max[p]and hp[p]/math.max(1,max[p])or nil)end
 end
end)
V9.Match = require(script.Parent.RTSMatchService).new({
	RTS = RTS, Constants = Constants, Reset = V9.resetRound, ManagedLobby=true,
 Results=function(participants)return V9.Feedback and V9.Feedback:snapshot(participants)or{}end,
	Prepare = V9.prepareMatch, Start = V9.startMatch, Finish = V9.finishMatch, EnterLobby = V9.enterLobby,
	Eliminate = V9.eliminatePlayer,
 -- Time limit: MatchModes.leader ranks the teams by castles, castle health, then army and town value.
 CastleLeader=function()
  local teams={}
  for _,castle in V9.CastleSpace:GetChildren()do
   local owner=V9.ownerPlayerForObject(castle);local team=owner and ensurePlayerState(owner).TeamId
   local hp=castle:GetAttribute("RTS_Health")or 0
   if team and hp>0 then
    local t=teams[team]or{Castles=0,HP=0,Max=0,Value=0};teams[team]=t
    t.Castles+=1;t.HP+=hp;t.Max+=castle:GetAttribute("RTS_MaxHealth")or 1
   end
  end
  for folder,defs in {[unitsFolder]=Constants.Units,[buildingsFolder]=Constants.Buildings}do for _,o in folder:GetChildren()do
   local t=teams[o:GetAttribute("RTS_TeamId")];local def=defs[o:GetAttribute("RTS_UnitType")or o:GetAttribute("RTS_BuildingType")]
   if t and def and(o:GetAttribute("RTS_Health")or 0)>0 and o:GetAttribute("RTS_UnderConstruction")~=true then t.Value+=def.GoldCost or 0 end
  end end
  for _,t in teams do t.Share=t.HP/math.max(1,t.Max)end
  return MatchModes.leader(teams)
 end,
})



V9.LobbyWorld=require(script.Parent.RTSLobbyWorld).ensure(RTS)
V9.Feedback=require(script.Parent.RTSBattleFeedback).new({
 RTS=RTS,Playing=function(p)return V9.CanPlay(p)end,Position=getObjectPosition,Units=unitsFolder,Buildings=buildingsFolder,
 Progress=function(p,metric,amount,token,active,detail)V9.Profiles:challengeEvent(p,metric,amount,tostring(token),active,detail)end,
 Visible=function(p,pos)return V9.Stream:canSeePoint(p,pos)end,
 Ground=function(pos)local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={map}
  local h=workspace:Raycast(pos+Vector3.new(0,40,0),Vector3.new(0,-100,0),ray);return h and h.Position end,
 ValidPosition=function(pos)
  if not map or not map:IsA("Model")then return false end
  local ground=map:FindFirstChild("Ground");if not ground then return false end
  local at=ground.CFrame:PointToObjectSpace(pos)
  return math.abs(at.X)<=ground.Size.X/2 and math.abs(at.Z)<=ground.Size.Z/2 and pos.Y>=-25 and pos.Y<=100
 end,
 Ally=function(p)
  local c=playerCastle(p)
  return {CastleHealth=c and c:GetAttribute("RTS_Health")or 0,CastleMax=c and c:GetAttribute("RTS_MaxHealth")or 1,Position=c and getObjectPosition(c),Troops=housingUsed(p),Housing=housingCap(p)}
 end,
})
V9.Queue=require(script.Parent.RTSMatchmakingService).new({RTS=RTS,Match=V9.Match,Profiles=V9.Profiles,EnterLobby=V9.enterLobby})
V9.StateQueries={}
-- pass 210: lobby leaderboards (cached on the server; one call per player every two seconds at most)
V9.LeaderboardCalls={}
V9.GetLeaderboards=eventsFolder:FindFirstChild("GetLeaderboards")or Instance.new("RemoteFunction")
V9.GetLeaderboards.Name="GetLeaderboards";V9.GetLeaderboards.Parent=eventsFolder
V9.GetLeaderboards.OnServerInvoke=function(player)
 local last=V9.LeaderboardCalls[player.UserId]
 if last and os.clock()-last.At<2 then return last.Data end
 local data={Boards=V9.Leaderboards:snapshot()};V9.LeaderboardCalls[player.UserId]={At=os.clock(),Data=data};return data
end
Players.PlayerRemoving:Connect(function(p)V9.LeaderboardCalls[p.UserId]=nil end)
V9.GetPlayerState=eventsFolder:FindFirstChild("GetPlayerState")or Instance.new("RemoteFunction")
V9.GetPlayerState.Name="GetPlayerState";V9.GetPlayerState.Parent=eventsFolder
V9.GetPlayerState.OnServerInvoke=function(player)
 local now=os.clock();local previous=V9.StateQueries[player.UserId]
 if previous and now-previous.At<.75 then return previous.Packet end
 local packet=statePacket(player);V9.StateQueries[player.UserId]={At=now,Packet=packet};return packet
end
Players.PlayerRemoving:Connect(function(p)V9.StateQueries[p.UserId]=nil end)
RTS:SetAttribute("RTS_LoadProgress",1)
RTS:SetAttribute("RTS_GameReady",true)

local function setupPlayer(player)
	V9.enterLobby(player)
	if player:GetAttribute("RTS_AvatarWalkSpeed") == nil then player:SetAttribute("RTS_AvatarWalkSpeed", Constants.Avatar.DefaultWalkSpeed or 16) end
	player.CharacterAdded:Connect(function(character)
  require(script.Parent.RTSCollision).character(player,character)
		task.defer(function()
			local root = character:WaitForChild("HumanoidRootPart", 10)
			if not root or player.Parent ~= Players then return end
			if V9.Match and V9.Match:isParticipant(player)and V9.Match.Phase=="Countdown"then
    if ensurePlayerState(player).PlayerSlot>0 then moveAvatarToSpawn(player,character)end
    root.Anchored=true
   elseif V9.CanPlay(player)then moveAvatarToSpawn(player,character);applyAvatarWalkSpeed(player,character)
   else V9.enterLobby(player)end
		end)
	end)
	if player.Character then require(script.Parent.RTSCollision).character(player,player.Character);V9.enterLobby(player) end
	task.defer(function()
		if player.Parent == Players then sendState(player); V9.Match:publish() end
	end)
end

-- Legacy start requests can only join the server's ready phase.
StartPrototypeMatch.OnServerEvent:Connect(function(player, requestedMode)
	V9.Match:request(player, "Join", requestedMode)
end)
Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player)
	playerState[player.UserId], rateTimes[player], avatarLastSafeCFrame[player.UserId] = nil, nil, nil
 if V9.AvatarMotion then V9.AvatarMotion:forget(player)end
end)
for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end
RTS:SetAttribute("RTS36_LobbyAt",workspace:GetServerTimeNow())
RTS:SetAttribute("RTS_CombatAssetsReady",false)
task.spawn(function()
 local ok,err=pcall(V9.warmBlueprints)
 if not ok then RTS:SetAttribute("RTS_AssetError",tostring(err));warn("[RTS ASSETS]",err)end
end)

-- =========================================================
-- PLAYER AVATAR RECOVERY: sample-to-sample travel, including ordinary jumping.
-- Grounded safety is used only for falling below the authored floor.
task.spawn(function()
 while true do
  task.wait(.08)
  if V9.AvatarMotion then for _,p in Players:GetPlayers()do V9.AvatarMotion:step(p,p.Character)end end
 end
end)

-- =========================================================
-- ECONOMY / STATE / VICTORY HEARTBEATS
-- =========================================================

task.spawn(function()
	while true do
		task.wait(0.25)
		if matchEnded or not V9.NextIncomeAt or os.clock() < V9.NextIncomeAt then continue end
		-- Advance the scheduled clock, not "now + interval": preserve late tick time.
  local interval=Constants.Economy.IncomeInterval
  local periods=math.floor((os.clock()-V9.NextIncomeAt)/interval)+1
  V9.NextIncomeAt+=periods*interval
  local elapsedSeconds=periods*interval
		for _, player in ipairs(Players:GetPlayers()) do
			if V9.CanPlay(player) then
				local income = farmIncomeForPlayer(player)*elapsedSeconds
				if income > 0 then ensurePlayerState(player).Gold += income;if V9.Feedback then V9.Feedback:income(player,income)end end
			end
		end
  if AI.aiEconomyTick then AI.aiEconomyTick(elapsedSeconds)end
		sendAllStates()
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		if matchEnded then continue end
		checkVictory()
		sendAllStates()
	end
end)

require(script.Parent.RTSAdminGame131).configure({
 Active=function(p)return not matchEnded and V9.CanPlay(p)end,State=ensurePlayerState,
 Units=unitsFolder,Buildings=buildingsFolder,Castles=V9.CastleSpace,Send=sendAllStates,
 Stop=function(u)
  V9.OrderQueues[u]=nil;nextToken(u);u:SetAttribute("RTS_Busy",false);u:SetAttribute("RTS_Attacking",false)
  u:SetAttribute("RTS_ManualCommand101",nil)
  local h=u:FindFirstChildOfClass("Humanoid");if h and u.PrimaryPart then h:MoveTo(u.PrimaryPart.Position)end
 end,
})
print("[RTS] Medieval RTS v9.0 READY • expansion server systems loaded")

-- Interrupted revision 77 temporary testing hook removed in 78.
-- Pass127 focused checks completed; temporary runtime bridge removed.
-- Pass128 focused assault instrumentation removed.
-- Interrupted performance instrumentation removed in pass130.






