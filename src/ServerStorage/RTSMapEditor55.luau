-- Edit-only map authoring. Runtime games never receive the editor.
local E={Version="10.2.55",Grid=4,WorkingName="RTSMapBuilder_Working"}
local SS=game:GetService("ServerStorage")
local Workspaces=require(script.Parent.RTSMapWorkspace62)
local Recovery=require(script.Parent.RTSMapDraftRetention160)
E.bindWorkspace=Workspaces.bind;E.workspaceInfo=Workspaces.info;E.workspaceName=Workspaces.name;E.assertWorkspace=Workspaces.assertOwned;E.reconcileWorkspace=Workspaces.reconcile
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Modes={['1v1']={2,{1,2}},['2v2']={4,{1,1,2,2}},['3v3']={6,{1,1,1,2,2,2}}}
local selectedMode,selectedBrush,rotation="1v1","Medium",0
local function edit()assert(not Run:IsRunning(),"Stop Play before editing maps.")end
local function folder(parent,name)local f=parent:FindFirstChild(name)or Instance.new("Folder");f.Name=name;f.Parent=parent;return f end
local function clean(name)name=tostring(name or""):gsub("[%c/\\]",""):gsub("^%s+",""):gsub("%s+$","");assert(#name>0,"Enter a map name.");return name:sub(1,40)end
local function newPart(parent,name,size,cf,material,color,collide)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Material=material;p.Color=color;p.Anchored=true;p.CanTouch=false;p.CanCollide=collide~=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent;return p
end
local function mark(o,kind)o:SetAttribute("RTS_MapBuilderObject",true);o:SetAttribute("RTS_MapObjectType",kind)end
local function ensureFolders(m)return folder(m,"FarmSpots"),folder(m,"Static"),folder(m,"Markers")end
local MODE_INFO={['1v1']={Teams={1,2}},['2v2']={Teams={1,1,2,2}},['3v3']={Teams={1,1,1,2,2,2}}}
local function groundY(m)local g=m.Ground;return g.Position.Y+g.Size.Y/2 end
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
	require(game.ReplicatedStorage.RTS.RTSMedievalStyle95).castle(m)
	return m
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

	local width=20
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
		ramp:SetAttribute("RTS_WalkSurface",true);ramp:SetAttribute("RTS_NoBuild",true)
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


local function cloneSafe(m,parent,name)
 local archived=parent.Name=="RTSMapDrafts"or parent.Name=="RTSLobbyDrafts"or parent.Name=="MapEditorVersions55"
 local c=archived and require(script.Parent.RTSArchiveStore95).snapshot(m,parent,name)or m:Clone()
 c.Name=name or m.Name;c.Parent=parent;return c
end
local function preserve(m,reason)
 if not m then return end
 local name=(m:GetAttribute("RTS_MapName") or "Draft").."_"..Http:GenerateGUID(false):sub(1,12)
 return Recovery.capture(m,reason,name)
end
E.preserve=preserve
function E.working()return Workspaces.working()end
function E.configure(m,mode)
 assert(Modes[mode],"Select 1v1, 2v2 or 3v3.");m:SetAttribute("RTS_GameMode",mode)
 local teams=Modes[mode][2]
 for _,o in m:GetDescendants()do local slot=o:GetAttribute("RTS_PlayerSlot");if slot then o:SetAttribute("RTS_TeamId",teams[slot]or 0)end end
 m:SetAttribute("RTS_LaunchReady",false)
end
function E.create(name,mode,width,depth)
 edit();name=clean(name);assert(Modes[mode],"Invalid mode")
 width=math.clamp(math.floor((tonumber(width)or 256)/8+.5)*8,160,768)
 depth=math.clamp(math.floor((tonumber(depth)or 208)/8+.5)*8,160,768)
 local at=Workspaces.origin();local old=E.working();if old then preserve(old,"before_create");old.Parent=nil end
 local m=Instance.new("Model");m.Name=Workspaces.name()
 if Workspaces.mode()=="Battlefield" then Recovery.identify(m) end
 local g=newPart(m,"Ground",Vector3.new(width,8,depth),CFrame.new(0,-4,0),Enum.Material.Grass,Color3.fromRGB(92,125,76),true)
 m.PrimaryPart=g;ensureFolders(m);folder(m,"TerrainTiles")
 m:SetAttribute("RTS_MapName",name);m:SetAttribute("RTS_MapSize","Custom");m:SetAttribute("RTS_HandAuthored55",true)
 m:SetAttribute("RTS_MapFormatVersion",E.Version.."-authored");m:SetAttribute("RTS_PlayableSizeStuds",width)
 m:SetAttribute("RTS_Width",width);m:SetAttribute("RTS_Depth",depth);m:SetAttribute("RTS_NavalEnabled",false);m:SetAttribute("RTS_AirEnabled",true)
 E.configure(m,mode)
 for i,data in {{Vector3.new(width+8,90,4),Vector3.new(0,40,-depth/2-2)},{Vector3.new(width+8,90,4),Vector3.new(0,40,depth/2+2)},{Vector3.new(4,90,depth),Vector3.new(-width/2-2,40,0)},{Vector3.new(4,90,depth),Vector3.new(width/2+2,40,0)}}do
  local p=newPart(m,"Border_"..i,data[1],CFrame.new(data[2]),Enum.Material.SmoothPlastic,Color3.new(),true);p.Transparency=1;p.CanQuery=false;mark(p,"Border");p:SetAttribute("RTS_BlocksGroundUnits",true)
 end
 Workspaces.prepare(m,at);m.Parent=workspace;return m
end
function E.snap(p,grid)grid=math.clamp(tonumber(grid)or 4,1,16);return Vector3.new(math.floor(p.X/grid+.5)*grid,p.Y,math.floor(p.Z/grid+.5)*grid)end
function E.inside(m,p,padding)
 local g=m.Ground;local q=g.CFrame:PointToObjectSpace(p);return math.abs(q.X)<=g.Size.X/2-(padding or 0)and math.abs(q.Z)<=g.Size.Z/2-(padding or 0)
end
function E.surface(m,p)
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include
 local all={m.Ground};for _,v in (m:FindFirstChild("TerrainTiles")or m.Static):GetChildren()do if v:IsA("BasePart")and v:GetAttribute("RTS_MapObjectType")~="Water"then all[#all+1]=v end end
 for _,v in m.Static:GetDescendants()do if v:IsA("BasePart")and(v:GetAttribute("RTS_BridgeWalkable")or v:GetAttribute("RTS_BuildableSurface"))then all[#all+1]=v end end
 ray.FilterDescendantsInstances=all
 local hit=workspace:Raycast(Vector3.new(p.X,160,p.Z),Vector3.new(0,-250,0),ray)
 return hit and hit.Position.Y or groundY(m)
end
local function uniqueMark(m,kind,slot)
 for _,v in m:GetDescendants()do if v:GetAttribute("RTS_MapObjectType")==kind and v:GetAttribute("RTS_PlayerSlot")==slot then v.Parent=nil end end
end
function E.place(m,tool,point,options)
 if tool=="CentralFarm"then tool="FarmPlot"end
 edit();assert(m==E.working(),"Open a working map first.");options=options or{}
 local p=E.snap(point,options.Grid);local size=math.clamp(tonumber(options.Brush)or 16,8,64);local elevation=math.clamp(tonumber(options.Height)or 0,0,48)
 local FarmSizes=require(game.ReplicatedStorage.RTS.RTSFarmPlots68)
 local farmSize=FarmSizes.markerSize(options.FarmPlotSize)
 local padding=tool=="Castle"and 18 or(tool=="FarmPlot"or tool=="CentralFarm")and(farmSize.X/2+.5)or size/2
 assert(E.inside(m,p,padding),"Keep the full object inside the map.")
 selectedMode=m:GetAttribute("RTS_GameMode");rotation=tonumber(options.Rotation)or 0;selectedBrush=size<=24 and"Small"or(size>=56 and"Large"or"Medium")
 local yaw=CFrame.Angles(0,math.rad(rotation),0);local at=Vector3.new(p.X,E.surface(m,p),p.Z);local o
 if tool=="Water"then
  local id="Water_"..math.round(p.X).."_"..math.round(p.Z).."_"..size
  local old=m.Static:FindFirstChild(id);if old then return old end
  o=newPart(m.Static,id,Vector3.new(size,.3,size),CFrame.new(p.X,.15,p.Z),Enum.Material.Glass,Color3.fromRGB(58,126,164),false)
  o.Transparency=.22;mark(o,"Water");o:SetAttribute("RTS_BlocksGroundUnits",true)
  local nav=newPart(o,"RTS_WaterNavVolume",Vector3.new(size+1.5,8,size+1.5),o.CFrame*CFrame.new(0,3.7,0),Enum.Material.SmoothPlastic,Color3.new(),false);nav.Transparency=1;nav.CanQuery=false
  local mod=Instance.new("PathfindingModifier");mod.Label="Water";mod.PassThrough=false;mod.Parent=nav
 elseif tool=="Land"or tool=="Road"then
  -- Eight-stud cells keep brush strokes predictable and avoid overlapping water.
  local tiles=folder(m,"TerrainTiles");local half=math.floor(size/16)
  local cx=math.floor(p.X/8+.5);local cz=math.floor(p.Z/8+.5)
  for x=cx-half,cx+math.max(0,half-1)do for z=cz-half,cz+math.max(0,half-1)do
   local pos=Vector3.new(x*8,0,z*8);if not E.inside(m,pos,4)then continue end
   local name="Cell_"..x.."_"..z;local old=tiles:FindFirstChild(name);if old then old.Parent=nil end
   local water=tool=="Water";local road=tool=="Road";local h=water and .3 or math.max(.1,elevation)
   o=newPart(tiles,name,Vector3.new(8,h,8),CFrame.new(pos+Vector3.new(0,h/2,0)),water and Enum.Material.Glass or road and Enum.Material.Cobblestone or Enum.Material.Grass,water and Color3.fromRGB(58,126,164)or road and Color3.fromRGB(126,118,101)or Color3.fromRGB(92,125,76),not water)
   mark(o,water and"Water"or road and"Road"or"Ground");o:SetAttribute("RTS_EditorCell",true)
   if water then o.Transparency=.22;o:SetAttribute("RTS_BlocksGroundUnits",true)
    local nav=newPart(o,"WaterNavigation",Vector3.new(8,8,8),o.CFrame*CFrame.new(0,4,0),Enum.Material.SmoothPlastic,Color3.new(),false);nav.Transparency=1;nav.CanQuery=false
    local mod=Instance.new("PathfindingModifier");mod.Label="Water";mod.PassThrough=false;mod.Parent=nav
 else o:SetAttribute("RTS_BuildableSurface",true);o:SetAttribute("RTS_WalkSurface",true)end
  end end
 elseif tool=="FarmPlot"or tool=="CentralFarm"then
  for _,v in m.FarmSpots:GetChildren()do if v:IsA("BasePart")and FarmSizes.tooClose(CFrame.new(at)*yaw,farmSize,v.CFrame,v.Size,1)then error("Leave a clear gap between Farm plots.")end end
  o=newPart(m.FarmSpots,"Field_"..Http:GenerateGUID(false):sub(1,8),farmSize,CFrame.new(at+Vector3.new(0,.14,0))*yaw,Enum.Material.Ground,tool=="CentralFarm"and Color3.fromRGB(174,139,53)or Color3.fromRGB(113,83,47),false)
  FarmSizes.setPlot(o,options.FarmPlotSize)
  o:SetAttribute("RTS_FarmStyle69",FarmSizes.style(options.FarmStyle69));o:SetAttribute("RTS_FarmArtSeed69",math.clamp(math.floor(tonumber(options.Variant)or 1),1,10000))
  mark(o,"FarmPlot");o:SetAttribute("RTS_ObjectType","FarmSpot");o:SetAttribute("Occupied",false);o:SetAttribute("RTS_CentralContested",nil)
 elseif tool=="Castle"or tool=="Spawn"then
  local slot=math.floor(tonumber(options.Slot)or 1);assert(slot>=1 and slot<=Modes[selectedMode][1],selectedMode.." uses slots P1–P"..Modes[selectedMode][1]);local team=Modes[selectedMode][2][slot]
  if tool=="Castle"then uniqueMark(m,"Castle",slot);o=makeCastle(at,slot);o.Parent=m.Static
  else uniqueMark(m,"PlayerSpawn",slot);o=newPart(m.Markers,"PlayerSpawn_P"..slot,Vector3.new(6,.25,6),CFrame.new(at+Vector3.new(0,.15,0)),Enum.Material.Neon,team==1 and Color3.fromRGB(73,126,213)or Color3.fromRGB(194,71,63),false);o.Transparency=.4;mark(o,"PlayerSpawn");o:SetAttribute("RTS_PlayerSlot",slot);o:SetAttribute("RTS_TeamId",team)end
 elseif tool=="Tree"or tool=="Forest"then
  if tool=="Tree"then o=makeTreeModel(at);o.Parent=m.Static
  else o=Instance.new("Model");o.Name="Forest";mark(o,"Forest");o.Parent=m.Static
   local rng=Random.new();for i=1,math.max(3,math.floor(size/5))do local q=at+Vector3.new(rng:NextNumber(-size/2,size/2),0,rng:NextNumber(-size/2,size/2));if E.inside(m,q,5)then q=Vector3.new(q.X,E.surface(m,q),q.Z);local t=makeTreeModel(q);t.Parent=o end end
  end
 elseif tool=="Bridge"then o=placeBridge(m,Vector3.new(at.X,elevation,at.Z))
 elseif tool=="Ramp"then
  o=Instance.new("WedgePart");o.Name="Ramp";o.Size=Vector3.new(size,math.max(4,elevation),size*1.5);o.CFrame=CFrame.new(at+Vector3.new(0,o.Size.Y/2,0))*yaw;o.Anchored=true;o.Material=Enum.Material.Rock;o.Color=Color3.fromRGB(119,124,118);o.Parent=m.TerrainTiles;mark(o,"Ground");o:SetAttribute("RTS_BuildableSurface",true);o:SetAttribute("RTS_WalkSurface",true)
 elseif tool=="Rock"then
  o=newPart(m.Static,"Cliff",Vector3.new(size,math.max(8,elevation),size),CFrame.new(at+Vector3.new(0,math.max(8,elevation)/2,0))*yaw,Enum.Material.Rock,Color3.fromRGB(106,114,112),true);mark(o,"Mountain");o:SetAttribute("RTS_BlocksGroundUnits",true);o:SetAttribute("RTS_BuildableSurface",true);o:SetAttribute("RTS_WalkSurface",true)
 elseif tool=="Cave"then
  o=Instance.new("Model");o.Name="Cave";mark(o,"Cave");o.Parent=m.Static
  local base=CFrame.new(at)*yaw;local width=math.max(24,size);local height=math.max(12,elevation)
  for _,side in {-1,1}do local wall=newPart(o,"CaveWall",Vector3.new(6,height,width*1.5),base*CFrame.new(side*(width/2+3),height/2,0),Enum.Material.Rock,Color3.fromRGB(101,108,106),true);wall:SetAttribute("RTS_BlocksGroundUnits",true)end
  local roof=newPart(o,"CaveRoof",Vector3.new(width+12,5,width*1.5),base*CFrame.new(0,height+2.5,0),Enum.Material.Rock,Color3.fromRGB(101,108,106),true);roof:SetAttribute("RTS_BuildableSurface",true);roof:SetAttribute("RTS_WalkSurface",true)
  local zone=newPart(o,"CaveNoBuild",Vector3.new(width,height,width*1.5),base*CFrame.new(0,height/2,0),Enum.Material.SmoothPlastic,Color3.new(),false);zone.Transparency=1;zone.CanQuery=false;zone:SetAttribute("RTS_CaveZone",true)
 elseif tool=="Fishing"or tool=="Landing"then
  local fish=tool=="Fishing";o=newPart(folder(m,"NavalSites"),fish and"FishingSpot"or"FerryLanding",Vector3.new(10,.2,10),CFrame.new(at+Vector3.new(0,.3,0)),Enum.Material.Glass,Color3.fromRGB(82,176,180),false);o.Transparency=.5;mark(o,fish and"FishingSpot"or"Landing");o:SetAttribute(fish and"RTS_FishingSpot"or"RTS_Landing",true);m:SetAttribute("RTS_NavalEnabled",true)
 else error("Choose a map tool.")end
 m:SetAttribute("RTS_LaunchReady",false);return o
end
function E.erase(m,target)
 edit();local current=target;local candidate
 while current and current~=m do
  if current:GetAttribute("RTS_MapBuilderObject")==true and current.Name~="Ground"and current:GetAttribute("RTS_MapObjectType")~="Border"then candidate=current end
  current=current.Parent
 end
 if candidate then candidate.Parent=nil ;m:SetAttribute("RTS_LaunchReady",false);return true end
 return false
end
function E.starts(m)
 edit();local mode=m:GetAttribute("RTS_GameMode");local n=Modes[mode][1];local per=n/2;local g=m.Ground
 for slot=1,n do local team=Modes[mode][2][slot];local index=(slot-1)%per
  local x=(team==1 and-1 or 1)*(g.Size.X/2-44);local z=(index-(per-1)/2)*math.min(76,(g.Size.Z-64)/per)
  E.place(m,"Castle",Vector3.new(g.Position.X+x,0,g.Position.Z+z),{Slot=slot,Rotation=team==1 and 270 or 90})
  E.place(m,"Spawn",Vector3.new(g.Position.X+x+(team==1 and 24 or-24),0,g.Position.Z+z),{Slot=slot})
 end
end
function E.validate(m)
 local C=require(game.ReplicatedStorage.RTS.Constants);local mode=m:GetAttribute("RTS_GameMode")
 local ok,errors=require(game.ServerScriptService.RTSMapValidation).check(m,mode,C)
 local warnings={};local water=0
 for _,x in m:GetDescendants()do if x:GetAttribute("RTS_MapObjectType")=="Water"then water+=1 end end
 if water>0 then warnings[#warnings+1]="Walk the routes in Play: river painting does not prove both teams can cross."end
 warnings[#warnings+1]="Playtest routes, elevation, farm access and wall positions before releasing this map."
 return {Ready=ok,Errors=errors,Warnings=warnings}
end
local function metadata(m)
 -- Saving preserves an author's work; layout approval is not a save prerequisite.
 m:SetAttribute("RTS_MapContentVersion",DateTime.now().UnixTimestampMillis)
 m:SetAttribute("RTS_AuditErrorCount",nil);m:SetAttribute("RTS_AuditWarningCount",nil)
 m:SetAttribute("RTS_V9Ready",nil);m:SetAttribute("RTS_WorkshopChecklistRequired",false)
end
function E.assertSaveName(name)
 name=clean(name);Workspaces.checkSave(folder(SS,"RTSMaps"):FindFirstChild(name));return name
end
function E.save(m,name,ready)
 edit();Workspaces.assertOwned(m);name=E.assertSaveName(name)
 local audit={Saved=true,Verified=false,Ready=false,Errors={},Warnings={}}
 m:SetAttribute("RTS_MapName",name);m:SetAttribute("RTS_HandAuthored55",true)
 metadata(m);m:SetAttribute("RTS_LaunchReady",ready==true)
 local library=folder(SS,"RTSMaps");local old=library:FindFirstChild(name)
 if old then cloneSafe(old,folder(folder(SS,"RTSBackups"),"MapEditorVersions55"),name.."_"..Http:GenerateGUID(false):sub(1,8));old.Parent=nil end
 Recovery.identify(m)
 local clone=Workspaces.normalizedCopy(m);clone.Name=name;clone.Parent=library
 local solos=folder(SS,"RTSSoloMaps");local soloName="Solo_"..name;local prior=solos:FindFirstChild(soloName);if prior then prior.Parent=nil end
 if m:GetAttribute("RTS_GameMode")=="1v1"then local solo=cloneSafe(clone,solos,soloName);solo:SetAttribute("RTS_SoloVariant",true);solo:SetAttribute("RTS_SourceMap",name)end
 local settings=folder(SS,"RTSMapSettings");local active=settings:FindFirstChild("ActiveMap")or Instance.new("StringValue");active.Name="ActiveMap";active.Parent=settings
 if ready then active.Value=name elseif active.Value==name then active.Value=""end
 -- Never reuse a stale preview after a layout edit.
 local previews=(game.ServerStorage:FindFirstChild("RTSDeliveredAssets213")or game.ReplicatedStorage.RTS):FindFirstChild("MapPreviews") -- pass 213: runtime previews live server-side
 if previews then for _,id in {name,soloName}do local oldPreview=previews:FindFirstChild(id);if oldPreview then oldPreview.Parent=nil end end end
 return clone,audit
end
function E.load(name)
 edit();local source=folder(SS,"RTSMaps"):FindFirstChild(name);assert(source,"Choose a saved map.")
 local at=Workspaces.origin();local old=E.working();if old then preserve(old,"before_open");old.Parent=nil end
 local m=source:Clone();Recovery.inherit(m,source);m=Workspaces.prepare(m,at);m:SetAttribute("RTS_LaunchReady",false);m.Parent=workspace;return m
end
function E.copySharedCanvas()
 edit();local source=workspace:FindFirstChild(E.WorkingName);assert(source and source:FindFirstChild("Ground"),"No old shared canvas remains.")
 assert(Workspaces.info().UserId,"Open Map Maker as a signed-in builder first.")
 local at=Workspaces.origin();local old=E.working();if old then preserve(old,"before_shared_copy");old.Parent=nil end
 local copy=source:Clone();Recovery.inherit(copy,source);copy=Workspaces.prepare(copy,at);copy:SetAttribute("RTS_LaunchReady",false);copy.Parent=workspace;return copy
end
function E.list()
 local out={};for _,m in folder(SS,"RTSMaps"):GetChildren()do out[#out+1]={Name=m.Name,Mode=m:GetAttribute("RTS_GameMode")or"1v1",Ready=m:GetAttribute("RTS_LaunchReady")==true}end
 table.sort(out,function(a,b)return a.Name<b.Name end);return out
end
return E

