-- Pass 189: tags every unit/building/castle in the server simulation with its owner's equipped cosmetic skin.
-- The tag (RTS_Skin189) rides the normal world stream to all clients; RTSSkinsClient189 renders it.
local Players=game:GetService("Players")
local Cos=require(game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("RTSCosmetics189"))
local function skinFor(model)
 local owner=model:GetAttribute("RTS_OwnerUserId");local p=owner and Players:GetPlayerByUserId(owner)
 if not p then return nil end
 local kind=model:GetAttribute("RTS_ObjectType")
 local isUnit=kind=="Unit"
 local isBuilding=kind=="Building"or model:GetAttribute("RTS_BuildingType")~=nil
 if not isUnit and not isBuilding then return nil end
 -- per-type pick from the skin selector (RTS_SkinTypes190), else the equipped set when it re-models this type
 local target=isUnit and"Units"or"Buildings"
 local typeName=isUnit and model:GetAttribute("RTS_UnitType")or model:GetAttribute("RTS_BuildingType")
 local picks=Cos.decodeTypes(p:GetAttribute("RTS_SkinTypes190"))
 local id=typeName and picks[target..":"..typeName]
 if not id then
  id=p:GetAttribute(isUnit and"RTS_SkinUnits189"or"RTS_SkinBuildings189")
  if typeName and table.find(Cos.Kinds[target],typeName)and not Cos.covers(Cos.ById[id],typeName)then id=nil end
 end
 local skin=id and Cos.ById[id]
 if not skin or skin.Default then return nil end
 return id
end
local function tag(model)
 if not model:IsA("Model")then return end
 task.spawn(function()
  -- owner/type attributes can arrive a moment after the model is parented: retry briefly
  for attempt=1,10 do
   if not model.Parent then return end
   if model:GetAttribute("RTS_OwnerUserId")~=nil and model:GetAttribute("RTS_ObjectType")~=nil then break end
   task.wait(.3)
  end
  if not model.Parent then return end
  local id=skinFor(model)
  if model:GetAttribute("RTS_Skin189")~=id then model:SetAttribute("RTS_Skin189",id)end
 end)
end
local watched={}
local function watch(folder)
 if watched[folder]then return end;watched[folder]=true
 for _,m in folder:GetChildren()do tag(m)end
 folder.ChildAdded:Connect(tag)
end
local function scan()
 local space=workspace:FindFirstChild("RTSServerSimulation")
 if space then for _,f in space:GetChildren()do if f:IsA("Folder")then watch(f)end end end
 -- castles live on the map
 local map=workspace:FindFirstChild("RTSMap")
 if map then for _,d in map:GetDescendants()do if d:IsA("Model")and d:GetAttribute("RTS_BuildingType")=="Castle"then tag(d)end end end
end
while true do pcall(scan);task.wait(2)end
