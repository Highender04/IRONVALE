-- Broad-phase only: callers retain token, ownership, height and exact-distance validation.
local Grid={};Grid.__index=Grid
function Grid.new(size)
 return setmetatable({Size=size or 4,Targets=setmetatable({},{__mode="k"}),Members=setmetatable({},{__mode="k"}),Metrics={Queries=0,Candidates=0,Cells=0}},Grid)
end
function Grid:remove(unit)
 local m=self.Members[unit];if not m then return end
 local group=self.Targets[m.Target]
 if group then
  local bucket=group.Cells[m.Key];if bucket then bucket[unit]=nil;if not next(bucket)then group.Cells[m.Key]=nil end end
  group.Count-=1;if group.Count<=0 then self.Targets[m.Target]=nil end
 end
 self.Members[unit]=nil
end
function Grid:put(unit,slot,radius)
 self:remove(unit)
 local target=slot.Target;local group=self.Targets[target]
 if not group then group={Cells={},Count=0,MaxRadius=0};self.Targets[target]=group end
 local p=slot.Point;local key=math.floor(p.X/self.Size)..":"..math.floor(p.Z/self.Size)
 local bucket=group.Cells[key];if not bucket then bucket=setmetatable({},{__mode="k"});group.Cells[key]=bucket end
 bucket[unit]=slot;group.Count+=1;group.MaxRadius=math.max(group.MaxRadius,radius)
 self.Members[unit]={Target=target,Key=key}
end
function Grid:near(target,point,radius)
 local out={};local group=self.Targets[target];self.Metrics.Queries+=1;if not group then return out end
 local reach=radius+group.MaxRadius;local cell=self.Size
 for x=math.floor((point.X-reach)/cell),math.floor((point.X+reach)/cell)do
  for z=math.floor((point.Z-reach)/cell),math.floor((point.Z+reach)/cell)do
   self.Metrics.Cells+=1;local bucket=group.Cells[x..":"..z]
   if bucket then for unit,slot in bucket do out[#out+1]={Unit=unit,Slot=slot};self.Metrics.Candidates+=1 end end
  end
 end
 return out
end
function Grid:clear()table.clear(self.Targets);table.clear(self.Members)end
return Grid