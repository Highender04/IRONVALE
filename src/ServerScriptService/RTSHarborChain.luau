-- Harbor Chain: two completed friendly posts with water between them link automatically.
-- Enemy ships cannot cross an active chain (checked per step in RTSExpansionNavigation.move);
-- friendly ships pass. Clients draw the chain from RTS_ChainTo (RTSHarborChainArt).
-- Runs inside the authoritative expansion tick (no extra loop or remote).
local H={Pairs=setmetatable({},{__mode="k"}),Active={},Next=0,Slack=setmetatable({},{__mode="k"})}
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
-- A fire ship's blast slackens every enemy chain it reaches: both posts stay unlinked for a while.
function H.slacken(team,at,radius,seconds,clock)
 for _,chain in H.Active do
  if chain.Team~=team and H.distance(at,chain.A,chain.B)<=radius then
   for _,post in chain.Posts do H.Slack[post]=clock+seconds;post:SetAttribute("RTS_ChainSlackUntil",workspace:GetServerTimeNow()+seconds)end
  end
 end
 H.Next=0
end
-- The owner lowers or raises a chain from either post (like connecting walls between towers).
-- A lowered chain lets every ship pass and draws nothing until it is raised again.
function H.toggle(o,player,post)
 if typeof(post)~="Instance"or not alive(post)or post:GetAttribute("RTS_OwnerUserId")~=player.UserId or post:GetAttribute("RTS_UnderConstruction")==true then return false end
 local d=o.C.Buildings[post:GetAttribute("RTS_BuildingType")];if not d or not d.ChainMaxSpan then return false end
 local lowered=post:GetAttribute("RTS_ChainLowered")~=true
 for _,m in {post,H.Pairs[post]}do if m then m:SetAttribute("RTS_ChainLowered",lowered)end end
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
    local p={Model=b,Def=d,Team=team,At=b:GetPivot().Position};posts[#posts+1]=p;byModel[b]=p
   end
  end
 end
 for a,b in H.Pairs do if not byModel[a]or not byModel[b]or H.Pairs[b]~=a then H.Pairs[a]=nil end end
 for _,p in posts do
  if not H.Pairs[p.Model]then
   local best,bestD
   for _,q in posts do
    if q~=p and not H.Pairs[q.Model]and q.Team==p.Team then
     local d=flat(p.At,q.At)
     if d<=math.min(p.Def.ChainMaxSpan,q.Def.ChainMaxSpan)and(not bestD or d<bestD)and crossesWater(nav,p.At,q.At)then best,bestD=q,d end
    end
   end
   if best then H.Pairs[p.Model]=best.Model;H.Pairs[best.Model]=p.Model end
  end
 end
 local active={}
 local function slack(m)return(H.Slack[m]or 0)>clock end
 for _,b in all do
  local p=byModel[b];local partner=p and H.Pairs[b];local q=partner and byModel[partner]
  if q and(slack(b)or slack(partner))then q=nil end -- burned by a fire ship: slack until the time runs out
  if q and(b:GetAttribute("RTS_ChainLowered")==true or partner:GetAttribute("RTS_ChainLowered")==true)then q=nil end -- lowered by its owner
  -- One end of each pair publishes the far end; the west/south post is the anchor.
  local anchor=q and(p.At.X<q.At.X or p.At.X==q.At.X and p.At.Z<q.At.Z)
  set(b,"RTS_ChainLinked",q~=nil)
  set(b,"RTS_ChainTo",anchor and q.At or nil)
  if anchor then active[#active+1]={A=p.At,B=q.At,Team=p.Team,Margin=p.Def.ChainBlockMargin or 3,Posts={b,partner}}end
 end
 H.Active=active
end
return H
