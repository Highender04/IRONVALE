-- Opening guide, presentation only: finds the world object a guide step is about and floats a
-- bouncing marker over it. Reads public replicated state; never sends anything to the server.
local Beacon={}
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Theme=require(script.Parent.RTSInterfaceTheme90)
local Guide=require(script.Parent.RTSOpeningGuide)
local Ground=require(script.Parent.RTSOpeningGround160)

local function mine(o,player)return o:GetAttribute("RTS_OwnerUserId")==player.UserId and(o:GetAttribute("RTS_Health")or 1)>0 end
local function pos(o)if o:IsA("Model")then return o:GetPivot().Position end;return o.Position end
local function castle(player)
 local map=workspace:FindFirstChild("RTSMap");local static=map and map:FindFirstChild("Static")
 for _,o in(static or map)and(static or map):GetChildren()or{}do
  if o:IsA("Model")and o:GetAttribute("RTS_BuildingType")=="Castle"and mine(o,player)then return o end
 end
end
local function building(player,kind,site)
 local f=workspace:FindFirstChild("RTSBuildings")
 for _,b in f and f:GetChildren()or{}do
  if b:GetAttribute("RTS_BuildingType")==kind and mine(b,player)and(b:GetAttribute("RTS_UnderConstruction")==true)==(site==true)then return b end
 end
end
local function unit(player,test)
 local f=workspace:FindFirstChild("RTSUnits")
 for _,u in f and f:GetChildren()or{}do if mine(u,player)and not u:GetAttribute("RTS_Garrisoned")and test(u:GetAttribute("RTS_UnitType"))then return u end end
end
-- Nearest Farm plot to the player's Castle with no Farm standing on it.
local function freePlot(player)
 local map=workspace:FindFirstChild("RTSMap");local plots=map and map:FindFirstChild("FarmSpots");local home=castle(player)
 if not plots or not home then return nil end
 local farms={};local f=workspace:FindFirstChild("RTSBuildings")
 for _,b in f and f:GetChildren()or{}do if b:GetAttribute("RTS_BuildingType")=="Farm"then farms[#farms+1]=pos(b)end end
 local best,bestD
 for _,p in plots:GetChildren()do if p:IsA("BasePart")then
  local taken=false;for _,at in farms do if(at-p.Position).Magnitude<math.max(p.Size.X,p.Size.Z)*.6 then taken=true;break end end
  local d=(p.Position-pos(home)).Magnitude
  if not taken and(not bestD or d<bestD)then best,bestD=p,d end
 end end
 return best
end

-- Returns the object a guide action points at, and a two-word caption for the marker.
function Beacon.target(action,player)
 if typeof(action)~="string"then return nil end
 local verb,kind=action:match("^Guide:(%a+):?(%a*)$")
 if verb=="Train"then
  local where=kind~="Builder"and building(player,"Barracks")or castle(player)
  return where,kind=="Builder"and"Train a Builder"or"Recruit here"
 elseif verb=="Build"then
  if kind=="Farm"then return freePlot(player)or unit(player,function(t)return t=="Builder"end),"Build a Farm"end
  return unit(player,function(t)return t=="Builder"end),"Your Builder"
 elseif verb=="Site"then return building(player,kind,true),"Under construction"
 elseif verb=="Pass"then return Ground.field(workspace:FindFirstChild("RTSMap")),"Hold the pass"
 elseif verb=="Army"then return unit(player,Guide.isCombat),"Your army"
 elseif verb=="Research"then return building(player,"Blacksmith"),"Research"
 elseif verb=="Perks"then return unit(player,function(t)return t=="King"end),"Your King"
 elseif verb=="Boats"then
  local map=workspace:FindFirstChild("RTSMap")
  if Beacon.WaterMap~=map then -- scan once per map; the beacon refreshes several times a second
   Beacon.WaterMap,Beacon.Water=map,nil
   local home=castle(player);local best
   for _,o in map and map:GetDescendants()or{}do if o:IsA("BasePart")and o:GetAttribute("RTS_MapObjectType")=="Water"then
    local d=home and(o.Position-pos(home)).Magnitude or 0
    if not best or d<best then best,Beacon.Water=d,o end
   end end
  end
  if Beacon.Water and Beacon.Water.Parent then return Beacon.Water,"Boats sail here"end
 end
end

-- Icon-sheet kind for a guide action (the objective card's picture).
function Beacon.icon(action)
 local verb,kind=tostring(action):match("^Guide:(%a+):?(%a*)$")
 if verb=="Train"then return kind=="Builder"and"House"or"Army"end
 if verb=="Build"or verb=="Site"then return kind=="Farm"and"Wheat"or kind=="Blacksmith"and"Book"or"Castle"end
 return({Pass="Flag",Army="Sword",Research="Book",Perks="Crown",Boats="Anchor"})[verb]or"Star"
end

local gui,arrow,caption,current,lift
local function ensure()
 if gui and gui.Parent then return end
 gui=Instance.new("BillboardGui");gui.Name="RTSGuideBeacon";gui.AlwaysOnTop=true;gui.LightInfluence=0
 gui.Size=UDim2.fromOffset(160,92);gui.StudsOffsetWorldSpace=Vector3.new(0,14,0);gui.ResetOnSpawn=false
 caption=Instance.new("TextLabel");caption.Name="Caption";caption.BackgroundTransparency=1;caption.Size=UDim2.new(1,0,0,26)
 caption.Font=Theme.Heading;caption.TextSize=18;caption.TextColor3=Theme.C.Gold;caption.TextStrokeColor3=Theme.C.Edge;caption.TextStrokeTransparency=0;caption.Parent=gui
 arrow=Instance.new("TextLabel");arrow.Name="Arrow";arrow.BackgroundTransparency=1;arrow.Position=UDim2.fromOffset(0,24);arrow.Size=UDim2.new(1,0,0,60)
 arrow.Font=Enum.Font.BuilderSansBold;arrow.Text="▼";arrow.TextSize=54;arrow.TextColor3=Theme.C.Gold;arrow.TextStrokeColor3=Theme.C.Edge;arrow.TextStrokeTransparency=0;arrow.Parent=gui
 gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
end
RunService.RenderStepped:Connect(function()
 if not(gui and gui.Enabled and arrow)then return end
 local t=os.clock()
 arrow.Position=UDim2.fromOffset(0,24+math.abs(math.sin(t*3))*-12+12)
end)
-- Point the marker at target (nil hides it).
function Beacon.show(target,text)
 ensure()
 if not target or not target.Parent then gui.Enabled=false;gui.Adornee=nil;current=nil;return end
 current=target
 gui.Adornee=target:IsA("Model")and(target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart",true))or target
 -- float just above the object's top, whatever part it is anchored to
 local cf,size
 if target:IsA("Model")then cf,size=target:GetBoundingBox()else cf,size=target.CFrame,target.Size end
 lift=gui.Adornee and(cf.Position.Y+size.Y/2-gui.Adornee.Position.Y+2)or 0
 gui.StudsOffsetWorldSpace=Vector3.new(0,lift,0)
 caption.Text=text or"";gui.Enabled=gui.Adornee~=nil
end
function Beacon.hide()if gui then gui.Enabled=false;gui.Adornee=nil;current=nil end end
return Beacon
