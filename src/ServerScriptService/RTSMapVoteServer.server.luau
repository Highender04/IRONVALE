-- ServerScriptService > RTSMapVoteServer
-- RTS Kingdoms v9.0 - Dedicated Saved Map Catalog / Vote Server
--
-- This script intentionally stays separate from RTSServer.
-- If the large gameplay server ever fails, the lobby can still inspect
-- ServerStorage > RTSMaps and show the user's saved maps.
--
-- V9 additions:
-- - understands RTS Map Builder v9 audit metadata
-- - independently re-checks hard playability requirements
-- - water maps require at least one authored Bridge
-- - returns warning/error counts and map stats to UIManager
-- - prioritizes READY maps for the selected mode
-- - remains compatible with older saved maps

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local RTS = ReplicatedStorage:FindFirstChild("RTS")
if not RTS then
	RTS = Instance.new("Folder")
	RTS.Name = "RTS"
	RTS.Parent = ReplicatedStorage
end

local events = RTS:FindFirstChild("Events")
if not events then
	events = Instance.new("Folder")
	events.Name = "Events"
	events.Parent = RTS
end

local getMapVoteOptions = events:FindFirstChild("GetMapVoteOptions")

if getMapVoteOptions and not getMapVoteOptions:IsA("RemoteFunction") then
	getMapVoteOptions:Destroy()
	getMapVoteOptions = nil
end

if not getMapVoteOptions then
	getMapVoteOptions = Instance.new("RemoteFunction")
	getMapVoteOptions.Name = "GetMapVoteOptions"
	getMapVoteOptions.Parent = events
end

local random = Random.new()

local MatchModes=require(game.ReplicatedStorage.RTS.RTSMatchModes86)
local REQUIRED_SLOTS = {
	["1v1"] = 2,
	["2v2"] = 4,
	["3v3"] = 6,
}

local RECOMMENDED_FARM_PLOTS_PER_PLAYER = 4

local function authoredType(object)
	return object:GetAttribute("RTS_MapObjectType")
end

local function isMapContainer(object)
	return object:IsA("Model") or object:IsA("Folder")
end

local function requiredSlotsForMode(mode)
	return REQUIRED_SLOTS[tostring(MatchModes.mapMode(mode) or mode or "1v1")] or 2
end

local function modeMatches(templateMode, requestedMode)
	templateMode = tostring(templateMode or "1v1")
	requestedMode = tostring(requestedMode or "1v1")

	if MatchModes.isSolo(requestedMode) or MatchModes.isSwift(requestedMode) or MatchModes.isCoop(requestedMode) then
		return table.find(MatchModes.mapModes(requestedMode), templateMode) ~= nil
	end

	if requestedMode == "1v1"
		or requestedMode == "2v2"
		or requestedMode == "3v3" then
		return templateMode == requestedMode
	end

	-- Classic / FFA currently accept any saved layout.
	return true
end

local function objectWorldPosition(object)
	if not object then
		return nil
	end

	if object:IsA("BasePart") then
		return object.Position
	end

	if object:IsA("Model") then
		return object:GetPivot().Position
	end

	if object:IsA("Folder") then
		local part = object:FindFirstChildWhichIsA("BasePart", true)
		return part and part.Position or nil
	end

	return nil
end

local function topMapObject(template, object)
	local current = object

	while current
		and current.Parent
		and current.Parent ~= template do

		if current:GetAttribute("RTS_MapBuilderObject") == true then
			return current
		end

		current = current.Parent
	end

	return current
end

local function uniqueObjectsByType(template, typeName, slot)
	local result = {}
	local seen = {}

	for _, object in ipairs(template:GetDescendants()) do
		local objectType = authoredType(object)

		-- Older castle saves sometimes identify the Castle through RTS_BuildingType.
		local matchesType =
			objectType == typeName
			or (typeName == "Castle" and object:GetAttribute("RTS_BuildingType") == "Castle")

		if matchesType
			and (slot == nil
				or tonumber(object:GetAttribute("RTS_PlayerSlot")) == slot) then

			local top = topMapObject(template, object)

			if top and not seen[top] then
				seen[top] = true
				table.insert(result, top)
			end
		end
	end

	return result
end

local function countByType(template, typeName)
	return #uniqueObjectsByType(template, typeName)
end

local function countSpawnObjects(template, slot)
	local result = {}
	local seen = {}

	for _, object in ipairs(template:GetDescendants()) do
		if tonumber(object:GetAttribute("RTS_PlayerSlot")) == slot
			and object:IsA("BasePart") then

			local objectType = authoredType(object)
			local lowerName = string.lower(object.Name)

			if objectType == "PlayerSpawn"
				or string.find(lowerName, "spawn", 1, true) then

				local top = topMapObject(template, object)

				if top and not seen[top] then
					seen[top] = true
					table.insert(result, top)
				end
			end
		end
	end

	return result
end

local function horizontalDistance(a, b)
	if not a or not b then
		return nil
	end

	return (
		Vector3.new(a.X, 0, a.Z)
		- Vector3.new(b.X, 0, b.Z)
	).Magnitude
end

local function auditMap(template)
	local mode = tostring(template:GetAttribute("RTS_GameMode") or "1v1")
	local requiredSlots = requiredSlotsForMode(mode)

	local errors = {}
	local warnings = {}
	local castles = {}

	local stats = {
		Castles = 0,
		Spawns = 0,
		FarmPlots = countByType(template, "FarmPlot"),
		Water = countByType(template, "Water"),
		Bridges = countByType(template, "Bridge"),
		Mountains = countByType(template, "Mountain"),
		Roads = countByType(template, "Road"),
		Trees = countByType(template, "Tree"),
	}

	for slot = 1, requiredSlots do
		local slotCastles = uniqueObjectsByType(template, "Castle", slot)
		local slotSpawns = countSpawnObjects(template, slot)

		stats.Castles += #slotCastles
		stats.Spawns += #slotSpawns

		if #slotCastles < 1 then
			table.insert(errors, "P" .. slot .. " Castle missing")
		elseif #slotCastles > 1 then
			table.insert(warnings, "P" .. slot .. " has multiple Castles")
		end

		if #slotSpawns < 1 then
			table.insert(errors, "P" .. slot .. " Spawn missing")
		elseif #slotSpawns > 1 then
			table.insert(warnings, "P" .. slot .. " has multiple Spawns")
		end

		if slotCastles[1] then
			table.insert(castles, slotCastles[1])
		end

		if slotCastles[1] and slotSpawns[1] then
			local castlePos = objectWorldPosition(slotCastles[1])
			local spawnPos = objectWorldPosition(slotSpawns[1])
			local distance = horizontalDistance(castlePos, spawnPos)

			if distance then
				if distance > 70 then
					table.insert(
						warnings,
						string.format("P%d Spawn is %.0f studs from Castle", slot, distance)
					)
				elseif distance < 7 then
					table.insert(
						warnings,
						"P" .. slot .. " Spawn is extremely close to Castle"
					)
				end
			end
		end
	end

	-- Water is intentionally impassable in gameplay except through Bridges.
	if stats.Water > 0 and stats.Bridges < 1 then
		table.insert(errors, "Water exists but no Bridge exists")
	elseif stats.Water > 0 and stats.Bridges < 2 and requiredSlots >= 4 then
		table.insert(warnings, "Large/team map has only one Bridge")
	end

	local recommendedFarms =
		requiredSlots * RECOMMENDED_FARM_PLOTS_PER_PLAYER

	if stats.FarmPlots < recommendedFarms then
		table.insert(
			warnings,
			string.format(
				"Only %d Farm Plots; recommend %d+",
				stats.FarmPlots,
				recommendedFarms
			)
		)
	end

	-- Make sure each starting area has at least some economy nearby.
	local allFarmPlots = uniqueObjectsByType(template, "FarmPlot")

	for slot = 1, requiredSlots do
		local slotCastles = uniqueObjectsByType(template, "Castle", slot)
		local castlePos = slotCastles[1] and objectWorldPosition(slotCastles[1])

		if castlePos then
			local nearby = 0

			for _, farmPlot in ipairs(allFarmPlots) do
				local farmPos = objectWorldPosition(farmPlot)
				local distance = horizontalDistance(castlePos, farmPos)

				if distance and distance <= 105 then
					nearby += 1
				end
			end

			if nearby < 2 then
				table.insert(
					warnings,
					"P" .. slot .. " has fewer than 2 nearby Farm Plots"
				)
			end
		end
	end

	-- Starting Castles should not overlap or begin practically beside each other.
	for i = 1, #castles do
		for j = i + 1, #castles do
			local a = objectWorldPosition(castles[i])
			local b = objectWorldPosition(castles[j])
			local distance = horizontalDistance(a, b)

			if distance and distance < 95 then
				table.insert(
					warnings,
					string.format("Two Castles are only %.0f studs apart", distance)
				)
			end
		end
	end

	return {
		Ready = #errors == 0,
		Errors = errors,
		Warnings = warnings,
		Stats = stats,
		RequiredSlots = requiredSlots,
		RecommendedFarmPlots = recommendedFarms,
	}
end

local function shuffle(list)
	for i = #list, 2, -1 do
		local j = random:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
end

local function mapInfo(template)
	local audit = auditMap(template)

	local storedFormatVersion =
		tostring(template:GetAttribute("RTS_MapFormatVersion") or "Legacy")

	local storedWarningCount =
		tonumber(template:GetAttribute("RTS_AuditWarningCount"))

	local warningCount = #audit.Warnings

	-- If this is a freshly-audited v9 map, the stored count is useful diagnostics.
	-- Runtime readiness still comes from the independent server audit above.
	local metadataStale = false
	if storedWarningCount ~= nil and storedWarningCount ~= warningCount then
		metadataStale = true
	end

	local firstError = audit.Errors[1]
	local firstWarning = audit.Warnings[1]

	return {
		Name = template.Name,
		Mode = tostring(template:GetAttribute("RTS_GameMode") or "1v1"),
		Size = tostring(template:GetAttribute("RTS_MapSize") or "?"),

		Ready = audit.Ready,

		MapFormatVersion = storedFormatVersion,
		IsV9Map = storedFormatVersion == "9.0",
		MetadataStale = metadataStale,

		ErrorCount = #audit.Errors,
		WarningCount = #audit.Warnings,
		FirstError = firstError,
		FirstWarning = firstWarning,

		Castles = audit.Stats.Castles,
		Spawns = audit.Stats.Spawns,
		FarmPlots = audit.Stats.FarmPlots,
		RecommendedFarmPlots = audit.RecommendedFarmPlots,
		WaterCount = audit.Stats.Water,
		BridgeCount = audit.Stats.Bridges,
		RoadCount = audit.Stats.Roads,
		MountainCount = audit.Stats.Mountains,
		TreeCount = audit.Stats.Trees,

		PlayableSizeStuds =
			tonumber(template:GetAttribute("RTS_PlayableSizeStuds")),

		QualityLabel =
			audit.Ready
			and (#audit.Warnings > 0 and "READY WITH WARNINGS" or "READY")
			or "DRAFT",
	}
end

local function addUntil(result, source, requestedCount)
	for _, info in ipairs(source) do
		if #result >= requestedCount then
			break
		end

		table.insert(result, info)
	end
end

-- Compatibility endpoint mirrors the one server-owned ballot; callers cannot ask for
-- extra maps, draft maps, another mode, or independent per-player random choices.
getMapVoteOptions.OnServerInvoke=function(player)
 local current=require(script.Parent.RTSMatchService).Current
 if not current or not current:isParticipant(player)or(current.Phase~="Voting"and current.Phase~="Countdown")then return {}end
 return current.Maps
end

print("[RTS MAP CATALOG] v9.0 READY • V9 audit metadata + server-side playability checks enabled.")
