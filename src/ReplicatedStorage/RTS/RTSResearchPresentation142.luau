-- Client-only feedback for server-authorized visual replicas.
local Focus = require(script.Parent.RTSFocusPresentation145)
local Seals = require(script.Parent.RTSResearchIcons78)
local Constants = require(script.Parent.Constants)
local Presentation = {Used = 0, LightningUsed = 0}
local particleDistance = 220
local markerDistance = 92
local maximumDistance = math.max(particleDistance, (Constants.Camera.MaxZoomDistance or 260) + 24)

local Effects = {
 {
  Name = "Burning", Attribute = "RTS_BurningUntil142", Icon = "Flame",
  Tint = Color3.fromRGB(255, 156, 82), Fade = Color3.fromRGB(194, 69, 30),
  Texture = "rbxasset://textures/particles/fire_main.dds",
  Rate = 11, LowRate = 6, Size = 2.35, EndSize = .52, Rise = 4.4,
  Speed = NumberRange.new(.85, 2.3), Lifetime = NumberRange.new(.38, .71),
 },
 {
  Name = "Poisoned", Attribute = "RTS_PoisonUntil147", Icon = "Poison",
  Tint = Color3.fromRGB(179, 250, 93), Fade = Color3.fromRGB(94, 170, 64),
  Texture = "rbxasset://textures/particles/smoke_main.dds",
  Rate = 8, LowRate = 4, Size = 2.8, EndSize = 4.5, Rise = 1.55,
  Speed = NumberRange.new(.85, 1.85), Lifetime = NumberRange.new(.59, .97),
 },
}

local LightningHit = {
 Name = "LightningHit", Icon = "Lightning",
 Tint = Color3.fromRGB(126, 199, 255), Fade = Color3.fromRGB(100, 118, 255),
 Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = .92,
 Rate = 21, LowRate = 12, Size = 3.3, EndSize = .2, Rise = 2.6,
 Speed = NumberRange.new(2.8, 5.4), Lifetime = NumberRange.new(.23, .48),
}
local LightningCast = table.clone(LightningHit)
LightningCast.Name = "LightningCast"
LightningCast.Tint = Color3.fromRGB(227, 242, 255)
LightningCast.Fade = Color3.fromRGB(93, 174, 255)
LightningCast.Rate = 14
LightningCast.LowRate = 8
LightningCast.Size = 2.55

local function mount(root, height, effect)
 local origin = Instance.new("Attachment")
 origin.Name = effect.Name .. "StatusOrigin"
 origin.Position = Vector3.new(0, height, 0)
 origin.Parent = root

 local emitter = Instance.new("ParticleEmitter")
 emitter.Name = effect.Name .. "Particles"
 emitter.Texture = effect.Texture
 emitter.Color = ColorSequence.new(effect.Tint, effect.Fade)
 emitter.Size = NumberSequence.new(effect.Size, effect.EndSize)
 emitter.Transparency = NumberSequence.new({
  NumberSequenceKeypoint.new(0, .13), NumberSequenceKeypoint.new(.6, .34),
  NumberSequenceKeypoint.new(1, 1),
 })
 emitter.Lifetime = effect.Lifetime
 emitter.Speed = effect.Speed
 emitter.LightEmission = effect.LightEmission or .36
 emitter.LightInfluence = .2
 emitter.Acceleration = Vector3.new(0, effect.Rise, 0)
 emitter.SpreadAngle = Vector2.new(49, 49)
 emitter.Rotation = NumberRange.new(-180, 180)
 emitter.RotSpeed = NumberRange.new(-28, 28)
 emitter.Rate = 0
 emitter.Enabled = false
 emitter.Parent = origin

 local marker = Instance.new("BillboardGui")
 marker.Name = effect.Name .. "StatusMarker"
 marker.Size = UDim2.fromOffset(90, 88)
 marker.MaxDistance = maximumDistance
 marker.AlwaysOnTop = false
 marker.Enabled = false
 marker.Parent = root

 local plate = Instance.new("Frame")
 plate.Size = UDim2.fromOffset(36, 36)
 plate.AnchorPoint = Vector2.new(.5, .5)
 plate.BackgroundColor3 = Color3.fromRGB(17, 27, 30):Lerp(effect.Tint, .19)
 plate.BackgroundTransparency = .1
 plate.BorderSizePixel = 0
 plate.Parent = marker
 local corner = Instance.new("UICorner")
 corner.CornerRadius = UDim.new(.5, 0)
 corner.Parent = plate
 local ring = Instance.new("UIStroke")
 ring.Color = effect.Tint
 ring.Thickness = 2
 ring.Parent = plate
 Seals.mount(plate, effect.Icon, 25).Position = UDim2.fromOffset(5.5, 5.5)
 return {Origin = origin, Emitter = emitter, Marker = marker, Plate = plate}
end

local function updateEffect(record, root, effect, allowed, particles, marker, low, offset, markerY)
 local visual = record.DamageStatuses and record.DamageStatuses[effect.Name]
 if allowed and (not visual or visual.Origin.Parent ~= root or visual.Marker.Parent ~= root) then
  if visual then
   visual.Origin:Destroy()
   visual.Marker:Destroy()
  end
  record.DamageStatuses = record.DamageStatuses or {}
  if not record.DamageStatusHeight then
   local bounds, size = record.Model:GetBoundingBox()
   local feet = bounds.Position.Y - size.Y / 2 - root.Position.Y
   record.DamageStatusHeight = feet + math.clamp(size.Y * .4, .65, 2.2)
  end
  visual = mount(root, record.DamageStatusHeight, effect)
  record.DamageStatuses[effect.Name] = visual
 end
 if not visual then return end

 local emit = allowed and particles
 if visual.Emitter.Enabled ~= emit then
  visual.Emitter.Enabled = emit
  if not emit then visual.Emitter:Clear() end
 end
 visual.Emitter.Rate = emit and (low and effect.LowRate or effect.Rate) or 0
 visual.Marker.Enabled = allowed and marker
 if visual.Marker.Enabled then
  -- Offset in screen pixels so the symbol stays clear of the health bar at wide zoom.
  local healthHeight = record.HealthGui and record.HealthGui.StudsOffset.Y or record.DamageStatusHeight + 2
  visual.Marker.StudsOffset = Vector3.new(0, healthHeight, 0)
  visual.Plate.Position = UDim2.new(.5, offset, .5, markerY or -22)
 end
end

function Presentation.beginFrame()
 Presentation.Used = 0
 Presentation.LightningUsed = 0
end

function Presentation.render(record, quality, camera)
 local model = record.Model
 local root = model.PrimaryPart
 if not root then return end
 local now = workspace:GetServerTimeNow()
 local low = quality == "Low"
 local limit = low and 12 or 24
 local alive = model:GetAttribute("RTS_Garrisoned") ~= true and (model:GetAttribute("RTS_Health") or 1) > 0
 local burning = alive and (model:GetAttribute(Effects[1].Attribute) or 0) > now
 local poisoned = alive and (model:GetAttribute(Effects[2].Attribute) or 0) > now
 local struck = alive and (model:GetAttribute("RTS_LightningHitUntil") or 0) > now
 local cast = alive and (model:GetAttribute("RTS_LightningCastUntil") or 0) > now
 local statuses = record.DamageStatuses
 if burning or poisoned or struck or cast or statuses then
  local distance = camera and (camera.CFrame.Position - root.Position).Magnitude or math.huge
  local visible = false
  if (burning or poisoned) and distance <= maximumDistance and Presentation.Used < limit then
   local _, onScreen = camera:WorldToViewportPoint(root.Position)
   visible = onScreen
  end
  local showBurn = visible and burning and Presentation.Used < limit
  if showBurn then Presentation.Used += 1 end
  local showPoison = visible and poisoned and Presentation.Used < limit
  if showPoison then Presentation.Used += 1 end
  local particles = distance <= particleDistance
  local marker = distance >= markerDistance
  updateEffect(record, root, Effects[1], showBurn, particles, marker, low, showPoison and -21 or 0)
  updateEffect(record, root, Effects[2], showPoison, particles, marker, low, showBurn and 21 or 0)
  if struck or cast or (statuses and (statuses.LightningHit or statuses.LightningCast)) then
   -- A separate cap keeps active lightning from displacing poison or fire.
   local showLightning = (struck or cast) and distance <= maximumDistance
    and Presentation.LightningUsed < (low and 8 or 16)
    and (visible or select(2, camera:WorldToViewportPoint(root.Position)))
   if showLightning then Presentation.LightningUsed += 1 end
   local markerY = marker and (showBurn or showPoison) and -62 or -22
   updateEffect(record, root, LightningHit, showLightning and struck, particles, true, low, 0, markerY)
   updateEffect(record, root, LightningCast, showLightning and cast and not struck, particles, true, low, 0, markerY)
  end
 end
 if Focus.render(record, quality, camera, alive and Presentation.Used < limit) then
  Presentation.Used += 1
 end
end

return Presentation

