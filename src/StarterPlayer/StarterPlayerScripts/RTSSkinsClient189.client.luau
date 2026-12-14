-- Pass 189 (client): renders cosmetic skins on battlefield units and buildings (tag RTS_Skin189 from the server stream).
local Players=game:GetService("Players")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local View=require(RTS:WaitForChild("RTSSkinView189"))
local player=Players.LocalPlayer
local function particlesOn()
 return player:GetAttribute("RTS_ReducedMotion")~=true and(player:GetAttribute("RTS_Quality")or"High")~="Low"
end
local function visit(m)
 if not m:IsA("Model")then return end
 local want=m:GetAttribute("RTS_Skin189")
 if not want and m:GetAttribute("RTS_BuildingType")=="Castle"then want="DefaultBuildings"end -- every castle gets the Blender keep
 local have=m:GetAttribute("Skin189_Applied")
 if want and want==have then View.maintain(m)end
 if want~=have then
  if want then View.apply(m,want,particlesOn())else View.clear(m)end
 elseif have then View.follow(m)end
end
local function sweep()
 for _,name in ipairs({"RTSUnits","RTSBuildings","RTSCastles"})do
  local f=workspace:FindFirstChild(name)
  if f then for _,m in f:GetChildren()do visit(m)end end
 end
 local map=workspace:FindFirstChild("RTSMap")
 if map then
  local s=map:FindFirstChild("Static")
  if s then for _,m in s:GetChildren()do if m:GetAttribute("RTS_BuildingType")=="Castle"or m:GetAttribute("RTS_Skin189")then visit(m)end end end
 end
end
while true do pcall(sweep);task.wait(.5)end
