-- Artist-mesh world framing, outside the playable rectangle. No gameplay collision.
local RS=game:GetService("ReplicatedStorage")
local S={}
local Terrain=require(script.Parent:WaitForChild("RTSTerrainPresentation140"))
local palettes={
 Default={Stone=Color3.fromRGB(114,121,116),Ground=Color3.fromRGB(115,132,87),Distance=Color3.fromRGB(139,153,153)},
 Pine={Stone=Color3.fromRGB(111,122,118),Ground=Color3.fromRGB(108,128,85),Distance=Color3.fromRGB(135,151,150)},
 Coast={Stone=Color3.fromRGB(133,133,119),Ground=Color3.fromRGB(174,167,132),Distance=Color3.fromRGB(151,163,161)},
 Snow={Stone=Color3.fromRGB(136,150,157),Ground=Color3.fromRGB(214,224,225),Distance=Color3.fromRGB(160,178,185)},
 Ash={Stone=Color3.fromRGB(101,104,102),Ground=Color3.fromRGB(107,104,91),Distance=Color3.fromRGB(143,145,140)},
 Desert={Stone=Color3.fromRGB(161,144,116),Ground=Color3.fromRGB(188,171,129),Distance=Color3.fromRGB(174,170,151)},
}
local function safe(part)
 part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false
end
local function block(parent,name,size,cf,color,transparency)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Transparency=transparency or 0;p.Material=Enum.Material.SmoothPlastic;safe(p);p.Parent=parent;return p
end
-- The lobby's approved imported headland, reused as lightweight distant scenery.
local function rock(part,color)
 part.Material=Enum.Material.SmoothPlastic -- pass189: matte low-poly stone, matches the unit/tree art
 part.MaterialVariant=""
 part.Color=color
end
function S.mountainPlacements(spec)
 local scene=spec.Ground.Parent
 local distance=math.max(spec.Width,spec.Depth)*.28+125
 if scene.Name=="RTSLobby"or scene:GetAttribute("RTS_SceneKind74")=="Lobby"then
  return {
   {X=spec.Width*-.38,Z=-spec.Depth/2-distance,Scale=1.35,Yaw=-12},
   {X=spec.Width*.62,Z=-spec.Depth/2-distance-65,Scale=1.05,Yaw=16},
  }
 end
 -- Uneven near/far groups frame bays rather than forming four straight walls.
 local art=RS.RTS:FindFirstChild("RTSEnvironmentArt135")
 local radius=100
 if art and art:FindFirstChild("WoodedHeadland")then
  local box,size=art.WoodedHeadland:GetBoundingBox()
  local localBox=art.WoodedHeadland:GetPivot():ToObjectSpace(box)
  radius=Vector3.new(localBox.X,0,localBox.Z).Magnitude+Vector3.new(size.X,0,size.Z).Magnitude/2
 end
 local result={}
 local composition={
  {-18,1.25,105,false},{34,.92,175,true},{84,1.30,90,false},{129,1.08,205,true},
  {176,1.38,100,false},{222,.88,165,true},{271,1.18,115,false},{318,1.04,195,true},
 }
 for _,v in composition do
  local angle,scale,gap,far=math.rad(v[1]),v[2],v[3],v[4]
  local dx,dz=math.sin(angle),math.cos(angle)
  local clearance=radius*scale+gap
  local tx=math.abs(dx)>.001 and(spec.Width/2+clearance)/math.abs(dx)or math.huge
  local tz=math.abs(dz)>.001 and(spec.Depth/2+clearance)/math.abs(dz)or math.huge
  local distance=math.min(tx,tz)
  result[#result+1]={X=dx*distance,Z=dz*distance,Scale=scale,Yaw=180-v[1]+(far and 11 or-8),Far=far}
 end
 return result
end
local function waterContact(root,spec,placement,size,rotation)
 -- A feathered, noninteractive contact mark grounds the static islet on the
 -- deliberately unlit sea. It is not an actor shadow or gameplay footprint.
 local p=block(root,"Islet water contact141",Vector3.new(size.X*1.03,.01,size.Z*1.28),spec.Frame*CFrame.new(placement.X,spec.Height+.018,placement.Z)*rotation,Color3.new(),1)
 local gui=Instance.new("SurfaceGui");gui.Name="Soft contact";gui.Face=Enum.NormalId.Top;gui.AlwaysOnTop=false;gui.LightInfluence=0;gui.CanvasSize=Vector2.new(256,96);gui.MaxDistance=1800;gui.Active=false;gui.Parent=p
 local image=Instance.new("ImageLabel");image.Name="Feathered contact";image.Size=UDim2.fromScale(1,1);image.BackgroundTransparency=1;image.Image="rbxasset://textures/particles/smoke_main.dds";image.ImageColor3=Color3.fromRGB(41,70,73);image.ImageTransparency=placement.Far and .90 or .83;image.Active=false;image.Selectable=false;image.Parent=gui
end
local function mountains(root,spec,art,palette,key)
 local placements=S.mountainPlacements(spec)
 for i,placement in placements do
  local model=art.WoodedHeadland:Clone()
  model.Name="Distant mountains "..i
  -- Keep the same artist-made three-rock composition in every biome.
  -- Arid and volcanic backgrounds omit the forest, without altering its source.
  if key=="Ash"or key=="Desert"or placement.Far then
   for _,child in model:GetChildren()do if child:IsA("Model")then child:Destroy()end end
  end
  model:ScaleTo(model:GetScale()*placement.Scale)
  local tint=palette.Stone:Lerp(palette.Distance,placement.Far and .68 or .28)
  for _,p in model:GetDescendants()do if p:IsA("BasePart")then
   safe(p);if p.Name=="DistantCliff"then rock(p,tint)end
  end end
  -- Align the lowest mesh point to the external sea. No floating bases.
  local rotation=CFrame.Angles(0,math.rad(placement.Yaw),0)
  model:PivotTo(rotation)
  local box,size=model:GetBoundingBox()
  local bottom=box.Y-size.Y/2
  model:PivotTo(spec.Frame*CFrame.new(placement.X,spec.Height-4.5-bottom,placement.Z)*rotation)
  model:SetAttribute("RTS_DecorativeBackground138",true)
  model:SetAttribute("RTS_BackgroundLayer141",placement.Far and"Far"or"Near")
  model.Parent=root
  waterContact(root,spec,placement,size,rotation)
 end
 root:SetAttribute("RTS_MountainCount138",#placements)
end

function S.build(parent,spec,segments)
 local root=Instance.new("Folder");root.Name="ScenicCoast135";root.Parent=parent
 local art=RS.RTS:FindFirstChild("RTSEnvironmentArt135");if not art then return root end
 local E=require(RS.RTS.RTSEnvironment134);local key=E.profileKey(spec.Ground.Parent);local palette=palettes[key]or palettes.Default
 local surface=-.03
 -- Existing water exits have already been cut from segments by the horizon rules.
 for i,segment in segments do
  local localCF=spec.Frame:ToObjectSpace(segment.CFrame)
  local out=localCF.LookVector;local back=-out;local right=Vector3.yAxis:Cross(back)
  local edge=Vector3.new(localCF.X,0,localCF.Z)-out*.9
  local height=surface-(spec.Height-.5)
  block(root,"Cliff backing",Vector3.new(segment.Size.X+.03,height,.12),spec.Frame*CFrame.fromMatrix(edge+out*.075+Vector3.new(0,surface-height/2,0),right,Vector3.yAxis,back),palette.Stone)
  -- A shallow cap carries the authored surface into the cliff rim. It lives
  -- outside the playable rectangle and never bridges an authored water exit.
  local cap=Instance.new("WedgePart");cap.Name="Coastal surface bevel141"
  cap.Size=Vector3.new(segment.Size.X+.025,.32,1.5)
  cap.CFrame=spec.Frame*CFrame.fromMatrix(edge+out*.75+Vector3.new(0,surface-.16,0),right,Vector3.yAxis,back)
  cap.Color=spec.Ground.Color;cap.Material=spec.Ground.Material;cap.MaterialVariant=spec.Ground.MaterialVariant;safe(cap);cap.Parent=root
  local bandColor=Color3.fromRGB(103,94,75)
  if key=="Snow"then bandColor=Color3.fromRGB(165,178,181)
  elseif key=="Coast"or key=="Desert"then bandColor=palette.Stone:Lerp(palette.Ground,.5)end
  block(root,"Coastal soil layer141",Vector3.new(segment.Size.X+.025,.34,.16),spec.Frame*CFrame.fromMatrix(edge+out*.18+Vector3.new(0,surface-.49,0),right,Vector3.yAxis,back),bandColor)
  local depth=10+({0,2,1,3,2,1})[(i-1)%6+1]
  local variants=art:FindFirstChild("RockVariants189");variants=variants and variants:GetChildren()
  local p=(variants and #variants>0 and variants[i%#variants+1]or art.DistantCliff):Clone();p.Name="Weathered coast"
  -- The downloaded mesh's local Z is upright. Preserve that axis rather than
  -- treating the mesh as an ordinary Y-up block. Broad overlapping faces form
  -- a continuous cliff, instead of a necklace of separate boulders.
  p.Size=Vector3.new(segment.Size.X+3,depth,height+1)
  p.CFrame=spec.Frame*CFrame.fromMatrix(edge+out*(depth/2+.1)+Vector3.new(0,surface-(height+1)/2-.1,0),right,Vector3.yAxis,back)*CFrame.Angles(-math.pi/2,0,0)
  rock(p,palette.Stone:Lerp(Color3.fromRGB(220,218,215),.56));safe(p);p.Parent=root
 end
 mountains(root,spec,art,palette,key)

 return root
end
function S.style(root)
 local E=require(RS.RTS.RTSEnvironment134);local key=E.profileKey(root)
 return Terrain.style(root,key,palettes[key]or palettes.Default)
end
function S.step(saved,camera,quality,reduced,time)
 Terrain.step(saved,camera,quality,reduced,time)
end
function S.restore(saved)Terrain.restore(saved)end
return S
