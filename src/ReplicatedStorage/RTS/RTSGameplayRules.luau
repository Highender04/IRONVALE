local R={}
function R.effect(C,has,key,default,minimum)
 local result=default
 for _,id in ipairs(C.UpgradeOrder)do local def=C.Upgrades[id];local v=def.Effects and def.Effects[key]
  if v and has(id)then result=minimum and math.min(result,v)or math.max(result,v)end
 end
 return result
end
function R.farmYield(C,index)return 1/(1+math.max(0,index-C.Economy.FullYieldFarms)*C.Economy.FarmDiminishing)end
function R.repairReady(C,building)return os.clock()-(building:GetAttribute("RTS_LastDamagedAt")or -math.huge)>=C.Repair.DamageLock end
function R.canDemolish(C,object,ownerId)
 if not object or not object.Parent or object:GetAttribute("RTS_OwnerUserId")~=ownerId
  or object:GetAttribute("RTS_UnderConstruction")==true or (object:GetAttribute("RTS_Health")or 0)<=0 then return false end
 local kind=object:GetAttribute("RTS_BuildingType")
 return kind=="Castle" or C.Buildings[kind]~=nil
end
function R.sellRefund(C,object,price)return math.floor(price*C.Selling.Refund*math.clamp((object:GetAttribute("RTS_Health")or 0)/math.max(1,object:GetAttribute("RTS_MaxHealth")or 1),0,1))end
return R
