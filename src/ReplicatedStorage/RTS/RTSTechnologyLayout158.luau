-- The technology graph comes from server-owned definitions. Tiers are display
-- bands only. Deep chains keep a distinct row for every prerequisite level.
local Layout={}
Layout.Groups={
 {Id="Army",Name="Army",Icon="Sword",Branches={"Infantry","Archery","Cavalry","Leadership"}},
 {Id="Engineering",Name="Engineering",Icon="Siege",Branches={"Siege","Fortifications"}},
 {Id="Kingdom",Name="Kingdom",Icon="Economy",Branches={"Stewardship","Fieldcraft"}},
 {Id="Arcana",Name="Arcana & Support",Icon="Magic",Branches={"Arcana","Support"}},
 {Id="Fleet",Name="Fleet & Air",Icon="Naval",Branches={"Naval","Aviation"}},
}
Layout.Tiers={"Foundation","Advanced","Specialization"}
local branchGroup={}
for _,group in Layout.Groups do
 for _,branch in group.Branches do branchGroup[branch]=group.Id end
end

function Layout.group(branch)
 return branchGroup[branch] or "Kingdom"
end

function Layout.plan(C,groupId)
 local ranks,visiting={},{}
 local function depth(id)
  if ranks[id] then return ranks[id] end
  if visiting[id] then error("Cyclic research requirement at "..id) end
  visiting[id]=true
  local rank=0
  for _,need in C.Upgrades[id].RequiresUpgrades or {} do
   rank=math.max(rank,depth(need)+1)
  end
  visiting[id]=nil
  ranks[id]=rank
  return rank
 end
 local group
 for _,candidate in Layout.Groups do if candidate.Id==groupId then group=candidate;break end end
 local rows,positions={},{}
 local maxColumn,maxRank=0,0
 for _,branch in group.Branches do
  local byRank={}
  local columns=0
  for _,id in C.UpgradeOrder do
   local def=C.Upgrades[id]
   if def.Branch78~=branch then continue end
   local rank=depth(id)
   local count=(byRank[rank] or 0)+1
   byRank[rank]=count
   positions[id]={Rank=rank,Column=maxColumn+count,Branch=branch}
   maxRank=math.max(maxRank,rank)
   columns=math.max(columns,count)
  end
  if columns>0 then table.insert(rows,{Branch=branch,Column=maxColumn+1,Width=columns}) end
  maxColumn+=columns
 end
 return {Nodes=positions,Lanes=rows,Columns=maxColumn,Depth=maxRank}
end

return Layout