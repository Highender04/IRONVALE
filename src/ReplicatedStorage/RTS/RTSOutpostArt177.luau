local Outpost = {}
local V = Vector3.new
local C = CFrame.new
-- Use the Castle and wall kit's painted stone finish at the RTS camera distance.
local palette = require(script.Parent.RTSMedievalStyle95).Palette
local stoneColor = palette.Stone
local trim = palette.Trim
local footing = stoneColor:Lerp(palette.Roof, .42)
local oak = palette.Wood
local iron = Color3.fromRGB(69, 76, 77)
local brass = Color3.fromRGB(164, 130, 75)
local terracotta = Color3.fromRGB(170, 84, 48)
local function part(parent, name, size, cf, material, color, shape)
 local p = Instance.new("Part")
 p.Name = name
 p.Size = size
 p.CFrame = cf
 p.Material = material
 p.Color = color
 p:SetAttribute("RTS_SurfaceOverride70", true)
 p.Shape = shape or Enum.PartType.Block
 p.Anchored = true
 p.CanCollide = false
 p.CanTouch = false
 p.TopSurface = Enum.SurfaceType.Smooth
 p.BottomSurface = Enum.SurfaceType.Smooth
 p.Parent = parent
 return p
end

local function face(cf, height, radius, angle)
 return cf * C(0, height, 0) * CFrame.Angles(0, angle, 0) * C(0, 0, -radius)
end

function Outpost.build(model, cf, teamColor)
 local root = model.PrimaryPart
 root.Transparency = 1
 local art = Instance.new("Model")
 art.Name = "PatrolTower177"
 local deckHeight = 11.4
 part(art, "Patrol court footing", V(15.52, .28, 15.52), cf * C(0, .14, 0), Enum.Material.SmoothPlastic, footing)
 part(art, "Patrol court paving", V(14.9, .15, 14.9), cf * C(0, .32, 0), Enum.Material.SmoothPlastic, stoneColor)
 for i = 0, 7 do
  local angle = i * math.pi / 4
  local stone = i % 2 == 0 and stoneColor or stoneColor:Lerp(footing, .2)
  part(art, "Footing course", V(4.25, .65, .7), face(cf, .33, 4.91, angle), Enum.Material.SmoothPlastic, footing)
  part(art, "Octagonal masonry", V(3.86, 10.16, .78), face(cf, 5.55, 4.35, angle), Enum.Material.SmoothPlastic, stone)
  part(art, "Spring course", V(3.94, .32, .83), face(cf, 8.58, 4.39, angle), Enum.Material.SmoothPlastic, trim)
  part(art, "Corbel", V(1.01, 1.52, 1.26), face(cf, 10.08, 4.58, angle), Enum.Material.SmoothPlastic, footing)
  part(art, "Crown ledge", V(4.57, .72, 1.1), face(cf, 10.92, 5.14, angle), Enum.Material.SmoothPlastic, trim)
  part(art, "Parapet", V(4.55, .72, .56), face(cf, 11.8, 5.18, angle), Enum.Material.SmoothPlastic, stone)
  local corner = face(cf, 12.37, 5.32, angle + math.pi / 8)
  part(art, "Crenel pier", V(.94, 1.5, 1.05), corner, Enum.Material.SmoothPlastic, stone)
  part(art, "Pier coping", V(1.09, .19, 1.19), corner * C(0, .79, 0), Enum.Material.SmoothPlastic, trim)
  if i % 2 == 0 and i ~= 0 then
   part(art, "Arrow slit", V(.38, 1.8, .11), face(cf, 7.2, 4.76, angle), Enum.Material.Metal, iron)
  end
 end
 part(art, "Oak lookout deck", V(.46, 10.3, 10.3), cf * C(0, 11.16, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.WoodPlanks, oak, Enum.PartType.Cylinder)
 part(art, "Ironbound oak door", V(2.63, 4.12, .26), cf * C(0, 2.52, -4.86), Enum.Material.WoodPlanks, oak)
 for _, x in {-1.43, 1.43} do
  part(art, "Door jamb", V(.34, 4.14, .41), cf * C(x, 2.5, -4.84), Enum.Material.SmoothPlastic, trim)
 end
 part(art, "Door lintel", V(3.22, .45, .48), cf * C(0, 4.78, -4.87), Enum.Material.SmoothPlastic, trim)
 for _, side in {-1, 1} do
  local shelter = cf * C(side * .94, 5.14, -5.36) * CFrame.Angles(0, 0, -side * math.rad(34))
  part(art, "Terracotta patrol porch", V(2.32, .22, 2.02), shelter, Enum.Material.SmoothPlastic, terracotta)
  part(art, "Porch rafter", V(2.23, .14, 1.84), shelter * C(0, -.16, 0), Enum.Material.Wood, oak)
 end
 part(art, "Porch ridge", V(.17, .18, 2.04), cf * C(0, 5.82, -5.36), Enum.Material.SmoothPlastic, terracotta)
 for _, y in {1.66, 3.3} do
  part(art, "Door strap", V(2.4, .19, .08), cf * C(0, y, -5.02), Enum.Material.Metal, iron)
 end
 part(art, "Patrol step", V(3.4, .32, 1.93), cf * C(0, .16, -5.53), Enum.Material.SmoothPlastic, footing)
 part(art, "Patrol step upper", V(3.07, .57, 1.23), cf * C(0, .285, -5.2), Enum.Material.SmoothPlastic, trim)
 for _, x in {-2.1, 2.1} do
  part(art, "Shield rim", V(1.12, 1.43, .2), cf * C(x, 4.15, -4.87), Enum.Material.Metal, brass)
  part(art, "Patrol shield", V(.91, 1.21, .11), cf * C(x, 4.15, -5.02), Enum.Material.SmoothPlastic, teamColor)
 end
 part(art, "Standard pole", V(.18, 3.45, .18), cf * C(2.75, 13.1, 4.34), Enum.Material.Wood, oak)
 part(art, "Banner", V(2.25, 1.14, .085), cf * C(1.68, 14.15, 4.34), Enum.Material.Fabric, teamColor)

 local ballista = Instance.new("Model")
 ballista.Name = "PatrolBallista177"
 local swivel = part(ballista, "Ballista swivel", V(.48, 2.5, 2.5), cf * C(0, deckHeight + .23, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Metal, iron, Enum.PartType.Cylinder)
 local mount = cf * C(0, deckHeight + 1.78, 0)
 local pivot = Instance.new("Attachment")
 pivot.Name = "PatrolBallistaPivot177"
 pivot.CFrame = root.CFrame:ToObjectSpace(mount)
 pivot.Parent = root
 part(ballista, "Raised oak cradle", V(1.04, 1.42, 1.12), mount * C(0, -.95, .19), Enum.Material.Wood, oak)
 part(ballista, "Ballista stock", V(.68, .44, 3.45), mount * C(0, -.25, .42), Enum.Material.WoodPlanks, oak)
 part(ballista, "Iron bolt rail", V(.31, .12, 2.64), mount * C(0, 0, -.11), Enum.Material.Metal, iron)
 for _, sign in {-1, 1} do
  part(ballista, "Bow limb", V(1.72, .24, .29), mount * C(sign * .93, -.05, -.54) * CFrame.Angles(0, sign * -.22, 0), Enum.Material.Wood, oak)
  part(ballista, "Bow limb tip", V(.91, .2, .23), mount * C(sign * 2.1, -.03, -.23) * CFrame.Angles(0, sign * -.43, 0), Enum.Material.Wood, oak)
  part(ballista, "Iron limb strap", V(.2, .27, .35), mount * C(sign * .72, -.05, -.52), Enum.Material.Metal, brass)
  local from = V(sign * 2.47, 0, -.07)
  local to = V(0, .025, .88)
  part(ballista, "Draw cord", V(.055, .055, (from-to).Magnitude), mount * CFrame.lookAt((from+to)*.5, to), Enum.Material.Fabric, trim)
 end
 ballista.PrimaryPart = swivel
 swivel.PivotOffset = swivel.CFrame:ToObjectSpace(mount)
 ballista.Parent = art
 local muzzle = Instance.new("Attachment")
 muzzle.Name = "RTS_ArtistMuzzle92"
 muzzle.CFrame = root.CFrame:ToObjectSpace(mount * C(0, .08, 0))
 muzzle.Parent = root
 art.Parent = model
end

function Outpost.aim(model, facing)
 local pivot = model.PrimaryPart and model.PrimaryPart:FindFirstChild("PatrolBallistaPivot177")
 local turret = pivot and model:FindFirstChild("PatrolBallista177", true)
 if turret and facing.Magnitude > .01 then
  local at = pivot.WorldPosition
  turret:PivotTo(CFrame.lookAt(at, at + facing))
 end
end

return Outpost
