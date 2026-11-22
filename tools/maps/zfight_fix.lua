-- Z-fighting scanner/fixer for IRONVALE maps (Studio command bar or plugin context).
-- Finds visible block faces that lie in the same plane, face the same way and overlap, with a
-- different colour or material (those flicker). Fix: within each plane the biggest face stays,
-- every overlapping face is stacked one layer (0.02 studs) above the highest face it overlaps,
-- by moving its part along that face's normal. One pass; run again to confirm 0.
--   local Z=require(<module with this source>)
--   print(Z.scan(game.ServerStorage.RTSMaps["Pine Highlands"], false))  -- report only
--   print(Z.scan(map, true))                                          -- fix
local Z={}
local LAYER=.02
local function isBlock(p)
 return p:IsA("Part")and p.Shape==Enum.PartType.Block and p.Transparency<.95
end
local function faces(p)
 local cf,s=p.CFrame,p.Size
 local axes={{cf.RightVector,s.X/2,cf.UpVector,s.Y/2,cf.LookVector,s.Z/2},{cf.UpVector,s.Y/2,cf.RightVector,s.X/2,cf.LookVector,s.Z/2},{cf.LookVector,s.Z/2,cf.RightVector,s.X/2,cf.UpVector,s.Y/2}}
 local out={}
 for _,a in axes do
  for _,sign in{1,-1}do
   local n=a[1]*sign;local c=cf.Position+n*a[2]
   out[#out+1]={Part=p,N=n,C=c,D=n:Dot(c),U=a[3],HU=a[4],V=a[5],HV=a[6],Area=4*a[4]*a[6]}
  end
 end
 return out
end
local function key(f)
 local n=f.N
 return string.format("%d,%d,%d|%d",math.round(n.X*100),math.round(n.Y*100),math.round(n.Z*100),math.floor(f.D*20))
end
local function overlaps(a,b)
 local d=b.C-a.C
 local du,dv=math.abs(d:Dot(a.U)),math.abs(d:Dot(a.V))
 local eu=math.abs(b.U:Dot(a.U))*b.HU+math.abs(b.V:Dot(a.U))*b.HV
 local ev=math.abs(b.U:Dot(a.V))*b.HU+math.abs(b.V:Dot(a.V))*b.HV
 return a.HU+eu-du>.05 and a.HV+ev-dv>.05
end
local function differs(a,b)return a.Part.Color~=b.Part.Color or a.Part.Material~=b.Part.Material end
function Z.scan(root,fix)
 local buckets,parts={},0
 for i,p in root:GetDescendants()do
  if isBlock(p)then
   parts+=1
   for _,f in faces(p)do local k=key(f);local b=buckets[k];if not b then b={};buckets[k]=b end;b[#b+1]=f end
  end
  if i%3000==0 then task.wait()end
 end
 local lift,examples,conflicts={},{},0
 for _,b in buckets do
  if #b>1 and #b<600 then
   -- deterministic order (bigger first, then lower plane, then name) so equal pieces never swap between passes
   table.sort(b,function(x,y)
    if math.abs(x.Area-y.Area)>1e-3 then return x.Area>y.Area end
    if math.abs(x.D-y.D)>1e-4 then return x.D<y.D end
    return x.Part:GetFullName()<y.Part:GetFullName()
   end)
   local placed={}
   for _,f in b do
    local level=0
    for _,g in placed do
     -- same plane (within 0.004 studs), overlapping, visibly different, not the same part
     if g.Part~=f.Part and math.abs(g.D-f.D)<.004 and differs(g,f)and overlaps(g,f)then
      conflicts+=1;level=math.max(level,g.Level+1)
     end
    end
    f.Level=level;placed[#placed+1]=f
    if level>0 then
     local prev=lift[f.Part]
     if not prev or level>prev.Level then lift[f.Part]={Level=level,N=f.N}end
     if #examples<10 then examples[#examples+1]=f.Part:GetFullName():sub(-55).." +"..level end
    end
   end
  end
 end
 local count=0
 for p,l in lift do
  count+=1
  if fix then
   if p:GetAttribute("RTS_ZFixFrom")==nil then p:SetAttribute("RTS_ZFixFrom",p.CFrame)end -- for Z.undo
   p.CFrame=p.CFrame+l.N*(l.Level*LAYER)
  end
 end
 return string.format("%s: %d blocks, %d flickering overlaps, %d parts %s",root.Name,parts,conflicts,count,fix and"lifted"or"would lift"),examples
end
-- Restore every part this tool moved under root.
function Z.undo(root)
 local n=0
 for _,p in root:GetDescendants()do
  local from=p:IsA("BasePart")and p:GetAttribute("RTS_ZFixFrom")
  if from then p.CFrame=from;p:SetAttribute("RTS_ZFixFrom",nil);n+=1 end
 end
 return n
end
-- Fix passes until nothing moves (voxel cliffs keep a small remainder of hidden overlaps; capped).
function Z.fixAll(folder,passes)
 local log={}
 for pass=1,passes or 4 do
  local total=0
  for _,map in folder:GetChildren()do local line=Z.scan(map,true);total+=tonumber(line:match(", (%d+) parts"))or 0;task.wait()end
  log[#log+1]=total
  if total==0 then break end
 end
 return table.concat(log,", ")
end
return Z
