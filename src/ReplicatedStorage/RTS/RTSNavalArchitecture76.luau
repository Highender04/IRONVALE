local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Additional coastal architecture; the original Castle recipe is never modified.
local A={};local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local wood=Color3.fromRGB(142,111,75);local dark=Color3.fromRGB(79,60,42);local sand=Color3.fromRGB(213,194,147);local stone=Color3.fromRGB(153,157,146);local iron=Color3.fromRGB(73,83,85)
local function builder(parent,base)
 local function p(name,size,at,color,material,solid,rotation,shape)
  local q=Instance.new(shape=='Wedge'and'WedgePart'or'Part');q.Name=name;q.Size=size;q.CFrame=base*C(at)*(rotation or CFrame.identity)
  q.Color=color or wood;q.Material=material or Enum.Material.WoodPlanks;q.Anchored=true;q.CanTouch=false;q.CanQuery=true;q.CanCollide=solid==true
  q.TopSurface=Enum.SurfaceType.Smooth;q.BottomSurface=Enum.SurfaceType.Smooth
  if shape=='Cylinder'then q.Shape=Enum.PartType.Cylinder end
  require(script.Parent.RTSMaterials).apply(q,'Building');q.Parent=parent;return q
 end
 local function beam(name,a,b,width,color,solid)
  local center=(a+b)/2;return p(name,V(width,width,(b-a).Magnitude),center,color,Enum.Material.Wood,solid,CFrame.lookAt(center,b).Rotation)
 end
 return p,beam
end
local function barrel(p,at,scale)
 scale=scale or 1
 p('Supply barrel',V(2.5,2,2)*scale,at+V(0,1.25*scale,0),wood,Enum.Material.WoodPlanks,true,R(0,0,math.pi/2),'Cylinder')
 for _,y in {.3,2.2}do p('Barrel hoop',V(.13,2.08,2.08)*scale,at+V(0,y*scale,0),iron,Enum.Material.Metal,false,R(0,0,math.pi/2),'Cylinder')end
end
local function banner(p,beam,at,height,team)
 local tint=TC.pick(team,Color3.fromRGB(63,108,172),Color3.fromRGB(169,65,55))
 p('Signal mast',V(.25,height,.25),at+V(0,height/2,0),dark,Enum.Material.Wood,true)
 p('Team pennant',V(3,2,.09),at+V(1.5,height-1,0),tint,Enum.Material.Fabric,false)
 beam('Pennant diagonal',at+V(.7,height-.5,-.07),at+V(2.2,height-1.5,-.07),.1,sand,false)
 beam('Pennant diagonal',at+V(.7,height-1.5,-.07),at+V(2.2,height-.5,-.07),.1,sand,false)
end
function A.research(model,cf)
 local group=Instance.new('Model');group.Name='NavalChartHouse76';group.Parent=model
 local p,beam=builder(group,cf);local team=model:GetAttribute('RTS_TeamId')or 1
 p('Chart house rear',V(15,5.8,.45),V(0,3.7,5.8),wood,nil,true)
 for _,side in {-1,1}do
  p('Chart house wall',V(.45,5.8,11),V(side*7.5,3.7,.4),wood,nil,true)
  p('Porch post',V(.55,6.4,.55),V(side*7.2,4,-6.5),dark,Enum.Material.Wood,true)
  p('Canvas roof',V(8.8,.35,14.2),V(side*3.9,8,0),sand,Enum.Material.Fabric,false,R(0,0,-side*.24))
  p('Timber eave',V(.3,.4,14),V(side*7.8,7.1,0),dark,Enum.Material.Wood,false)
 end
 p('Chart table',V(7,.35,4.5),V(0,3,-1.2),dark,nil,true)
 p('Sailing chart',V(5.6,.045,3.4),V(0,3.2,-1.2),sand,Enum.Material.Fabric,false)
 for _,x in {-2.5,2.5}do for _,z in {-2.5,.2}do p('Table leg',V(.4,2.3,.4),V(x,1.8,z),dark,Enum.Material.Wood,true)end end
 -- Readable compass and model hull identify the research building at map scale.
 beam('Chart compass north',V(-2,3.25,-1.6),V(-2,3.25,-.4),.07,iron,false)
 beam('Chart compass east',V(-2.6,3.25,-1),V(-1.4,3.25,-1),.07,iron,false)
 p('Ship design model',V(1.8,.35,3.2),V(1.1,3.4,-1.3),wood,nil,false)
 p('Model ship mast',V(.09,1.4,.09),V(1.1,4.1,-1.1),dark,Enum.Material.Wood,false)
 p('Model ship sail',V(.8,.8,.045),V(1.5,4.2,-1.1),sand,Enum.Material.Fabric,false)
 barrel(p,V(5,.8,3),.75);p('Stored rigging crate',V(2.4,2,2.4),V(-5,1.8,3),wood,nil,true)
 for _,side in {-1,1}do beam('Anchor stock',V(side*5-1,5,-6.7),V(side*5+1,5,-6.7),.18,iron,false)end
 banner(p,beam,V(6.5,7,4.8),3.2,team)
end
function A.pirateBase(team)
 local m=Instance.new('Model');m.Name='Pirate Stronghold'
 local p,beam=builder(m,CFrame.identity)
 local floor=p('Courtyard',V(30,1.2,28),V(0,.6,0),stone,Enum.Material.Cobblestone,true);m.PrimaryPart=floor
 -- A salvaged captain's hall and timber palisade share the Castle's 30 x 28 footprint.
 p('Captains hall',V(13,8.5,10),V(0,5.45,4),wood,nil,true)
 p('Weathered stone footing',V(14,1.5,11),V(0,1.9,4),stone,Enum.Material.Limestone,true)
 for _,side in {-1,1}do
  p('Patched hall roof',V(8.2,.5,12),V(side*3.55,11,4),sand,Enum.Material.Fabric,false,R(0,0,-side*.30))
  p('Hall beam',V(.65,8.4,.65),V(side*5.9,5.4,-.85),dark,Enum.Material.Wood,true)
 end
 p('Captains doorway',V(3.2,5,.2),V(0,3.7,-1.1),dark,nil,false)
 for _,x in {-4.4,4.4}do p('Shuttered window',V(1.7,2,.16),V(x,6,-1.12),dark,nil,false)end
 for _,side in {-1,1}do
  for z=-10,10,2.5 do
   p('Side palisade',V(1.1,6+(z%3)*.18,2.2),V(side*13.7,4.2,z),wood,Enum.Material.Wood,true)
  end
  if side==-1 then for x=-12,12,3 do if math.abs(x)>4.5 then p('Gate palisade',V(2.5,6,1),V(x,4.2,-12.7),wood,Enum.Material.Wood,true)end end end
  local x=side*10.2
  for _,z in {6,10}do p('Lookout post',V(.65,12,.65),V(x,7.1,z),dark,Enum.Material.Wood,true)end
  p('Lookout deck',V(6,.6,6),V(x,10,8),wood,nil,true)
  p('Lookout shelter',V(7,.4,7),V(x,13.2,8),sand,Enum.Material.Fabric,false,R(0,0,side*.1))
  beam('Lookout rope rail',V(x-side*2.6,11.6,5.2),V(x-side*2.6,11.6,10.8),.15,sand,false)
 end
 for x=-12,12,3 do p('Rear palisade',V(2.5,6,1),V(x,4.2,12.5),wood,Enum.Material.Wood,true)end
 for _,x in {-4.2,4.2}do p('Gate post',V(1,7.5,1.2),V(x,4.95,-12.6),dark,Enum.Material.Wood,true)end
 p('Open gateway lintel',V(9.4,1,1.4),V(0,8.4,-12.6),dark,Enum.Material.Wood,true)
 p('Salvaged bow crest',V(3.8,2.2,1),V(0,9.5,-12.4),wood,nil,false,nil,'Wedge')
 for _,x in {-9,9}do
  p('Coastal cannon carriage',V(2.5,.8,3),V(x,2,-7.5),dark,nil,true)
  p('Coastal cannon',V(1,1,4),V(x,2.8,-8.2),iron,Enum.Material.Metal,false)
 end
 barrel(p,V(-7,1.2,1),.85);barrel(p,V(7,1.2,1),.8)
 banner(p,beam,V(-10,13,8),6,team)
 m:SetAttribute('RTS_CastleStyle76','Pirate');m:SetAttribute('RTS_DisplayName76','Pirate Stronghold')
 return m
end
-- Runtime equivalent of the Workshop's island/deck water-volume clipping.
-- Only authored pirate walk surfaces participate; ordinary maps keep their volumes.
local pirateFloors76=setmetatable({},{__mode='k'})
function A.clipWaterNavigation(map,water,nav)
 local record=pirateFloors76[map]
 if not record then
  local floors={}
  for _,p in map:GetDescendants()do if p:IsA('BasePart')and p:GetAttribute('RTS_WalkSurface')==true then
   local at=p
   while at and at~=map do
    if at:GetAttribute('RTS_PirateAsset75')then floors[#floors+1]=p;break end
    at=at.Parent
   end
  end end
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=floors;ray.RespectCanCollide=true
  record={Ray=ray,Count=#floors};pirateFloors76[map]=record
 end
 if record.Count==0 then return end
 local surface=water.Position.Y+water.Size.Y/2
 local hit=workspace:Raycast(Vector3.new(nav.Position.X,surface+120,nav.Position.Z),Vector3.new(0,-120,0),record.Ray)
 local bottom,top=nav.Position.Y-nav.Size.Y/2,nav.Position.Y+nav.Size.Y/2
 if hit and hit.Normal.Y>.65 and hit.Position.Y>surface+.1 and hit.Position.Y<top+.2 then
  local ceiling=math.max(bottom+.05,hit.Position.Y-.12)
  nav.Size=Vector3.new(nav.Size.X,ceiling-bottom,nav.Size.Z)
  nav.CFrame=CFrame.new(nav.Position.X,(bottom+ceiling)/2,nav.Position.Z)*nav.CFrame.Rotation
 end
end

return A
