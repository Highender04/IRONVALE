local S={}
function S.describe(C,kind,b)
 local d=kind=="Castle"and C.Castle or C.Buildings[kind];if not d then return ""end
 local max=b and b:GetAttribute("RTS_MaxHealth")or d.MaxHealth or 0
 local lines={b and string.format("Health %.0f / %.0f",b:GetAttribute("RTS_Health")or 0,max)or("Health "..max)}
 if d.AttackRange then
  local damage=b and b:GetAttribute("RTS_EffectiveDamage")or d.Damage or 0
  local cd=b and b:GetAttribute("RTS_EffectiveCooldown")or d.AttackCooldown or 1
  local range=b and b:GetAttribute("RTS_EffectiveRange")or d.AttackRange
  if d.SiegeDamage then
   local siege=b and b:GetAttribute("RTS_EffectiveSiegeDamage185")or d.SiegeDamage
   lines[#lines+1]=string.format("%.1f vs siege · %.1f vs other ground",siege,damage)
   lines[#lines+1]=string.format("%.2fs reload · range %.0f · pierces siege armor",cd,range)
  else
   lines[#lines+1]=string.format("%.1f damage · %.2fs reload · %.1f DPS · range %.0f",damage,cd,damage/math.max(.1,cd),range)
  end
 end
 local vision=b and b:GetAttribute("RTS_VisionRadius")or d.VisionRadius
 if d.Trap then lines[#lines+1]="Trap: "..(b and b:GetAttribute("RTS_TrapStatus")or"arms 5s after construction").." · detected by Scouts within20"end
 if vision then
  local bonus=b and b:GetAttribute("RTS_ElevationVisionBonus")or 0
  lines[#lines+1]=string.format("Vision %.0f%s",vision,bonus>0 and(" (+"..bonus.." high ground)")or"")
 end
 if kind=="Castle"or kind=="Keep"then lines[#lines+1]=string.format("Treasury: %.1f gold/min during gameplay",(d.GoldIncome or 0)*60)end
 if d.AttackRange then
  local layers={};if d.CanTargetGround~=false then layers[#layers+1]="ground"end;if d.CanTargetSea then layers[#layers+1]="boats"end;if d.CanTargetAir then layers[#layers+1]="air"end
  lines[#lines+1]="Targets: "..table.concat(layers,", ")
 end
 if kind=="Outpost"then
  lines[#lines+1]=string.format("Patrol: %d / 3 guards · reserves 5 housing",b and b:GetAttribute("RTS_GuardCount")or 0)
  lines[#lines+1]="Two Knights + one Archer · 26-stud leash · each loss replaced after 15s"
  if b then
   local ok,list=pcall(game.HttpService.JSONDecode,game.HttpService,b:GetAttribute("RTS_GuardSlots")or"[]")
   if ok then for _,slot in list do
    if not slot.Alive then lines[#lines+1]=(C.Units[slot.Kind].DisplayName or slot.Kind)..": "..math.max(0,math.ceil(slot.RespawnAt-workspace:GetServerTimeNow())).."s"end
   end end
  end
 end
 if C.BuildingLimits[kind]then lines[#lines+1]="Limit: "..C.BuildingLimits[kind].." per player, including construction"end
 if d.GoldCost then lines[#lines+1]=string.format("%d gold · %ss construction",d.GoldCost,d.BuildTime or 0)end
 if d.ShipRepairRadius then
  lines[#lines+1]=string.format("Ship repair %g HP/s · range %g · %gs without damage or attacks",d.ShipRepairPerSecond,d.ShipRepairRadius,d.ShipRepairCombatLock)
  lines[#lines+1]="Friendly ships only; does not stack; no recruitment or research"
  if b then lines[#lines+1]=string.format("Repairing %d ships",b:GetAttribute("RTS_ShipsRepairing")or 0)end
 end
 if d.Trains then
  local names={};for _,id in ipairs(d.Trains)do names[#names+1]=C.Units[id].DisplayName or id end
  lines[#lines+1]="Recruits: "..table.concat(names,", ")
  lines[#lines+1]=string.format("Training speed: %.0f%%",(b and b:GetAttribute("RTS_EffectiveProductionSpeed")or 1)*100)
 end
 if kind=="Farm"then lines[#lines+1]=string.format("Income %.1f gold/min; kingdom yield %.0f%%",(b and b:GetAttribute("RTS_IncomePerTick")or C.Economy.FarmIncome)*60,(b and b:GetAttribute("RTS_KingdomYield")or 1)*100)
 elseif kind=="Market"then lines[#lines+1]="No passive income;210-second investments"
  if(C.Economy.FarmsPerMarket or 0)>0 then lines[#lines+1]=string.format("+%d full-yield Farm per Market (up to %d)",C.Economy.FarmsPerMarket,C.Economy.MaxMarketFarms or 0)end end
 local garrison=C.Garrison and C.Garrison.Buildings[kind]
 if garrison then
  local eligible={AnyMilitary="foot troops",Ranged="ordinary foot archers; no Wizards or siege",HealEligible="wounded non-siege troops",Hornbearer="Hornbearer only"}
  lines[#lines+1]=string.format("Garrison %d / %d · %s",b and b:GetAttribute("RTS_GarrisonCount")or 0,garrison.Capacity,eligible[garrison.Allowed]or"eligible troops")
  if garrison.Benefit then lines[#lines+1]=garrison.Benefit end
  if kind=="Warhorn"then lines[#lines+1]=string.format("Hornbearer required · %.0f%% building damage resistance within %.0f studs",(1-C.Army.WarhornDamageTaken)*100,C.Army.WarhornRadius)end
  if b and b:GetAttribute("RTS_UnloadStatus")then lines[#lines+1]=b:GetAttribute("RTS_UnloadStatus")end
 end
 if b then
  lines[#lines+1]="Level "..(b:GetAttribute("RTS_Level")or 1)..(d.MaxLevel and(" / "..d.MaxLevel)or"")
  if b:GetAttribute("RTS_RepairStatus")then lines[#lines+1]=b:GetAttribute("RTS_RepairStatus")end
 end
 lines[#lines+1]=string.format("Free repair · %.1f HP/s per Repairman · max %d workers · %.0fs without damage",C.Repair.RepairmanRate,C.Repair.MaxWorkers,C.Repair.DamageLock)
 if kind=="LinkedWall"then lines[#lines]=string.format("Free wall repair · %.0f active seconds · one worker · %.0fs without damage",C.Repair.WallSeconds,C.Repair.DamageLock)end
 return table.concat(lines,"\n")
end
return S
