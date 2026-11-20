-- Server-owned gate policy. One actor snapshot per tick keeps gates inexpensive.
local GateService={}
GateService.__index=GateService
local function alive(model)
 if not model or not model.Parent or model:GetAttribute("RTS_Garrisoned")==true then return false end
 local hum=model:FindFirstChildOfClass("Humanoid")
 if hum and hum.Health<=0 then return false end
 local health=model:GetAttribute("RTS_Health")
 return health==nil or health>0
end
function GateService.new(options)
 return setmetatable({Options=options,States=setmetatable({},{__mode="k"}),Metrics={TickMs=0,Gates=0}},GateService)
end
function GateService:reset()
 table.clear(self.States)
end
function GateService:setMode(player,gate,mode)
 local o=self.Options
 if not o.Playing() or not o.CanPlay(player) or typeof(mode)~="string" or not o.Modes[mode] then return false end
 if not gate or not gate:IsA("Model") or gate.Parent~=o.Buildings
  or gate:GetAttribute("RTS_BuildingType")~="Gatehouse"
  or gate:GetAttribute("RTS_OwnerUserId")~=player.UserId
  or gate:GetAttribute("RTS_UnderConstruction")==true or not alive(gate) then return false end
 gate:SetAttribute("RTS_GateMode",mode)
 return true
end
function GateService:step()
 local started=os.clock()
 local o=self.Options
 if not o.Playing() then return end
 local gates={}
 for _,b in o.Buildings:GetChildren()do
  if b:GetAttribute("RTS_BuildingType")=="Gatehouse"and b:GetAttribute("RTS_UnderConstruction")~=true and alive(b)then gates[#gates+1]=b end
 end
 if #gates==0 then self.Metrics.Gates=0;self.Metrics.TickMs=(os.clock()-started)*1000;return end
 local actors={}
 local function add(model,team)
  if team and team>0 and alive(model) then
   local p=o.Position(model)
   if p then actors[#actors+1]={Position=p,Team=team} end
  end
 end
 for _,unit in ipairs(o.Units:GetChildren())do add(unit,o.Team(unit))end
 -- Player avatars never operate gates. Only military actors are considered.
 local count=0
 for _,gatehouse in ipairs(gates)do
  if gatehouse:GetAttribute("RTS_BuildingType")~="Gatehouse"
   or gatehouse:GetAttribute("RTS_UnderConstruction")==true or not alive(gatehouse) then continue end
  local door=gatehouse:FindFirstChild("GateDoor",true)
  if not door then continue end
  count+=1
  local state=self.States[gatehouse]
  if not state then state={LastAllyAt=-math.huge};self.States[gatehouse]=state end
  local cf=gatehouse:GetPivot()
  local nearby,occupied=false,false
  for _,actor in ipairs(actors)do
   local p=cf:PointToObjectSpace(actor.Position)
   if math.abs(p.Y)<=10 then
    if actor.Team==o.Team(gatehouse) and p.X*p.X+p.Z*p.Z<=o.Config.AutoOpenRange^2 then nearby=true end
    if math.abs(p.X)<=door.Size.X/2+1.4 and math.abs(p.Z)<=o.Config.PassageClearance then occupied=true end
   end
  end
  if nearby then state.LastAllyAt=started end
  local mode=gatehouse:GetAttribute("RTS_GateMode")or"Auto"
  local open=mode=="Open"or(mode=="Auto"and(nearby or started-state.LastAllyAt<o.Config.CloseDelay))
  local waiting=not open and gatehouse:GetAttribute("RTS_GateOpen")==true and occupied
  open=open or waiting
  gatehouse:SetAttribute("RTS_GateOpen",open)
  gatehouse:SetAttribute("RTS_GateStatus",waiting and"Waiting for passage"or(open and"Open"or"Closed"))
  door.CanCollide=not open
  door.Transparency=1
  door:SetAttribute("RTS_GateClosed",not open)
  local modifier=door:FindFirstChildOfClass("PathfindingModifier")
  if modifier then
   modifier.Label=open and"OpenGate"or(mode=="Locked"and"LockedGate"or"AlliedGateTeam"..tostring(o.Team(gatehouse)))
  end
 end
 self.Metrics.Gates=count;self.Metrics.TickMs=(os.clock()-started)*1000
end
return GateService
