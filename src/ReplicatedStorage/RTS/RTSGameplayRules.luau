local R={}
-- pass 201: research stacks. Multipliers (default 1) multiply, flat bonuses (default 0) add,
-- and absolute settings (any other default, e.g. investment profit) keep the best value.
function R.effect(C,has,key,default,minimum)
 local result=default
 for _,id in ipairs(C.UpgradeOrder)do local def=C.Upgrades[id];local v=def.Effects and def.Effects[key]
  if v and has(id)then
   if default==1 then result*=v
   elseif default==0 then result+=v
   else result=minimum and math.min(result,v)or math.max(result,v)end
  end
 end
 return result
end
do -- self-check: two tiers stack instead of the higher replacing the lower
 local C={UpgradeOrder={"A","B","H"},Upgrades={A={Effects={M=1.1,T=.9,P=.25}},B={Effects={M=1.2,T=.8}},H={Effects={Cap=2}}}}
 local all=function()return true end
 assert(math.abs(R.effect(C,all,"M",1)-1.32)<1e-9 and math.abs(R.effect(C,all,"T",1,true)-.72)<1e-9)
 assert(R.effect(C,all,"Cap",0)==2 and R.effect(C,all,"P",.2)==.25 and R.effect(C,function(id)return id=="A"end,"M",1)==1.1)
end
-- markets: finished Markets; each adds FarmsPerMarket full-yield Farms, up to MaxMarketFarms (pass 216)
function R.farmYield(C,index,markets)
 local E=C.Economy
 local full=E.FullYieldFarms+math.min((markets or 0)*(E.FarmsPerMarket or 0),E.MaxMarketFarms or 0)
 return 1/(1+math.max(0,index-full)*E.FarmDiminishing)
end
function R.repairReady(C,building)return os.clock()-(building:GetAttribute("RTS_LastDamagedAt")or -math.huge)>=C.Repair.DamageLock end
function R.canDemolish(C,object,ownerId)
 if not object or not object.Parent or object:GetAttribute("RTS_OwnerUserId")~=ownerId
  or object:GetAttribute("RTS_UnderConstruction")==true or (object:GetAttribute("RTS_Health")or 0)<=0 then return false end
 local kind=object:GetAttribute("RTS_BuildingType")
 return kind=="Castle" or C.Buildings[kind]~=nil
end
function R.sellRefund(C,object,price)return math.floor(price*C.Selling.Refund*math.clamp((object:GetAttribute("RTS_Health")or 0)/math.max(1,object:GetAttribute("RTS_MaxHealth")or 1),0,1))end
return R
