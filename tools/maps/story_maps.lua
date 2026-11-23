-- Story battlefields v4 (Studio command bar / MCP). Builds the six "The Ironvale Chronicle" maps into
-- ServerStorage.RTSMaps from pieces cloned out of the approved hand-made maps (KIT below), with the Map Workshop
-- asset factory (RTSMapWorkshopAssets57.make) only for buildings and roads the kits don't have.
-- Composition follows the approved maps (Pine Highlands, Rocky Forest) and the owner's MapDesign notes:
-- one consistent rock style, a bold central spine that splits the field into two routes (three in 2v2), buildable
-- high ground (plateau + ramp) beside each route, clustered woods, a landmark at every objective, staggered farms,
-- castles in partly walled pockets. 1v1 maps are point-symmetric for fairness; chapter 6 is a deliberately unfair finale.
-- Usage: run this chunk (defines _G.StoryMaps), then _G.StoryMaps.build("C1") .. ("C6") and .validate(id).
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
-- pass 205: roads follow the land instead of running fort to fort in straight lines. Each leg bends sideways
-- (seeded per route key, so a point-mirrored route bends the mirrored way and the map stays fair), then
-- corner cutting rounds the bends into a winding track. The ends stay put, so roads still meet castles and the centre.
function Ctx:curvy(pts,key)
 local r=Random.new(self.Seed*31+key) local out={pts[1]}
 for i=1,#pts-1 do
  local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2] local L=math.sqrt((bx-ax)^2+(bz-az)^2)
  -- one broad bend per leg (several small ones read as a wobbly line, not a track worn into the land)
  local nx,nz=(bz-az)/L,-(bx-ax)/L local off=(r:NextNumber()<.5 and -1 or 1)*r:NextNumber(.5,1)*math.min(L*.28,20)
  out[#out+1]={(ax+bx)/2+nx*off,(az+bz)/2+nz*off}
  out[#out+1]=pts[i+1]
 end
 for _=1,3 do local sm={out[1]}
  for i=1,#out-1 do local a,b=out[i],out[i+1] sm[#sm+1]={a[1]*.75+b[1]*.25,a[2]*.75+b[2]*.25} sm[#sm+1]={a[1]*.25+b[1]*.75,a[2]*.25+b[2]*.75} end
  sm[#sm+1]=out[#out] out=sm end
 return out
end
do -- self-check: ends stay put and a mirrored route bends the mirrored way
 local c=setmetatable({Seed=5},Ctx) local a=c:curvy({{-100,0},{-40,30},{0,0}},1) local b=c:curvy({{100,0},{40,-30},{0,0}},1)
 assert(a[1][1]==-100 and a[#a][1]==0 and #a==#b and math.abs(a[5][1]+b[5][1])<1e-9 and math.abs(a[5][2]+b[5][2])<1e-9)
end
function Ctx:road(pts,w,id)
 if self.Skirmish then return end -- pass 206: open battlefields like the Volcano map; the lanes still place the passes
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
-- pass 204: chokepoints. A continuous cliff along pts (overlapping pieces) with a gap wherever a road lane crosses it,
-- plus any extra gaps {x,z,w}. Fights then happen at these passes instead of on an open field.
-- o.Ids (kit pieces), o.Gap (road gap width, default 16), o.Gaps (extra {x,z,w}), o.Step (default 13), o.Half (piece half-length, default 15)
local function crossS(ax,az,bx,bz,cx,cz,dx,dz) -- param t on segment a-b where it crosses c-d, or nil
 local rx,rz,sx,sz=bx-ax,bz-az,dx-cx,dz-cz
 local den=rx*sz-rz*sx if math.abs(den)<1e-6 then return nil end
 local t=((cx-ax)*sz-(cz-az)*sx)/den local u=((cx-ax)*rz-(cz-az)*rx)/den
 if t>=0 and t<=1 and u>=0 and u<=1 then return t end
end
-- one cliff piece, scaled so its footprint is `size` studs, standing on the ground, facing along the wall
function Ctx:wallPiece(ids,x,z,rot,size,tint)
 local id=ids[self.Rng:NextInteger(1,#ids)]
 local src=KIT[id] if not src then warn("wall piece missing: "..id) return nil end
 -- stay clear of farm plots: the farm pass deletes anything solid on one, which would punch a hole in the ridge
 for _,f in self.Farms:GetChildren() do local d=math.sqrt((f.Position.X-x)^2+(f.Position.Z-z)^2)-math.max(f.Size.X,f.Size.Z)*.71-3 size=math.min(size,2*d) end
 if size<8 then return nil end
 -- one consistent variant: kit variants differ a lot in shape, which made pass widths random
 -- (any roughly square variant is fine: a long one leaves slits at its tapered ends)
 local best,ok={}, {} for _,v in src do local e=v:GetExtentsSize() local sq=math.min(e.X,e.Z)/math.max(e.X,e.Z)
  if not best[2] or sq>best[2] then best={v,sq} end if sq>.8 then ok[#ok+1]=v end end
 local m=(#ok>0 and ok[self.Rng:NextInteger(1,#ok)] or best[1]):Clone()
 local shade=self.Rng:NextNumber(-.08,.08) -- weathering: neighbouring rocks are never quite the same grey
 for _,p in m:GetDescendants() do if p:IsA("BasePart") then local h,s,v=p.Color:ToHSV() p.Color=Color3.fromHSV(h,s,math.clamp(v+shade,0,1)) end end
 local cf,sz=m:GetBoundingBox() m.WorldPivot=CFrame.new(cf.Position.X,cf.Position.Y-sz.Y/2,cf.Position.Z)
 m:ScaleTo(m:GetScale()*size/math.max(sz.X,sz.Z))
 m:PivotTo(CFrame.new(x,-1,z)*CFrame.Angles(0,math.rad(rot),0))
 -- stretch upward: at wall scale the kit rocks are only ~14 studs tall and read as rubble, not a ridge you go around
 local k=self.WallTall or 1.35 local y0=m:GetPivot().Position.Y
 for _,p in m:GetDescendants() do if p:IsA("BasePart") then local up=p.CFrame.UpVector
  local stretch=math.abs(up.Y)>.7 local pos=p.Position
  p.Size=stretch and Vector3.new(p.Size.X,p.Size.Y*k,p.Size.Z) or p.Size
  p.CFrame=p.CFrame-pos+Vector3.new(pos.X,y0+(pos.Y-y0)*k,pos.Z)
 end end
 if tint then for _,p in m:GetDescendants() do if p:IsA("BasePart") then p.Color=p.Color:Lerp(tint,.75) end end end
 m.Parent=self.Static self.Count[id]=(self.Count[id] or 0)+1
 self:zone(x,z,size*.5,"rock")
 return m
end
-- a barrier line: optional meander, then its gaps (where lanes cross, plus o.Gaps {x,z,w}) as arc positions
function Ctx:path(pts,o)
 if o.Wobble then -- a natural ridge meanders; the bend is odd around the middle, so a centred or mirrored ridge stays fair
  local L=0 for i=1,#pts-1 do L+=math.sqrt((pts[i+1][1]-pts[i][1])^2+(pts[i+1][2]-pts[i][2])^2) end
  local out,s={},0
  for i=1,#pts-1 do
   local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2] local len=math.sqrt((bx-ax)^2+(bz-az)^2)
   local nx,nz,n=(bz-az)/len,-(bx-ax)/len,math.max(1,math.ceil(len/12))
   for k=0,n-(i<#pts-1 and 1 or 0) do local t=k/n local u=(s+len*t-L/2)/L*math.pi*2
    local off=o.Wobble*(.7*math.sin(u*(o.Waves or 1.5))+.3*math.sin(u*3.5))
    out[#out+1]={ax+(bx-ax)*t+nx*off,az+(bz-az)*t+nz*off}
   end
   s+=len
  end
  pts=out
 end
 local segs,total={},0
 for i=1,#pts-1 do local ax,az,bx,bz=pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2] local L=math.sqrt((bx-ax)^2+(bz-az)^2)
  segs[#segs+1]={ax,az,bx,bz,L,total} total+=L end
 local gaps={}
 for _,l in self.Lanes do local p=l[1] for j=1,#p-1 do for _,sg in segs do
  local t=crossS(sg[1],sg[2],sg[3],sg[4],p[j][1],p[j][2],p[j+1][1],p[j+1][2])
  if t then gaps[#gaps+1]={S=sg[6]+t*sg[5],W=o.Gap or 16} end
 end end end
 for _,g in o.Gaps or {} do -- project the extra gap point onto the wall
  local best,bs=nil,0
  for _,sg in segs do local dx,dz=sg[3]-sg[1],sg[4]-sg[2] local t=math.clamp(((g[1]-sg[1])*dx+(g[2]-sg[2])*dz)/(dx*dx+dz*dz),0,1)
   local d=math.sqrt((sg[1]+dx*t-g[1])^2+(sg[2]+dz*t-g[2])^2) if not best or d<best then best,bs=d,sg[6]+t*sg[5] end end
  gaps[#gaps+1]={S=bs,W=g[3] or 14}
 end
 local function pointAt(s0)
  for _,sg in segs do if s0>=sg[6]-1e-6 and s0<=sg[6]+sg[5]+1e-6 then local t=(s0-sg[6])/sg[5]
   return sg[1]+(sg[3]-sg[1])*t,sg[2]+(sg[4]-sg[2])*t,math.deg(math.atan2(sg[3]-sg[1],sg[4]-sg[2])) end end
 end
 table.sort(gaps,function(x,y)return x.S<y.S end)
 return segs,total,gaps,pointAt
end
function Ctx:wall(pts,o)
 o=o or {}
 local ids=o.Ids or {"Mountain"}
 local segs,total,gaps,pointAt=self:path(pts,o)
 self.WallGaps=self.WallGaps or {}
 -- walk the line edge to edge: every piece is scaled to the same footprint (kit pieces range 19-60 studs), and a
 -- piece that would reach into a pass is skipped to the far side of it, so each pass is exactly its set width
 local width=o.Width or 26 local overlap=o.Overlap or 10
 local cursor,placed,lastGapEnd=0,0,0 -- the end pieces stay plain so the ridge meets the map edge without slits
 while cursor<total do
  local nextGap
  for _,g in gaps do if g.S+g.W/2>cursor then nextGap=g break end end
  if nextGap and cursor+width>nextGap.S-nextGap.W/2 then
   -- fill up to the pass edge with one narrower piece if there is room, then jump over the pass
   local room=nextGap.S-nextGap.W/2-cursor
   -- a full-size piece whose far edge sits on the pass edge (overlapping the previous one) closes any leftover hole
   if room>2 then local x,z,rot=pointAt(math.max(0,nextGap.S-nextGap.W/2-width/2)) if x and self:wallPiece(ids,x,z,rot,width,o.Tint) then placed+=1 end end
   cursor=nextGap.S+nextGap.W/2;lastGapEnd=cursor
  else
   local x,z,rot=pointAt(math.min(total,cursor+width/2))
   -- away from passes, pieces vary in size and angle so the ridge rises and falls like real rock
   local clear=cursor-lastGapEnd>width and cursor+width*2<total and(not nextGap or nextGap.S-nextGap.W/2-(cursor+width)>width)
   -- profile: low foothills either side of a pass rising to high crags between passes, like a real mountain saddle
   local far=math.huge for _,g in gaps do far=math.min(far,math.abs(cursor+width/2-g.S)-g.W/2) end
   local p=math.clamp((far-width)/70,0,1)
   local size=(width+overlap)*(clear and(.95+.55*p)*self.Rng:NextNumber(.9,1.1) or 1)
   if x and self:wallPiece(ids,x,z,rot+(clear and self.Rng:NextNumber(-25,25) or 0),size,o.Tint) then placed+=1
    -- a smaller shoulder rock on alternating sides makes the line read as one jagged ridge, not separate pillars
    -- (never beside a pass: a shoulder there pinches the opening)
    local side=(placed%2==0) and 1 or -1 local r=math.rad(rot+90)
    if clear then self:wallPiece(ids,x+math.sin(r)*side*width*.42,z+math.cos(r)*side*width*.42,rot+self.Rng:NextNumber(-40,40),width*(.5+.3*p)*self.Rng:NextNumber(.9,1.1),o.Tint)end
   end
   cursor+=width
  end
 end
 -- keep every pass open for later decoration, then grow clumps of wood along the ridge foot (not round blobs in the field)
 self.PassPts=self.PassPts or {}
 for _,g in gaps do local x,z=pointAt(g.S) if x then self:zone(x,z,g.W/2+8,"pass") self.PassPts[#self.PassPts+1]={x,z,g.W} end end
 if o.Trees then
  for s=10,total,22 do
   local near=false for _,g in gaps do if math.abs(s-g.S)<g.W/2+22 then near=true break end end
   if not near and self.Rng:NextNumber()<.55 then
    local x,z,rot=pointAt(s) local r=math.rad(rot+90) local side=self.Rng:NextNumber()<.5 and 1 or -1 local d=side*width*self.Rng:NextNumber(1.35,1.8)
    self:grove(x+math.sin(r)*d,z+math.cos(r)*d,12,self.Rng:NextInteger(3,5),o.Trees,.9,1.3)
    -- scree: a few boulders tumbled off the ridge on the other side
    local b=-side*width*self.Rng:NextNumber(1.0,1.3) self:grove(x+math.sin(r)*b,z+math.cos(r)*b,8,self.Rng:NextInteger(1,2),{"Boulder","Rock cluster"},.8,1.2)
   end
  end
 end
 for _,g in gaps do self.WallGaps[#self.WallGaps+1]=g.W end
 return placed,#gaps
end
do -- self-check: the crossing of x=0 (z -10..10) and z=0 (x -10..10) is halfway along the first segment
 local t=crossS(0,-10,0,10,-10,0,10,0) assert(t and math.abs(t-.5)<1e-9 and crossS(0,-10,0,-5,-10,0,10,0)==nil)
end
-- pass 206: water. Shapes are a river (meandering line, half width o.Half, fords at o.Gaps) or a lake (ellipse,
-- fords as causeway segments). :carve() then lays the ground as strips that leave the water open, as on Willowmere.
function Ctx:wet(x,z,m)
 for _,w in self.Water or {} do
  if w.Kind=="River" then
   local best,bs=math.huge,0
   for _,sg in w.Segs do local dx,dz=sg[3]-sg[1],sg[4]-sg[2] local t=math.clamp(((x-sg[1])*dx+(z-sg[2])*dz)/(dx*dx+dz*dz),0,1)
    local d=math.sqrt((sg[1]+dx*t-x)^2+(sg[2]+dz*t-z)^2) if d<best then best,bs=d,sg[6]+t*sg[5] end end
   if best<w.HW+m then local ford=false for _,g in w.Fords do if math.abs(bs-g.S)<g.W/2-m then ford=true break end end if not ford then return true end end
  else
   local dx,dz=(x-w.X)/w.RX,(z-w.Z)/w.RZ -- the ellipse, with a wandering shore (clump edge as a 0.7..1.3 factor)
   if math.sqrt(dx*dx+dz*dz)<clumpEdge(w.Shore,math.atan2(dz,dx))+m/math.min(w.RX,w.RZ) then local ford=false
    for _,f in w.Fords do if seg(x,z,f[1],f[2],f[3],f[4])<f[5]/2-m then ford=true break end end
    if not ford then return true end end
  end
 end
 return false
end
function Ctx:river(pts,o)
 local segs,total,gaps,pointAt=self:path(pts,o)
 self.Water=self.Water or {} self.Water[#self.Water+1]={Kind="River",Segs=segs,HW=o.Half or 10,Fords=gaps}
 self.PassPts=self.PassPts or {} for _,g in gaps do local x,z=pointAt(g.S) self.PassPts[#self.PassPts+1]={x,z,g.W} end
 self.Banks=self.Banks or {} self.Banks[#self.Banks+1]={pointAt,total,gaps,o.Half or 10}
end
function Ctx:lake(x,z,rx,rz,fords)
 self.Water=self.Water or {} self.Water[#self.Water+1]={Kind="Lake",X=x,Z=z,RX=rx,RZ=rz,Fords=fords or {},
  Shore=self:clump(0,0,1,{Sym=x==0 and z==0,Coherence=.6,Rng=Random.new((self.Seed or 1)*17+#self.Water)})}
 self.PassPts=self.PassPts or {} for _,f in fords or {} do self.PassPts[#self.PassPts+1]={(f[1]+f[3])/2,(f[2]+f[4])/2,f[5]} end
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
 -- banks: reeds and pebbles along rivers (never in a ford), so the water reads as a real stream
 for _,b in self.Banks or {} do local pointAt,total,gaps,hw=b[1],b[2],b[3],b[4]
  for s0=6,total,12 do local near=false for _,g in gaps do if math.abs(s0-g.S)<g.W/2+6 then near=true break end end
   if not near and self.Rng:NextNumber()<.6 then local x,z,rot=pointAt(s0) local r=math.rad(rot+90) local side=self.Rng:NextNumber()<.5 and 1 or -1 local d=side*(hw+5)
    self:put(({"Reed bed","Reed bed","Pebbled rock bank"})[self.Rng:NextInteger(1,3)],x+math.sin(r)*d,z+math.cos(r)*d,{Scale=self.Rng:NextNumber(.8,1.2),Fit=.3}) end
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
 local function clear(x,z) -- off the water, out of the castle, and off the line a ridge will take
  if self:wet(x,z,10) or (x-bx)^2+(z-bz)^2<38^2 then return false end
  for _,w in self.WallPlan or {} do local p=w.Pts for i=1,#p-1 do if seg(x,z,p[i][1],p[i][2],p[i+1][1],p[i+1][2])<(w.Wobble or 0)+34 then return false end end end
  return true
 end
 for _,sp in spots do local a,d=sp[2],sp[3]
  for _=1,10 do -- nudge toward the front (home plots) or back toward the castle (forward plot) until the spot is clear
   local x=math.clamp(bx+math.cos(a)*d*s,-self.HX+26,self.HX-26) local z=math.clamp(bz+math.sin(a)*d*s,-self.HZ+24,self.HZ-24)
   if clear(x,z) then self:farm(sp[1],slot,x,z) break end
   if sp[1]=="home" then a*=.85 else d-=4 a+=(a>=0 and .15 or -.15) end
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
function Ctx:farm(role,slot,x,z)
 local t=T[role] local f=t:Clone() f.CFrame=CFrame.new(x,t.Position.Y,z)
 f.Name=(slot>0 and("P"..slot.."_") or "Centre_")..role.."_"..(#self.Farms:GetChildren()+1)
 f:SetAttribute("RTS_FarmPlanRole153",role) f:SetAttribute("RTS_FarmPlanSlot153",slot) f:SetAttribute("RTS_CentralContested",slot==0) f:SetAttribute("Occupied",false)
 f.Parent=self.Farms self:zone(x,z,math.max(f.Size.X,f.Size.Z)*.5+9,"farm")
end
-- last pass: nothing solid may touch a farm footprint (the validator's own rule)
function Ctx:clearFarms()
 for _,f in self.Farms:GetChildren() do
  for _,m in self.Static:GetChildren() do
   if m.Parent and m:IsA("Model") and m:GetAttribute("RTS_MapObjectType")~="Castle" then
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
 _G.StoryMapPasses=_G.StoryMapPasses or {} _G.StoryMapPasses[self.Name]=self.PassPts -- for checking that only the passes connect the sides
 -- density pass: the approved maps carry 150-300 pieces; fill the free ground with this map's own kit
 if self.Fill and self.Skirmish then -- woods as clumps dropped on free ground, mirrored, held back from what players need
  local avoid={farm=6,castle=12,pass=10,water=4} local made,tries=0,0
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
 c:castle(1,1,-132,0) c:castle(2,2,132,0) c.WallPlan=o.Walls
 for _,s in {1,-1} do
  local slot=s==1 and 1 or 2
  if c.Skirmish then c:farmRing(slot,-132*s,0,s,1) else
  for _,p in {{-152,-36},{-118,-50},{-146,46},{-110,34}} do c:farm("home",slot,p[1]*s,p[2]*s) end
  for _,p in o.Natural or {{-76,-54},{-82,56}} do c:farm("expansion",slot,p[1]*s,p[2]*s) end end
 end
 local cx,cz=o.Central[1],o.Central[2] c:farm("central",0,cx,cz) c:farm("central",0,-cx,-cz)
 -- roads (lanes keep scenery off them)
 for k,r in o.Routes do
  if c.Skirmish then r=c:curvy(r,k) end
  for _,s in {1,-1} do local pts={} for _,p in r do pts[#pts+1]={p[1]*s,p[2]*s} end c:lane(pts,7) c:road(pts,o.RoadWidth or 8,o.Road) end
 end
 -- landmarks first (they own their ground)
 for _,l in o.Landmarks or {} do
  if l.Mirror then for _,s in {1,-1} do c:put(l.Id,l[1]*s,l[2]*s,{Rot=(l.Rot or 0)+(s==1 and 0 or 180),Scale=l.Scale,Force=true,Zone=true}) end
  else c:put(l.Id,l[1],l[2],{Rot=l.Rot or 0,Scale=l.Scale,Force=true,Zone=true}) end
 end
 for _,w in o.Walls or {} do w.Trees=w.Trees or o.Trees c:wall(w.Pts,w) end -- pass 204: chokepoint walls own their ground before the decoration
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

-- ===== team composition (2v2 / 3v3), point-symmetric =====
-- Castles line each short side; every castle gets four home plots and two expansions; each castle's road runs to
-- the centre and a rear road links a team's castles. Rock spines split the lanes so every player owns a front.
-- o.PerSide (2|3), o.Central {{x,z}} (mirrored), o.Rock, o.Trees, o.Props, o.Landmarks, o.Groves, o.Ledges
local function teams(c,o)
 local n=o.PerSide local HX,HZ=c.HX,c.HZ local cx=HX-48
 local zs=n==2 and {-HZ*.5,HZ*.5} or {-HZ*.64,0,HZ*.64}
 for i,z in zs do c:castle(i,1,-cx,z) c:castle(n+i,2,cx,-z) end c.WallPlan=o.Walls
 -- contested farms first, so the roads can see them; the centre point mirrors onto itself, so place it once
 for _,p in o.Central do c:farm("central",0,p[1],p[2]) if p[1]~=0 or p[2]~=0 then c:farm("central",0,-p[1],-p[2]) end end
 for _,s in {1,-1} do
  for i,z in zs do
   local slot=s==1 and i or n+i local bx,bz=-cx*s,z*s
   c:farmRing(slot,bx,bz,s,i)
   -- pass 205: roads draw together toward the middle (bz*.35) so the armies meet on shared ground at the passes,
   -- instead of each castle having its own corridor to the fort opposite
   local pts={{bx+30*s,bz},{bx*.55,bz*.8},{bx*.2,bz*.55},{0,bz*.35}} if c.Skirmish then pts=c:curvy(pts,i) end c:lane(pts,7) c:road(pts,8,o.Road)
  end
  local rear={} for _,z in zs do rear[#rear+1]={(-cx-24)*s,z*s} end if c.Skirmish then rear=c:curvy(rear,9) end c:lane(rear,6) c:road(rear,7,o.Road)
 end
 for _,l in o.Landmarks or {} do
  if l.Mirror then for _,s in {1,-1} do c:put(l.Id,l[1]*s,l[2]*s,{Rot=(l.Rot or 0)+(s==1 and 0 or 180),Scale=l.Scale,Force=true,Zone=true}) end
  else c:put(l.Id,l[1],l[2],{Rot=l.Rot or 0,Scale=l.Scale,Force=true,Zone=true}) end
 end
 for _,w in o.Walls or {} do w.Trees=w.Trees or o.Trees c:wall(w.Pts,w) end -- pass 204
 for _,s in {1,-1} do
  for k=1,n-1 do local zm=(zs[k]+zs[k+1])/2
   -- short spurs only between the home bases (long spines boxed every lane into a corridor)
   if c.Skirmish then c:chain({{(-cx+60)*s,zm*s},{(-cx+96)*s,zm*.9*s}},o.Rock,18,1,1.5,.55)
   else c:chain({{(-cx+64)*s,zm*s},{-60*s,zm*.75*s},{-26*s,zm*.5*s}},o.Rock,18,1,1.5,.55) end
  end
  for _,l in o.Ledges or {} do c:ledge(l[1]*s,l[2]*s,l[3]*s,l[4]*s) end
  for _,g in o.Groves do c:grove(g[1]*s,g[2]*s,g[3],g[4],o.Trees,.9,1.4) end
  for x=-HX+16,-8,8 do for _,e in {-1,1} do if c.Rng:NextNumber()<.75 then c:put(o.EdgeTree or o.Trees[1],(x+c.Rng:NextNumber(-3,3))*s,e*(HZ-12+c.Rng:NextNumber(-5,5))*s,{Scale=c.Rng:NextNumber(1,1.5),Fit=.5}) end end end
  for _,p in {{-HX+20,-HZ+20},{-HX+20,HZ-20}} do c:put(o.Rock[1],p[1]*s,p[2]*s,{Scale=1.4,Fit=.4}) end
  for i=1,o.PropCount or 30 do c:put(o.Props[c.Rng:NextInteger(1,#o.Props)],c.Rng:NextNumber(-HX+14,-8)*s,c.Rng:NextNumber(-HZ+14,HZ-14)*s,{Scale=c.Rng:NextNumber(.8,1.3),Fit=.7}) end
 end
 c.Fill={N=o.FillCount or 50,Ids={o.Trees[1],o.Trees[1],o.Trees[#o.Trees],o.Rock[1],o.Rock[#o.Rock],table.unpack(o.Props)}}
end
local function skirmish(id,name,W,D,biome,seed,ground) local c=new(id,name,W,D,biome,seed,ground) c.Skirmish=true return c end
-- pass 204: skirmish maps rebuilt around chokepoints. Each one has continuous cliff walls between the bases; the only
-- ways through are the passes where its roads cross (and a few extra flank gaps), so armies meet at defendable points.
B.S1=function() -- 1v1: a ridge with a lake in its middle: a narrow causeway over the water plus a pass at each end
 local c=skirmish("S1","Amberleaf Hollow",360,256,"AutumnWoods",701,"Pine Highlands")
 c:lake(0,0,38,60,{{-46,0,46,0,12}}) c:carve()
 duel(c,{Rock={"Rock ridge","Mountain","Rock ridge"},Trees={"Cherry tree","Pine tree","Cherry tree","Dead tree"},
  Spine={},Central={-50,-36},
  Routes={{{-104,0},{-72,-22},{-36,-8},{0,0}},{{-104,0},{-84,-50},{-40,-76},{0,-78}},{{-104,0},{-84,50},{-40,76},{0,78}}},
  Walls={{Pts={{0,-128},{0,128}},Ids={"Mountain"},Wobble=14,Gap=24,Gaps={{0,0,100}}}},
  Ledges={{-70,-30,-50,-6}},
  Landmarks={{Id="Ruined tower",-52,14,Rot=0,Scale=1.1,Mirror=true},{Id="Cottage",-120,-96,Rot=20,Mirror=true},{Id="HayStack",-96,-110,Mirror=true}},
  Groves={{-150,-100,18,12},{-120,104,18,12},{-60,30,10,6},{-170,10,12,7}},
  Props={"Fallen log","Tree stump","Boulder","Shrub patch","Wildflowers","Rock cluster","HayStack"}})
 return c:finish("1v1","A ridge splits the orchards around a still lake. Cross by the narrow causeway between the ruined towers, or take a pass at either end.","Forest")
end
B.S2=function() -- 1v1: two staggered cliff walls make a zig-zag valley; every crossing is a narrow pass
 local c=skirmish("S2","Frostfang Pass",360,256,"WinterMarch",702,"Snowy Valley")
 duel(c,{Rock={"Twin peaks","Alpine needle","Serrated ridge"},Trees={"Pine tree","Pine tree","Dead tree"},
  Spine={},Central={0,64},Natural={{-98,-58},{-100,60}}, -- side farms stay clear of the x=-52 wall (farm clearing would cut it)
  Routes={{{-104,0},{-70,-30},{-44,-48},{-10,-40},{0,-20}},{{-104,0},{-74,40},{-40,60},{0,64}}},
  Walls={{Pts={{-52,-128},{-52,128}},Ids={"Mountain"},Wobble=12,Gap=24},{Pts={{52,128},{52,-128}},Ids={"Mountain"},Wobble=12,Gap=24}},
  Ledges={{-110,90,-90,60}},
  Landmarks={{Id="Bonfire",0,0},{Id="Ruined tower",-150,-104,Mirror=true},{Id="Camp",-100,110,Mirror=true}},
  Groves={{-150,-100,18,12},{-120,100,16,10},{-20,-90,10,6}},
  Props={"Boulder","Rock cluster","Fern patch","Boulder","Fallen log"}})
 return c:finish("1v1","Two cliff walls split the frozen valley. Each has two narrow passes, staggered so every attack zig-zags through the bonfire valley.","Snow")
end
B.S3=function() -- 2v2: a ridge splits the moor; each castle's road gets its own pass, plus two flank passes by the towers
 local c=skirmish("S3","Ravenmoor",448,352,"RavenMarsh",703,"Pine Highlands")
 teams(c,{PerSide=2,Central={{-44,-30},{44,30}},Rock={"Rock ridge","Mountain","Granite tors"},Trees={"Dead tree","Pine tree","Dead tree"},
  Walls={{Pts={{0,-176},{0,176}},Ids={"Mountain"},Wobble=20,Waves=2,Gap=24,Gaps={{0,-138,20},{0,138,20}}}},
  Landmarks={{Id="Old graveyard",-60,0,Rot=0,Mirror=true},{Id="Ruined tower",-24,-150,Mirror=true},{Id="Broken wall",-110,0,Rot=90,Mirror=true}},
  Ledges={{-110,140,-110,110}},Groves={{-190,-150,20,16},{-190,150,20,16},{-80,-90,14,10},{-80,90,14,10}},
  Props={"Boulder","Tree stump","Fallen log","Rock cluster","Reed bed","Shrub patch"}})
 return c:finish("2v2","A long ridge splits the moor. Each castle's road has its own pass, and two narrow flank passes hide under ruined towers.","Highlands")
end
B.S4=function() -- 2v2: the mill river winds down the middle; two fords in the centre and two at the far ends
 local c=skirmish("S4","Millbrook Downs",448,352,"Greenlands",704,"Pine Highlands")
 c:river({{0,-190},{0,190}},{Wobble=22,Half=11,Gaps={{0,-31,22},{0,31,22},{0,-140,18},{0,140,18}}}) c:carve()
 local mx=0 while c:wet(mx,-84,16) do mx+=2 end c:put("Watermill",mx+6,-84,{Rot=90,Force=true,Zone=true}) -- on the east bank
 teams(c,{PerSide=2,Central={{-46,-80},{46,-10}},Rock={"Mountain","Rock ridge","Mountain"},Trees={"Pine tree","Cherry tree","Pine tree"},
  Landmarks={{Id="Abbey ruins",-64,-156},{Id="Cottage",64,156,Rot=180}},
  Ledges={{-130,-140,-130,-110}},Groves={{-190,-150,20,16},{-190,150,20,16},{-30,-100,10,6},{-30,100,10,6},{-140,0,12,8}},
  Props={"Wildflowers","Wildflowers","Shrub patch","Boulder","HayStack","Broken cart","Fallen log","Rock cluster"}})
 return c:finish("2v2","The mill river winds through the downs. Two fords cross it in the middle and two more by the abbey and the cottage: hold them or lose the river.","Grassland")
end
B.S5=function() -- 3v3: a central ridge with a pass per castle road and two flank passes
 local c=skirmish("S5","Kingsreach Plains",560,448,"Greenlands",705,"Pine Highlands")
 teams(c,{PerSide=3,Central={{-48,-100},{48,0},{-48,100}},Rock={"Mountain","Rock ridge","Mountain"},Trees={"Pine tree","Cherry tree","Pine tree"},
  Walls={{Pts={{0,-224},{0,224}},Ids={"Mountain"},Wobble=22,Waves=2,Gap=24,Gaps={{0,-190,20},{0,190,20}}}},
  Landmarks={{Id="RuinedKeep",-90,0},{Id="RuinedKeep",90,0,Rot=180},{Id="Abbey ruins",-60,-190},{Id="Old graveyard",60,190,Rot=180}},
  Ledges={{-150,-90,-150,-60},{-150,90,-150,60}},Groves={{-240,-190,22,18},{-240,190,22,18},{-100,-150,14,10},{-100,150,14,10}},
  Props={"Wildflowers","Shrub patch","Boulder","HayStack","Broken cart","Fallen log","Rock cluster","Tree stump"},FillCount=70,PropCount=40})
 return c:finish("3v3","A royal ridge splits the plains. Every castle road has its own pass, two narrow flank passes sit at the far ends, and ruined keeps guard the middle.","Grassland")
end
B.S6=function() -- 3v3: two basalt walls with staggered passes around a lava-rimmed centre
 local c=skirmish("S6","Ashen Steppes",560,448,"Ashlands",706,"Volcano 1v1 By lightburt")
 teams(c,{PerSide=3,Central={{0,-110},{0,0},{0,110}},Rock={"Highland massif","Basalt organ cliff","Serrated ridge"},Trees={"Dead tree"},Road="Cobble",
  Walls={{Pts={{-80,-224},{-80,224}},Ids={"Mountain"},Wobble=18,Tint=Color3.fromRGB(52,46,44),Gap=24,Gaps={{-80,190,20}}},{Pts={{80,224},{80,-224}},Ids={"Mountain"},Wobble=18,Tint=Color3.fromRGB(52,46,44),Gap=24,Gaps={{80,-190,20}}}},
  Landmarks={{Id="Weathered obelisk",0,56,Scale=1.2},{Id="Weathered obelisk",0,-56,Scale=1.2},{Id="Mineral crystals",0,-190},{Id="Mineral crystals",0,190}},
  Ledges={{-150,-90,-150,-60},{-150,90,-150,60}},Groves={{-240,-190,18,10},{-240,190,18,10}},
  Props={"Pebbled rock bank","Granite tors","Boulder","Lava-bank rocks","Mineral crystals"},FillCount=60,PropCount=40})
 return c:finish("3v3","Two basalt walls split the ash steppes. Their passes are staggered, so every attack crosses the lava-lit middle under the obelisks.","Volcanic")
end

function M.build(id) return B[id]() end
function M.validate(id)
 local names={C1="Story: The Border Farms",C2="Story: Snowbound Watch",C3="Story: The Orc Vanguard",C4="Story: Brothers in Arms",C5="Story: Fire Mountain",C6="Story: The Iron Crown",
  S1="Amberleaf Hollow",S2="Frostfang Pass",S3="Ravenmoor",S4="Millbrook Downs",S5="Kingsreach Plains",S6="Ashen Steppes"}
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
