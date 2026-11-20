-- Bounded oldest-first party packing. Shared by global queues and Studio's local adapter.
local Planner={}
local Modes=require(game.ReplicatedStorage.RTS.RTSMatchModes86)
function Planner.teamSize(mode)return Modes.teamSize(mode)end
function Planner.pick(tickets,mode,now)
 local size=Modes.teamSize(mode);if not size then return nil end
 local pool={}
 for _,t in ipairs(tickets)do
  if t.Mode==mode and t.Status=="Waiting" and(t.Expires or 0)>now and #t.Users>0 and #t.Users<=(Modes.isSolo(mode)and 1 or size) then pool[#pool+1]=t end
  if #pool>=24 then break end
 end
 table.sort(pool,function(a,b)return a.Created==b.Created and a.Id<b.Id or a.Created<b.Created end)
 if Modes.isSolo(mode)then return pool[1]and{{pool[1]}, {}}or nil end
 -- Free-for-all: the six oldest solo tickets, each its own team.
 if Modes.isFreeForAll(mode)then
  if #pool<6 then return nil end
  local plan={};for i=1,6 do plan[i]={pool[i]}end
  return plan
 end
 -- At most 16 capacity states (team sizes <= 3); never exponential subset search.
 local states={["0:0"]={A={},B={},Users={}}}
 for _,t in ipairs(pool)do
  local nextStates=table.clone(states);local n=#t.Users
  for key,plan in pairs(states)do
   local a,b=key:match("^(%d+):(%d+)$");a,b=tonumber(a),tonumber(b)
   for side=1,2 do
    local na,nb=a+(side==1 and n or 0),b+(side==2 and n or 0)
    local nk=na..":"..nb;local duplicate=false
    for _,id in t.Users do if plan.Users[tostring(id)]then duplicate=true end end
    if na<=size and nb<=size and not nextStates[nk]and not duplicate then
     local p={A=table.clone(plan.A),B=table.clone(plan.B),Users=table.clone(plan.Users)}
     table.insert(side==1 and p.A or p.B,t);for _,id in t.Users do p.Users[tostring(id)]=true end
     nextStates[nk]=p
    end
   end
  end
  states=nextStates
  local complete=states[size..":"..size]
  if complete then return {complete.A,complete.B}end
 end
 return nil
end
return Planner