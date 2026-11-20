-- Travel portals reuse the navigator's existing physical clearance and bridge routing.
local P={};P.__index=P
local V=Vector3.new
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
function P.new(nav)return setmetatable({Nav=nav},P)end
function P:route(unit,from,to)
 if(unit:GetAttribute("RTS_GroupSize101")or 1)<2 then return end
 local n=self.Nav
 for _,deck in n.Options.GetBridges()do if deck:IsA("BasePart")and deck.Parent then
  local a,b=deck.CFrame:PointToObjectSpace(from),deck.CFrame:PointToObjectSpace(to)
  local alongX=deck.Size.X>=deck.Size.Z
  local av,bv=alongX and a.X or a.Z,alongX and b.X or b.Z
  local half=math.max(deck.Size.X,deck.Size.Z)/2
  if av*bv<0 and math.abs(av)>=half-.5 and math.abs(bv)>=half-.5 then
   local t=-av/(bv-av);local cross=from:Lerp(to,t);local q=deck.CFrame:PointToObjectSpace(cross)
   local side=alongX and q.Z or q.X
   local floor=math.abs(side)<=math.min(deck.Size.X,deck.Size.Z)/2 and n.Geometry:floor(cross)
   if floor and floor.Instance==deck then
    local route=n:bridgeRoute(unit,from,to)
    if route then unit:SetAttribute("RTS_TravelFormation101","Column");return route end
   end
  end
 end end
 local radius=n.Geometry:radius(unit);local best,cost
 for _,gate in n.Options.Buildings and n.Options.Buildings:GetChildren()or{}do
  if gate:GetAttribute("RTS_BuildingType")~="Gatehouse"or gate:GetAttribute("RTS_UnderConstruction")==true then continue end
  local door=gate:FindFirstChild("GateDoor",true);if not door or not gate.PrimaryPart then continue end
  local friendly=gate:GetAttribute("RTS_TeamId")==unit:GetAttribute("RTS_TeamId")
  if door.CanCollide and(not friendly or gate:GetAttribute("RTS_GateMode")=="Locked")then continue end
  local cf=gate.PrimaryPart.CFrame;local a,b=cf:PointToObjectSpace(from),cf:PointToObjectSpace(to)
  if a.Z*b.Z>=0 or math.abs(b.Z-a.Z)<.1 then continue end
  local x=a.X+(b.X-a.X)*(-a.Z/(b.Z-a.Z));if math.abs(x)>door.Size.X/2 then continue end
  local half=door.Size.X/2-radius-.35;if half<0 then continue end
  local large=unit:GetAttribute("RTS_CombatClass")=="Siege"
  local lateral=not large and((unit:GetAttribute("RTS_GroupSlot101")or 1)%2==0 and 1 or-1)*math.min(half*.5,1.8)or 0
  local gap=math.max(4,door.Size.Z/2+radius+2)
  local sign=a.Z<0 and-1 or 1
  local af=n.Geometry:floor(cf*V(lateral,0,sign*gap));local bf=n.Geometry:floor(cf*V(lateral,0,-sign*gap))
  if af and bf and n.Geometry:trace(unit,af.Position,bf.Position)then
   local score=flat(from,af.Position)+flat(af.Position,bf.Position)+flat(bf.Position,to)
   if not cost or score<cost then best,cost={af.Position,bf.Position,to},score end
  end
 end
 if best then unit:SetAttribute("RTS_TravelFormation101","Column")end
 return best
end
return P
