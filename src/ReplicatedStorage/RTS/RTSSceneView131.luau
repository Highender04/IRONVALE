-- Per-client scene separation. Authored scenes stay intact on the server/in Studio.
local Players=game:GetService("Players")
local Environment=require(script.Parent:WaitForChild("RTSEnvironment134"))
local Scene={};Scene.__index=Scene
function Scene.new(player)
 local self=setmetatable({Player=player,Roots={},Visibility={},Next=0,Environment=Environment.new(player)},Scene)
 local function track(x)
  if x.Name=="RTSScenery"or x.Name=="RTSLobby"or x.Name=="RTSMap"or x.Name=="RTSUnits"or x.Name=="RTSBuildings"or x.Name:match("^RTSMapBuilder_Working_")or x.Name:match("^RTSLobbyBuilder_Working_")then
   local old=self.Roots[x.Name];if old and old~=x then self:visible(old,true)end
   self.Roots[x.Name]=x;self.Next=0
  end
 end
 for _,x in workspace:GetChildren()do track(x)end
 self.Connection=workspace.ChildAdded:Connect(track)
 return self
end
function Scene:root(name)
 local r=self.Roots[name];if r and r.Parent==workspace then return r end
 r=workspace:FindFirstChild(name);self.Roots[name]=r;return r
end
function Scene:visible(root,visible)
 local saved=self.Visibility[root]
 if visible then
  if not saved then return end
  saved.Connection:Disconnect()
  for object,value in saved.Values do if object.Parent then
   if object:IsA("BasePart")then object.LocalTransparencyModifier=value else object.Enabled=value end
  end end
  self.Visibility[root]=nil
 elseif not saved then
  saved={Values={}};self.Visibility[root]=saved
  local function hide(x)
   if saved.Values[x]~=nil then return end
   if x:IsA("BasePart")then saved.Values[x]=x.LocalTransparencyModifier;x.LocalTransparencyModifier=1
   elseif x:IsA("BillboardGui")or x:IsA("SurfaceGui")or x:IsA("ParticleEmitter")or x:IsA("Trail")or x:IsA("Beam")or x:IsA("Light")or x:IsA("Fire")or x:IsA("Smoke")or x:IsA("Sparkles")then saved.Values[x]=x.Enabled;x.Enabled=false end
  end
  saved.Connection=root.DescendantAdded:Connect(hide)
  task.spawn(function()
   for i,x in root:GetDescendants()do
    if self.Visibility[root]~=saved then return end
    hide(x);if i%400==0 then task.wait()end
   end
  end)
 end
end
function Scene:update(phase)
 if os.clock()<self.Next then return end;self.Next=os.clock()+.18
 self:root("RTSLobby");self:root("RTSMap");self:root("RTSUnits");self:root("RTSBuildings");self:root("RTSScenery")
 local inBattle=phase=="Playing"or phase=="Results"
 for name,x in self.Roots do if x and x.Parent==workspace then
  local canvas=name:match("^RTSMapBuilder_Working_")or name:match("^RTSLobbyBuilder_Working_")
  -- The old stacked slate platform/glass sea conflicts with the current coast.
  -- Retain it in Studio for recovery; exclude it from every client scene.
  self:visible(x,name~="RTSScenery"and not canvas and(name=="RTSLobby"and not inBattle or name~="RTSLobby"and phase~="Lobby"))
 end end
 -- Visibility changes never reparent a scene or remove its collision. Readiness,
 -- navigation and teleports can retain their original Workspace references.
end
function Scene:weather(phase)
 local battle=phase=="Playing"or phase=="Results"
 local root=self:root(battle and"RTSMap"or"RTSLobby")
 if root and not root:GetAttribute("RTS_LobbyPlaceholder")then self.Environment:update(root,not battle)end
end
function Scene:destroy()
 self.Connection:Disconnect();self.Environment:destroy()
 local roots={};for root in self.Visibility do roots[#roots+1]=root end
 for _,root in roots do self:visible(root,true)end
end
return Scene