-- The standard, Workshop-editable Citadel. All borrowed art comes from the local
-- credited libraries. Keep the landmarks as static scenery and use ordinary lobby markers.
local Store = game:GetService("ServerStorage")
local Markers = require(Store.RTSLobbyMarkers74)
local V = Vector3.new
local rgb = Color3.fromRGB
local Builder = {}

local palette = {
	grass = rgb(98, 114, 84),
	lawn = rgb(107, 122, 91),
	stone = rgb(127, 130, 120),
	lightStone = rgb(158, 155, 136),
	darkStone = rgb(100, 109, 102),
	paving = rgb(128, 128, 112),
	gravel = rgb(139, 129, 106),
	soil = rgb(91, 84, 66),
}
local groundTop = 0
local terraceTop = 6.4

local function add(kind, parent, name, size, pose, material, color, collides)
	local part = Instance.new(kind)
	part.Name = name
	part.Size = size
	part.CFrame = pose
	part.Material = material
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = collides ~= false
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function part(parent, name, size, pose, material, color, collides)
	return add("Part", parent, name, size, pose, material, color, collides)
end

local function markScenery(object)
	object:SetAttribute("RTS_MapBuilderObject", true)
	object:SetAttribute("RTS_MapObjectType", "Scenery")
	return object
end

local function scenery(parent, name)
	local model = markScenery(Instance.new("Model"))
	model.Name = name
	model.Parent = parent
	return model
end

local function walkable(part)
	part:SetAttribute("RTS_WalkSurface", true)
	return part
end

local function imported(parent, library, key, name, at, height, yaw, collides, tint)
	local source = assert(Store[library]:FindFirstChild(key), key)
	local model = scenery(parent, name)
	model:SetAttribute("RTS_ArtistSource112", key)
	for _, piece in source:GetDescendants() do
		if not piece:IsA("BasePart") or piece.Transparency >= .98 then continue end
		local clone = assert(piece:Clone(), key .. " / " .. piece.Name)
		for _, object in clone:GetDescendants() do
			if not (object:IsA("Texture") or object:IsA("Decal") or object:IsA("SurfaceAppearance") or object:IsA("DataModelMesh")) then
				object:Destroy()
			end
		end
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		if tint then clone.Color = clone.Color:Lerp(tint, .52) end
		clone.Parent = model
	end
	local bounds, size = model:GetBoundingBox()
	model.WorldPivot = bounds
	model:ScaleTo(height / math.max(size.Y, .01))
	model:PivotTo(CFrame.Angles(0, math.rad(yaw or 0), 0))
	bounds, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + V(at.X - bounds.X, at.Y - (bounds.Y - size.Y / 2), at.Z - bounds.Z))
	if collides then
		bounds, size = model:GetBoundingBox()
		local proxy = part(model, "Scenery collision", V(size.X*.93, size.Y*.65, size.Z*.93),
			CFrame.new(bounds.X, at.Y + size.Y*.325, bounds.Z) * bounds.Rotation, Enum.Material.Plastic, palette.stone)
		proxy.CanQuery = false
		proxy.Transparency = 1
	end
	return model
end




local districtArt = {
	Armoury = {Key = "Barracks_SecondAge_Level2", Height = 15.4, Sink = .48},
	ShopHouse = {Key = "Houses_FirstAge_1_Level3", Height = 15.4, Sink = .37},
	Produce = {Key = "Market_SecondAge_Level1", Height = 4.8, Sink = .30},
	Shrine = {Key = "Temple_FirstAge_Level2", Height = 6.2, Sink = .30},
}


function Builder.fitDistrictEntrance(model, floorY)
	if model:GetAttribute("RTS_CitadelEntrance174") then return end
	local role = model:GetAttribute("RTS_CitadelLandmark174")
	if role ~= "ShopHouse" and role ~= "Armoury" then return end

	local frame, size = model:GetBoundingBox()
	local plate = CFrame.new(frame.X,floorY,frame.Z) * frame.Rotation
	local hull = assert(model:FindFirstChild("Scenery collision"))
	local front = role == "ShopHouse" and -9.14 or -3.72
	local back = size.Z*.93/2
	hull.Size = V(hull.Size.X,hull.Size.Y,back-front)
	hull.CFrame = frame*CFrame.new(0,hull.Position.Y-frame.Y,(front+back)/2)

	if role == "ShopHouse" then
		local door = plate*CFrame.new(0,3.16,-9.16)
		part(model, "Oak shop-house door", V(4.36,4.16,.26), door*CFrame.Angles(0,0,math.pi/2),
			Enum.Material.WoodPlanks, rgb(95,69,49))
		part(model, "Shop-house threshold", V(4.4,.17,.5), plate*CFrame.new(0,1.06,-9.42),
			Enum.Material.Limestone, palette.lightStone)
		part(model, "Shop-house doorstep", V(4.54,.55,.91), plate*CFrame.new(0,.26,-9.75),
			Enum.Material.Limestone, palette.stone)
		part(model, "Iron door handle", V(.20,.22,.16), door*CFrame.new(.84,-.1,-.17),
			Enum.Material.Metal, rgb(55,53,48), false)
	else
		local bottom = plate:PointToWorldSpace(V(0,.28,-8.93))
		local top = plate:PointToWorldSpace(V(0,1.38,-6.37))
		local ramp = CFrame.lookAt((bottom+top)/2,bottom)
		local steps = walkable(part(model, "Armoury stair collision", V(8.4,.24,(top-bottom).Magnitude),
			ramp*CFrame.new(0,-.12,0), Enum.Material.Limestone, palette.stone))
		steps.Transparency = 1; steps.CanQuery = false
		local porch = walkable(part(model, "Armoury porch collision", V(8.4,.24,2.68),
			plate*CFrame.new(0,1.26,-5.05), Enum.Material.Limestone, palette.stone))
		porch.Transparency = 1; porch.CanQuery = false
	end
	model:SetAttribute("RTS_CitadelEntrance174", true)
end

function Builder.districtLandmark(parent, role, name, at, yaw)
	local spec = assert(districtArt[role], role)
	local model = imported(parent, "RTSArtistLibrary98", spec.Key, name,
		at - V(0,spec.Sink,0), spec.Height, yaw+(role == "ShopHouse" and 85 or 180), true)
	model:SetAttribute("RTS_CitadelLandmark174", role)
	model:SetAttribute("RTS_AssetLicense174", "Quaternius Ultimate Fantasy RTS / CC0 1.0")

	local stallColours = {Green = rgb(107,120,92), Yellow = rgb(174,135,84), Red = rgb(150,96,70)}
	for _, piece in model:GetChildren() do
		if not piece:IsA("MeshPart") then continue end
		local fabric = role == "Produce" and stallColours[piece.Name]
		if fabric then
			piece.TextureID = ""
			piece.Material = Enum.Material.Fabric
			piece.Color = fabric
		elseif piece.Name == "Stone" or piece.Name == "Stone_Light" then
			piece.TextureID = ""
			piece.Material = Enum.Material.Limestone
			piece.Color = piece.Name == "Stone" and palette.darkStone or palette.lightStone
		elseif piece.Name == "Wood" or piece.Name == "Wood_Light" then
			piece.Color = rgb(220,206,187)
		end
	end

	-- The visible masonry must meet the paving, while the collision hull reaches
	-- the walking surface even where the source has recessed geometry.
	local hull = assert(model:FindFirstChild("Scenery collision"))
	assert(hull.Position.Y-hull.Size.Y/2 <= at.Y+.03, "Landmark collision sits above its support")
	Builder.fitDistrictEntrance(model, at.Y)
	return model
end

function Builder.seatKeepShell(model)
	if model:GetAttribute("RTS_KeepSeated173") then return end
	local shell = {}
	for _, piece in model:GetChildren() do
		if piece:IsA("MeshPart") and piece.Name:match("^RTS_Castle_Fortress__Wonder_SecondAge_Level3[234]?$") then
			table.insert(shell, piece)
		end
	end
	assert(#shell == 4, "Unexpected Citadel keep shell")
	-- The asset bounds include recessed faces below the visible outer walls.
	-- Bury the whole rendered shell into its footing so the wall soles overlap it.
	for _, piece in shell do
		piece.CFrame -= model:GetPivot().UpVector * 2.65
	end
	model:SetAttribute("RTS_KeepSeated173", true)
end

function Builder.buildKeep(static)
	local pavingTop = terraceTop + .12
	local footingTop = pavingTop + 1.45
	local model = imported(static, "RTSArtistLibrary97", "RTS_Castle_Fortress",
		"High keep", V(0, footingTop-.55, -86), 43, 180, true)

	-- Warm ashlar and weathered red tile tie the keep to the curtain wall and roofs.
	for _, piece in model:GetChildren() do
		if not piece:IsA("MeshPart") then continue end
		local detail = piece.Name:match("Level3([234])$")
		if detail == "4" then
			piece.Color = rgb(143, 77, 54)
			piece.Material = Enum.Material.ClayRoofTiles
		elseif detail == "3" then
			piece.Color = rgb(101, 78, 59)
			piece.Material = Enum.Material.Wood
		else
			piece.Color = detail == "2" and rgb(158, 153, 135) or rgb(119, 124, 114)
			piece.Material = Enum.Material.Limestone
		end
	end

	local bounds, span = model:GetBoundingBox()
	local front = bounds.Z + span.Z/2
	-- Sink the first course into the terrace and seat the imported walls inside
	-- the coping. Small irregularities in the mesh sole cannot cast a floating gap.
	local plinthBottom = terraceTop - .38
	local baseTop = footingTop - .40
	part(model, "Ashlar footing", V(span.X+4.0, baseTop-plinthBottom, span.Z+4.0),
		CFrame.new(bounds.X, (plinthBottom+baseTop)/2, bounds.Z), Enum.Material.Limestone, palette.darkStone)
	part(model, "Dressed footing coping", V(span.X+4.8, .5, span.Z+4.8),
		CFrame.new(bounds.X, footingTop-.25, bounds.Z), Enum.Material.Limestone, palette.lightStone)

	-- The stone approach rises from the existing upper-court walkway.
	for index = 1, 4 do
		local rise = (footingTop-pavingTop) * index/4
		local z = front+6.6 - (index-.5)*1.12
		walkable(part(model, "Keep entrance stair", V(16.8,.54+rise,1.14),
			CFrame.new(0,pavingTop+(rise-.54)/2,z), Enum.Material.Limestone,
			index == 4 and palette.lightStone or palette.stone))
	end
	for _, side in {-1,1} do
		part(model, "Low stair cheek", V(1.18,1.42,4.6),
			CFrame.new(side*8.7,pavingTop+.68,front+4.16), Enum.Material.Limestone, palette.darkStone)
	end
	-- Close the passage behind the projecting gate towers. Align the invisible
	-- body with the doors so the visible entrance is the first thing that stops a player.
	local gateZ = front - 5.55
	local body = model:FindFirstChild("Scenery collision")
	local bodyFront = body.Position.Z + body.Size.Z/2
	local inset = bodyFront - (gateZ+.22)
	body.Position -= V(0, 0, inset/2)
	body.Size -= V(0, 0, inset)

	for _, side in {-1,1} do
		local x = side*2.275
		local leafPose = CFrame.new(x,footingTop+7.85,gateZ)*CFrame.Angles(0,0,math.pi/2)
		part(model, "Recessed oak gate", V(15.7,4.5,.6), leafPose, Enum.Material.WoodPlanks, rgb(113,83,62))
		for _, height in {3.8,11.6} do
			part(model, "Gate strap", V(4.31,.36,.17), CFrame.new(x,footingTop+height,gateZ+.37),
				Enum.Material.Metal, rgb(55,60,55), false)
		end
	end
	part(model, "Gate lintel", V(9.3,.64,.92), CFrame.new(0,footingTop+16.01,gateZ),
		Enum.Material.Limestone, palette.lightStone, false)
	model:SetAttribute("RTS_GroundedKeep172", true)
	Builder.seatKeepShell(model)
	return model
end

function Builder.build()
	local root = Instance.new("Model")
	root.Name = "The Citadel"
	for key, value in {
		RTS_SceneKind74 = "Lobby", RTS_MapName = "The Citadel", RTS_HandAuthored55 = true,
		RTS_MapFormatVersion = "10.2.63-authored", RTS_Biome = "Greenlands", RTS_NavalEnabled = false,
		RTS_LobbyRevision112 = 2, RTS_UpperCitadel171 = true,
		RTS_LobbyClockTime74 = 16.05, RTS_LobbyBrightness74 = 2.6, RTS_LobbyAtmosphere74 = .21,
		RTS_LobbyAmbient112 = rgb(106, 111, 124), RTS_LobbyOutdoor112 = rgb(158, 152, 137),
		RTS_HorizonLandscape154 = true, RTS_LandscapeProfile158 = "Highlands",
	} do
		root:SetAttribute(key, value)
	end

	local static = Instance.new("Folder", root)
	static.Name = "Static"
	for _, name in {"TerrainTiles", "FarmSpots", "NavalSites", "Markers"} do
		Instance.new("Folder", root).Name = name
	end
	walkable(part(root, "Ground", V(340, 8, 288), CFrame.new(0, -4, 0), Enum.Material.Grass, palette.grass))

	local function floor(group, name, x, y, z, width, depth, material, color, thickness)
		thickness = thickness or .22
		return walkable(part(group, name, V(width, thickness, depth), CFrame.new(x, y-thickness/2, z), material, color))
	end
	local function art(key, name, x, y, z, height, yaw, solid)
		return imported(static, "RTSArtistLibrary98", key, name, V(x,y,z), height, yaw, solid)
	end
	local function prop(key, name, x, y, z, height, yaw, parent, tint, solid)
		return imported(parent or static, "RTSWorkshopLibrary78", "Import78_"..key, name, V(x,y,z), height, yaw, solid, tint)
	end
	local function tree(key, name, x, y, z, height, yaw)
		return imported(static, "RTSWorkshopTreeModels73", key, name, V(x,y,z), height, yaw, false, rgb(158, 169, 143))
	end

	local roads = scenery(static, "Courtyard streets")
	floor(roads, "Gate approach", 0, .16, 75, 17, 104, Enum.Material.Pavement, palette.paving)
	floor(roads, "Lower court", 0, .20, 6, 90, 65, Enum.Material.Pavement, palette.paving)
	floor(roads, "Plaza trim", 0, .23, 6, 78, 55, Enum.Material.Limestone, palette.lightStone)
	floor(roads, "Plaza interior", 0, .26, 6, 76.8, 53.8, Enum.Material.Pavement, palette.paving)
	floor(roads, "East market lane", 68, .14, 12, 59, 13, Enum.Material.Pavement, palette.gravel)
	floor(roads, "West garden lane", -69, .14, 7, 60, 12, Enum.Material.Pavement, palette.gravel)
	floor(roads, "East lane to upper court", 77, .14, -13, 13, 41, Enum.Material.Pavement, palette.gravel)
	floor(roads, "West lane to upper court", -77, .14, -14, 13, 41, Enum.Material.Pavement, palette.gravel)
	floor(roads, "Arrival cross lane", 0, .14, 58, 170, 9, Enum.Material.Pavement, palette.gravel)
	floor(roads, "Market court floor", 103, .18, 10, 54, 52, Enum.Material.Pavement, palette.gravel)
	floor(roads, "Garden court floor", -105, .18, 4, 51, 53, Enum.Material.Pavement, palette.gravel)

	floor(roads, "Field manual paving", 16, .14, 67, 12, 12, Enum.Material.Limestone, palette.gravel)

	local stairs = scenery(static, "Upper court stone terrace")
	floor(stairs, "Raised ground", 0, terraceTop, -81, 226, 86, Enum.Material.Limestone, palette.stone, terraceTop)
	floor(stairs, "Upper court paving", 0, terraceTop+.12, -70, 192, 61, Enum.Material.Pavement, palette.paving)
	for _, side in {-1, 1} do
		floor(stairs, "Terrace wall seat", side*41, terraceTop+.28, -37.9, 55, 1.7, Enum.Material.Limestone, palette.lightStone, .44)
		floor(stairs, "Terrace wall seat", side*99, terraceTop+.28, -37.9, 28, 1.7, Enum.Material.Limestone, palette.lightStone, .44)
	end
	local function climb(x, width)
		-- A continuous walk surface over short risers supports both character controls and pathfinding.
		local start = V(x,.06,-21)
		local finish = V(x,terraceTop+.08,-39)
		local slope = finish - start
		local rampFrame = CFrame.lookAt((start+finish)/2, finish)
		local ramp = walkable(part(stairs, "Stair walking surface", V(width,.32,slope.Magnitude),
			rampFrame*CFrame.new(0,-.16,0), Enum.Material.Limestone, palette.lightStone))
		ramp.Transparency = 1
		for i = 1, 12 do
			local top = .06 + slope.Y * (i-.75)/12
			local z = start.Z + slope.Z * (i-.5)/12
			part(stairs, "Dressed stone riser", V(width,.48,1.58), CFrame.new(x,top-.24,z), Enum.Material.Limestone,
				(i%4 == 0 and palette.lightStone or palette.stone), false)
		end
	end
	climb(0, 24)
	climb(-77, 14)
	climb(77, 14)

	local defenses = scenery(static, "Citadel curtain walls")
	local function wall(name, x, z, length, yaw)
		local frame = CFrame.new(x,0,z) * CFrame.Angles(0, math.rad(yaw), 0)
		part(defenses, name, V(length,12,4.7), frame*CFrame.new(0,6,0), Enum.Material.Limestone, palette.stone)
		part(defenses, "Wall coping", V(length+.15,.65,5.6), frame*CFrame.new(0,12.2,0), Enum.Material.Limestone, palette.lightStone)
		for offset = -length/2+4, length/2-3, 8 do
			part(defenses, "Merlon", V(3.7,2.35,2.0), frame*CFrame.new(offset,13.62,1.72), Enum.Material.Limestone, palette.stone)
		end
	end
	wall("West curtain", -137, -11.5, 233, 90)
	wall("East curtain", 137, -11.5, 233, -90)
	wall("North curtain", 0, -128, 274, 180)
	wall("West gate curtain", -79, 105, 115, 0)
	wall("East gate curtain", 79, 105, 115, 0)
	part(defenses, "Gate lintel", V(31,4.8,7.2), CFrame.new(0,12.1,105), Enum.Material.Limestone, palette.stone)
	part(defenses, "Gate parapet", V(32.4,1.1,8), CFrame.new(0,14.65,105), Enum.Material.Limestone, palette.lightStone)
	local towerSpots = {{-20,105},{20,105},{-137,105},{137,105},{-137,-128},{137,-128},{-137,-10},{137,-10}}
	for i, spot in ipairs(towerSpots) do
		local x,z = table.unpack(spot)
		local h = i <= 2 and 22 or 17
		part(defenses, "Square tower", V(11,h,11), CFrame.new(x,h/2,z), Enum.Material.Limestone, palette.darkStone)
		part(defenses, "Tower cornice", V(12.3,.9,12.3), CFrame.new(x,h-.35,z), Enum.Material.Limestone, palette.lightStone)
		part(defenses, "Tower parapet", V(11.8,2,11.8), CFrame.new(x,h+.5,z), Enum.Material.Limestone, palette.stone)
		for _, dx in {-4.8,4.8} do
			for _, dz in {-4.8,4.8} do
				part(defenses, "Tower corner merlon", V(2.35,1.75,2.35), CFrame.new(x+dx,h+2.16,z+dz), Enum.Material.Limestone, palette.stone)
			end
		end
		local side = z>=0 and -1 or 1
		part(defenses, "Arrow slit", V(.68,3,.08), CFrame.new(x,h*.70,z+side*5.52), Enum.Material.Slate, rgb(57,61,57), false)
	end
	for _, x in {-169,169} do
		local rail = part(defenses, "Outer slope limit", V(1,18,286), CFrame.new(x,5,0), Enum.Material.Limestone, palette.stone)
		rail.Transparency = 1; rail.CanQuery = false
	end
	for _, z in {-143,143} do
		local rail = part(defenses, "Outer slope limit", V(340,18,1), CFrame.new(0,5,z), Enum.Material.Limestone, palette.stone)
		rail.Transparency = 1; rail.CanQuery = false
	end

	Builder.buildKeep(static)
	art("Houses_SecondAge_1_Level2", "Castle wardens' house", -60, terraceTop+.12, -84, 18, -15, true)
	Builder.districtLandmark(static, "Armoury", "Castle armoury", V(62,terraceTop+.12,-84), 15)
	art("TownCenter_SecondAge_Level3", "Lower court fountain", 0, .26, 7, 6.8, 0, true)
	art("Market_SecondAge_Level2", "Market hall", 106, .20, -7, 15, -90, true)
	Builder.districtLandmark(static, "ShopHouse", "Merchant shop-house", V(114,groundTop,47), -30)
	art("Storage_SecondAge_Level2", "East storehouse", 117, groundTop, -53, 15, -72, true)
	art("Temple_SecondAge_Level2", "Garden cloister", -105, .18, -11, 21, 75, true)
	art("TowerHouse_SecondAge", "Garden lodge", -123, groundTop, 45, 18, 30, true)
	art("Houses_SecondAge_1_Level1", "South cottage", -61, groundTop, 80, 15, -30, true)

	local market = scenery(static, "East market furnishings")
	prop("Canvasmarketstall", "Trade stall", 88, .20, 23, 6, -15, market, rgb(194,180,145), true)
	Builder.districtLandmark(market, "Produce", "Produce stalls", V(104,.20,27), 20)
	prop("Trestletable", "Party table", 79, .15, 17, 2.9, -8, market, rgb(155,136,112), true)
	prop("Merchanthandcart", "Delivery cart", 125, .20, 19, 4.2, 28, market, nil, true)
	prop("Cooperedbarrel", "Market deliveries", 116, .20, 0, 2.5, 0, market)
	prop("Stackedgrainsacks", "Market deliveries", 112, .20, 0, 2.0, 52, market)
	prop("Crossroadssignpost", "Field manual post", 19, .14, 68, 4.8, -30, static, rgb(161,148,126))

	for _, entry in ipairs({{-27,17,90},{27,17,-90},{-27,-3,90},{27,-3,-90},{-83,38,15},{90,35,-32},{54,-62,180}}) do
		local x,z,yaw = table.unpack(entry)
		prop("Woodenvillagebench", "Oak bench", x, z<-40 and terraceTop+.12 or math.abs(x)<39 and .26 or .20, z, 2.9, yaw, static,
			rgb(141, 118, 92))
	end

	Builder.districtLandmark(static, "Shrine", "Cloister wayside shrine", V(-118,.20,23), -8)

	local gardens = scenery(static, "Planted courts")
	local function bed(name, x, y, z, width, depth)
		local group = scenery(gardens, name)
		part(group, "Low planter wall", V(width,.61,depth), CFrame.new(x,y+.305,z), Enum.Material.Limestone, palette.stone)
		part(group, "Inset soil", V(width-.52,.12,depth-.52), CFrame.new(x,y+.605,z), Enum.Material.Ground, palette.soil, false)
		for i, scale in ipairs({.8,1,.85}) do
			local dx = (i-2)*width*.27
			prop("Lowmeadowbush", "Mixed border", x+dx, y+.665, z+(i==2 and -.3 or .45), 1.55*scale, i*47, group, rgb(161,173,143))
			prop(i==2 and "Lavender" or "Daisy", "Perennial flowers", x+dx+.6, y+.665, z-depth*.25, 1.35, i*39, group, rgb(186,186,166))
		end
	end
	bed("Cloister herb bed", -96, .18, 14, 13.5, 6)
	bed("Cloister herb bed", -115, .18, 16, 11.5, 5.6)
	bed("West square planting", -34, .26, 20, 6.2, 4.5)
	bed("East square planting", 34, .26, 20, 6.2, 4.5)
	bed("Terrace border", -28, terraceTop+.13, -64, 13, 4.7)
	bed("Terrace border", 28, terraceTop+.13, -64, 13, 4.7)

	for _, side in {-1, 1} do
		local x = side*27
		local court = scenery(gardens, side<0 and "West arrival gardens" or "East arrival gardens")
		local footprint = walkable(add("Part", court, "Oval lawn", V(.28,22,32), CFrame.new(x,.035,42)*CFrame.Angles(0,side*.31,math.pi/2),
			Enum.Material.Grass, palette.lawn))
		footprint.Shape = Enum.PartType.Cylinder
		tree(side<0 and "AncientOak" or "Birch", "Arrival shade tree", x+side*3, -.52, 44, side<0 and 20 or 21, side*48)
		prop("Broadfieldboulder", "Garden stone", x+side*6, .10, 35, 1.8, side*96, court, rgb(145,149,134))
		prop("Lowmeadowbush", "Lawn edge planting", x-side*8, .15, 40, 1.55, 112, court, rgb(143,160,130))
		prop("Lowmeadowbush", "Lawn edge planting", x+side*6, .15, 36, 1.65, 49, court, rgb(143,160,130))
		prop("Lowmeadowbush", "Lawn edge planting", x+side*2, .15, 50, 1.3, 79, court, rgb(158,170,133))
		prop("Lavender", "Lawn flowers", x-side*7, .15, 42, 1.55, 59, court)
	end

	tree("AncientOak", "Old garden oak", -100, groundTop, 44, 24, 35)
	tree("AncientOak", "Market shade tree", 103, groundTop, 59, 20, -28)
	tree("Birch", "Gate birch", -34, groundTop, 84, 22, 38)
	tree("Birch", "Gate birch", 37, groundTop, 83, 24, -45)
	for i, spot in ipairs({{-125,75},{-117,64},{122,79},{127,-61},{-124,-65},{-129,-83},{122,-91},{-93,-107},{99,-105},
		{-151,-94},{-157,-65},{-150,31},{-153,62},{149,71},{155,53},{151,-53},{153,-86},{-89,128},{70,131},{-120,-138},{-104,-136},{-83,-137},{89,-136},{109,-137},{125,-134}}) do
		tree(i%5==0 and "AncientOak" or "Pine", "Slopeside grove", spot[1], groundTop, spot[2], 17+(i*7)%10, i*53)
	end
	for i, spot in ipairs({{-148,-103},{148,-108},{-147,-34},{149,35},{-150,78},{151,83},{-114,125},{113,121}}) do
		prop("Broadfieldboulder", "Exposed hillside rock", spot[1], -.65, spot[2], 4+(i%3), i*38, static, rgb(149,151,139))
	end
	for i, spot in ipairs({{-11,68,0},{11,68,0},{-39,-14,.20},{39,-14,.20},{-72,22,0},{73,27,0},{-15,-50,terraceTop+.12},{15,-50,terraceTop+.12}}) do
		local x,z,y = table.unpack(spot)
		local lantern = prop("Standinglantern", "Iron lantern", x, y, z, 4.0, i*23, static, rgb(133,125,105))
		if z < -40 then
			local holder = part(lantern, "Lamp light origin", V(.2,.2,.2), CFrame.new(x,y+2.0,z), Enum.Material.SmoothPlastic, palette.lightStone, false)
			holder.Transparency = 1; holder.CanQuery = false
			local light = Instance.new("PointLight", holder)
			light.Color = rgb(255,204,134); light.Brightness = .85; light.Range = 12
		end
	end

	local function marker(id, pose)
		local model = Markers.make(id)
		model:PivotTo(pose)
		model.Parent = root.Markers
	end
	for _, x in {-5,0,5} do
		marker("LobbySpawn", CFrame.lookAt(V(x,.42,64),V(x,.42,15)))
	end
	marker("LobbyParty", CFrame.new(74,.53,16))
	marker("LobbyPerks", CFrame.new(-89,.60,-3))
	marker("LobbyInfo", CFrame.new(15,.42,68))
	marker("LobbyView", CFrame.lookAt(V(-39,39,88),V(-26,22,-50)))
	root.WorldPivot = CFrame.identity
	return root
end

return Builder
