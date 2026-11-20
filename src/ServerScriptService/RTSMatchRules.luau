-- Pure server rules for a shared random ballot and whole-party team seating.
local Rules={}
local Modes=require(game.ReplicatedStorage.RTS.RTSMatchModes86)
function Rules.teamSize(constants,mode)
 local d=constants.Match.Modes[Modes.battlefield(mode)]
 if d and d.FreeForAll then return 1 end
 return d and d.RequiredPlayers/2
end
-- Free-for-all: every player is a team of one, seated in join order.
function Rules.seatFreeForAll(participants,queueGroups,required)
 if #participants>required then return nil,"The match is full."end
 local groups={}
 for _,p in ipairs(participants)do
  local key=queueGroups[p.UserId]or tostring(p.UserId)
  groups[key]=(groups[key]or 0)+1
  if groups[key]>1 then return nil,"Free-for-all is solo only. Leave your party to join."end
 end
 local seats,teams={},{}
 for i,p in ipairs(participants)do seats[i]=p;teams[p.UserId]=i end
 return seats,teams
end
function Rules.seat(participants,queueGroups,capacity,freeForAll)
 if freeForAll then return Rules.seatFreeForAll(participants,queueGroups,freeForAll)end
 if not capacity or #participants>capacity*2 then return nil,"The match is full."end
 local groups,ordered={},{}
 for _,p in ipairs(participants)do
  local key=queueGroups[p.UserId]or tostring(p.UserId)
  if not groups[key]then groups[key]={};ordered[#ordered+1]=key end
  table.insert(groups[key],p)
 end
 table.sort(ordered,function(a,b)
  if #groups[a]~=#groups[b]then return #groups[a]>#groups[b]end
  return a<b
 end)
 for _,key in ipairs(ordered)do if #groups[key]>capacity then return nil,"Your party is too large for this mode."end end
 local chosen,answer={},nil
 local function search(index,total)
  if total>capacity then return false end
  if index>#ordered then
   if #participants-total<=capacity then answer=table.clone(chosen);return true end
   return false
  end
  chosen[index]=true
  if search(index+1,total+#groups[ordered[index]])then return true end
  chosen[index]=nil
  return search(index+1,total)
 end
 if not search(1,0)then return nil,"These parties cannot fit on two teams of "..capacity..". Join as a solo or change party sizes."end
 local seats,teams={},{}
 for team=1,2 do for i,key in ipairs(ordered)do
  if(answer[i]==true)==(team==1)then for _,p in ipairs(groups[key])do seats[#seats+1]=p;teams[p.UserId]=team end end
 end end
 return seats,teams
end
function Rules.sampleMaps(catalog,count,random)
 local pool=table.clone(catalog);local result={}
 for i=1,math.min(count,#pool)do
  local j=random:NextInteger(i,#pool);pool[i],pool[j]=pool[j],pool[i]
  result[i]=table.clone(pool[i])
 end
 return result
end
return Rules
