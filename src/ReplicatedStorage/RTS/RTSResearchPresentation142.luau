-- Client-only feedback for server-authorized visual replicas.
-- Each status is a few layered emitters (body, sparks, smoke/mist) plus an optional flickering light,
-- all on one attachment per unit and under one shared per-frame budget.
local Focus = require(script.Parent.RTSFocusPresentation145)
local Seals = require(script.Parent.RTSResearchIcons78)
local Constants = require(script.Parent.Constants)
local Presentation = {Used = 0, LightningUsed = 0, LightsUsed = 0, HealsUsed = 0}
local particleDistance = 220
local markerDistance = 92
local maximumDistance = math.max(particleDistance, (Constants.Camera.MaxZoomDistance or 260) + 24)
local rgb = Color3.fromRGB
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local EMBER = "rbxasset://textures/particles/fire_sparks_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local function ns(...) local k, v = {}, {...}; for i = 1, #v, 2 do k[#k + 1] = NumberSequenceKeypoint.new(v[i], v[i + 1]) end; return NumberSequence.new(k) end
local function cs(...) local k, v = {}, {...}; for i = 1, #v, 2 do k[#k + 1] = ColorSequenceKeypoint.new(v[i], v[i + 1]) end; return ColorSequence.new(k) end

-- Layer fields: Texture, Color, Size, Transparency, Rate, Lifetime, Speed, Rise, Spread, Light, Bright, Y (height offset), Z (ZOffset),
-- Body (emit from the whole body surface: a point inside the solid stud body hides most particles)
local Effects = {
 {
  Name = "Burning", Attribute = "RTS_BurningUntil142", Icon = "Flame", Tint = rgb(255, 156, 82),
  Light = {Color = rgb(255, 140, 60), Brightness = 1.6, Range = 9},
  Layers = {
   {Texture = FIRE, Color = cs(0, rgb(255, 236, 160), .35, rgb(255, 150, 60), 1, rgb(190, 50, 20)), Size = ns(0, 1.5, .5, 1.15, 1, .2),
    Transparency = ns(0, .05, .7, .35, 1, 1), Rate = 26, Lifetime = NumberRange.new(.32, .58), Speed = NumberRange.new(1.4, 2.8), Rise = 7, Spread = 22, Light = .35, Bright = 2.2, Z = .4, Body = true},
   {Texture = EMBER, Color = cs(0, rgb(255, 230, 140), 1, rgb(255, 110, 40)), Size = ns(0, .32, 1, 0),
    Transparency = ns(0, 0, 1, 1), Rate = 12, Lifetime = NumberRange.new(.7, 1.3), Speed = NumberRange.new(2.5, 4.5), Rise = 2.5, Spread = 55, Light = .5, Bright = 3, Body = true},
   {Texture = SMOKE, Color = cs(0, rgb(70, 62, 58), 1, rgb(40, 38, 38)), Size = ns(0, .9, 1, 2.8),
    Transparency = ns(0, .6, .5, .72, 1, 1), Rate = 4, Lifetime = NumberRange.new(1.2, 1.9), Speed = NumberRange.new(1.6, 2.6), Rise = 1.2, Spread = 18, Light = 0, Y = 1.3},
  },
 },
 {
  Name = "Poisoned", Attribute = "RTS_PoisonUntil147", Icon = "Poison", Tint = rgb(179, 250, 93),
  Layers = {
   {Texture = SPARK, Color = cs(0, rgb(214, 255, 120), 1, rgb(110, 200, 60)), Size = ns(0, .1, .3, .38, 1, .05),
    Transparency = ns(0, .1, .8, .3, 1, 1), Rate = 14, Lifetime = NumberRange.new(.8, 1.4), Speed = NumberRange.new(.6, 1.3), Rise = 1.4, Spread = 70, Light = .3, Bright = 2, Body = true},
   {Texture = SMOKE, Color = cs(0, rgb(150, 220, 80), 1, rgb(70, 120, 50)), Size = ns(0, 1.2, 1, 3.2),
    Transparency = ns(0, .62, .5, .74, 1, 1), Rate = 5, Lifetime = NumberRange.new(1.1, 1.7), Speed = NumberRange.new(.3, .7), Rise = .3, Spread = 180, Light = .15, Y = -.9},
  },
 },
}

local LightningHit = {
 Name = "LightningHit", Icon = "Lightning", Tint = rgb(126, 199, 255),
 Light = {Color = rgb(150, 200, 255), Brightness = 2.2, Range = 10, Strobe = true},
 Layers = {
  {Texture = SPARK, Color = cs(0, rgb(240, 250, 255), 1, rgb(100, 118, 255)), Size = ns(0, 3.3, 1, .2), Transparency = ns(0, .1, .6, .34, 1, 1),
   Rate = 21, Lifetime = NumberRange.new(.23, .48), Speed = NumberRange.new(2.8, 5.4), Rise = 2.6, Spread = 49, Light = .92},
 },
}
local LightningCast = {
 Name = "LightningCast", Icon = "Lightning", Tint = rgb(227, 242, 255),
 Layers = {
  {Texture = SPARK, Color = cs(0, rgb(227, 242, 255), 1, rgb(93, 174, 255)), Size = ns(0, 2.55, 1, .2), Transparency = ns(0, .1, .6, .34, 1, 1),
   Rate = 14, Lifetime = NumberRange.new(.23, .48), Speed = NumberRange.new(2.8, 5.4), Rise = 2.6, Spread = 49, Light = .92},
 },
}
-- Healing: motes at the healer's hands while it works; a rising burst on whoever gains health.
local HealHands = {
 Name = "HealHands", Tint = rgb(150, 240, 160),
 Layers = {
  {Texture = SPARK, Color = cs(0, rgb(255, 245, 190), 1, rgb(120, 230, 140)), Size = ns(0, .15, .4, .42, 1, 0), Transparency = ns(0, .05, 1, 1),
   Rate = 10, Lifetime = NumberRange.new(.5, .9), Speed = NumberRange.new(.4, 1), Rise = 1.8, Spread = 80, Light = .9, Y = .2, Forward = .9},
 },
}
local HealBurst = {
 Texture = SPARK, Color = cs(0, rgb(220, 255, 200), 1, rgb(90, 220, 120)), Size = ns(0, .2, .3, .55, 1, 0), Transparency = ns(0, 0, .7, .2, 1, 1),
 Lifetime = NumberRange.new(.7, 1.1), Speed = NumberRange.new(1.2, 2.4), Rise = 2.2, Spread = 180, Light = 1,
}

local function emitter(layer, parent, name)
 local e = Instance.new("ParticleEmitter")
 e.Name = name
 e.Texture = layer.Texture
 e.Color = layer.Color
 e.Size = layer.Size
 e.Transparency = layer.Transparency
 e.Lifetime = layer.Lifetime
 e.Speed = layer.Speed
 e.LightEmission = layer.Light or .36
 e.Brightness = layer.Bright or 1
 e.LightInfluence = .2
 e.Acceleration = Vector3.new(0, layer.Rise or 0, 0)
 e.SpreadAngle = Vector2.new(layer.Spread or 49, layer.Spread or 49)
 e.Rotation = NumberRange.new(-180, 180)
 e.RotSpeed = NumberRange.new(-40, 40)
 e.ZOffset = layer.Z or 0
 e.Rate = 0
 e.Enabled = false
 e.Parent = parent
 return e
end

local function mount(root, height, effect, marker)
 local origin = Instance.new("Attachment")
 origin.Name = effect.Name .. "StatusOrigin"
 origin.Position = Vector3.new(0, height, 0)
 origin.Parent = root
 local emitters = {}
 for i, layer in effect.Layers do
  local host = origin
  if layer.Body then
   host = root
  elseif layer.Y or layer.Forward then
   host = Instance.new("Attachment")
   host.Name = effect.Name .. "Layer" .. i
   host.Position = Vector3.new(0, height + (layer.Y or 0), -(layer.Forward or 0))
   host.Parent = root
  end
  emitters[i] = emitter(layer, host, effect.Name .. "Particles" .. i)
  if layer.Body then emitters[i].ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface end
 end
 local light
 if effect.Light then
  light = Instance.new("PointLight")
  light.Name = effect.Name .. "Glow"
  light.Color = effect.Light.Color
  light.Range = effect.Light.Range
  light.Brightness = 0
  light.Shadows = false
  light.Enabled = false
  light.Parent = origin
 end
 local visual = {Origin = origin, Emitters = emitters, Light = light}
 if marker then
  local gui = Instance.new("BillboardGui")
  gui.Name = effect.Name .. "StatusMarker"
  gui.Size = UDim2.fromOffset(90, 88)
  gui.MaxDistance = maximumDistance
  gui.AlwaysOnTop = false
  gui.Enabled = false
  gui.Parent = root
  local plate = Instance.new("Frame")
  plate.Size = UDim2.fromOffset(36, 36)
  plate.AnchorPoint = Vector2.new(.5, .5)
  plate.BackgroundColor3 = rgb(17, 27, 30):Lerp(effect.Tint, .19)
  plate.BackgroundTransparency = .1
  plate.BorderSizePixel = 0
  plate.Parent = gui
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(.5, 0)
  corner.Parent = plate
  local ring = Instance.new("UIStroke")
  ring.Color = effect.Tint
  ring.Thickness = 2
  ring.Parent = plate
  Seals.mount(plate, effect.Icon, 25).Position = UDim2.fromOffset(5.5, 5.5)
  visual.Marker, visual.Plate = gui, plate
 end
 return visual
end

local function statusHeight(record, root)
 if not record.DamageStatusHeight then
  local bounds, size = record.Model:GetBoundingBox()
  local feet = bounds.Position.Y - size.Y / 2 - root.Position.Y
  record.DamageStatusHeight = feet + math.clamp(size.Y * .4, .65, 2.2)
 end
 return record.DamageStatusHeight
end

local function updateEffect(record, root, effect, allowed, particles, marker, low, offset, markerY)
 local visual = record.DamageStatuses and record.DamageStatuses[effect.Name]
 if allowed and (not visual or visual.Origin.Parent ~= root) then
  if visual then
   visual.Origin:Destroy()
   for _, e in visual.Emitters do if e.Parent == root then e:Destroy() elseif e.Parent ~= visual.Origin then e.Parent:Destroy() end end
   if visual.Marker then visual.Marker:Destroy() end
  end
  record.DamageStatuses = record.DamageStatuses or {}
  visual = mount(root, statusHeight(record, root), effect, effect.Icon ~= nil)
  record.DamageStatuses[effect.Name] = visual
 end
 if not visual then return end

 local emit = allowed and particles
 for i, e in visual.Emitters do
  if e.Enabled ~= emit then
   e.Enabled = emit
   if not emit then e:Clear() end
  end
  local rate = effect.Layers[i].Rate
  e.Rate = emit and (low and math.max(1, math.floor(rate * .5)) or rate) or 0
 end
 if visual.Light then
  local lit = emit and not low and Presentation.LightsUsed < 10
  if lit then
   Presentation.LightsUsed += 1
   local t = os.clock()
   local spec = effect.Light
   local flicker = spec.Strobe and ((t * 14) % 1 < .5 and 1 or .25) or (.78 + .14 * math.sin(t * 11 + offset) + .08 * math.sin(t * 27))
   visual.Light.Brightness = spec.Brightness * flicker
  end
  visual.Light.Enabled = lit
 end
 if visual.Marker then
  visual.Marker.Enabled = allowed and marker
  if visual.Marker.Enabled then
   -- Offset in screen pixels so the symbol stays clear of the health bar at wide zoom.
   local healthHeight = record.HealthGui and record.HealthGui.StudsOffset.Y or record.DamageStatusHeight + 2
   visual.Marker.StudsOffset = Vector3.new(0, healthHeight, 0)
   visual.Plate.Position = UDim2.new(.5, offset, .5, markerY or -22)
  end
 end
end

-- A one-shot rising burst whenever a living unit gains health (Surgeon, auras, research regeneration).
local function healBurst(record, root, model, now, low, near)
 local hp = model:GetAttribute("RTS_Health") or 0
 local maximum = model:GetAttribute("RTS_MaxHealth") or 0
 local last, lastMax = record.HealLastHp, record.HealLastMax
 record.HealLastHp, record.HealLastMax = hp, maximum
 if not last or maximum ~= lastMax or hp <= last or hp <= 0 or not near then return end
 if now - (record.HealBurstAt or -math.huge) < .3 or Presentation.HealsUsed >= (low and 6 or 14) then return end
 Presentation.HealsUsed += 1
 record.HealBurstAt = now
 if not record.HealBurst or not record.HealBurst.Parent then
  local a = Instance.new("Attachment")
  a.Name = "HealBurstOrigin"
  a.Position = Vector3.new(0, statusHeight(record, root), 0)
  a.Parent = root
  local e = emitter(HealBurst, a, "HealBurst")
  e.Enabled = true
  record.HealBurst = e
 end
 record.HealBurst:Emit(low and 4 or 8)
end

-- Burning buildings: the burn layers, scaled up, emitted from an invisible volume inside the building's bounds.
local function scaled(sequence, factor)
 local keys = {}
 for _, k in sequence.Keypoints do keys[#keys + 1] = NumberSequenceKeypoint.new(k.Time, k.Value * factor, k.Envelope * factor) end
 return NumberSequence.new(keys)
end
function Presentation.renderBuilding(record, quality, camera)
 local model = record.Model
 local burning = (model:GetAttribute("RTS_BurningUntil142") or 0) > workspace:GetServerTimeNow() and (model:GetAttribute("RTS_Health") or 1) > 0
 local v = record.BuildingFire
 if not burning then
  if v and v.Lit then v.Lit = false; for _, e in v.Emitters do e.Enabled = false end; v.Light.Enabled = false end
  return
 end
 local root = model.PrimaryPart
 if not root or not camera or (camera.CFrame.Position - root.Position).Magnitude > maximumDistance then return end
 if not v or not v.Host.Parent then
  local cf, size = model:GetBoundingBox()
  local host = Instance.new("Part")
  host.Name = "BurnVolume201"; host.Anchored = true; host.CanCollide = false; host.CanQuery = false; host.CanTouch = false
  host.Transparency = 1; host.CastShadow = false
  host.Size = Vector3.new(math.max(2, size.X * .8), math.max(2, size.Y * .6), math.max(2, size.Z * .8))
  host.CFrame = cf * CFrame.new(0, -size.Y * .05, 0)
  host.Parent = model
  local factor = math.clamp(math.max(size.X, size.Z) / 16, .9, 1.4) -- many small flames read as a burning building; big ones as a fireball
  v = {Host = host, Emitters = {}}
  for i, layer in Effects[1].Layers do
   local e = emitter(layer, host, "BuildingBurn" .. i)
   e.Size = scaled(layer.Size, factor); e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
   v.Emitters[i] = e
  end
  local light = Instance.new("PointLight")
  light.Color = Effects[1].Light.Color; light.Range = math.clamp(8 * factor, 12, 24); light.Shadows = false; light.Enabled = false
  light.Parent = host
  v.Light = light
  record.BuildingFire = v
 end
 v.Lit = true
 local low = quality == "Low"
 local area = math.clamp(v.Host.Size.X * v.Host.Size.Z / 30, 1, 6)
 for i, e in v.Emitters do
  e.Enabled = true
  e.Rate = math.floor(Effects[1].Layers[i].Rate * area * (low and .5 or 1))
 end
 local t = os.clock()
 v.Light.Enabled = not low
 v.Light.Brightness = 2 * (.8 + .14 * math.sin(t * 9) + .06 * math.sin(t * 23))
end

function Presentation.beginFrame()
 Presentation.Used = 0
 Presentation.LightningUsed = 0
 Presentation.LightsUsed = 0
 Presentation.HealsUsed = 0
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
 local tending = alive and model:GetAttribute("RTS_Healing") == true
 local statuses = record.DamageStatuses
 local distance = camera and (camera.CFrame.Position - root.Position).Magnitude or math.huge
 local particles = distance <= particleDistance
 healBurst(record, root, model, os.clock(), low, alive and particles)
 if burning or poisoned or struck or cast or tending or statuses then
  local visible = false
  if (burning or poisoned or tending) and distance <= maximumDistance and Presentation.Used < limit then
   local _, onScreen = camera:WorldToViewportPoint(root.Position)
   visible = onScreen
  end
  local showBurn = visible and burning and Presentation.Used < limit
  if showBurn then Presentation.Used += 1 end
  local showPoison = visible and poisoned and Presentation.Used < limit
  if showPoison then Presentation.Used += 1 end
  local marker = distance >= markerDistance
  updateEffect(record, root, Effects[1], showBurn, particles, marker, low, showPoison and -21 or 0)
  updateEffect(record, root, Effects[2], showPoison, particles, marker, low, showBurn and 21 or 0)
  if tending or (statuses and statuses.HealHands) then
   updateEffect(record, root, HealHands, visible and tending, particles, false, low, 0)
  end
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
