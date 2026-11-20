-- MemoryStore contains no profiles or currency. Only servers read reservation access codes.
local MS=game:GetService("MemoryStoreService")
local Store={}
Store.__index=Store
function Store.new(namespace)
 return setmetatable({Prefix=namespace,Queues={},Matches=MS:GetHashMap(namespace.."_rooms")},Store)
end
function Store:queue(mode)
 if not self.Queues[mode]then self.Queues[mode]=MS:GetSortedMap(self.Prefix.."_"..mode)end
 return self.Queues[mode]
end
function Store:put(t)
 self:queue(t.Mode):SetAsync(t.Id,t,180,t.Created)
end
function Store:get(mode,id)return self:queue(mode):GetAsync(id)end
function Store:update(mode,id,fn)
 return self:queue(mode):UpdateAsync(id,function(old,key)
  if not old then return nil end
  local result=fn(old)
  return result,result and(result.Status=="Waiting"or result.Status=="Claimed")and result.Created or(result and result.Created+10000000000 or key)
 end,180)
end
function Store:list(mode)return self:queue(mode):GetRangeAsync(Enum.SortDirection.Ascending,40)end
function Store:room(id)return self.Matches:GetAsync(id)end
function Store:putRoom(room)self.Matches:SetAsync(room.Id,room,7200)end
function Store:updateRoom(id,fn)return self.Matches:UpdateAsync(id,fn,7200)end
return Store