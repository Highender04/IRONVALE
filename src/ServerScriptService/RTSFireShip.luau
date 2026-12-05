-- Fire Ship (Constants Units.FireShip.FireShip): an unarmed ship that explodes on contact with an
-- enemy ship, an enemy water structure or an enemy Harbor Chain. Every enemy ship in the blast loses
-- half its current health (whatever it was), naval structures take damage, an enemy chain it reaches
-- is cut at once (RTSHarborChain.cut: gone until its owner repairs it), and the fire ship burns up. Runs inside the authoritative expansion tick (no extra loop or remote).
local F={Next=0}
local function alive(m)return m.Parent~=nil and(tonumber(m:GetAttribute("RTS_Health"))or 0)>0 end
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function enemy(o,team,m)local t=o.Team(m);return t~=nil and t>0 and t~=team end
-- Naval structures a fire ship burns: water works plus the Dockyard and Shipyard.
local function naval(d,kind)return d and(d.WaterWorks or kind=="OceanDock"or kind=="Dock")end
local function reach(d)return math.max(d.Size.X,d.Size.Z)/2 end
local function ships(o,team,at,radius)
 local list={}
 for _,e in o.Enemies(at,radius)do
  if alive(e)and enemy(o,team,e)and e:GetAttribute("RTS_TargetLayer")=="Sea"and e:GetAttribute("RTS_Garrisoned")~=true and flat(e:GetPivot().Position,at)<=radius then list[#list+1]=e end
 end
 return list
end
local function structures(o,team,at,radius)
 local list={}
 for _,b in o.Buildings:GetChildren()do
  local kind=b:GetAttribute("RTS_BuildingType");local d=o.C.Buildings[kind]
  if naval(d,kind)and alive(b)and enemy(o,team,b)and flat(b:GetPivot().Position,at)<=radius+reach(d)then list[#list+1]=b end
 end
 return list
end
-- Exactly half, so armour, perks and research do not change it (o.Damage would apply them).
function F.halve(e)
 local h=e:FindFirstChildOfClass("Humanoid")
 if h then h.Health/=2 else local hp=tonumber(e:GetAttribute("RTS_Health"))or 0;if hp>0 then e:SetAttribute("RTS_Health",hp/2)end end
 e:SetAttribute("RTS_LastDamagedAt",os.clock())
end
function F.detonate(o,unit,cfg,team,at,chain,clock)
 for _,e in ships(o,team,at,cfg.BlastRadius)do F.halve(e)end
 for _,b in structures(o,team,at,cfg.BlastRadius)do o.Damage(b,cfg.BuildingDamage,unit,"Splash")end
 if chain then chain.cut(team,at,cfg.BlastRadius,cfg.ChainRepairSeconds)end
 if o.Effect then o.Effect(at,cfg.BlastRadius,Color3.fromRGB(255,122,40),.8)end
 unit:SetAttribute("RTS_FireShipSpent",true)
 o.Damage(unit,(tonumber(unit:GetAttribute("RTS_Health"))or 0)+1000,nil,"Environment") -- burns up in its own blast
end
function F.tick(o,clock,chain)
 if clock<F.Next then return end
 F.Next=clock+.2
 for _,u in o.Units:GetChildren()do
  local d=o.C.Units[u:GetAttribute("RTS_UnitType")];local cfg=d and d.FireShip
  if cfg and alive(u)and u:GetAttribute("RTS_FireShipSpent")~=true then
   local team=o.Team(u);local at=u:GetPivot().Position
   local touched=#ships(o,team,at,cfg.TriggerRange)>0 or #structures(o,team,at,cfg.TriggerRange)>0 or(chain and chain.touching(team,at,cfg.TriggerRange))
   if touched then F.detonate(o,u,cfg,team,at,chain,clock)end
  end
 end
end
return F
