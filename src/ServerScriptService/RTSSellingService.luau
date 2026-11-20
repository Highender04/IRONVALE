local S={};S.__index=S
function S.new(o)return setmetatable({O=o,Claimed=setmetatable({},{__mode="k"})},S)end
function S:sell(player,objects)
 local o=self.O;local total,count,disbanded,castles=0,0,0,0
 local rules=require(o.RTS.RTSGameplayRules)
 for _,object in ipairs(objects)do
  if object:GetAttribute("RTS_OutpostGuard")==true or self.Claimed[object]or not object.Parent or object:GetAttribute("RTS_OwnerUserId")~=player.UserId then continue end
  local kind=object:GetAttribute("RTS_UnitType")or object:GetAttribute("RTS_BuildingType")
  local isUnit=object:GetAttribute("RTS_ObjectType")=="Unit"
  local isCastle=not isUnit and kind=="Castle"
  local def=isUnit and o.C.Units[kind] or o.C.Buildings[kind]
  if object:GetAttribute("RTS_UnderConstruction")==true then o.Info(player,"Use Cancel construction for unfinished sites.");continue end
  if isUnit then
   if not def or def.CanSell==false or kind=="King" or (object:GetAttribute("RTS_Health")or 0)<=0 then continue end
  elseif kind=="LinkedWall" or not rules.canDemolish(o.C,object,player.UserId) then
   continue
  end
  if os.clock()-(object:GetAttribute("RTS_LastDamagedAt")or -math.huge)<o.C.Selling.DamageLock then o.Info(player,"Wait 10 seconds without damage before removing this unit or building.");continue end
  if(object:GetAttribute("RTS_Passengers")or 0)>0 then o.Info(player,"Unload ferry passengers before selling.");continue end
  if object:GetAttribute("RTS_Garrisoned")==true and o.Exit(object)==false then continue end
  local price=not isCastle and (object:GetAttribute("RTS_PurchaseGold")or def.GoldCost or 0) or 0
  local amount=rules.sellRefund(o.C,object,price)
  if not isUnit and o.Unload(object)==false then
   o.Info(player,"Clear the garrison exits before selling this building.");continue
  end
  self.Claimed[object]=true
  if isUnit then o.Stop(object);disbanded+=1 end
  if isCastle then castles+=1;object:SetAttribute("RTS_Health",0) end
  object:Destroy();total+=amount;count+=1
 end
 if count>0 then
  o.State(player).Gold+=total;o.Send()
  if castles==count then o.Info(player,"Castle demolished. No gold returned.")
  else
   local action=disbanded==count and "Disbanded " or disbanded==0 and "Demolished " or "Removed "
   o.Info(player,action..count.." · returned "..total.." gold.")
  end
 end
 return count,total
end
return S
