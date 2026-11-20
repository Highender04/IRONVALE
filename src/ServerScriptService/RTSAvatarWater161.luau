-- A thin, avatar-only floor follows authored water. Match units and spatial queries
-- use their existing land and sea rules. Adjacent rectangles share one collider.
local Water = {}
Water.Group = "RTSAvatarWater161"

local function merge(rectangles, axis)
 local bands = {}
 local first, last, start, finish
 if axis == "X" then
  first, last, start, finish = "Z1", "Z2", "X1", "X2"
 else
  first, last, start, finish = "X1", "X2", "Z1", "Z2"
 end
 for _, rect in rectangles do
  local key = string.format("%.4f:%.4f", rect[first], rect[last])
  local band = bands[key]
  if not band then band = {}; bands[key] = band end
  band[#band + 1] = rect
 end
 local merged = {}
 for _, band in bands do
  table.sort(band, function(a, b) return a[start] < b[start] end)
  local current
  for _, rect in band do
   if current and rect[start] <= current[finish] + .002 then
    current[finish] = math.max(current[finish], rect[finish])
   else
    current = rect
    merged[#merged + 1] = current
   end
  end
 end
 return merged
end

function Water.apply(map)
 if not map or map:GetAttribute("RTS_RuntimeBattlefield") ~= true then return 0 end
 if map:FindFirstChild("AvatarWater161") then return 0 end
 local levels, shapes = {}, {}
 for _, part in map:GetDescendants() do
  if not part:IsA("BasePart") or part:GetAttribute("RTS_MapObjectType") ~= "Water" or part:GetAttribute("RTS_Lava63") then continue end
  local cf, size = part.CFrame, part.Size
  if cf.UpVector.Y < .9999 then continue end
  local top = part.Position.Y + size.Y / 2
  local right, front = cf.RightVector, cf.LookVector
  local axial = math.max(math.abs(right.X), math.abs(right.Z)) > .99999
  if axial then
   local dx = (math.abs(right.X) * size.X + math.abs(front.X) * size.Z) / 2
   local dz = (math.abs(right.Z) * size.X + math.abs(front.Z) * size.Z) / 2
   local key = math.round(top * 1000)
   if not levels[key] then levels[key] = {} end
   table.insert(levels[key], {X1 = part.Position.X - dx, X2 = part.Position.X + dx, Z1 = part.Position.Z - dz, Z2 = part.Position.Z + dz})
  else
   shapes[#shapes + 1] = {CFrame.new(part.Position.X, top - .06, part.Position.Z) * cf.Rotation, Vector3.new(size.X, .2, size.Z)}
  end
 end
 for height, rectangles in levels do
  for _, rect in merge(merge(rectangles, "X"), "Z") do
   shapes[#shapes + 1] = {
    CFrame.new((rect.X1 + rect.X2) / 2, height / 1000 - .06, (rect.Z1 + rect.Z2) / 2),
    Vector3.new(rect.X2 - rect.X1, .2, rect.Z2 - rect.Z1),
   }
  end
 end
 if #shapes == 0 then return 0 end
 local folder = Instance.new("Folder")
 folder.Name = "AvatarWater161"
 for _, shape in shapes do
  local part = Instance.new("Part")
  part.Name = "Avatar water surface"
  part.Size = shape[2]
  part.CFrame = shape[1]
  part.Anchored = true
  part.Transparency = 1
  part.CanTouch = false
  part.CollisionGroup = Water.Group
  part.Parent = folder
 end
 folder.Parent = map
 return #shapes
end

return Water
