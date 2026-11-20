-- Scenic terrain for the linked 3v3 maps. The client owns every part built here.
local Landscape = {}
local Profiles=require(script.Parent.RTSLandscapeProfiles158)
local V, C = Vector3.new, CFrame.new
local makeInstance=Instance.new
local rgb = Color3.fromRGB
local NEAR = 1250
local FAR = 3200
local profiles = {
 Coast = {land=rgb(164,149,112), rock=rgb(119,124,113), far=rgb(157,158,137), material=Enum.Material.Sand, tidal=true},
 Vale = {land=rgb(99,124,77), rock=rgb(101,115,94), far=rgb(145,159,128), material=Enum.Material.Grass},
 Quarry = {land=rgb(120,98,83), rock=rgb(100,91,81), far=rgb(151,140,126), material=Enum.Material.Ground},
 Glacier = {land=rgb(200,217,224), rock=rgb(140,162,179), far=rgb(194,209,219), material=Enum.Material.Snow},
}

local function localBounds(frame, part)
 local cf = frame:ToObjectSpace(part.CFrame)
 local size = part.Size*.5
 local x = math.abs(cf.RightVector.X)*size.X+math.abs(cf.UpVector.X)*size.Y+math.abs(cf.LookVector.X)*size.Z
 local z = math.abs(cf.RightVector.Z)*size.X+math.abs(cf.UpVector.Z)*size.Y+math.abs(cf.LookVector.Z)*size.Z
 local y = math.abs(cf.RightVector.Y)*size.X+math.abs(cf.UpVector.Y)*size.Y+math.abs(cf.LookVector.Y)*size.Z
 return {cf.X-x,cf.X+x,cf.Z-z,cf.Z+z},cf.Y+y
end

local function band(data,z0,z1,left,right)
 if z1-z0>.04 then
  table.insert(data.Bands,{z0,z1,left,right})
 end
end

local function extend(data,z,left,right,direction)
 -- Continue the tidal channel past the last authored water tile. Slow turns
 -- and wider banks keep the strait connected all the way to the horizon.
 local center, half = (left+right)/2, (right-left)/2
 local lastZ = z
 local lastLeft,lastRight=left,right
 for index=1,17 do
  local nextZ = z+index*44*direction
  local shift = math.sin(index*.29)*22*direction
  local widen = math.min(38,index*2.2)
  local nextLeft,nextRight=center+shift-half-widen,center+shift+half+widen
  local pieces=index<=9 and 3 or 1
  for slice=1,pieces do
   local t=(slice-.5)/pieces
   local a,b=lastZ+(nextZ-lastZ)*(slice-1)/pieces,lastZ+(nextZ-lastZ)*slice/pieces
   band(data,math.min(a,b),math.max(a,b),lastLeft+(nextLeft-lastLeft)*t,lastRight+(nextRight-lastRight)*t)
  end
  lastZ = nextZ
  lastLeft,lastRight=nextLeft,nextRight
 end
 band(data,math.min(lastZ,direction*FAR),math.max(lastZ,direction*FAR),lastLeft,lastRight)
end

function Landscape.configure(root, frame, previewTheme)
 local theme = profiles[root:GetAttribute("RTS_HorizonLandscape154") or previewTheme]
 if root:GetAttribute("RTS_LandscapeProfile158") or not theme then return Profiles.configure(root,frame,localBounds) end
 local data = {Theme=theme,Bands={},Surface=0,Frame=frame}
 local tiles=root:FindFirstChild("TerrainTiles")
 if not tiles then return nil end
 local floors, waters, cuts = {}, {}, {}
 local waterPart, waterTop
 for _,part in tiles:GetChildren() do
  if part:IsA("BasePart") then
   if part:GetAttribute("RTS_MapObjectType")=="Water" and theme.tidal then
    local rect,top=localBounds(frame,part)
    table.insert(waters,rect)
    table.insert(cuts,math.round(rect[3]*1000)/1000)
    table.insert(cuts,math.round(rect[4]*1000)/1000)
    waterPart,waterTop=part,top
   elseif part:GetAttribute("RTS_WalkSurface")==true and part.CFrame.UpVector.Y>.99 then
    local _,top=localBounds(frame,part)
    local key=math.round(top*10)/10
    floors[key]=(floors[key] or 0)+part.Size.X*part.Size.Z
   end
  end
 end
 local weight=0
 for height,area in pairs(floors) do
  if area>weight then weight,data.Surface=area,height end
 end
 if weight==0 and not previewTheme then return nil end
 if not theme.tidal then return data end
 if not waterPart then return nil end
 data.WaterTop=waterTop
 data.WaterColor=waterPart.Color
 table.sort(cuts)
 for index=2,#cuts do
  local low,high=cuts[index-1],cuts[index]
  if high-low<.04 then continue end
  local mid=(low+high)/2
  local left,right=math.huge,-math.huge
  for _,rect in waters do
   if mid>rect[3] and mid<rect[4] then
    left=math.min(left,rect[1]);right=math.max(right,rect[2])
   end
  end
  if right>left then band(data,low,high,left,right) end
 end
 local first,last=data.Bands[1],data.Bands[#data.Bands]
 if not first or not last then return nil end
 extend(data,first[1],first[3],first[4],-1)
 extend(data,last[2],last[3],last[4],1)
 return data
end

local function safe(part)
 part.Anchored=true
 part.CanCollide=false
 part.CanTouch=false
 part.CanQuery=false
 part.CastShadow=false
 part:SetAttribute("RTS_DecorativeOnly140",true)
end

local function surface(root,data,name,x0,x1,z0,z1,top,color,material)
 local width,depth=x1-x0,z1-z0
 if width<.04 or depth<.04 then return end
 -- Give the renderer real world-space bounds. Huge offset meshes cull against their
 -- one-stud host and expose the old water plane at the corners of the RTS camera.
 local columns,rows=math.ceil(width/1600),math.ceil(depth/1600)
 local tileWidth,tileDepth=width/columns,depth/rows
 for col=1,columns do for row=1,rows do
  local part=makeInstance("Part")
  part.Name=name
  part.Color=color
  part.Material=material
  part.TopSurface=Enum.SurfaceType.Smooth
  part.BottomSurface=Enum.SurfaceType.Smooth
  part.Size=V(tileWidth,.32,tileDepth)
  part.CFrame=data.Frame*C(x0+(col-.5)*tileWidth,top-.16,z0+(row-.5)*tileDepth)
  safe(part)
  part.Parent=root
 end end
end

local function hills(root,spec,data,art)
 local cliff=art and art:FindFirstChild("DistantCliff")
 if not cliff or not cliff:IsA("BasePart") then return end
 -- Low ridges sit on the land beyond the playable rectangle. Keep the strait's
 -- north and south approaches open, and give each biome its own silhouettes.
 local theme=data.Theme
 local halfX,halfZ=spec.Width/2,spec.Depth/2
 local placements={
  {-halfX-98,-halfZ-65,150,104,30,-19},
  {-halfX-123,75,160,135,38,31},
  {-halfX-174,halfZ+108,206,160,45,12},
  {halfX+102,-halfZ-113,177,132,33,15},
  {halfX+114,69,154,140,35,-27},
  {halfX+168,halfZ+109,195,147,40,39},
 }
 if not theme.tidal then
  table.insert(placements,{-97,-halfZ-109,222,123,40,-7})
  table.insert(placements,{159,halfZ+105,214,112,35,24})
  table.insert(placements,{268,-halfZ-168,249,142,48,33})
 end
 table.insert(placements,{-halfX-107,-halfZ-10,215,141,17,32,true})
 table.insert(placements,{halfX+125,-halfZ-7,223,154,20,-31,true})
 table.insert(placements,{-halfX-201,halfZ+191,297,179,22,-14,true})
 table.insert(placements,{halfX+204,halfZ+208,283,156,23,16,true})
 if not theme.tidal then
  table.insert(placements,{84,halfZ+130,283,141,19,-14,true})
  table.insert(placements,{-209,-halfZ-128,265,163,19,17,true})
 end
 local function crossesWaterway(x,z,w,d,yaw)
  if not data.Exits then return false end
  local a=math.rad(yaw)
  local c,s=math.abs(math.cos(a)),math.abs(math.sin(a))
  local rx,rz=(c*w+s*d)/2,(s*w+c*d)/2
  for side,spans in ipairs(data.Exits) do
   local outside=(side==1 and x-rx<=-halfX) or (side==2 and x+rx>=halfX)
    or (side==3 and z-rz<=-halfZ) or (side==4 and z+rz>=halfZ)
   if outside then
    local lo,hi=z-rz,z+rz
    if side>2 then lo,hi=x-rx,x+rx end
    for _,span in ipairs(spans) do
     if hi>span[1] and lo<span[2] then return true end
    end
   end
  end
  return false
 end
 for index,record in ipairs(placements) do
  local x,z,w,d,h,yaw,low=table.unpack(record)
  if crossesWaterway(x,z,w,d,yaw) then continue end
  local variants=art:FindFirstChild("RockVariants189");variants=variants and variants:GetChildren()
  local p=(variants and #variants>0 and variants[index%#variants+1]or cliff):Clone() -- pass189 low-poly rock variants
  p.Name="Outer ridge "..index
  p.Size=V(w,d,h)
  p.Material=low and theme.material or Enum.Material.SmoothPlastic
  p.Color=theme.rock:Lerp(theme.land,low and .86 or (index%3==0 and .38 or .25))
  p.CFrame=data.Frame*C(x,data.Surface+h*.36-.5,z)
   * CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(-math.pi/2,0,0)
  safe(p)
  p.Parent=root
 end
end

local function continuousGround(root,spec,data)
 -- A centred, large render bound remains on screen even when an off-centre terrain
 -- tile falls outside the renderer's transparent terrain envelope.
 local water=data.Ocean or data.Theme.tidal
 local layoutFloor=spec.Ground and -spec.Ground.Size.Y or -6
 local grade=math.min(layoutFloor-.8,(data.WaterTop or 0)-1)
 local p=makeInstance("Part")
 p.Name=water and "Unbroken sea underlay"or"Unbroken countryside underlay"
 p.Size=V(2048,.32,2048);p.CFrame=data.Frame*C(0,grade-.16,0)
 p.Color=water and (data.WaterColor or spec.Color)or data.Theme.land
 p.Material=water and Enum.Material.SmoothPlastic or data.Theme.material
 local mesh=makeInstance("BlockMesh");mesh.Scale=V(3.15,1,3.15);mesh.Parent=p
 safe(p)
 p.Parent=root
end

function Landscape.build(parent,spec,art)
 local data=spec.Landscape
 local theme=data.Theme
 local root=Instance.new("Folder")
 root.Name="ConnectedLandscape154"
 if not spec.PreviewExtent then continuousGround(root,spec,data)end
 if data.Exterior then
  Profiles.build(root,spec,art,surface,safe)
  if not data.Ocean then hills(root,spec,data,art) end
  root.Parent=parent
  return root
 end
 local top=data.Surface-.22
 local extent=spec.PreviewExtent or NEAR
 if theme.tidal then
  for _,slice in ipairs(data.Bands) do
   local z0,z1,left,right=table.unpack(slice)
   local lo,hi=math.max(-extent,z0),math.min(extent,z1)
   surface(root,data,"West coastal land",-extent,left,lo,hi,top,theme.land,theme.material)
   surface(root,data,"East coastal land",right,extent,lo,hi,top,theme.land,theme.material)
   surface(root,data,"Strait water",left,right,lo,hi,data.WaterTop-.055,data.WaterColor,Enum.Material.SmoothPlastic)
   if not spec.PreviewExtent and (z0<-NEAR or z1>NEAR) then
    local edgeLo,edgeHi=z0<-NEAR and z0 or NEAR,z0<-NEAR and -NEAR or z1
    surface(root,data,"Distant west coast",-FAR,left,edgeLo,edgeHi,top,theme.far,Enum.Material.SmoothPlastic)
    surface(root,data,"Distant east coast",right,FAR,edgeLo,edgeHi,top,theme.far,Enum.Material.SmoothPlastic)
    surface(root,data,"Distant strait",left,right,edgeLo,edgeHi,data.WaterTop-.055,data.WaterColor,Enum.Material.SmoothPlastic)
   end
  end
  if not spec.PreviewExtent then
   surface(root,data,"Far west land",-FAR,-NEAR,-NEAR,NEAR,top,theme.far,Enum.Material.SmoothPlastic)
   surface(root,data,"Far east land",NEAR,FAR,-NEAR,NEAR,top,theme.far,Enum.Material.SmoothPlastic)
  end
 else
  if not spec.PreviewExtent then
   surface(root,data,"Distant land",-FAR,FAR,-FAR,FAR,top-.25,theme.far,Enum.Material.SmoothPlastic)
  end
  -- The near material continues underneath the irregular battlefield edge.
  -- Keep it below the playable tiles so paths and the frozen lake retain their surfaces.
  for _,x in {-extent/2,extent/2} do
   for _,z in {-extent/2,extent/2} do
    surface(root,data,"Surrounding terrain",x-extent/2,x+extent/2,z-extent/2,z+extent/2,top,theme.land,theme.material)
   end
  end
 end
 hills(root,spec,data,art)
 root.Parent=parent
 return root
end

return Landscape 