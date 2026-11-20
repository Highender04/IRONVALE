-- Cosmetic continuation at each authored map edge. Coordinates are relative to Ground.
local Profiles={}
local V=Vector3.new
local rgb=Color3.fromRGB
local biomes={
 Greenlands={"Vale",rgb(105,126,82),Enum.Material.Grass,true},
 JungleReach={"Woodland",rgb(80,107,68),Enum.Material.Grass,true},
 PineHighlands={"Highlands",rgb(91,117,81),Enum.Material.Grass,true},
 WinterMarch={"Glacier",rgb(200,217,224),Enum.Material.Snow,false},
 Ashlands={"Quarry",rgb(120,98,83),Enum.Material.Ground,false},
 SaltwindCoast={"Dunes",rgb(164,149,112),Enum.Material.Sand,false},
 Ocean={"Ocean",rgb(155,142,105),Enum.Material.Sand,false},
}
local overrides={Forest="JungleReach",Grassland="Greenlands",Highlands="PineHighlands",
 Snow="WinterMarch",Volcanic="Ashlands",Coastal="SaltwindCoast",Ocean="Ocean"}

function Profiles.configure(map,frame,localBounds)
 local ground=map.Ground
 local chosen=overrides[map:GetAttribute("RTS_LandscapeProfile158")] or map:GetAttribute("RTS_Biome")
 local profile=biomes[chosen] or {"Countryside",ground.Color,ground.Material,true}
 local hx,hz=ground.Size.X/2,ground.Size.Z/2
 local data={Frame=frame,Surface=0,Profile=profile[1],Exterior=true,Ocean=chosen=="Ocean",
  Theme={land=ground.Transparency<.98 and ground.Color:Lerp(profile[2],.25) or profile[2],
   material=profile[3],rock=profile[2]:Lerp(rgb(87,96,99),.47),wooded=profile[4]},
  Exits={{},{},{},{}},WaterTop=-.3,WaterColor=rgb(68,121,142)}
 local bestWeight=-1
 for _,p in map:GetDescendants() do
  if not p:IsA("BasePart") or p:GetAttribute("RTS_MapObjectType")~="Water" then continue end
  local liquid=tostring(p:GetAttribute("RTS_LiquidType63") or ""):lower()
  if p:GetAttribute("RTS_Lava63") or liquid:find("lava",1,true) or liquid:find("acid",1,true)
   or liquid:find("poison",1,true) then continue end
  local rect,top=localBounds(frame,p)
  -- Older painted maps leave a half-cell margin before Ground's exact edge.
  local spans={{rect[1]<=-hx+4.05,rect[3],rect[4],hz,math.max(0,rect[1]+hx)},
   {rect[2]>=hx-4.05,rect[3],rect[4],hz,math.max(0,hx-rect[2])},
   {rect[3]<=-hz+4.05,rect[1],rect[2],hx,math.max(0,rect[3]+hz)},
   {rect[4]>=hz-4.05,rect[1],rect[2],hx,math.max(0,hz-rect[4])}}
  for side,s in ipairs(spans) do
   local low,high=math.max(-s[4],s[2]),math.min(s[4],s[3])
   if s[1] and high-low>.12 then
    table.insert(data.Exits[side],{low,high,top,p.Color,s[5],p.Material})
    if high-low>bestWeight then
     bestWeight=high-low
     data.WaterTop=top
     data.WaterColor=p.Color
    end
   end
  end
 end
 for _,spans in ipairs(data.Exits) do
  table.sort(spans,function(a,b)return a[1]<b[1] end)
  local merged={}
  for _,s in ipairs(spans) do
   local last=merged[#merged]
   if last and s[1]<=last[2]+.06 and math.abs(last[3]-s[3])<.08 and math.abs(last[5]-s[5])<.1 and last[6]==s[6] and last[4]==s[4] then
    last[2]=math.max(last[2],s[2])
   else table.insert(merged,s) end
  end
  table.clear(spans)
  for _,s in ipairs(merged) do table.insert(spans,s) end
 end
 return data
end

function Profiles.build(root,spec,art,surface,safe)
 local d=spec.Landscape
 local extent=spec.PreviewExtent or 1800
 local far=spec.PreviewExtent or 3200
 local hx,hz=spec.Width/2,spec.Depth/2
 local land,water=d.Theme.land,d.WaterColor
 local function region(name,x0,x1,z0,z1,at,color,material)
  surface(root,d,name,x0,x1,z0,z1,at,color,material)
 end
 local function frame(name,e,inside,at,color,material)
  region(name,-e,-inside[1],-e,e,at,color,material)
  region(name,inside[1],e,-e,e,at,color,material)
  region(name,-inside[1],inside[1],-e,-inside[2],at,color,material)
  region(name,-inside[1],inside[1],inside[2],e,at,color,material)
 end
 if d.Ocean then
  frame("Open sea",far,{hx,hz},d.WaterTop-.03,water,Enum.Material.SmoothPlastic)
  return
 end
 -- Split all four borders at the actual river exits. Corners are scenery and
 -- the centre rectangle is left to the map, including inland water and lava.
 for side=1,4 do
  local acrossX=side>=3
  local sideLimit=acrossX and hx or hz
  local edge=acrossX and hz or hx
  local positive=side%2==0
  local lower,upper=positive and edge or -far,positive and far or -edge
  local function band(name,a,b,top,color,material,inset)
   local lo,hi=lower,upper
   if inset and positive then lo-=inset elseif inset then hi+=inset end
   if acrossX then region(name,a,b,lo,hi,top,color,material)
   else region(name,lo,hi,a,b,top,color,material) end
  end
  local cursor=-sideLimit
  for _,span in ipairs(d.Exits[side]) do
   band("Continuing land",cursor,span[1],-.11,land,d.Theme.material)
   band("Continuing waterway",math.max(cursor,span[1]),span[2],span[3]-.035,span[4],span[6]==Enum.Material.Glass and Enum.Material.Neon or span[6],span[5])
   cursor=math.max(cursor,span[2])
  end
  band("Continuing land",cursor,sideLimit,-.11,land,d.Theme.material)
 end
 for _,x in {-1,1} do for _,z in {-1,1} do
  region("Outer countryside",x<0 and -far or hx,x<0 and -hx or far,
   z<0 and -far or hz,z<0 and -hz or far,-.12,land,d.Theme.material)
 end end
 if d.Theme.wooded and art then
  local source=art:FindFirstChild("WoodedHeadland")
  if source then
   local function clear(side,axis,width)
    for _,span in ipairs(d.Exits[side]) do
     if axis+width>span[1] and axis-width<span[2] then return false end
    end
    return true
   end
   for i,spot in ipairs({{-hx-110,-hz*.24,1},{hx+135,hz*.33,2},{hx*.34,-hz-120,3},{-hx*.30,hz+125,4}}) do
    local x,z,side=table.unpack(spot)
    if not clear(side,side<=2 and z or x,95) then continue end
    local trees=source:Clone()
    trees.Name="Woodland beyond the battlefield"
    trees:ScaleTo(trees:GetScale()*(.65+i*.10))
    trees:PivotTo(d.Frame*CFrame.new(x,0,z)*CFrame.Angles(0,i*1.64,0))
    local cf,size=trees:GetBoundingBox()
    trees:PivotTo(trees:GetPivot()+V(0,d.Frame.Y-(cf.Y-size.Y/2)-.10,0))
    for _,p in trees:GetDescendants() do if p:IsA("BasePart") then safe(p) end end
    trees.Parent=root
   end
  end
 end
end

return Profiles