-- Story battlefields v4 (Studio command bar / MCP). Builds the six "The Ironvale Chronicle" maps into
-- ServerStorage.RTSMaps from pieces cloned out of the approved hand-made maps (KIT below), with the Map Workshop
-- asset factory (RTSMapWorkshopAssets57.make) only for buildings and roads the kits don't have.
-- Composition follows the approved maps (Pine Highlands, Rocky Forest) and the owner's MapDesign notes:
-- one consistent rock style, a bold central spine that splits the field into two routes (three in 2v2), buildable
-- high ground (plateau + ramp) beside each route, clustered woods, a landmark at every objective, staggered farms,
-- castles in partly walled pockets. 1v1 maps are point-symmetric for fairness; chapter 6 is a deliberately unfair finale.
-- Usage: run this chunk (defines _G.StoryMaps), then _G.StoryMaps.build("C1") .. ("C6") (or "H1", the harbour side story) and .validate(id).
-- Maps are saved RTS_StoryOnly=true, RTS_LaunchReady=false: only story mode (MatchService:mapOptions(mode,true)) plays them.
local SS=game.ServerStorage
local A=require(SS:FindFirstChild("RTSMapWorkshopAssets57",true))
local Catalog=require(SS:FindFirstChild("RTSMapWorkshopCatalog57",true))
local src=SS.RTSMaps["Briarwatch Vale"]
local T={}
for _,t in src.TerrainTiles:GetChildren() do if t.Name=="Playable ground" then T.grass=T.grass or t end end
for _,d in src.Static:GetChildren() do if d:GetAttribute("RTS_MapObjectType")=="Border" then T.border=T.border or d end end
T.castle=src.Static.Castle_P1 T.spawn=src.Markers.PlayerSpawn_P1
for _,f in src.FarmSpots:GetChildren() do local r=f:GetAttribute("RTS_FarmPlanRole153") T[r]=T[r] or f end
for _,k in {"grass","border","castle","spawn","home","expansion","central"} do assert(T[k],"missing template "..k) end
-- river water as the hand-made Willowmere Reach builds it (6 deep, blocks ground units, no ground tile above it)
do local w=SS.RTSMaps:FindFirstChild("Willowmere Reach") for _,t in w and w.TerrainTiles:GetChildren() or {} do if t:GetAttribute("RTS_MapObjectType")=="Water" then T.water=t break end end end
local TEAM={Color3.fromRGB(73,126,213),Color3.fromRGB(202,66,59)}
-- Art kits: the pieces of the approved hand-made maps, by name (all variants kept for variety).
local KIT={}
for _,mapName in {"Rocky Forest 2v2 by LightBurt","Pine Highlands","Map by quinten200411","Willowmere Reach","Snowy Valley","Volcano 1v1 By lightburt"} do
 local m=SS.RTSMaps:FindFirstChild(mapName)
 for _,d in m and m.Static:GetChildren() or {} do
  if d:IsA("Model") and not d.Name:match("^Castle") and not d.Name:match("^ArtistArchitecture") then KIT[d.Name]=KIT[d.Name] or {} table.insert(KIT[d.Name],d) end
 end
end
-- ground colour of a reference map (its most common walkable tile)
local function groundOf(mapName)
 local m=SS.RTSMaps:FindFirstChild(mapName) if not m then return nil end
 local best,count={}, {}
 for _,t in m.TerrainTiles:GetDescendants() do if t:IsA("BasePart") and t:GetAttribute("RTS_WalkSurface") then local k=t.BrickColor.Name..t.Material.Name count[k]=(count[k] or 0)+t.Size.X*t.Size.Z if not best[1] or count[k]>count[best[1]] then best={k,t.Color,t.Material} end end end
 return best[2],best[3]
end
local function seg(px,pz,ax,az,bx,bz)
 local dx,dz=bx-ax,bz-az local L=dx*dx+dz*dz local t=L>0 and math.clamp(((px-ax)*dx+(pz-az)*dz)/L,0,1) or 0
 return math.sqrt((px-ax-dx*t)^2+(pz-az-dz*t)^2)
end

local Ctx={} Ctx.__index=Ctx
local function new(id,name,W,D,biome,seed,groundFrom)
 local self=setmetatable({Seed=seed,Id=id,Name=name,W=W,D=D,HX=W/2,HZ=D/2,Biome=biome,Rng=Random.new(seed),Zones={},Lanes={},Count={}},Ctx)
 local old=SS.RTSMaps:FindFirstChild(name) if old then old:Destroy() end
 local map=Instance.new("Model") map.Name=name self.Map=map
 local function folder(n) local f=Instance.new("Folder") f.Name=n f.Parent=map return f end
 self.Static,self.Tiles,self.Markers,self.Farms=folder("Static"),folder("TerrainTiles"),folder("Markers"),folder("FarmSpots")
 folder("NavalSites")
 local g=src.Ground:Clone() g.Size=Vector3.new(W,7,D) g.CFrame=CFrame.new(0,-12,0) g.Parent=map
 local b=Catalog.Biomes[biome] or Catalog.Biomes.Greenlands
 local tile=T.grass:Clone() tile.Size=Vector3.new(W,6,D) tile.CFrame=CFrame.new(0,-3,0)
 for _,c in tile:GetChildren() do if c:IsA("Texture") or c:IsA("Decal") then c:Destroy() end end
 local gc,gm=nil,nil if groundFrom then gc,gm=groundOf(groundFrom) end
 tile.Color=gc or b.Ground or b.Grass or tile.Color tile.Material=gm or b.Material or tile.Material tile.Name="Playable ground" tile.Parent=self.Tiles
 return self
end
-- pass 207: zones carry a class (farm, castle, pass, rock) so placement can keep extra distance from some kinds,
-- like 0 A.D.'s random-map avoidClasses: woods hold back from farms and passes but may hug rocks.
function Ctx:zone(x,z,r,cls) self.Zones[#self.Zones+1]={x,z,r,cls} end
function Ctx:lane(pts,w) self.Lanes[#self.Lanes+1]={pts,w} end
function Ctx:free(x,z,r,avoid)
 if math.abs(x)>self.HX+24 or math.abs(z)>self.HZ+24 then return false end
 if self:wet(x,z,r+(avoid and avoid.water or 0)) then return false end
 if self.Open and not self:open(x,z,r) then return false end
 for _,c in self.Zones do local e=r+(avoid and c[4] and avoid[c[4]] or 0) if (x-c[1])^2+(z-c[2])^2<(c[3]+e)^2 then return false end end
 for _,l in self.Lanes do local p=l[1] for i=1,#p-1 do if seg(x,z,p[i][1],p[i][2],p[i+1][1],p[i+1][2])<l[2]+r then return false end end end
 return true
end
function Ctx:put(id,x,z,o)
 o=o or{}
 local ok,m
 if KIT[id] then ok,m=true,KIT[id][self.Rng:NextInteger(1,#KIT[id])]:Clone()
 else ok,m=pcall(A.make,id,o.Biome or self.Biome,{Variant=o.Variant or self.Rng:NextInteger(1,6),Height=o.Height}) end
 if not ok or not m then warn("asset "..id..": "..tostring(m)) return nil end
 -- kits copied from hand-made maps carry their own ground slabs, which read as flat squares here
 -- (walls keep them: a Mountain piece is stacked slabs, and stripping them leaves holes in the cliff)
 if KIT[id] and not o.KeepSlabs and id~="Buildable plateau" and id~="Land ramp" then for _,p in m:GetDescendants() do if p:IsA("BasePart") and p.Size.Y<8 and p.Size.Y<math.min(p.Size.X,p.Size.Z)/3 and math.min(p.Size.X,p.Size.Z)>10 then p:Destroy() end end end
 -- kit pivots come from their source map; pivot at the bottom centre so scaling and placing keep the base on the ground
 if KIT[id] then local cf,sz=m:GetBoundingBox() m.WorldPivot=CFrame.new(cf.Position.X,cf.Position.Y-sz.Y/2,cf.Position.Z) end
 local s=(o.Scale or 1)*(id=="Pine tree" and 1.5 or 1) if s~=1 then m:ScaleTo(s) end -- kit pines read as specks next to castles
 local e=m:GetExtentsSize() local r=math.max(e.X,e.Z)*.5*(o.Fit or .8)
 -- keep big pieces on the board: off-edge overhangs float over the void
 local lim=math.max(e.X,e.Z)*.45 x=math.sign(x)*math.min(math.abs(x),self.HX+6-lim) z=math.sign(z)*math.min(math.abs(z),self.HZ+6-lim)
 if not o.Force and not self:free(x,z,r) then m:Destroy() return nil end
 local base=KIT[id] and 0 or m:GetPivot().Position.Y
 local sink=KIT[id] and not o.Force and (e.Y>20 and -4 or -1) or 0 -- bed rocks into the ground
 m:PivotTo(CFrame.new(x,(o.Y or 0)+base+sink,z)*CFrame.Angles(0,math.rad(o.Rot or self.Rng:NextNumber(0,360)),0))
 m.Parent=self.Static self.Count[id]=(self.Count[id] or 0)+1
 if o.Zone then self:zone(x,z,math.max(e.X,e.Z)*.5) end
 return m
end
function Ctx:chain(pts,ids,step,smin,smax,fit)
 for i=1,#pts-1 do
  local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2]
  local len=math.sqrt((bx-ax)^2+(bz-az)^2) local n=math.max(1,math.floor(len/step+.5))
  for k=0,n-(i<#pts-1 and 1 or 0) do
   local t=k/n
   self:put(ids[self.Rng:NextInteger(1,#ids)],ax+(bx-ax)*t+self.Rng:NextNumber(-3,3),az+(bz-az)*t+self.Rng:NextNumber(-3,3),{Scale=self.Rng:NextNumber(smin,smax),Fit=fit or .6})
  end
 end
end
-- pass 207: organic outlines, after 0 A.D.'s ClumpPlacer. The radius takes a random value at each of K angles
-- (spread = 1-coherence), smoothed with its neighbours, so a wood or lake gets bays and points instead of a circle.
-- Sym=true makes the outline point-symmetric (R(a)=R(a+pi)) for shapes centred on a fair map's middle.
local K=24
function Ctx:clump(x,z,r,o)
 o=o or {} local rng=o.Rng or self.Rng local amp=1-(o.Coherence or .55)
 local R={} for i=1,K do R[i]=(o.Sym and i>K/2) and R[i-K/2] or rng:NextNumber(-amp,amp) end
 for _=1,o.Smooth or 2 do local n={} for i=1,K do n[i]=(R[(i-2)%K+1]+R[i]*2+R[i%K+1])/4 end R=n end
 return {X=x,Z=z,Rad=r,R=R}
end
local function clumpEdge(c,a) -- outline radius at angle a (linear between the K samples)
 local t=(a%(2*math.pi))/(2*math.pi)*K local i=math.floor(t) local f=t-i
 return c.Rad*(1+c.R[i%K+1]*(1-f)+c.R[(i+1)%K+1]*f)
end
local function inClump(c,x,z,m) local dx,dz=x-c.X,z-c.Z return math.sqrt(dx*dx+dz*dz)<clumpEdge(c,math.atan2(dz,dx))+(m or 0) end
function Ctx:grove(x,z,r,count,ids,smin,smax,avoid)
 local c=self:clump(x,z,r) local placed,tries=0,0
 while placed<count and tries<count*12 do tries+=1
  local a=self.Rng:NextNumber(0,math.pi*2) local d=r*1.5*math.sqrt(self.Rng:NextNumber()) local px,pz=x+math.cos(a)*d,z+math.sin(a)*d
  if inClump(c,px,pz) and (not avoid or self:free(px,pz,4,avoid)) and self:put(ids[self.Rng:NextInteger(1,#ids)],px,pz,{Scale=self.Rng:NextNumber(smin or .9,smax or 1.4),Fit=.55}) then placed+=1 end
 end
 return placed
end
do -- self-check: a symmetric clump has the same edge on opposite sides, and its centre is inside
 local c=setmetatable({Rng=Random.new(3)},Ctx):clump(0,0,20,{Sym=true})
 assert(math.abs(clumpEdge(c,.3)-clumpEdge(c,.3+math.pi))<1e-9 and inClump(c,0,0) and not inClump(c,60,0))
end
function Ctx:patch(id,x,z,w,d,rot)
 local ok,m=pcall(A.make,id,self.Biome,{}) if not ok or not m then return end
 for _,p in m:GetDescendants() do if p:IsA("BasePart") then p.Size=Vector3.new(w,.4,d) p.CanCollide=false p.CanQuery=false end end
 m:PivotTo(CFrame.new(x,.02,z)*CFrame.Angles(0,math.rad(rot or 0),0)) m.Parent=self.Tiles
end
function Ctx:road(pts,w,id)
 for i=1,#pts-1 do
  local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2]
  self:patch(id or "Road",(ax+bx)/2,(az+bz)/2,w,math.sqrt((bx-ax)^2+(bz-az)^2)+w,math.deg(math.atan2(bx-ax,bz-az)))
 end
end
-- buildable high ground: plateau with a ramp on the side facing (fx,fz)
-- buildable high ground: plateau with its ramp on the side facing (fx,fz), arranged as in Pine Highlands
-- (ramp 30 studs ahead of the plateau along the plateau's look direction, same rotation)
function Ctx:ledge(x,z,fx,fz)
 local dir=Vector3.new(fx-x,0,fz-z).Unit local rot=math.deg(math.atan2(dir.X,dir.Z))+180
 if not self:free(x,z,24) then return end
 if not self:put("Buildable plateau",x,z,{Rot=rot,Force=true,Zone=true}) then return end
 local rx,rz=x+dir.X*30,z+dir.Z*30
 self:put("Land ramp",rx,rz,{Rot=rot,Force=true}) self:zone(rx,rz,14)
end
-- pass 206: water. A lake is an ellipse with a wandering shore; fords are causeway segments across it.
-- :carve() lays the ground as strips that leave the water open, as on Willowmere Reach.
function Ctx:wet(x,z,m)
 for _,w in self.Water or {} do
  local dx,dz=(x-w.X)/w.RX,(z-w.Z)/w.RZ -- the ellipse, with a wandering shore (clump edge as a 0.7..1.3 factor)
  if math.sqrt(dx*dx+dz*dz)<clumpEdge(w.Shore,math.atan2(dz,dx))+m/math.min(w.RX,w.RZ) then local ford=false
   for _,f in w.Fords do if seg(x,z,f[1],f[2],f[3],f[4])<f[5]/2-m then ford=true break end end
   if not ford then return true end end
 end
 return false
end
function Ctx:lake(x,z,rx,rz,fords)
 self.Water=self.Water or {} self.Water[#self.Water+1]={X=x,Z=z,RX=rx,RZ=rz,Fords=fords or {},
  Shore=self:clump(0,0,1,{Sym=x==0 and z==0,Coherence=.6,Rng=Random.new((self.Seed or 1)*17+#self.Water)})}
end
-- pass 208: carved maps, after the player-made maps the owner likes (Deserted, Undersplit, the island 2v2): the board
-- starts as solid rock; bases, valleys, side pockets and the middle are carved out of it as clumps, so nearly all
-- space is enclosed and armies move through valleys and narrow links instead of across open fields.
-- Carves are point-mirrored (P1 side given); one centred on the origin is carved once with a symmetric outline.
function Ctx:pocket(x,z,r,coherence)
 self.Open=self.Open or {}
 local c=self:clump(x,z,r,{Coherence=coherence or .6,Sym=x==0 and z==0})
 self.Open[#self.Open+1]={c,1}
 if(x~=0 or z~=0)and not self.NoMirror then self.Open[#self.Open+1]={c,-1} end -- NoMirror: one-sided maps (sieges)
end
function Ctx:valley(pts,w,noLane) -- a winding valley: overlapping small clumps along the line, so its walls are ragged
 for i=1,#pts-1 do
  local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2] local n=math.max(1,math.ceil(math.sqrt((bx-ax)^2+(bz-az)^2)/(w*.35)))
  for k=0,n do local t=k/n self:pocket(ax+(bx-ax)*t,az+(bz-az)*t,w/2*self.Rng:NextNumber(.85,1.15),.75) end
 end
 if not noLane then for _,sg in self.NoMirror and{1}or{1,-1} do local q={} for _,v in ipairs(pts) do q[#q+1]={v[1]*sg,v[2]*sg} end self:lane(q,w*.25) end end -- keep scenery out of the track
end
function Ctx:open(x,z,m) -- inside carved space, at least m studs from the rock
 for _,e in self.Open or {} do if inClump(e[1],x*e[2],z*e[2],-(m or 0)) then return true end end
 return false
end
function Ctx:carve()
 assert(T.water,"Willowmere Reach river template missing")
 local tile=self.Tiles["Playable ground"] local st=4
 local function strip(t,x0,x1,z,y) local p=t:Clone() p.Size=Vector3.new(x1-x0,6,st) p.CFrame=CFrame.new((x0+x1)/2,y,z) p.Parent=self.Tiles end
 for z=-self.HZ+st/2,self.HZ,st do
  local runStart,runWet=-self.HX,self:wet(-self.HX+st/2,z,0)
  for x=-self.HX+st,self.HX,st do
   local w=x<self.HX and self:wet(x+st/2,z,0)
   if x>=self.HX or w~=runWet then
    if runWet then strip(T.water,runStart,x,z,T.water.Position.Y) else strip(tile,runStart,x,z,-3) end
    runStart,runWet=x,w
   end
  end
 end
 tile:Destroy()
 -- lake shores: reeds and pebbles round the rim, clear of the causeways
 for _,w in self.Water or {} do if w.Kind=="Lake" then
  for a=0,math.pi*2,math.pi/14 do local e=clumpEdge(w.Shore,a) local x,z=w.X+math.cos(a)*(w.RX*e+5),w.Z+math.sin(a)*(w.RZ*e+5) local onFord=false
   for _,f in w.Fords do if seg(x,z,f[1],f[2],f[3],f[4])<f[5]/2+6 then onFord=true break end end
   if not onFord and self.Rng:NextNumber()<.7 then self:put(({"Reed bed","Reed bed","Pebbled rock bank"})[self.Rng:NextInteger(1,3)],x,z,{Scale=self.Rng:NextNumber(.8,1.2),Fit=.3}) end
  end
 end end
 -- the rock mass: every cell that is neither carved nor water, terraced low at the valley walls and high inside
 if self.Open then
  local tpl=KIT.Mountain[1]:FindFirstChildWhichIsA("BasePart",true) local rs,band,model=8,0,nil
  for z=-self.HZ+rs/2,self.HZ,rs do
   if band%6==0 then model=Instance.new("Model") model.Name="Cliffs" model:SetAttribute("RTS_MapObjectType","Mountain") model:SetAttribute("RTS_MapBuilderObject",true) model.Parent=self.Static end
   band+=1
   -- (-3: an 8-stud rock block never pokes into carved ground; the outer rim is always rock, so the board is framed
   -- by cliffs as on the owner's reference maps)
   local rim=self.Rim or 18
   local function lvl(x)
    if self:wet(x,z,0) then return 0 end
    if math.abs(x)<self.HX-rim and math.abs(z)<self.HZ-rim and self:open(x,z,-3) then return 0 end
    return self:open(x,z,-10) and 1 or self:open(x,z,-24) and 2 or 3
   end
   local x0,l0=-self.HX,lvl(-self.HX+rs/2)
   for x=-self.HX+rs,self.HX,rs do local l=x<self.HX and lvl(x+rs/2) or -1
    if l~=l0 or (l0>0 and x-x0>=24) then -- short blocks of varied height give a rugged skyline instead of flat terraces
     if l0>0 then local h=({9,14,20})[l0]+self.Rng:NextNumber(0,7)
      local q=tpl:Clone() q.Anchored=true q.Size=Vector3.new(x-x0,h,rs) q.CFrame=CFrame.new((x0+x)/2,h/2-1,z)
      q.Color=(self.RockColor or tpl.Color):Lerp(Color3.new(),(l0-1)*.07+self.Rng:NextNumber(0,.06)) q.Parent=model end
     x0,l0=x,l
    end
   end
  end
 end
end
do -- self-check: a lake with a causeway is wet beside the causeway and dry on it
 local c=setmetatable({},Ctx) c:lake(0,0,30,40,{{-35,0,35,0,10}})
 assert(c:wet(0,20,0) and not c:wet(0,0,0) and not c:wet(50,0,0))
end
-- pass 206: farms as on the Volcano map: three plots round the castle, one forward plot, contested plots in the
-- middle. The spread is seeded per castle, so every map is different, and mirrored so both sides get the same.
function Ctx:farmRing(slot,bx,bz,s,key)
 local r=Random.new(self.Seed*13+key) local flip=r:NextNumber()<.5 and -1 or 1
 local spots={}
 for _,a in {r:NextNumber(65,100),r:NextNumber(115,145),r:NextNumber(215,250)} do spots[#spots+1]={"home",math.rad(a*flip),r:NextNumber(38,46)} end
 spots[#spots+1]={"expansion",math.rad(r:NextNumber(-40,40)),r:NextNumber(70,90)}
 local function clear(x,z) -- off the water, out of the castle, and well inside the carved ground
  if self:wet(x,z,10) or (x-bx)^2+(z-bz)^2<38^2 or self:farmAt(x,z) then return false end
  return not self.Open or self:open(x,z,9)
 end
 for _,sp in spots do local a,d=sp[2],sp[3]
  for try=1,12 do -- nudge toward the front (home plots) or back toward the castle (forward plot) until the spot is clear
   local x=math.clamp(bx+math.cos(a)*d*s,-self.HX+30,self.HX-30) local z=math.clamp(bz+math.sin(a)*d*s,-self.HZ+30,self.HZ-30) -- clear of the rock rim
   if clear(x,z) then self:farm(sp[1],slot,x,z) break end
   if try==6 then a=-sp[2] -- the rim side is full: try the same spot on the castle's other side
   elseif sp[1]=="home" then a*=.85 else d-=4 a+=(a>=0 and .15 or -.15) end
  end
 end
end
function Ctx:castle(slot,team,x,z)
 local c=T.castle:Clone() c.Name="Castle_P"..slot
 local py=T.castle:GetPivot().Position.Y
 c:PivotTo(CFrame.lookAt(Vector3.new(x,py,z),Vector3.new(0,py,0)))
 c:SetAttribute("RTS_PlayerSlot",slot) c:SetAttribute("RTS_TeamId",team)
 for _,d in c:GetDescendants() do if d:GetAttribute("RTS_PlayerSlot") then d:SetAttribute("RTS_PlayerSlot",slot) end if d:GetAttribute("RTS_TeamId") then d:SetAttribute("RTS_TeamId",team) end end
 c.Parent=self.Static self:zone(x,z,30,"castle")
 local inward=Vector3.new(-x,0,-z).Unit local sp=Vector3.new(x,0,z)+inward*28
 local s=T.spawn:Clone() s.Name="PlayerSpawn_P"..slot s.CFrame=CFrame.new(sp.X,T.spawn.Position.Y,sp.Z)
 s:SetAttribute("RTS_PlayerSlot",slot) s:SetAttribute("RTS_TeamId",team) s.Color=TEAM[team] s.Parent=self.Markers
 self:zone(sp.X,sp.Z,10,"castle")
end
function Ctx:farmAt(x,z) -- another plot within one Farm (12) plus a 4-stud gap: building one would block the other
 for _,f in self.Farms:GetChildren() do if math.abs(f.Position.X-x)<16 and math.abs(f.Position.Z-z)<16 then return f end end
end
function Ctx:farm(role,slot,x,z)
 local other=self:farmAt(x,z)
 if other then warn(("[StoryMaps] %s: skipped a %s plot at (%d,%d), it would overlap %s"):format(self.Name,role,x,z,other.Name)) return end
 local t=T[role] local f=t:Clone() f.CFrame=CFrame.new(x,t.Position.Y,z)
 f.Name=(slot>0 and("P"..slot.."_") or "Centre_")..role.."_"..(#self.Farms:GetChildren()+1)
 f:SetAttribute("RTS_FarmPlanRole153",role) f:SetAttribute("RTS_FarmPlanSlot153",slot) f:SetAttribute("RTS_CentralContested",slot==0) f:SetAttribute("Occupied",false)
 f.Parent=self.Farms self:zone(x,z,math.max(f.Size.X,f.Size.Z)*.5+9,"farm")
end
-- last pass: nothing solid may touch a farm footprint (the validator's own rule)
function Ctx:clearFarms()
 for _,f in self.Farms:GetChildren() do
  for _,m in self.Static:GetChildren() do
   if m.Parent and m:IsA("Model") and m:GetAttribute("RTS_MapObjectType")~="Castle" and m.Name~="Cliffs" and m.Name~="The Last Bridge" then -- farms are placed clear of the rock and the bridge
    for _,p in m:GetDescendants() do
     if p:IsA("BasePart") and p.CanCollide then
      local rel=p.CFrame:PointToObjectSpace(f.Position) local half=p.Size/2 local pad=math.max(f.Size.X,f.Size.Z)/2+2
      if math.abs(rel.X)<half.X+pad and math.abs(rel.Z)<half.Z+pad then m:Destroy() self.Cleared=(self.Cleared or 0)+1 break end
     end
    end
   end
  end
 end
end
function Ctx:finish(mode,desc,profile)
 -- density pass: the approved maps carry 150-300 pieces; fill the free ground with this map's own kit
 if self.Fill and self.Skirmish then -- woods as clumps dropped on free ground, mirrored, held back from what players need
  local avoid={farm=6,castle=12,water=4} local made,tries=0,0
  local trees={} for _,id in self.Fill.Ids do if id:find("tree") then trees[#trees+1]=id end end -- a wood is trees, not props
  while made<self.Fill.N*2 and tries<500 do tries+=1 -- N per side, as the old two half-map groves
   local x,z=self.Rng:NextNumber(-self.HX+12,-10),self.Rng:NextNumber(-self.HZ+12,self.HZ-12) local r=self.Rng:NextNumber(10,18)
   if self:free(x,z,r*.4,avoid) then for _,s in {1,-1} do made+=self:grove(x*s,z*s,r,self.Rng:NextInteger(5,9),#trees>0 and trees or self.Fill.Ids,.8,1.4,avoid) end end
  end
 elseif self.Fill then for _,s in {1,-1} do self:grove(s*self.HX*.5,0,math.max(self.HX,self.HZ)*.75,self.Fill.N,self.Fill.Ids,.8,1.4) end end
 self:clearFarms()
 local W,D=self.W,self.D
 for _,b in {{Vector3.new(W,35,15),Vector3.new(0,10,-self.HZ+6)},{Vector3.new(W,35,15),Vector3.new(0,10,self.HZ-6)},{Vector3.new(15,35,D),Vector3.new(-self.HX+6,10,0)},{Vector3.new(15,35,D),Vector3.new(self.HX-6,10,0)}} do
  local p=T.border:Clone() p.Name="Battlefield boundary" p.Size=b[1] p.CFrame=CFrame.new(b[2]) p.Parent=self.Static
 end
 local map=self.Map
 for k,v in pairs(src:GetAttributes()) do map:SetAttribute(k,v) end
 for _,k in {"RTS_ApproachCount151","RTS_LandRouteCount151","RTS_NavalRouteCount151","RTS_MapRecoveryId160","RTS_ReplacesContentVersion153","RTS_EditedAt59","RTS_EditorRevision59","RTS_WaterCount","RTS_HorizonLandscape154"} do map:SetAttribute(k,nil) end
 map:SetAttribute("RTS_GameMode",mode) map:SetAttribute("RTS_MapName",self.Name) map:SetAttribute("RTS_Description",desc)
 map:SetAttribute("RTS_Width",W) map:SetAttribute("RTS_Depth",D) map:SetAttribute("RTS_PlayableSizeStuds",math.min(W,D)-12)
 map:SetAttribute("RTS_Biome",self.Biome) map:SetAttribute("RTS_LandscapeProfile158",profile)
 map:SetAttribute("RTS_MapContentVersion",math.floor(DateTime.now().UnixTimestampMillis))
 if self.Skirmish then -- pass 202: skirmish maps join matchmaking and map votes
  map:SetAttribute("RTS_StoryOnly",nil) map:SetAttribute("RTS_StoryChapter",nil) map:SetAttribute("RTS_LaunchReady",true)
  map:SetAttribute("RTS_MapAuthorName62","IRONVALE") map:SetAttribute("RTS_MapAuthorId62",nil)
 else map:SetAttribute("RTS_StoryOnly",true) map:SetAttribute("RTS_StoryChapter",self.Id) map:SetAttribute("RTS_LaunchReady",false) end
 map.Parent=SS.RTSMaps
 local t={} for k,v in self.Count do t[#t+1]=k.."x"..v end table.sort(t)
 return self.Name..": "..#self.Farms:GetChildren().." farms, cleared "..(self.Cleared or 0).." | "..table.concat(t,", ")
end

-- ===== 1v1 composition (360 x 256), point-symmetric about the centre =====
-- o.Spine: P1-side half of the central spine (mirrored); o.Routes: P1-side halves of the two roads;
-- o.Ledges: high-ground plateaus {x,z,faceX,faceZ}; o.Groves: {x,z,r,count}; o.Central: {x,z} contested farm.
local function duel(c,o)
 local function each(list,fn) for _,p in list do fn(p,1) fn(p,-1) end end
 c:castle(1,1,-132,0) c:castle(2,2,132,0)
 for _,s in {1,-1} do
  local slot=s==1 and 1 or 2
  for _,p in {{-152,-36},{-118,-50},{-146,46},{-110,34}} do c:farm("home",slot,p[1]*s,p[2]*s) end
  for _,p in o.Natural or {{-76,-54},{-82,56}} do c:farm("expansion",slot,p[1]*s,p[2]*s) end
 end
 local cx,cz=o.Central[1],o.Central[2] c:farm("central",0,cx,cz) c:farm("central",0,-cx,-cz)
 -- roads (lanes keep scenery off them)
 for _,r in o.Routes do
  for _,s in {1,-1} do local pts={} for _,p in r do pts[#pts+1]={p[1]*s,p[2]*s} end c:lane(pts,7) c:road(pts,o.RoadWidth or 8,o.Road) end
 end
 -- landmarks first (they own their ground)
 for _,l in o.Landmarks or {} do
  if l.Mirror then for _,s in {1,-1} do c:put(l.Id,l[1]*s,l[2]*s,{Rot=(l.Rot or 0)+(s==1 and 0 or 180),Scale=l.Scale,Force=true,Zone=true}) end
  else c:put(l.Id,l[1],l[2],{Rot=l.Rot or 0,Scale=l.Scale,Force=true,Zone=true}) end
 end
 for _,l in o.Ledges or {} do for _,s in {1,-1} do c:ledge(l[1]*s,l[2]*s,l[3]*s,l[4]*s,l.H) end end
 -- the spine: big stepped rock, the defining shape of the map
 for _,s in {1,-1} do local pts={} for _,p in o.Spine do pts[#pts+1]={p[1]*s,p[2]*s} end c:chain(pts,o.Rock,o.SpineStep or 20,o.SpineMin or 1.2,o.SpineMax or 1.9,.55) end
 -- pocket shoulders: a few rocks behind and beside each castle
 for _,p in o.Shoulders or {{-168,-92},{-176,-30},{-176,40},{-166,98},{-128,108},{-120,-104}} do for _,s in {1,-1} do c:put(o.Rock[c.Rng:NextInteger(1,#o.Rock)],p[1]*s,p[2]*s,{Scale=c.Rng:NextNumber(.9,1.3),Fit=.5}) end end
 for _,p in o.Corners or {{-162,-112},{-162,112}} do for _,s in {1,-1} do c:put(o.Rock[1],p[1]*s,p[2]*s,{Scale=1.35,Fit=.4}) end end
 -- woods: dense groves plus tree lines along the long edges (as on Pine Highlands)
 each(o.Groves,function(g,s) c:grove(g[1]*s,g[2]*s,g[3]*1.2,math.floor(g[4]*1.8),o.Trees,.9,1.45) end)
 for _,s in {1,-1} do for x=-172,-8,8 do for _,edge in {-1,1} do
  if c.Rng:NextNumber()<.8 then c:put(o.EdgeTree or o.Trees[1],(x+c.Rng:NextNumber(-3,3))*s,(edge*(116+c.Rng:NextNumber(-6,6)))*s,{Scale=c.Rng:NextNumber(1,1.5),Fit=.5}) end
 end end end
 c.Fill=c.Fill or {N=o.FillCount or 40,Ids={o.Trees[1],o.Trees[1],o.Trees[#o.Trees],o.Rock[1],o.Rock[#o.Rock],table.unpack(o.Props)}}
 for _,s in {1,-1} do
  for i=1,o.PropCount or 26 do local x,z=c.Rng:NextNumber(-176,-6)*s,c.Rng:NextNumber(-124,124)*s c:put(o.Props[c.Rng:NextInteger(1,#o.Props)],x,z,{Scale=c.Rng:NextNumber(.8,1.3),Fit=.7}) end
  for i=1,0 do c:patch(o.Patches[c.Rng:NextInteger(1,#o.Patches)],c.Rng:NextNumber(-170,-10)*s,c.Rng:NextNumber(-115,115)*s,c.Rng:NextNumber(22,50),c.Rng:NextNumber(22,50),c.Rng:NextNumber(0,90)) end
 end
end

local M={} local B={}
-- Kit names below are pieces from the approved maps (KIT); other ids come from the Workshop factory.
B.C1=function() -- The Border Farms: a hill spine north-west to south-east, villages at each natural, an abbey on the high road
 local c=new("C1","Story: The Border Farms",360,256,"Greenlands",111,"Pine Highlands")
 duel(c,{Rock={"Mountain","Mountain","Rock ridge"},Trees={"Pine tree","Pine tree","Pine tree","Cherry tree"},SpineMin=1.1,SpineMax=1.6,
  Spine={{-70,-118},{-46,-78},{-22,-36},{0,0}},Central={-34,30},
  Routes={{{-104,0},{-80,30},{-60,72},{-20,96},{0,98}},{{-104,0},{-86,-18},{-44,-4},{-16,22},{0,30}}},
  Ledges={{-24,-96,-30,-60}},
  Landmarks={{Id="Abbey ruins",-2,108,Rot=0,Scale=1.3},{Id="Cottage",-104,-96,Rot=30,Mirror=true},{Id="Barn",-60,-112,Rot=-10,Mirror=true},{Id="Village well",-86,-80,Mirror=true},{Id="Watermill",-150,96,Rot=90,Mirror=true}},
  Groves={{-150,-104,18,12},{-112,104,20,14},{-40,64,14,9},{-60,-36,12,6},{-176,10,14,9}},
  Props={"Rock cluster","Boulder","Shrub patch","Wildflowers","Wildflowers","Fallen log","Tree stump","HayStack","Broken cart"},
  Patches={"Meadow","DryGrass"}})
 return c:finish("1v1","Rolling border farmland. A hill spine splits the field; a high road passes an abbey, a low road crosses the middle.","Grassland")
end
B.C2=function() -- Snowbound Watch: snow ridges coil around the raiders camp in a frozen pass
 local c=new("C2","Story: Snowbound Watch",360,256,"WinterMarch",222,"Snowy Valley")
 duel(c,{Rock={"Twin peaks","Alpine needle","Serrated ridge"},Trees={"Pine tree","Pine tree","Dead tree"},SpineMin=.9,SpineMax=1.3,
  Spine={{-96,-124},{-70,-92},{-30,-66},{6,-52},{30,-30}},Central={0,0},
  Routes={{{-104,0},{-64,-12},{-30,-6},{0,0}},{{-104,0},{-86,40},{-50,86},{0,100}}},
  Ledges={{-58,40,-80,30}},
  Landmarks={{Id="WatchCamp",0,24,Rot=0},{Id="Bonfire",14,-20},{Id="Ruined tower",-128,-104,Mirror=true},{Id="Camp",-40,112,Mirror=true}},
  Groves={{-150,-100,18,12},{-120,100,18,12},{-24,60,16,10},{-150,90,14,8}},
  Props={"Boulder","Rock cluster","Fern patch","Boulder"},
  Patches={"Snow","PackedSnow","FrozenGround"}})
 return c:finish("1v1","A frozen valley. Snow ridges coil around the raiders' winter camp; one road runs through the pass, one around the north.","Snow")
end
B.C3=function() -- The Orc Vanguard: green woods west, scorched orc land east, an escarpment with an ancient arch
 local c=new("C3","Story: The Orc Vanguard",360,256,"AutumnWoods",333,"Pine Highlands")
 duel(c,{Rock={"Rock ridge","Mountain","Rock ridge"},Trees={"Pine tree","Pine tree","Cherry tree"},SpineMin=1,SpineMax=1.5,
  Spine={{-34,-124},{-28,-90},{-14,-60},{-4,-40}},Central={-34,-14},
  Routes={{{-104,0},{-70,-6},{-36,-26},{0,-22}},{{-104,0},{-84,46},{-50,82},{0,96}}},
  Ledges={{-66,-74,-60,-40}},
  Landmarks={{Id="Ancient arch",0,-34,Rot=100,Scale=1.2},{Id="Old graveyard",112,96,Rot=0},{Id="WatchCamp",110,-104,Rot=0},{Id="Broken wall",40,40,Rot=60},{Id="Broken wall",-40,-40,Rot=60}},
  Groves={{-150,-100,18,12},{-118,104,20,12},{-40,60,14,8},{-170,10,12,6}},
  Props={"Boulder","Tree stump","Fallen log","Shrub patch","Rock cluster","Wildflowers"},
  Patches={"AutumnFloor","ForestFloor","DryGrass"}})
 for i=1,0 do c:patch(i%2==0 and "ScorchedGround" or "AshGround",c.Rng:NextNumber(20,175),c.Rng:NextNumber(-120,120),c.Rng:NextNumber(26,52),c.Rng:NextNumber(26,52),c.Rng:NextNumber(0,90)) end
 for i=1,20 do c:put(({"Dead tree","Dead tree","Granite tors","Pebbled rock bank"})[c.Rng:NextInteger(1,4)],c.Rng:NextNumber(40,175),c.Rng:NextNumber(-120,120),{Scale=c.Rng:NextNumber(1,1.4),Fit=.6}) end
 return c:finish("1v1","Green woods give way to scorched orc land. An escarpment splits the field; its ancient arch is the short way through.","Highlands")
end
B.C5=function() -- Fire Mountain: a volcano in a ring of basalt, two ash roads, lava fields
 local c=new("C5","Story: Fire Mountain",360,256,"Ashlands",555,"Volcano 1v1 By lightburt")
 duel(c,{Rock={"Highland massif","Basalt organ cliff","Serrated ridge"},Trees={"Dead tree"},SpineMin=.9,SpineMax=1.3,
  Spine={{-58,-124},{-40,-84},{-30,-54}},Central={-44,8},
  Routes={{{-104,0},{-76,-24},{-56,-30},{-20,-74},{0,-86}},{{-104,0},{-80,40},{-40,74},{0,88}}},
  Ledges={{-100,-92,-80,-60}},
  Landmarks={{Id="Highland massif",0,0,Scale=.9,Rot=20},{Id="Weathered obelisk",-130,104,Mirror=true},{Id="Mineral crystals",-40,-104,Mirror=true}},
  Groves={{-150,-100,16,8},{-118,104,16,8}},
  Props={"Mineral crystals","Pebbled rock bank","Granite tors","Boulder","Lava-bank rocks","Pebbled rock bank"},
  Patches={"AshGround","BasaltGround","ScorchedGround"},PropCount=30,FillCount=70})
 for i=1,10 do local a=i/10*math.pi*2 c:put("Lava-bank rocks",math.cos(a)*50,math.sin(a)*42,{Scale=c.Rng:NextNumber(1.1,1.5),Fit=.5}) end -- glowing lava banks round the mountain
 return c:finish("1v1","Black basalt around a smoking volcano. Two ash roads circle the crater; lava fields glow at its foot.","Volcanic")
end
B.C6=function() -- The Iron Crown: the orc king's walled keep with two arched gates (finale, deliberately unfair)
 local c=new("C6","Story: The Iron Crown",360,256,"RavenMarsh",666,"Pine Highlands")
 c:castle(1,1,-132,0) c:castle(2,2,132,0)
 for _,p in {{-152,-36},{-118,-50},{-146,46},{-110,34}} do c:farm("home",1,p[1],p[2]) end
 for _,p in {{-76,-54},{-82,56}} do c:farm("expansion",1,p[1],p[2]) end
 for _,p in {{152,-30},{124,-44},{150,40},{120,40}} do c:farm("home",2,p[1],p[2]) end
 for _,p in {{56,-96},{60,98}} do c:farm("expansion",2,p[1],p[2]) end
 c:farm("central",0,-18,-44) c:farm("central",0,18,46)
 local north={{-104,0},{-80,40},{-36,80},{30,82},{70,44},{86,20}} local south={{-104,0},{-80,-40},{-36,-80},{30,-82},{70,-44},{86,-20}}
 c:lane(north,7) c:lane(south,7) c:road(north,8,"Cobble") c:road(south,8,"Cobble")
 c:lane({{86,20},{132,0}},7) c:lane({{86,-20},{132,0}},7) c:road({{86,20},{120,8}},7,"Cobble") c:road({{86,-20},{120,-8}},7,"Cobble")
 -- the king's wall: broken masonry ring with arched gates where the roads arrive
 for a=96,264,10 do
  local r=math.rad(a) local x,z=132+math.cos(r)*56,math.sin(r)*56
  if math.abs(a-158)>11 and math.abs(a-202)>11 then c:put("Broken wall",x,z,{Rot=90-a,Scale=1.2,Fit=.3}) end
 end
 c:put("Ancient arch",132+math.cos(math.rad(158))*56,math.sin(math.rad(158))*56,{Force=true,Rot=90-158})
 c:put("Ancient arch",132+math.cos(math.rad(202))*56,math.sin(math.rad(202))*56,{Force=true,Rot=90-202})
 c:put("Weathered obelisk",160,-70,{Force=true}) c:put("Weathered obelisk",160,72,{Force=true}) c:put("Campfire",104,0,{})
 c:chain({{-56,-34},{-26,-12},{0,0},{26,12},{56,34}},{"Rock ridge","Mountain","Serrated ridge"},18,1,1.4,.55)
 c:put("Old graveyard",20,-110,{}) c:put("Ruined tower",-30,110,{})
 for _,p in {{-170,-92},{-176,-30},{-176,40},{-168,98},{-128,108},{-120,-104}} do c:put("Mountain",p[1],p[2],{Scale=c.Rng:NextNumber(.9,1.25),Fit=.45}) end
 for _,p in {{176,-124},{176,124},{176,-90},{176,90},{120,-118},{120,118}} do c:put("Highland massif",p[1],p[2],{Scale=c.Rng:NextNumber(1,1.4),Fit=.4}) end
 for _,g in {{-150,-100,22,22},{-118,104,24,24},{-60,-56,14,10},{-60,56,14,10},{-20,-104,16,10},{-20,104,16,10}} do c:grove(g[1],g[2],g[3],g[4],{"Pine tree","Pine tree","Cherry tree"},.9,1.4) end
 -- tree lines on the long edges: pines on the player side, dead trees in the orc land
 for x=-172,172,8 do for _,e in {-1,1} do if c.Rng:NextNumber()<.8 then c:put(x<0 and "Pine tree" or "Dead tree",x+c.Rng:NextNumber(-3,3),e*(116+c.Rng:NextNumber(-6,6)),{Scale=c.Rng:NextNumber(1,1.5),Fit=.5}) end end end
 for i=1,26 do c:put(({"Dead tree","Dead tree","Granite tors","Pebbled rock bank","Boulder"})[c.Rng:NextInteger(1,5)],c.Rng:NextNumber(10,176),c.Rng:NextNumber(-124,124),{Scale=c.Rng:NextNumber(1,1.4),Fit=.6}) end
 for i=1,0 do c:patch(i%2==0 and "SlateGround" or "AshGround",c.Rng:NextNumber(30,175),c.Rng:NextNumber(-120,120),c.Rng:NextNumber(26,52),c.Rng:NextNumber(26,52),c.Rng:NextNumber(0,90)) end
 for i=1,0 do c:patch(i%2==0 and "Meadow" or "ForestFloor",c.Rng:NextNumber(-170,-40),c.Rng:NextNumber(-110,110),c.Rng:NextNumber(24,48),c.Rng:NextNumber(24,48),c.Rng:NextNumber(0,90)) end
 for i=1,14 do c:put(({"Shrub patch","Wildflowers","Rock cluster","Fallen log"})[c.Rng:NextInteger(1,4)],c.Rng:NextNumber(-176,-20),c.Rng:NextNumber(-124,124),{Fit=.7}) end
 c.Fill={N=70,Ids={"Dead tree","Pine tree","Pine tree","Boulder","Rock cluster","Rock ridge","Granite tors","Pebbled rock bank"}}
 return c:finish("1v1","The orc king's stronghold. His keep hides behind a broken masonry wall; two roads reach its arched gates around a crag spine.","Highlands")
end
B.C4=function() -- Brothers in Arms (2v2): allied keeps linked by a rear road, cherry-wood hills split three lanes, a ruined keep in the middle
 local c=new("C4","Story: Brothers in Arms",448,352,"BirchVale",444,"Pine Highlands")
 c:castle(1,1,-176,-96) c:castle(2,1,-176,96) c:castle(3,2,176,96) c:castle(4,2,176,-96)
 for _,s in {1,-1} do
  for i,base in {{-176,-96},{-176,96}} do
   local slot=s==1 and i or i+2 local bx,bz=base[1]*s,base[2]*s local fz=bz<0 and 1 or -1
   for _,o in {{26,-36},{-12,-42},{30,32},{-18,38}} do c:farm("home",slot,bx+o[1]*s,bz+o[2]*s) end
   for _,o in {{74,22*fz},{58,-30*fz}} do c:farm("expansion",slot,bx+o[1]*s,bz+o[2]*s) end
  end
  for _,l in {{{-150,-96},{-80,-118},{0,-124}},{{-150,96},{-80,118},{0,124}},{{-150,-60},{-110,-10},{-60,0},{0,0}},{{-200,-60},{-206,0},{-200,60}}} do
   local pts={} for _,p in l do pts[#pts+1]={p[1]*s,p[2]*s} end c:lane(pts,7) c:road(pts,8)
  end
 end
 c:farm("central",0,-28,-34) c:farm("central",0,28,34)
 c:put("RuinedKeep",0,0,{Force=true,Zone=true}) c:put("Abbey ruins",0,-92,{Force=true,Zone=true}) c:put("Old graveyard",0,92,{Force=true,Zone=true,Rot=180})
 for _,s in {1,-1} do
  for _,sp in {{{-130,-56},{-96,-60},{-60,-66},{-30,-62}},{{-130,56},{-96,62},{-60,62},{-30,58}}} do
   local pts={} for _,p in sp do pts[#pts+1]={p[1]*s,p[2]*s} end c:chain(pts,{"Mountain","Rock ridge","Mountain"},18,1,1.5,.55)
  end
  for _,p in {{-220,-160},{-226,-20},{-220,150},{-150,-180},{-60,184}} do c:put("Mountain",p[1]*s,p[2]*s,{Scale=c.Rng:NextNumber(1.3,1.7),Fit=.35}) end
  -- pine lines along the outer edges, as on Pine Highlands
  for x=-212,-8,8 do for _,e in {-1,1} do if c.Rng:NextNumber()<.75 then c:put("Pine tree",(x+c.Rng:NextNumber(-3,3))*s,e*(164+c.Rng:NextNumber(-6,6))*s,{Scale=c.Rng:NextNumber(1,1.5),Fit=.5}) end end end
  for z=-150,150,8 do if c.Rng:NextNumber()<.7 then c:put("Pine tree",-(214+c.Rng:NextNumber(-5,5))*s,z*s,{Scale=c.Rng:NextNumber(1,1.5),Fit=.5}) end end
  c:ledge(-90*s,150*s,-80*s,120*s) c:ledge(-90*s,-150*s,-80*s,-120*s)
  for _,g in {{-210,-150,22,22},{-210,150,22,22},{-120,-20,18,16},{-60,-150,22,20},{-60,150,22,20},{-150,0,14,10},{-100,-90,14,10},{-100,90,14,10}} do c:grove(g[1]*s,g[2]*s,g[3],g[4],{"Pine tree","Cherry tree","Pine tree"},.9,1.4) end
  c:put("Watermill",-130*s,-150*s,{}) c:put("Cottage",-140*s,150*s,{}) c:put("Village well",-110*s,-140*s,{})
  for i=1,26 do c:put(({"Boulder","Shrub patch","Wildflowers","Tree stump","Rock cluster","Reed bed","Fallen log","Wildflowers"})[c.Rng:NextInteger(1,8)],c.Rng:NextNumber(-220,-10)*s,c.Rng:NextNumber(-172,172)*s,{Scale=c.Rng:NextNumber(.9,1.3),Fit=.7}) end
  for i=1,0 do c:patch(({"Meadow","ForestFloor","DryGrass"})[c.Rng:NextInteger(1,3)],c.Rng:NextNumber(-215,-10)*s,c.Rng:NextNumber(-170,170)*s,c.Rng:NextNumber(24,56),c.Rng:NextNumber(24,56),c.Rng:NextNumber(0,90)) end
 end
 c.Fill={N=50,Ids={"Pine tree","Pine tree","Cherry tree","Boulder","Rock cluster","Shrub patch","Rock ridge"}}
 return c:finish("2v2","Two allied keeps on each side of a cherry vale. Wooded hills split three lanes that meet at a ruined keep.","Forest")
end

-- ===== carved composition (skirmish maps), point-symmetric =====
-- o.Castles: P1-side castle spots (team 1; team 2 is mirrored); o.BaseR: the pocket round each castle;
-- o.Pockets {x,z,r}; o.Valleys {{x,z},...,W=width}; o.Lakes {x,z,rx,rz,Fords={{ax,az,bx,bz,w}}} (mirrored unless
-- centred); o.Expansions {x,z} side-pocket plots; o.Central {x,z} contested plots; o.Landmarks, o.Groves, o.Trees, o.Props.
local function farmNear(c,role,slot,x,z,s) -- nearest spot to (x,z) that is carved, dry and clear (spiral mirrors with s)
 for r=0,32,4 do for a=0,330,30 do local px,pz=x+math.cos(math.rad(a))*r*s,z+math.sin(math.rad(a))*r*s
  if math.abs(px)<c.HX-30 and math.abs(pz)<c.HZ-30 and c:open(px,pz,9) and not c:wet(px,pz,10) and c:free(px,pz,8) then c:farm(role,slot,px,pz) return true end
  if r==0 then break end end end
 warn(c.Name..": no room for a "..role.." plot near "..x..","..z) return false
end
local function carved(c,o)
 local n=#o.Castles c.RockColor=o.RockColor
 for i,p in o.Castles do c:castle(i,1,p[1],p[2]) c:castle(n+i,2,-p[1],-p[2]) c:pocket(p[1],p[2],o.BaseR or 48,.8) end
 for _,p in o.Pockets or {} do c:pocket(p[1],p[2],p[3]) end
 for _,v in o.Valleys or {} do c:valley(v,v.W or 18) end
 for _,l in o.Lakes or {} do
  for _,s in (l[1]==0 and l[2]==0) and {1} or {1,-1} do
   local f={} for _,q in l.Fords or {} do f[#f+1]={q[1]*s,q[2]*s,q[3]*s,q[4]*s,q[5]} end c:lake(l[1]*s,l[2]*s,l[3],l[4],f)
  end
  for _,q in l.Fords or {} do c:valley({{q[1],q[2]},{q[3],q[4]}},q[5]+8,true) end -- the causeway is carved ground
 end
 c:carve()
 for i,p in o.Castles do c:farmRing(i,p[1],p[2],1,i) c:farmRing(n+i,-p[1],-p[2],-1,i) end
 for _,p in o.Expansions or {} do
  local best,bi=math.huge,1 for i,q in o.Castles do local d=(q[1]-p[1])^2+(q[2]-p[2])^2 if d<best then best,bi=d,i end end
  farmNear(c,"expansion",bi,p[1],p[2],1) farmNear(c,"expansion",n+bi,-p[1],-p[2],-1)
 end
 for _,l in o.Landmarks or {} do
  if l.Mirror then for _,s in {1,-1} do c:put(l.Id,l[1]*s,l[2]*s,{Rot=(l.Rot or 0)+(s==1 and 0 or 180),Scale=l.Scale,Force=true,Zone=true}) end
  else c:put(l.Id,l[1],l[2],{Rot=l.Rot or 0,Scale=l.Scale,Force=true,Zone=true}) end
 end
 for _,p in o.Central or {} do farmNear(c,"central",0,p[1],p[2],1) if p[1]~=0 or p[2]~=0 then farmNear(c,"central",0,-p[1],-p[2],-1) end end
 for _,g in o.Groves or {} do for _,s in {1,-1} do c:grove(g[1]*s,g[2]*s,g[3],g[4],o.Trees,.9,1.4,{farm=6,castle=10}) end end
 for _,s in {1,-1} do for _=1,o.PropCount or 30 do
  c:put(o.Props[c.Rng:NextInteger(1,#o.Props)],c.Rng:NextNumber(-c.HX+10,-6)*s,c.Rng:NextNumber(-c.HZ+10,c.HZ-10)*s,{Scale=c.Rng:NextNumber(.8,1.3),Fit=.7})
 end end
 c.Fill={N=o.FillCount or 24,Ids=o.Trees}
end
local function ring(r,w) local p={W=w} for a=0,360,30 do p[#p+1]={math.cos(math.rad(a))*r,math.sin(math.rad(a))*r} end return p end
local function skirmish(id,name,W,D,biome,seed,ground) local c=new(id,name,W,D,biome,seed,ground) c.Skirmish=true return c end
B.S1=function() -- 1v1: a lake in the middle hollow; each base reaches it by a main valley and a flank through its side pocket
 local c=skirmish("S1","Amberleaf Hollow",360,256,"AutumnWoods",701,"Pine Highlands")
 carved(c,{Castles={{-132,0}},BaseR=54,RockColor=Color3.fromRGB(104,88,74),
  Pockets={{0,0,50},{-66,-88,26}},
  Valleys={{{-96,22},{-80,46},{-56,54},{-40,42},W=18},{{-112,-34},{-92,-62},{-72,-80},W=16},{{-52,-78},{-38,-62},{-28,-50},W=14}},
  Lakes={{0,0,26,22,Fords={{-56,0,56,0,12}}}},
  Expansions={{-66,-88}},Central={{0,36}},
  Landmarks={{Id="Ruined tower",-52,20,Scale=1.1,Mirror=true}},
  Groves={{-150,-50,12,6},{-148,52,12,6}},
  Trees={"Cherry tree","Pine tree","Cherry tree","Dead tree"},Props={"Fallen log","Tree stump","Boulder","Shrub patch","Wildflowers","Rock cluster"}})
 return c:finish("1v1","A still lake fills the hollow between two orchards. Each side has a main valley into the hollow and a narrow flank through its side pocket; a causeway crosses the water.","Forest")
end
B.S2=function() -- 1v1: a long S-shaped valley to a small bonfire arena, and a high flank past each side pocket
 local c=skirmish("S2","Frostfang Pass",360,256,"WinterMarch",702,"Snowy Valley")
 carved(c,{Castles={{-132,0}},BaseR=52,RockColor=Color3.fromRGB(168,176,190),
  Pockets={{0,0,36},{-92,88,24}},
  Valleys={{{-96,-26},{-70,-66},{-30,-74},{4,-56},{14,-26},{0,0},W=20},{{-120,40},{-100,72},W=16},{{-72,98},{-34,96},{-12,66},{-6,34},W=14}},
  Expansions={{-92,88}},Central={{0,22}},
  Landmarks={{Id="Bonfire",0,0}},
  Groves={{-150,-48,10,5}},
  Trees={"Pine tree","Pine tree","Dead tree"},Props={"Boulder","Rock cluster","Fern patch","Boulder","Fallen log"}})
 return c:finish("1v1","A frozen pass. The main road winds through a long S-shaped valley to the bonfire; a narrow high path runs past each side camp.","Snow")
end
B.S3=function() -- 2v2: a fen in the middle with a causeway over its mere; marsh pools and side hollows round it
 local c=skirmish("S3","Ravenmoor",448,352,"RavenMarsh",703,"Pine Highlands")
 carved(c,{Castles={{-176,-88},{-176,88}},BaseR=54,RockColor=Color3.fromRGB(74,70,64),
  Pockets={{0,0,56},{-104,-150,26},{-104,150,26}},
  Valleys={{{-176,-40},{-182,0},{-176,40},W=30},
   {{-132,-70},{-96,-52},{-66,-24},{-44,-10},W=18},{{-132,72},{-98,64},{-72,44},{-52,30},W=18},
   {{-150,-124},{-124,-142},W=14},{{-150,124},{-124,142},W=14},
   {{-80,-150},{-40,-126},{-12,-92},{0,-66},W=14}},
  Lakes={{0,0,32,24,Fords={{-50,6,50,-6,10}}},{-60,112,16,12}},
  Expansions={{-104,-150},{-104,150}},Central={{-40,-30},{-38,30}},
  Landmarks={{Id="Old graveyard",0,60,Mirror=true}},
  Groves={{-200,-130,12,6},{-200,130,12,6}},
  Trees={"Dead tree","Pine tree","Dead tree"},Props={"Boulder","Tree stump","Fallen log","Rock cluster","Reed bed","Shrub patch"}})
 return c:finish("2v2","A sunken fen between two moorland camps. Valleys wind down to the mere and its causeway; a narrow back path links the side hollows to the fen.","Highlands")
end
B.S4=function() -- 2v2: each team's castles sit on a loop of valley round a rock core; one bridge from each side to the mill island
 local c=skirmish("S4","Millbrook Downs",448,352,"Greenlands",704,"Pine Highlands")
 carved(c,{Castles={{-176,-88},{-176,88}},BaseR=50,RockColor=Color3.fromRGB(88,76,66),
  Pockets={{-118,-150,22}},
  Valleys={{{-150,-112},{-192,-66},{-194,0},{-192,66},{-150,112},{-114,66},{-112,0},{-114,-66},{-150,-112},W=26},
   {{-140,-126},{-124,-146},W=14},
   {{-150,-140},{-60,-146},{60,-146},{150,-140},W=14}}, -- the long way round, under the rim
  -- the island is a wide, short "ford" in the middle of the lake; the bridges are a narrow ford across it
  Lakes={{0,0,82,70,Fords={{-114,0,114,0,12},{-2,0,2,0,72}}}},
  Expansions={{-118,-150}},Central={{-12,16}},
  Groves={{-160,0,12,6}},
  Trees={"Pine tree","Cherry tree","Pine tree"},Props={"Wildflowers","Shrub patch","Boulder","HayStack","Fallen log","Rock cluster"}})
 return c:finish("2v2","A lake fills the downs. One narrow bridge from each side reaches the island farms in the middle; the only other way is the long flank path under the cliffs.","Grassland")
end
B.S5=function() -- 3v3: three winding lanes tied together by narrow cross valleys, meeting at a plaza of ruined keeps
 local c=skirmish("S5","Kingsreach Plains",560,448,"Greenlands",705,"Pine Highlands")
 carved(c,{Castles={{-232,-143},{-232,0},{-232,143}},BaseR=52,RockColor=Color3.fromRGB(110,100,90),
  Pockets={{0,0,62},{-150,-196,22},{-150,196,22}},
  Valleys={{{-246,-100},{-252,-40},{-246,40},{-252,100},W=26},
   {{-190,-128},{-140,-104},{-100,-126},{-56,-104},{-30,-58},W=18},
   {{-186,6},{-140,18},{-100,-6},{-62,8},W=20},
   {{-190,128},{-140,108},{-100,124},{-60,98},{-32,56},W=18},
   {{-100,-118},{-96,-60},{-100,-6},W=14},{{-100,-6},{-104,60},{-100,120},W=14},
   {{-210,-170},{-166,-190},W=14},{{-210,170},{-166,190},W=14}},
  Expansions={{-150,-196},{-150,196}},Central={{0,34},{-36,0}},
  Landmarks={{Id="RuinedKeep",-30,-30,Mirror=true}},
  Groves={{-200,-60,12,6},{-200,60,12,6}},
  Trees={"Pine tree","Cherry tree","Pine tree"},Props={"Wildflowers","Shrub patch","Boulder","HayStack","Broken cart","Fallen log","Rock cluster"}})
 return c:finish("3v3","Three winding lanes run from the keeps to a plaza of ruined towers, tied together by narrow cross valleys where flanks are won.","Grassland")
end
B.S6=function() -- 3v3: the lanes run into a ring valley round a tall basalt crown in the middle
 local c=skirmish("S6","Ashen Steppes",560,448,"Ashlands",706,"Volcano 1v1 By lightburt")
 carved(c,{Castles={{-232,-143},{-232,0},{-232,143}},BaseR=52,RockColor=Color3.fromRGB(56,50,48),
  Pockets={{-150,-196,22},{-150,196,22},{0,86,22},{-86,0,22}}, -- bays off the ring hold the contested plots
  Valleys={{{-246,-100},{-252,-40},{-246,40},{-252,100},W=26},
   {{-190,-128},{-130,-104},{-80,-70},{-52,-44},W=18},
   {{-186,4},{-130,-14},{-86,4},{-64,0},W=20},
   {{-190,128},{-134,100},{-86,64},{-48,44},W=18},
   ring(62,34),
   {{-210,-170},{-160,-190},W=14},{{-210,170},{-160,190},W=14}},
  Expansions={{-150,-196},{-150,196}},Central={{0,90},{-90,0}},
  Landmarks={{Id="Weathered obelisk",-44,-44,Scale=1.2,Mirror=true}},
  Groves={{-200,-60,10,5},{-200,60,10,5}},
  Trees={"Dead tree"},Props={"Pebbled rock bank","Granite tors","Boulder","Lava-bank rocks","Mineral crystals"}})
 return c:finish("3v3","Black ash valleys lead from the keeps into a ring round the basalt crown. Whoever holds the ring holds the steppes.","Volcanic")
end

-- pass 210: siege maps ("Beat This Siege", RTSSieges). One-sided: the player's Castle in the west, the enemy camp
-- in the east, and a river from edge to edge with a single plank bridge as the only crossing.
B.T1=function()
 local c=new("T1","Siege: The Last Bridge",320,224,"Greenlands",801,"Pine Highlands") c.NoMirror=true
 c:castle(1,1,-122,0) c:castle(2,2,122,0)
 c:pocket(-122,0,40,.85)                                 -- the player's bowl
 c:valley({{-90,4},{-74,-4},{-58,0}},13)                 -- the gate: a narrow neck between the bowl and the river
 c:pocket(-50,0,11,.8)                                   -- west bridgehead
 c:pocket(-72,26,12,.85) c:valley({{-74,4},{-72,20}},12)  -- the spell ledge beside the gate (RTSSieges MakerAt)
 c:lake(-24,0,15,220,{{-46,0,-2,0,16}})                  -- the river; the bridge (16 wide: cavalry and rams fit) is the only way over
 c:valley({{-46,0},{-2,0}},24,true)
 c:pocket(4,0,12,.8)                                     -- east bridgehead
 c:valley({{6,0},{30,-34},{64,-22},{84,8},{104,0}},22)   -- the enemy road winds in from their camp
 c:pocket(120,0,42,.85)
 c:pocket(48,46,18) c:pocket(-122,64,16)                 -- side meadows (farms)
 c:valley({{30,-28},{48,30}},14) c:valley({{-122,36},{-122,56}},12)
 c.RockColor=Color3.fromRGB(96,86,76)
 c:carve()
 -- the bridge: a plank deck with rails over the causeway
 local deck=Instance.new("Model") deck.Name="The Last Bridge" deck.Parent=c.Static
 local function part(size,cf,color,collide)
  local q=Instance.new("Part") q.Anchored=true q.Size=size q.CFrame=cf q.Color=color q.Material=Enum.Material.WoodPlanks q.CanCollide=collide q.Parent=deck return q
 end
 for x=-44,-4,4 do part(Vector3.new(3.6,.3,16),CFrame.new(x,.15,0),Color3.fromRGB(122,88,58),false) end
 for _,z in {-8.6,8.6} do
  part(Vector3.new(44,.6,.6),CFrame.new(-24,2.6,z),Color3.fromRGB(96,68,44),false)
  for x=-46,-2,6 do part(Vector3.new(.9,3,.9),CFrame.new(x,1.5,z),Color3.fromRGB(86,60,40),false) end -- decorative: posts must not snag troops
 end
 c:farmRing(1,-122,0,1,1) c:farmRing(2,122,0,-1,1)
 c:farm("expansion",1,-122,64) c:farm("expansion",2,48,46)
 for _,g in {{-150,-50,12,6},{-90,-40,10,5},{60,60,12,6},{140,-60,12,6}} do c:grove(g[1],g[2],g[3],g[4],{"Pine tree","Pine tree","Cherry tree"},.9,1.4) end
 c.Fill={N=10,Ids={"Pine tree","Cherry tree"}} c.Skirmish=nil
 return c:finish("1v1","Beat This Siege: hold the last bridge for three minutes.","Grassland")
end
-- pass 198: Survival maps (RTSSieges.Survival). The player's Castle in the west with farm meadows and a tower ledge
-- to build up; the enemy camp in the east; one long road between them that every wave walks (RTSSieges Route).
local function survivalBase(c,ledgeZ)
 c:castle(1,1,-140,0) c:castle(2,2,150,0)
 c:pocket(-140,0,46,.85)                                      -- the player's bowl: room for houses, barracks and towers
 c:pocket(-140,72,18,.85) c:valley({{-140,40},{-140,62}},14)  -- north meadow (farms)
 c:pocket(-140,-72,18,.85) c:valley({{-140,-40},{-140,-62}},14) -- south meadow (farms)
 c:pocket(-100,ledgeZ,13,.85) c:valley({{-110,ledgeZ*.4},{-100,ledgeZ*.8}},12) -- the spell ledge (MakerAt)
 c:pocket(150,0,36,.85)                                       -- the enemy camp
end
local function survivalFinish(c,desc)
 c.RockColor=c.RockColor or Color3.fromRGB(96,90,82)
 c:carve()
 c:farmRing(1,-140,0,1,1) c:farmRing(2,150,0,-1,1)
 c:farm("expansion",1,-140,72) c:farm("expansion",1,-140,-72)
 c.Fill={N=10,Ids=c.FillIds or{"Pine tree","Cherry tree"}} c.Skirmish=nil
 return c:finish("1v1",desc,c.Profile or"Grassland")
end
B.V1=function() -- The Crossroads: green farmland; the road winds past a crossroads in the middle
 local c=new("V1","Survival: The Crossroads",360,240,"Greenlands",821,"Pine Highlands") c.NoMirror=true
 survivalBase(c,34)
 c:valley({{-104,0},{-60,-30},{-10,-40},{30,0},{60,40},{100,30},{130,0}},22)
 c:pocket(30,0,22,.85) c:pocket(-60,-30,14,.85)
 for _,g in {{-60,40,12,6},{20,-70,12,6},{90,-50,10,5},{100,80,10,5}} do c:grove(g[1],g[2],g[3],g[4],{"Pine tree","Cherry tree"},.9,1.4) end
 return survivalFinish(c,"Survival: hold the crossroads farmland against endless waves.")
end
B.V2=function() -- Frostfang Gate: a narrow snow canyon that switches back twice before the Castle
 local c=new("V2","Survival: Frostfang Gate",360,240,"WinterMarch",822,"Snowy Valley") c.NoMirror=true
 survivalBase(c,-34)
 c:valley({{-104,0},{-70,40},{-20,50},{10,-10},{50,-50},{100,-30},{130,0}},18)
 c:pocket(-20,50,16,.85) c:pocket(50,-50,16,.85)
 c.RockColor=Color3.fromRGB(190,198,210);c.FillIds={"Pine tree","Dead tree"};c.Profile="Snow"
 return survivalFinish(c,"Survival: a frozen canyon road that switches back twice before your gate.")
end
B.V3=function() -- Ravenmoor Fen: a black mere across the map; one causeway carries the road over it
 local c=new("V3","Survival: Ravenmoor Fen",360,240,"RavenMarsh",823,"Pine Highlands") c.NoMirror=true
 survivalBase(c,34)
 c:lake(10,0,22,118,{{-14,0,34,0,16}})
 c:valley({{-104,0},{-60,10},{-14,0}},22) c:valley({{-14,0},{34,0}},20,true)
 c:valley({{34,0},{70,-30},{110,-10},{130,0}},22)
 c:pocket(-14,0,12,.8) c:pocket(36,0,12,.8)
 c.FillIds={"Dead tree","Pine tree"};c.Profile="Highlands"
 return survivalFinish(c,"Survival: one causeway over the black mere is the only way in.")
end
-- Army Sandbox (RTSSandbox): a completely open plain (no trees, props or farms) and, behind a rock band, a narrow
-- 16-stud pass between two small staging hollows. Story-only, so matchmaking never offers it.
B.X1=function()
 local c=new("X1","Sandbox: Proving Grounds",400,300,"Greenlands",811,"Pine Highlands") c.NoMirror=true
 c:castle(1,1,-160,0) c:castle(2,2,160,0)
 for _,s in {1,-1} do
  c:pocket(-160*s,0,40,.85)                                    -- each castle's bowl
  c:pocket(-48*s,-45,52,.95)                                   -- the open plain: two wide, smooth carves that overlap
  c:valley({{-128*s,-8},{-92*s,-34}},28,true)                  -- bowl to plain
  c:pocket(-72*s,95,26,.9)                                     -- the staging hollows at each end of the pass
  c:valley({{-150*s,34},{-92*s,82}},20,true)                   -- bowl to hollow
 end
 c:pocket(0,-45,52,.95)
 c:valley({{-48,95},{48,95}},16,true)                         -- the narrow pass
 c.RockColor=Color3.fromRGB(104,96,86)
 c:carve()
 c:farm("home",1,-160,32) c:farm("home",2,160,-32) -- one plot per bowl: nothing on the plain
 return c:finish("1v1","Army Sandbox: an open plain, and a narrow pass behind the ridge.","Grassland")
end
-- Side story S1 "The Harbour of Ironvale" (RTSCampaign S1). A sea map: the open sea runs off the south and west edges
-- (Ocean water and the Ocean landscape profile, so the scenery past the edge is sea too). The player holds the west
-- coast; the raiders hold the east hill and an inner harbour closed by a rock mole. A channel of about 22 studs runs
-- through the mole: the navy-first raider bot strings its Harbour Chain there (RTSServer AI.chainSites picks the shortest
-- crossing near its Dockyard). A deep bay cuts into the middle; a land road runs along the north (chapter Role="Guard").
-- woods hug the cliffs: trees on carved ground just inside the rock edge, clear of farms, castles and water
function Ctx:edgeWoods(ids,chance,step)
 local n=0 step=step or 7
 for z=-self.HZ+20,self.HZ-20,step do for x=-self.HX+20,self.HX-20,step do
  local px,pz=x+self.Rng:NextNumber(-2,2),z+self.Rng:NextNumber(-2,2)
  if self:open(px,pz,2) and not self:open(px,pz,12) and not self:wet(px,pz,6) and self.Rng:NextNumber()<chance
   and self:free(px,pz,3,{farm=4,castle=8,water=4}) and self:put(ids[self.Rng:NextInteger(1,#ids)],px,pz,{Scale=self.Rng:NextNumber(.9,1.4),Fit=.5}) then n+=1 end
 end end
 return n
end
B.H1=function()
 local c=new("S1","Story: The Harbour of Ironvale",384,256,"Greenlands",901,"Pine Highlands") c.NoMirror=true
 -- dry zones beat the sea: the harbour mole (with the channel gap), the inner harbour's east shore and the islands
 local islands={{-30,-62,14},{44,-100,11}}
 c.Dry={{112,-140,112,-84,8},{112,-48,112,-18,8},{190,-140,190,-18,12}}
 for _,i in islands do c.Dry[#c.Dry+1]={i[1],i[2],i[1],i[2],i[3]} end
 function c:wet(x,z,m) m=m or 0
  for _,d in self.Dry do if seg(x,z,d[1],d[2],d[3],d[4])<d[5]-m then return false end end
  return Ctx.wet(self,x,z,m) end
 c:castle(1,1,-140,40) c:castle(2,2,142,46)
 c:pocket(-140,40,56,.85)                                    -- the player's coast
 c:pocket(-84,8,22,.85) c:valley({{-112,22},{-84,8}},18)     -- the fishing village on the bay
 c:pocket(142,46,56,.85)                                     -- the raiders' hill
 c:pocket(148,-18,28,.85)                                    -- the raiders' quay on the inner harbour
 c:pocket(112,-40,11,.85) c:valley({{112,-40},{140,-22}},14) -- the north chain bank, on the mole
 c:pocket(112,-92,10,.85)                                    -- the south chain bank
 c:valley({{-110,86},{-60,98},{0,92},{60,98},{112,86}},22)   -- the land road along the north
 c:pocket(0,94,24,.85) c:pocket(118,104,16,.85)
 for _,i in islands do c:pocket(i[1],i[2],i[3]+4,.8) end
 c:lake(-40,-84,165,84)        -- the open sea, running off the south and west edges
 c:lake(4,18,58,36)            -- the bay
 c:lake(162,-70,34,30)         -- the raiders' inner harbour
 c:lake(112,-66,26,14)         -- the channel through the mole
 c.RockColor=Color3.fromRGB(110,104,96)
 c:carve()
 -- ships must sail from the open sea into the inner harbour, and only through the channel (one Harbour Chain span)
 do local st,seen,q=4,{},{} local function key(x,z)return x..","..z end
  q[1]={-60,-90} seen[key(-60,-90)]=true local reached=false
  while #q>0 do local p=table.remove(q) if math.abs(p[1]-164)<8 and math.abs(p[2]+72)<8 then reached=true break end
   for _,d in {{st,0},{-st,0},{0,st},{0,-st}} do local x,z=p[1]+d[1],p[2]+d[2] local k=key(x,z)
    if not seen[k] and math.abs(x)<c.HX and math.abs(z)<c.HZ and c:wet(x,z,0) then seen[k]=true q[#q+1]={x,z} end end end
  assert(reached,"Harbour map: the open sea does not reach the inner harbour")
  local w=0 for z=-c.HZ,c.HZ,2 do if c:wet(112,z,0) then w+=2 end end
  assert(w>=14 and w<=60,"Harbour map: the channel must stay inside one Harbour Chain span (is "..w..")")
 end
 local fish=SS.RTSMaps["Pine Highlands"].NavalSites:FindFirstChildWhichIsA("BasePart")
 for i,p in {{-100,-70},{-20,-40},{50,-60},{-40,-110},{166,-80},{10,20}} do if fish and c:wet(p[1],p[2],4) then
  local m=fish:Clone() m.Name="HarbourFishing_"..i m.CFrame=CFrame.new(p[1],fish.Position.Y,p[2]) m.Parent=c.Map.NavalSites end end
 c:farmRing(1,-140,40,1,1) c:farmRing(2,142,46,-1,1)
 c:farm("expansion",1,-90,14) c:farm("expansion",2,118,104) c:farm("central",0,0,94)
 c:put("PirateWatchtower75",122,-36,{Rot=200,Force=true,Zone=true})
 c:put("PirateCamp75",172,-10,{Rot=250,Force=true,Zone=true})
 c:put("FishingHut",-74,0,{Rot=180,Force=true,Zone=true})
 c:put("Ruined tower",0,108,{Scale=1.1,Force=true,Zone=true})
 c:put("Ruined tower",islands[1][1],islands[1][2],{Scale=.8,Force=true})
 c:put("BoatWreck75",islands[2][1],islands[2][2],{Rot=20,Force=true})
 local avoid={farm=6,castle=12,water=4} local made,tries=0,0
 while made<16 and tries<600 do tries+=1
  local x,z=c.Rng:NextNumber(-c.HX+20,c.HX-20),c.Rng:NextNumber(-c.HZ+20,c.HZ-20)
  if c:open(x,z,8) and c:free(x,z,6,avoid) then if c:grove(x,z,c.Rng:NextNumber(8,13),c.Rng:NextInteger(4,8),{"Pine tree","Pine tree","Cherry tree"},.9,1.4,avoid)>0 then made+=1 end end
 end
 local props=0 for _=1,300 do if props>=40 then break end
  local x,z=c.Rng:NextNumber(-c.HX+12,c.HX-12),c.Rng:NextNumber(-c.HZ+12,c.HZ-12)
  local shore=c:wet(x,z,8) and not c:wet(x,z,0)
  local id=shore and({"Reed bed","Pebbled rock bank","Pebbled rock bank"})[c.Rng:NextInteger(1,3)] or({"Boulder","Fallen log","Shrub patch","Wildflowers","Rock cluster","Tree stump"})[c.Rng:NextInteger(1,6)]
  if c:open(x,z,3) and c:put(id,x,z,{Scale=c.Rng:NextNumber(.8,1.2),Fit=.7}) then props+=1 end
 end
 c:edgeWoods({"Pine tree","Pine tree","Cherry tree","Rock cluster"},.55)
 local msg=c:finish("1v1","The Harbour of Ironvale: win the open sea, break the raiders' chain across the harbour channel and take their harbour.","Ocean")
 -- sea water, not river water: Ocean class and an ocean colour; "Ocean" above also makes the scenery past the edge sea
 for _,t in c.Map.TerrainTiles:GetChildren() do if t:IsA("BasePart") and t:GetAttribute("RTS_MapObjectType")=="Water" then
  t.Name="Harbour sea" t:SetAttribute("RTS_WaterClass73","Ocean") t:SetAttribute("RTS_LiquidType63","OceanWater") t:SetAttribute("RTS_SurfaceStyle63","OceanWater")
  t.Material=Enum.Material.SmoothPlastic t.Transparency=.12 t.Color=Color3.fromRGB(70,112,146) end end
 c.Map:SetAttribute("RTS_NavalEnabled",true) c.Map:SetAttribute("RTS_NavalMode59","Auto") c.Map:SetAttribute("RTS_NavalRouteCount151",1)
 return msg
end
function M.build(id) return B[id]() end
function M.validate(id)
 local names={C1="Story: The Border Farms",C2="Story: Snowbound Watch",C3="Story: The Orc Vanguard",C4="Story: Brothers in Arms",C5="Story: Fire Mountain",C6="Story: The Iron Crown",
  T1="Siege: The Last Bridge",X1="Sandbox: Proving Grounds",V1="Survival: The Crossroads",V2="Survival: Frostfang Gate",V3="Survival: Ravenmoor Fen",S1="Amberleaf Hollow",H1="Story: The Harbour of Ironvale",S2="Frostfang Pass",S3="Ravenmoor",S4="Millbrook Downs",S5="Kingsreach Plains",S6="Ashen Steppes"}
 local map=SS.RTSMaps:FindFirstChild(names[id]) if not map then return id.." missing" end
 local ok,errs=require(game.ServerScriptService.RTSMapValidation).check(map,map:GetAttribute("RTS_GameMode"),require(game.ReplicatedStorage.RTS.Constants))
 local d={} for _,e in errs do d[e]=(d[e] or 0)+1 end local t={} for e,c in pairs(d) do t[#t+1]=e.." x"..c end
 local loose,floating=0,0
 for _,d in map:GetDescendants() do if d:IsA("BasePart") and not d.Anchored then loose+=1 end end
 for _,m in map.Static:GetChildren() do if m:IsA("Model") then local cf,sz=m:GetBoundingBox() if cf.Position.Y-sz.Y/2>2 then floating+=1 end end end
 if loose>0 then ok=false t[#t+1]="unanchored parts x"..loose end
 if floating>0 then t[#t+1]="floating models x"..floating end
 return map.Name..": valid="..tostring(ok)..(#t>0 and(" | "..table.concat(t,"; ")) or "")
end
_G.StoryMaps=M
return "StoryMaps v3 ready"
