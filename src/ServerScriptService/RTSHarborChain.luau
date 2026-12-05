-- Harbor Chain: completed friendly chain holders (Harbor Chain Posts on the shore, Chain Buoys on
-- open water: any building with ChainMaxSpan) with water between them link automatically. A post
-- holds one chain, a buoy two (ChainLinks), so buoys strung across a bay make one barrier line.
-- Enemy ships cannot cross an active chain (checked per step in RTSExpansionNavigation.move);
-- friendly ships pass. Clients draw each chain from RTS_ChainTo / RTS_ChainTo2 (RTSHarborChainArt).
-- Runs inside the authoritative expansion tick (no extra loop or remote).
-- Pairs[model] = list of linked partner models.
local H={Pairs=setmetatable({},{__mode="k"}),Active={},Next=0,Cut=setmetatable({},{__mode="k"})}
local function alive(m)return m.Parent~=nil and(m:GetAttribute("RTS_Health")or 0)>0 end
local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function set(m,key,value)if m:GetAttribute(key)~=value then m:SetAttribute(key,value)end end
local function crossesWater(nav,a,b)
 if not nav then return true end
 for _,t in {.35,.5,.65}do if nav:waterAt(a:Lerp(b,t),0)then return true end end
 return false
end
local function side(a,b,p)return(b.X-a.X)*(p.Z-a.Z)-(b.Z-a.Z)*(p.X-a.X)end
function H.segmentsCross(p1,p2,q1,q2)
 local d1,d2=side(q1,q2,p1),side(q1,q2,p2)
 local d3,d4=side(p1,p2,q1),side(p1,p2,q2)
 return(d1>0 and d2<0 or d1<0 and d2>0)and(d3>0 and d4<0 or d3<0 and d4>0)
end
function H.distance(p,a,b)
 local ab=Vector2.new(b.X-a.X,b.Z-a.Z);local ap=Vector2.new(p.X-a.X,p.Z-a.Z)
 local t=ab.Magnitude>0 and math.clamp(ap:Dot(ab)/ab:Dot(ab),0,1)or 0
 return(ap-ab*t).Magnitude
end
-- True when a ship of another team would cross or press against an active chain with this step.
function H.blocks(o,unit,from,to)
 local team=o.Team(unit)
 for _,chain in H.Active do
  if chain.Team~=team then
   if H.segmentsCross(from,to,chain.A,chain.B)then return true end
   local before,after=H.distance(from,chain.A,chain.B),H.distance(to,chain.A,chain.B)
   if after<chain.Margin and after<before then return true end
  end
 end
 return false
end
-- Fire Ships (RTSFireShip): is an active chain of another team within range of this point?
function H.touching(team,at,range)
 for _,chain in H.Active do if chain.Team~=team and H.distance(at,chain.A,chain.B)<=range then return true end end
 return false
end
-- A fire ship's blast cuts every enemy chain it reaches: that chain is gone at once and stays down
-- until its owner repairs it (the Lower/Raise button), which is possible after `seconds`.
-- Cut[a][b] = server time the a-b chain can be repaired. Other chains of a buoy line stay up.
function H.cut(team,at,radius,seconds)
 local ready=workspace:GetServerTimeNow()+seconds
 for i=#H.Active,1,-1 do
  local chain=H.Active[i]
  if chain.Team~=team and H.distance(at,chain.A,chain.B)<=radius then
   local a,b=chain.Posts[1],chain.Posts[2]
   H.Cut[a]=H.Cut[a]or{};H.Cut[a][b]=ready
   H.Cut[b]=H.Cut[b]or{};H.Cut[b][a]=ready
   for _,m in chain.Posts do m:SetAttribute("RTS_ChainCut",true)end
   table.remove(H.Active,i) -- gone this very step, not at the next tick
  end
 end
 H.Next=0
end
local function isCut(a,b)return(H.Cut[a]and H.Cut[a][b])~=nil end
-- Every holder joined to this one by chains (a whole buoy line).
local function line(post)
 local seen,list={[post]=true},{post}
 local i=1
 while list[i]do
  for _,m in H.Pairs[list[i]]or{}do if not seen[m]then seen[m]=true;list[#list+1]=m end end
  i+=1
 end
 return list
end
-- The owner lowers or raises a chain line from any of its holders (like connecting walls between
-- towers). A lowered chain lets every ship pass and draws nothing until it is raised again.
-- On a line with a cut chain the button repairs it instead (after the repair time).
function H.toggle(o,player,post)
 if typeof(post)~="Instance"or not alive(post)or post:GetAttribute("RTS_OwnerUserId")~=player.UserId or post:GetAttribute("RTS_UnderConstruction")==true then return false end
 local d=o.C.Buildings[post:GetAttribute("RTS_BuildingType")];if not d or not d.ChainMaxSpan then return false end
 local holders=line(post);local wait=0;local cut=false
 for _,m in holders do for _,ready in H.Cut[m]or{}do cut=true;wait=math.max(wait,ready-workspace:GetServerTimeNow())end end
 if cut then
  if wait>0 then if o.Info then o.Info(player,"A fire ship cut this chain: it can be repaired in "..math.ceil(wait).." s.")end;return false end
  for _,m in holders do H.Cut[m]=nil;m:SetAttribute("RTS_ChainCut",nil);m:SetAttribute("RTS_ChainLowered",false)end
  H.Next=0
  if o.Info then o.Info(player,"Chain repaired: enemy ships are blocked again.")end
  return true
 end
 local lowered=post:GetAttribute("RTS_ChainLowered")~=true
 for _,m in holders do m:SetAttribute("RTS_ChainLowered",lowered)end
 H.Next=0
 if o.Info then o.Info(player,lowered and"Chain lowered: every ship can pass."or"Chain raised: enemy ships are blocked again.")end
 return true
end
function H.tick(o,clock,nav)
 if clock<H.Next then return end
 H.Next=clock+.5
 local posts,byModel,all={},{},{}
 for _,b in o.Buildings:GetChildren()do
  local d=o.C.Buildings[b:GetAttribute("RTS_BuildingType")]
  if d and d.ChainMaxSpan then
   all[#all+1]=b
   local team=o.Team(b)
   if alive(b)and b:GetAttribute("RTS_UnderConstruction")~=true and team~=nil and team~=0 then
    local p={Model=b,Def=d,Team=team,At=b:GetPivot().Position,Cap=d.ChainLinks or 1};posts[#posts+1]=p;byModel[b]=p
   end
  end
 end
 -- Keep links whose two ends still stand, so chains never jump between holders.
 local links={}
 for a,list in H.Pairs do
  local kept={}
  for _,b in list do if byModel[a]and byModel[b]then kept[#kept+1]=b end end
  links[a]=kept
 end
 local function linked(a,b)return table.find(links[a]or{},b)~=nil end
 local function free(p)return #(links[p.Model]or{})<p.Cap end
 -- New links: shortest first, both ends need a free slot.
 local options={}
 for i,p in posts do for k=i+1,#posts do local q=posts[k]
  if q.Team==p.Team and not linked(p.Model,q.Model)then
   local d=flat(p.At,q.At)
   if d<=math.min(p.Def.ChainMaxSpan,q.Def.ChainMaxSpan)then options[#options+1]={P=p,Q=q,D=d}end
  end
 end end
 table.sort(options,function(x,y)return x.D<y.D end)
 for _,c in options do
  if free(c.P)and free(c.Q)and crossesWater(nav,c.P.At,c.Q.At)then
   links[c.P.Model]=links[c.P.Model]or{};links[c.Q.Model]=links[c.Q.Model]or{}
   table.insert(links[c.P.Model],c.Q.Model);table.insert(links[c.Q.Model],c.P.Model)
  end
 end
 H.Pairs=setmetatable(links,{__mode="k"})
 -- A cut chain whose holder was destroyed is simply gone: forget it.
 for a,list in H.Cut do
  for b in list do if not linked(a,b)then list[b]=nil end end
  if next(list)==nil then H.Cut[a]=nil;if a.Parent then a:SetAttribute("RTS_ChainCut",nil)end end
 end
 local active={}
 local function down(m)return m:GetAttribute("RTS_ChainLowered")==true end -- lowered by its owner
 for _,b in all do
  local p=byModel[b];local to={};local any=false
  for _,partner in p and links[b]or{}do
   local q=byModel[partner]
   if q and not down(b)and not down(partner)and not isCut(b,partner)then
    any=true
    -- One end of each chain publishes the far end; the west/south holder is the anchor.
    if p.At.X<q.At.X or p.At.X==q.At.X and p.At.Z<q.At.Z then
     to[#to+1]=q.At+Vector3.new(0,q.Def.ChainAnchor or 1.5,0) -- art hangs the chain at the far holder's anchor
     active[#active+1]={A=p.At,B=q.At,Team=p.Team,Margin=math.max(p.Def.ChainBlockMargin or 3,q.Def.ChainBlockMargin or 3),Posts={b,partner}}
    end
   end
  end
  set(b,"RTS_ChainLinked",any)
  set(b,"RTS_ChainTo",to[1])
  set(b,"RTS_ChainTo2",to[2])
 end
 H.Active=active
end
return H
