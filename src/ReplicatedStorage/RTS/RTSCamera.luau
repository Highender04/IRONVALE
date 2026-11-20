-- Roblox owns orbit, zoom and character movement. RTS navigation only marks destinations.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local config = require(script.Parent.Constants).Camera
local Camera = {}
Camera.__index = Camera

function Camera.new()
	if Camera.Current then return Camera.Current end
	local self = setmetatable({}, Camera)
	Camera.Current = self
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = config.MinZoomDistance
	player.CameraMaxZoomDistance = config.MaxZoomDistance
	player:SetAttribute("RTS_CameraMode", "Follow")
	local oldControls = player:WaitForChild("PlayerGui"):FindFirstChild("IronvaleCameraControls")
	if oldControls then oldControls:Destroy() end

	function self:restore()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local camera = workspace.CurrentCamera
		if humanoid and camera then
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = humanoid
		end
	end
	function self:establishView()
  local camera=workspace.CurrentCamera;local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if not root or not camera then return end
  local id=(self.ViewId or 0)+1;self.ViewId=id
  local distance=player:GetAttribute("RTS_MatchPhase")=="Playing"and(config.StartZoomDistance or 96)or 38
  player.CameraMinZoomDistance=distance
  camera.CFrame=CFrame.lookAt(root.Position+Vector3.new(0,distance*.85,distance*.60),root.Position)
  task.delay(.35,function()
   if self.ViewId==id then player.CameraMinZoomDistance=config.MinZoomDistance;player.CameraMaxZoomDistance=config.MaxZoomDistance end
  end)
 end
 local function bindCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 15)
		if not humanoid or player.Character ~= character then return end
		self:restore();task.delay(.5,function()if player.Character==character then self:establishView()end end)
	end
	player.CharacterAdded:Connect(function(character) task.spawn(bindCharacter, character) end)
	if player.Character then task.spawn(bindCharacter, player.Character) end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() self:restore() end)
	player:GetAttributeChangedSignal("RTS_CameraMode"):Connect(function()
		if player:GetAttribute("RTS_CameraMode") ~= "Follow" then player:SetAttribute("RTS_CameraMode", "Follow") end
		self:restore()
	end)
	player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()
		self:restore()
		if self.Marker then self.Marker:Destroy(); self.Marker = nil end
  if player:GetAttribute("RTS_MatchPhase")=="Playing"then task.delay(.4,function()self:establishView()end)end
	end)
	-- Recover controls if a previous camera controller disabled the PlayerModule.
	task.spawn(function()
		local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 15)
		if module then require(module):GetControls():Enable() end
	end)
	return self
end

-- A deliberate raid-button peek lasts three seconds; walking immediately restores follow.
function Camera:peek(position)
 if typeof(position)~="Vector3"then return end
 local camera=workspace.CurrentCamera;if not camera then return end
 self.PeekId=(self.PeekId or 0)+1;local id=self.PeekId
 camera.CameraType=Enum.CameraType.Scriptable
 camera.CFrame=CFrame.lookAt(position+Vector3.new(0,55,42),position)
 local connection
 local function stop()
  if connection then connection:Disconnect();connection=nil end
  if self.PeekId==id then self:restore()end
 end
 connection=game:GetService("UserInputService").InputBegan:Connect(function(input)
  if input.KeyCode==Enum.KeyCode.W or input.KeyCode==Enum.KeyCode.A or input.KeyCode==Enum.KeyCode.S or input.KeyCode==Enum.KeyCode.D or input.UserInputType==Enum.UserInputType.Touch then stop()end
 end)
 task.delay(3,stop)
end

function Camera:focus(position)
	-- Castle, builder and minimap shortcuts must never detach the camera from the player.
	if typeof(position) ~= "Vector3" then return end
	self:restore()
	if self.Marker then self.Marker:Destroy() end
	local marker = Instance.new("Part")
	marker.Name = "RTSWaypoint"
	marker.Shape = Enum.PartType.Cylinder
	marker.Size = Vector3.new(0.12, 5, 5)
	marker.CFrame = CFrame.new(position.X, position.Y + 0.2, position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	marker.Color = Color3.fromRGB(239, 197, 91)
	marker.Material = Enum.Material.Neon
	marker.Transparency = 0.25
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanTouch = false
	marker.CanQuery = false
	marker.CastShadow = false
	local gui = Instance.new("BillboardGui")
	gui.Name = "WaypointLabel"
	gui.Size = UDim2.fromOffset(120, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 700
	gui.Parent = marker
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(40, 52, 60)
	label.BackgroundTransparency = 0.15
	label.Text = "WAYPOINT"
	label.TextColor3 = marker.Color
	label.TextSize = 13
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	marker.Parent = workspace
	self.Marker = marker
	Debris:AddItem(marker, 8)
end
return Camera
