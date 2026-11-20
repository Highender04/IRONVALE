-- Team-specific walls: allies pass through; hostile walls and ordinary buildings stay solid.
local Physics=game:GetService("PhysicsService")
local Walls=require(game.ReplicatedStorage.RTS.RTSWallRules108)
local Collision={}
local installed=false
local avatarWater="RTSAvatarWater161"
local bound=setmetatable({},{__mode="k"})
-- Up to six teams (Swiftplay free-for-all). 27 groups in total, under Roblox's limit of 32.
local TEAMS=6
local function teamOk(team)return typeof(team)=="number"and team>=1 and team<=TEAMS and team%1==0 end
function Collision.unitGroup(team)return teamOk(team)and("RTSUnits"..team)or"RTSUnits"end
function Collision.buildingGroup(model)
 local team=model:GetAttribute("RTS_TeamId")
 return teamOk(team)and((Walls.isWall(model:GetAttribute("RTS_BuildingType"))and"RTSWall"or"RTSBuilding")..team)or"Default"
end
function Collision.install()
 if installed then return end
 installed=true
 local units={"RTSUnits"}
 local names={"RTSUnits","RTSAvatar0"}
 for team=1,TEAMS do
  units[#units+1]="RTSUnits"..team
  for _,prefix in {"RTSUnits","RTSAvatar","RTSBuilding","RTSWall"}do names[#names+1]=prefix..team end
 end
 for _,name in names do pcall(Physics.RegisterCollisionGroup,Physics,name)end
 pcall(Physics.RegisterCollisionGroup, Physics, avatarWater)
 for _,group in Physics:GetRegisteredCollisionGroups() do
  Physics:CollisionGroupSetCollidable(avatarWater, group.name, false)
 end
 for team=0,TEAMS do
  Physics:CollisionGroupSetCollidable(avatarWater, "RTSAvatar"..team, true)
 end
 for _,a in units do
  for _,b in units do Physics:CollisionGroupSetCollidable(a,b,false)end
  for other=0,TEAMS do Physics:CollisionGroupSetCollidable(a,"RTSAvatar"..other,false)end
 end
 for team=1,TEAMS do
  for other=1,TEAMS do
   Physics:CollisionGroupSetCollidable("RTSUnits"..team,"RTSWall"..other,team~=other)
   Physics:CollisionGroupSetCollidable("RTSUnits"..team,"RTSBuilding"..other,true)
   Physics:CollisionGroupSetCollidable("RTSAvatar"..team,"RTSWall"..other,team~=other)
   Physics:CollisionGroupSetCollidable("RTSAvatar"..team,"RTSBuilding"..other,team~=other)
  end
  for other=0,TEAMS do Physics:CollisionGroupSetCollidable("RTSAvatar"..team,"RTSAvatar"..other,false)end
 end
end
local function bind(model,apply,signals)
 for _,p in model:GetDescendants()do apply(p)end
 if bound[model]then return end
 bound[model]=true
 local connections={model.DescendantAdded:Connect(apply)}
 for _,signal in signals or{}do connections[#connections+1]=signal:Connect(function()for _,p in model:GetDescendants()do apply(p)end end)end
 model.Destroying:Once(function()for _,c in connections do c:Disconnect()end;bound[model]=nil end)
end
function Collision.unit(model)
 local function apply(p)if p:IsA("BasePart")then p.CollisionGroup=Collision.unitGroup(model:GetAttribute("RTS_TeamId"))end end
 bind(model,apply,{model:GetAttributeChangedSignal("RTS_TeamId")})
end
function Collision.building(model)
 local function apply(p)
  if not p:IsA("BasePart")then return end
  p.CollisionGroup=Collision.buildingGroup(model)
  if Walls.isWall(model:GetAttribute("RTS_BuildingType"))and p.CanCollide then
   local mod=p:FindFirstChildOfClass("PathfindingModifier")or Instance.new("PathfindingModifier",p)
   mod.Label="AlliedWallTeam"..tostring(model:GetAttribute("RTS_TeamId")or 0);mod.PassThrough=true
  end
 end
 bind(model,apply,{model:GetAttributeChangedSignal("RTS_TeamId"),model:GetAttributeChangedSignal("RTS_BuildingType")})
end
function Collision.character(player,character)
 local function apply(p)
  if p:IsA("BasePart")then local team=player:GetAttribute("RTS_TeamId");p.CollisionGroup=teamOk(team)and("RTSAvatar"..team)or"RTSAvatar0"end
 end
 bind(character,apply,{player:GetAttributeChangedSignal("RTS_TeamId")})
end
return Collision
