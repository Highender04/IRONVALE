-- Studded rock: cliffs as uneven stacked ledges and boulders as a few offset blocks, in the same studded plastic as the
-- ground. Visual only. Used by RTSWorldLook201 (match maps) and RTSLobbyKeep214 (the hill under the castle).
local Rock={}
local V3=Vector3.new
local LAYER=5 -- height of one course of rock
local SIDES={{1,0},{-1,0},{0,1},{0,-1}}
function Rock.key(i,k)return i*4096+k end
local key=Rock.key
local function shade(c,m)return Color3.new(math.min(c.R*m,1),math.min(c.G*m,1),math.min(c.B*m,1))end
local function block(parent,name,size,cf,color,shadow)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.Plastic
 p.TopSurface=Enum.SurfaceType.Studs;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=shadow==true
 p:SetAttribute("RTS_DecorativeOnly140",true);p:SetAttribute("RTS_SurfaceOverride70",true);p.Parent=parent
end
-- One boulder filling the box cf/size.
function Rock.stone(parent,cf,size,color,shadow)
 local rng=Random.new(math.floor(math.abs(cf.X*3.7+cf.Z*7.1+cf.Y)));local base=cf*CFrame.new(0,-size.Y/2,0)
 local function piece(w,h,d,x,z,tone)block(parent,"Boulder",V3(size.X*w,size.Y*h,size.Z*d),base*CFrame.new(size.X*x,size.Y*h/2,size.Z*z),shade(color,tone),shadow)end
 local function off(a)return rng:NextNumber(-a,a)end
 piece(1,rng:NextNumber(.4,.55),.86,0,off(.07),.86);piece(.74,rng:NextNumber(.72,.84),.98,off(.1),0,1)
 if math.max(size.X,size.Y,size.Z)>3 then
  piece(.5,1,.56,off(.16),off(.16),1.1)
  piece(.4,rng:NextNumber(.22,.36),.4,rng:NextInteger(0,1)*.8-.4,rng:NextInteger(0,1)*.8-.4,.94)
 end
end
-- cells: [key(i,k)]={i,k,top,low}, squares of C studs on the world grid; a cell with Skip only hides its neighbours' sides.
-- o.Side(y,tone -1..1) and o.Cap(y) give colours (no Cap, or nil from it = bare rock), o.Shaped keeps the given tops, o.Shadow casts shadows.
function Rock.cliff(parent,cells,C,o)
 local list={};for _,c in cells do list[#list+1]=c end
 table.sort(list,function(a,b)return a[1]<b[1]or a[1]==b[1]and a[2]<b[2]end)
 local edge={}
 for _,c in list do for _,s in SIDES do if not cells[key(c[1]+s[1],c[2]+s[2])]then c.Ring=1;edge[#edge+1]=c;break end end end
 for at=1,math.huge do -- steps from the edge
  local c=edge[at];if not c or c.Ring>=3 then break end
  for _,s in SIDES do local n=cells[key(c[1]+s[1],c[2]+s[2])];if n and not n.Ring then n.Ring=c.Ring+1;edge[#edge+1]=n end end
 end
 for _,c in list do
  local rough=math.noise(c[1]*.37,c[2]*.37,2.7);local tall=c[3]-c[4];local t=c[3]
  if not o.Shaped then
   t+=c.Ring==1 and-math.clamp(tall*(.2+rough*.8),0,9)or c.Ring==2 and-math.clamp(tall*(.05+rough*.5),0,5)or math.noise(c[1]*.11,c[2]*.11,6.1)*6 -- broad terraces inside
  end
  c.Top=math.max(math.round(t/2)*2,c[4]+1);c.Bare=not o.Cap or not o.Cap(c.Top)or c.Ring==1 and rough>.02
 end
 local rng,made=Random.new(#list),0
 local function rects(map,most,draw) -- greedy rectangles of equal keys, at most `most` cells long
  for _,c in list do
   local v=map[c];if not v then continue end
   local function same(i,k)local n=cells[key(i,k)];return n and map[n]==v end
   local i,k,k2,i2=c[1],c[2],c[2],c[1]
   while k2-k+1<most and same(i,k2+1)do k2+=1 end
   while i2-i+1<most do
    local ok=true;for q=k,k2 do if not same(i2+1,q)then ok=false;break end end
    if not ok then break end;i2+=1
   end
   for a=i,i2 do for b=k,k2 do map[cells[key(a,b)]]=nil end end
   draw(c,(i+i2+1)*C/2,(k+k2+1)*C/2,(i2-i+1)*C,(k2-k+1)*C)
   made+=1;if made%250==0 then task.wait()end
  end
 end
 local layers,caps={}, {}
 for _,c in list do
  if c.Skip then continue end
  local low=c.Top
  for _,s in SIDES do local n=cells[key(c[1]+s[1],c[2]+s[2])];low=math.min(low,n and(n.Skip and n[3]or n.Top)or c[4])end
  for n=math.floor(low/LAYER),math.ceil(c.Top/LAYER)-1 do
   local y0,y1=math.max(n*LAYER,c[4]),math.min((n+1)*LAYER,c.Top-.4)
   if y1-y0>.05 then
    local tone=math.clamp(math.round(math.noise(c[1]*.43,n*.83,c[2]*.43)*3),-1,1)
    layers[n]=layers[n]or{};layers[n][c]=y0.."|"..y1.."|"..tone;c.Span=c.Span or{};c.Span[n]={y0,y1,tone}
   end
  end
  caps[c]=c.Top..(c.Bare and"b"or"g")
 end
 for n,map in layers do
  rects(map,5,function(c,x,z,sx,sz)
   local y=c.Span[n];local g=rng:NextNumber(0,.9);local top=y[2]-rng:NextNumber(0,.1)
   block(parent,"Crag",V3(sx+g,top-y[1],sz+g),CFrame.new(x,(top+y[1])/2,z),shade(o.Side((y[1]+top)/2,y[3]),rng:NextNumber(.95,1.05)),o.Shadow)
  end)
 end
 rects(caps,12,function(c,x,z,sx,sz)
  local g=rng:NextNumber(.3,1);local top=c.Top+rng:NextNumber(-.06,.06)
  local color=c.Bare and shade(o.Side(c.Top,.6),1.06)or o.Cap(c.Top)
  block(parent,c.Bare and"Crag"or"Crag cap",V3(sx+g,.9,sz+g),CFrame.new(x,top-.45,z),shade(color,rng:NextNumber(.96,1.04)),o.Shadow)
 end)
 return made
end
do -- self-check: a 3x3 slab draws, stays inside its footprint (plus the ledge lip) and never rises above its top
 local f,cells=Instance.new("Folder"),{};for i=0,2 do for k=0,2 do cells[key(i,k)]={i,k,8,-.2}end end -- starts just below 0: course -0 must equal course 0
 Rock.cliff(f,cells,4,{Shaped=true,Side=function()return Color3.new(1,1,1)end})
 assert(#f:GetChildren()>0,"RTSStudRock33: nothing drawn")
 for _,p in f:GetChildren()do local a,b=p.Position-p.Size/2,p.Position+p.Size/2;assert(a.X>-.6 and b.X<12.6 and a.Z>-.6 and b.Z<12.6 and a.Y>-.21 and b.Y<8.1,"RTSStudRock33: out of bounds")end
 f:Destroy()
end
return Rock
