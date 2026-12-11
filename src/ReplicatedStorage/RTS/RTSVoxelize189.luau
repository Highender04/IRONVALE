-- Pass 189: turns a faceted part (union / mesh / wedge) into stepped stud-brick columns that follow its shape.
-- Heightfield sampling: one downward ray per column cell against that part only; equal-height neighbours merge.
-- Used at edit time for saved-map cliffs (original kept invisible for collision) and on the client for horizon art.
local V={}
local V3=Vector3.new
local STUD="rbxassetid://127926056423174"
local function aabb(p)
 local h=p.Size/2;local cf=p.CFrame
 local mn,mx=V3(math.huge,math.huge,math.huge),V3(-math.huge,-math.huge,-math.huge)
 for _,s in {V3(1,1,1),V3(-1,1,1),V3(1,-1,1),V3(1,1,-1),V3(-1,-1,1),V3(-1,1,-1),V3(1,-1,-1),V3(-1,-1,-1)}do local w=cf:PointToWorldSpace(h*s);mn=mn:Min(w);mx=mx:Max(w)end
 return mn,mx
end
V.aabb=aabb
V.Calls=0
function V.part(p,opts)
 opts=opts or{}
 -- Columns from overlapping source parts would share top/side planes and z-fight: give each call its own tiny lift and spread.
 V.Calls+=1;local eps=(V.Calls%7+1)*.012
 local mn,mx=aabb(p)
 local w,d=mx.X-mn.X,mx.Z-mn.Z
 local cell=math.clamp(math.max(w,d)/(opts.Cells or 8),opts.MinCell or 2,opts.MaxCell or 10)
 local nx,nz=math.max(1,math.ceil(w/cell)),math.max(1,math.ceil(d/cell))
 local cx,cz=w/nx,d/nz
 local step=math.max(1,math.floor(cell*.6*2+.5)/2)
 local floor=opts.Floor or mn.Y
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={p}
 local q=p.CanQuery;p.CanQuery=true
 local H={}
 for i=1,nx do H[i]={}
  for k=1,nz do
   local x,z=mn.X+(i-.5)*cx,mn.Z+(k-.5)*cz
   local hit=workspace:Raycast(V3(x,mx.Y+1,z),V3(0,-(mx.Y-mn.Y)-2,0),params)
   if hit then
    local top=floor+math.max(step,math.floor((hit.Position.Y-floor)/step+.5)*step)
    H[i][k]=top
   end
  end
 end
 p.CanQuery=q
 local base=opts.Color or p.Color
 local parent=opts.Parent
 local made={}
 local used={}
 for i=1,nx do used[i]={}end
 local function shade(top)
  local t=(top-floor)/math.max(1,mx.Y-floor)
  local f=.84+.24*t
  return Color3.new(math.min(1,base.R*f),math.min(1,base.G*f),math.min(1,base.B*f))
 end
 for i=1,nx do for k=1,nz do
  local h=H[i][k]
  if h and not used[i][k]then
   local k2=k;while k2+1<=nz and H[i][k2+1]==h and not used[i][k2+1]do k2+=1 end
   local i2=i
   while i2+1<=nx do
    local ok=true;for kk=k,k2 do if H[i2+1][kk]~=h or used[i2+1][kk]then ok=false;break end end
    if not ok then break end;i2+=1
   end
   for ii=i,i2 do for kk=k,k2 do used[ii][kk]=true end end
   local b=Instance.new("Part");b.Name="StudVoxel189";b.Anchored=true;b.CanCollide=false;b.CanQuery=false;b.CanTouch=false
   b.Material=Enum.Material.SmoothPlastic;b.TopSurface=Enum.SurfaceType.Smooth;b.BottomSurface=Enum.SurfaceType.Smooth
   local sx,sz=(i2-i+1)*cx,(k2-k+1)*cz
   b.Size=V3(sx+eps,h-floor+eps,sz+eps)
   b.CFrame=CFrame.new(mn.X+(i-1)*cx+sx/2,floor+(h-floor+eps)/2,mn.Z+(k-1)*cz+sz/2)
   b.Color=shade(h);b.CastShadow=opts.Shadows~=false
   if false and opts.Studs and sx*sz>=4 then
    local t=Instance.new("Texture");t.Name="Studs189";t.Face=Enum.NormalId.Top;t.Texture=STUD;t.StudsPerTileU=16;t.StudsPerTileV=16
    t.OffsetStudsU=-((b.Position.X-sx/2)%16);t.OffsetStudsV=-((b.Position.Z-sz/2)%16);t.Parent=b
   end
   b.Parent=parent
   made[#made+1]=b
  end
 end end
 return made
end
return V
