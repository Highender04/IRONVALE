local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Kenney's licensed hulls and existing artist props. This adapter runs on the
-- public render model and in the gallery. Naval simulation stays separate.
local Fleet={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local profiles={
 FishingBoat={Hull="boat-row-small",Rig="Fishing skiff",Length=.96,Width=.84,Height=1.15},
 Ferry={Hull="boat-row-large",Rig="Cargo ferry",Length=1,Width=.96,Height=1.50},
 RiverScout={Hull="boat-row-small",Rig="Scout longboat",Length=1,Width=.76,Height=1.45,Arms="Crossbow"},
 ArrowGalley={Hull="boat-row-large",Rig="Shield galley",Length=1,Width=.87,Height=1.60,Arms="Crossbow"},
 FireBarge={Hull="boat-row-large",Rig="River gunboat",Length=1,Width=.99,Height=1.52,Arms="cannon"},
 PatrolShip={Hull="ship-small",Rig="Patrol sloop",Length=.98,Width=.89,Height=4.3,Arms="cannon"},
 Destroyer={Hull="ship-medium",Rig="Hunter brig",Length=1,Width=.78,Height=5.35,Arms="cannon"},
 Cruiser={Hull="ship-medium",Rig="Fleet cruiser",Length=1,Width=.94,Height=6.45,Arms="cannon"},
 Battleship={Hull="ship-large",Rig="Heavy galleon",Length=1,Width=1,Height=7.65,Arms="cannon"},
 AdmiralShip={Hull="ship-large",Rig="Admiralty flagship",Length=1,Width=.92,Height=5.90,Arms="cannon"},
}
local linen=rgb(229,218,182)
local timber=rgb(121,91,63)

local function clean(part)
 for _,o in part:GetChildren() do
  if not o:IsA("SurfaceAppearance") and not o:IsA("DataModelMesh") and not o:IsA("Decal") and not o:IsA("Texture") then o:Destroy() end
 end
 part.Anchored=false
 part.CanCollide=false
 part.CanTouch=false
 part.CanQuery=false
 part.Massless=true
end
local function joint(parent,child,name)
 local m=Instance.new("Motor6D")
 m.Name=name
 m.Part0=parent
 m.Part1=child
 m.C0=parent.CFrame:ToObjectSpace(child.CFrame)
 m.Parent=parent
 return m
end
local function tint(part,color)
 local appearance=part:FindFirstChildWhichIsA("SurfaceAppearance")
 if appearance then appearance.Color=color;part.Color=Color3.new(1,1,1)
 else part.Color=color end
end
local function geometry(source)
 local parts={}
 if source:IsA("BasePart") then table.insert(parts,source) end
 for _,p in source:GetDescendants() do
  if p:IsA("BasePart") and p.Transparency<.98 then table.insert(parts,p) end
 end
 return parts
end

function Fleet.apply(model,kind,team,definition)
 local spec=profiles[kind]
 local root=model.PrimaryPart
 local storage=game:FindFirstChild("ServerStorage")
 local library=storage and storage:FindFirstChild("RTSArtistLibrary93")
 local hull=spec and library and library:FindFirstChild(spec.Hull)
 if not hull or not root then return false end
 if model:FindFirstChild("ArtistFleet159") then return true end
 local landLibrary=storage:FindFirstChild("RTSArtistLibrary98")
 local color=TC.pick(team,rgb(78,125,180),rgb(179,82,67))
 local ship=Instance.new("Model")
 ship.Name="ArtistFleet159"
 ship:SetAttribute("ArtistSource93","Kenney "..spec.Hull)
 local mount=Instance.new("Part")
 mount.Name="VesselArtRoot"
 mount.Size=V(.05,.05,.05)
 mount.CFrame=root.CFrame
 mount.Transparency=1
 mount.CastShadow=false
 clean(mount)
 mount.Parent=ship
 ship.PrimaryPart=mount
 local old={}
 for _,p in model:GetDescendants() do if p:IsA("BasePart") then table.insert(old,p) end end
 local beam,length=definition.NavalBeam,definition.NavalLength
 local isRow=spec.Hull:find("boat-row",1,true)~=nil
 local size=hull:GetExtentsSize()
 local scale=V(beam*spec.Width/size.X,spec.Height/size.Y,length*spec.Length/size.Z)
 local rowHull=isRow and hull:FindFirstChild(spec.Hull.."_mesh0",true)
 local trim=isRow and -.52 or -.78
 local function partOn(source,at,sizeOverride,name,linkedTo,shade)
  local p=source:Clone()
  clean(p)
  p.Name=name
  p.Size=sizeOverride
  p.CFrame=at
  if shade then tint(p,shade) end
  p:SetAttribute("RTS_ArtistOpacity93",p.Transparency)
  p.Parent=ship
  joint(linkedTo,p,name)
  return p
 end
 local function prop(source,at,width,height,depth,label,shade)
  if not source then return end
  local size0=source:IsA("Model") and source:GetExtentsSize() or source.Size
  local factor=math.min(width/size0.X,height/size0.Y,depth/size0.Z)
  local pivot=source:GetPivot()
  for i,p in ipairs(geometry(source)) do
   if p.Name=="Arrow" then continue end
   local offset=pivot:ToObjectSpace(p.CFrame)
   partOn(p,root.CFrame*at*C(offset.Position*factor)*offset.Rotation,p.Size*factor,label..i,mount,shade)
  end
 end
 for _,p in geometry(hull) do
  local at=hull:GetPivot():ToObjectSpace(p.CFrame)
  local oar=isRow and p.Name:match("_mesh1$")
  local sail=not isRow and p.Size.X>3 and p.Size.Y<7
  local flag=not isRow and p.Size.X<1
  local name=oar and "Artist98_Rowers" or sail and "Artist98_Sail_"..p.Name or "Fleet_"..p.Name
  local sailColor=kind=="AdmiralShip" and rgb(237,209,135) or linen:Lerp(color,.23)
  local shade=flag and color or sail and sailColor
   or kind=="Battleship" and rgb(109,106,96) or kind=="FireBarge" and rgb(123,84,59) or timber
  local meshScale=scale
  if rowHull==p then
   meshScale=V(beam*spec.Width*.89/p.Size.X,scale.Y,scale.Z)
  end
  partOn(p,root.CFrame*C(at.Position*meshScale+V(0,trim,0))*at.Rotation,p.Size*meshScale,name,mount,shade)
 end
 local function mark(name,at,dimensions,shade)
  local p=Instance.new("Part")
  p.Size=dimensions;p.CFrame=root.CFrame*at;p.Name=name;p.Color=shade
  p.Material=Enum.Material.SmoothPlastic
  clean(p);p.Parent=ship
  p:SetAttribute("RTS_ArtistOpacity93",0)
  joint(mount,p,name)
 end
 local deck=isRow and .32 or spec.Height*.20
 local muzzle
 if spec.Arms then
  local crossbow=spec.Arms=="Crossbow"
  local forward=-length*(crossbow and .25 or .30)
  local armSize=crossbow and math.min(beam*.57,1.4) or math.min(beam*.53,2.05)
  prop(library:FindFirstChild(spec.Arms),C(0,deck+.10,forward),armSize,crossbow and .40 or .85,length*.32,"BowWeapon",nil)
  muzzle=V(0,deck+.25,forward-math.min(length*.14,armSize*.61))
  local broadside=kind=="Battleship" and 3 or kind=="Cruiser" and 2 or kind=="Destroyer" and 1 or 0
  for _,side in {-1,1} do for i=1,broadside do
   local z=length*(-.13+(i-1)*.16)
   prop(library:FindFirstChild("cannon"),C(side*beam*.30,deck+.08,z)*A(0,-side*math.pi/2,0),
    .96,.70,1.50,"Broadside"..side.."_"..i.."_",nil)
  end end
 end
 if kind=="FishingBoat" or kind=="Ferry" or kind=="FireBarge" then
  local asset=landLibrary and landLibrary:FindFirstChild(kind=="Ferry" and "Crate" or "Barrel")
  prop(asset,C(beam*.22,deck+.12,length*.22),.67,.56,.66,"CargoA",nil)
  if kind~="FishingBoat" then prop(asset,C(-beam*.22,deck+.12,length*.18),.67,.56,.66,"CargoB",nil) end
 end
 if kind=="ArrowGalley" then
  for _,side in {-1,1} do for i=1,2 do
   prop(library:FindFirstChild("Shield"),C(side*beam*.28,.25,length*(i*.17-.24)),.30,.68,.68,"GalleyShield"..side.."_"..i,color)
  end end
 end
 for _,side in {-1,1} do
  local stripWidth=beam*spec.Width*.42
  local stripeZ=kind=="Ferry" and length*.23 or -length*.13
  mark("TeamColor"..side,C(side*stripWidth,deck-.07,stripeZ),V(.052,.13,length*(kind=="AdmiralShip" and .50 or .25)),color)
 end
 if kind=="AdmiralShip" then
  for _,side in {-1,1} do
   mark("FlagshipGold"..side,C(side*beam*spec.Width*.45,deck+.09,0),V(.052,.10,length*.48),rgb(230,186,85))
  end
 end
 if muzzle then
  local fire=Instance.new("Attachment")
  fire.Name="RTS_ArtistMuzzle96";fire.Position=muzzle;fire.Parent=root
 end
 for _,p in old do
  p.Transparency=1;p.CanQuery=false;p:SetAttribute("RTS_ArtistHidden93",true)
 end
 ship.Parent=model
 joint(root,mount,"Artist93_Vessel")
 model:SetAttribute("RTS_ArtistRoster93",true)
 model:SetAttribute("RTS_ArtistSource93","Kenney "..spec.Rig)
 return true
end

return Fleet