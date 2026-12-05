-- Client-only chains drawn from a chain holder (Harbor Chain Post or Chain Buoy) to RTS_ChainTo and
-- RTS_ChainTo2 (set by RTSHarborChain, already at the far holder's anchor height).
-- An active chain must read at any zoom: heavy iron links, red-white warning buoys along the span
-- and a lit lantern in team colour on linked posts (RTS_ChainLinked; buoys carry none). A lowered chain draws nothing.
-- Look only: nothing collides, takes queries or casts shadows.
local A={}
local IRON=Color3.fromRGB(46,46,52)
local Teams=require(script.Parent.RTSTeamColors)
local function part(parent,name,size,cf,color,material,transparency)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.Metal;p.Transparency=transparency or 0;p.Parent=parent
 return p
end
local function teamColor(model)
 local team=model:GetAttribute("RTS_TeamId")
 return Teams.valid(team)and Teams.brickColor(team).Color or Color3.fromRGB(200,170,90)
end
-- Lantern on a linked post, so both ends of a chain show it is closed.
local function lantern(model,on)
 local old=model:FindFirstChild("HarborChainLantern")
 if not on then if old then old:Destroy()end return end
 if old then return end
 local f=Instance.new("Folder");f.Name="HarborChainLantern"
 local top=model:GetPivot().Position+Vector3.new(0,(model:GetExtentsSize().Y or 8)/2+1.2,0)
 local glass=part(f,"Lamp",Vector3.new(1.4,1.6,1.4),CFrame.new(top),teamColor(model),Enum.Material.Neon,.1)
 local light=Instance.new("PointLight");light.Color=glass.Color;light.Range=14;light.Brightness=1.4;light.Parent=glass
 part(f,"Cap",Vector3.new(1.8,.4,1.8),CFrame.new(top+Vector3.new(0,1,0)),IRON)
 f.Parent=model
end
local function draw(model,name,to)
 local folder=model:FindFirstChild(name)
 if typeof(to)~="Vector3"then if folder then folder:Destroy()end return end
 if folder and folder:GetAttribute("To")==to then return end
 if folder then folder:Destroy()end
 folder=Instance.new("Folder");folder.Name=name;folder:SetAttribute("To",to)
 local buoy=model:GetAttribute("RTS_BuildingType")=="ChainBuoy"
 A.links(folder,model:GetPivot().Position+Vector3.new(0,buoy and .8 or 1.5,0),to)
 folder.Parent=model
end
-- The chain itself, from one anchor to the other. A placement preview passes a tint: see-through, no shadow.
function A.links(folder,from,target,tint)
 local function piece(name,size,cf,color)
  part(folder,name,size,cf,tint or color,tint and Enum.Material.ForceField or(name=="ChainLink"and Enum.Material.Metal or Enum.Material.SmoothPlastic),tint and .35 or 0)
 end
 local length=(target-from).Magnitude
 local count=math.clamp(math.floor(length/1.8),2,80)
 local sag=math.min(2.5,length*.05)
 local points={}
 for i=0,count do
  local t=i/count
  points[i]=from:Lerp(target,t)-Vector3.new(0,math.sin(math.pi*t)*sag,0)
  if i>0 then
   local a,b=points[i-1],points[i]
   -- Alternate flat and upright links, like a real chain.
   local size=i%2==0 and Vector3.new(.6,1.4,(b-a).Magnitude+.35)or Vector3.new(1.4,.6,(b-a).Magnitude+.35)
   piece("ChainLink",size,CFrame.lookAt((a+b)/2,b),IRON)
  end
 end
 -- Warning buoys about every 14 studs: red-white so the blockade reads as a barrier, not decoration.
 local buoys=math.max(1,math.floor(length/14))
 for k=1,buoys do
  local p=points[math.clamp(math.floor(count*k/(buoys+1)+.5),0,count)]
  piece("Buoy",Vector3.new(1.6,1.6,1.6),CFrame.new(p),Color3.fromRGB(196,40,40))
  piece("BuoyBand",Vector3.new(1.7,.45,1.7),CFrame.new(p),Color3.fromRGB(240,236,226))
 end
end
function A.update(model)
 lantern(model,model:GetAttribute("RTS_ChainLinked")==true and model:GetAttribute("RTS_BuildingType")~="ChainBuoy")
 draw(model,"HarborChainLinks",model:GetAttribute("RTS_ChainTo"))
 draw(model,"HarborChainLinks2",model:GetAttribute("RTS_ChainTo2"))
end
return A
