-- Shared calculations for server authority, recruitment quotes and descriptions.
-- No player can submit modifiers, prices or free units through these functions.
local R={}
local foot={Infantry=true,HeavyInfantry=true,ShieldInfantry=true,Spearman=true,HeavyPolearm=true,Ranged=true}
local levy={Swordsman=true,Spearman=true,Bowman=true}
local elite={Knight=true,Shieldman=true}
local raiders={Scout=true,Bandit=true,Thief=true}
local defenses={Castle=true,Keep=true,WallTower=true,Watchtower=true,SentryTower=true,Outpost=true,WizardTower=true,SkywardTower=true,CoastalBattery=true}
local fortifications={Castle=true,Keep=true,WallTower=true,Watchtower=true,SentryTower=true,Outpost=true,WizardTower=true,SkywardTower=true,Gatehouse=true,LinkedWall=true}
function R.identity(subject)
 if typeof(subject)=="Instance"then return subject:GetAttribute("RTS_UnitType"),subject:GetAttribute("RTS_BuildingType"),subject:GetAttribute("RTS_OutpostGuard")==true end
 if typeof(subject)=="table"then return subject.UnitType,subject.BuildingType,subject.Guard==true end
 if typeof(subject)=="string"then return subject,nil,false end
end
function R.matches(C,group,subject)
 local id,kind,guard=R.identity(subject);if guard then return false end
 local u=id and C.Units[id]
 local military=u and id~="King"and not u.Companion and u.CombatClass~="Worker"and u.CombatClass~="Support"and((u.AttackDamage or 0)>0 or id=="Thief")
 if group=="Navy76"then return u~=nil and u.MovementLayer=="Sea"
 elseif group=="ArmedNavy76"then return u~=nil and u.MovementLayer=="Sea"and(u.AttackDamage or 0)>0
 elseif group=="LandMilitary76"then return military==true and not u.MovementLayer
 elseif group=="Levy"then return levy[id]==true
 elseif group=="Elite"then return elite[id]==true
 elseif group=="Raiders"then return raiders[id]==true
 elseif group=="RaidFighters"then return id=="Scout"or id=="Bandit"
 elseif group=="MeleeFoot"then return u~=nil and foot[u.CombatClass]==true and not u.Ranged
 elseif group=="Military"then return military==true
 elseif group=="NonSiegeMilitary"then return military==true and u.CombatClass~="Siege"
 elseif group=="NonMageMilitary"then return military==true and u.CombatClass~="Mage"
 elseif group=="Siege"then return u~=nil and u.CombatClass=="Siege"
 elseif group=="Wizard"then return id=="Wizard"
 elseif group=="Builder"then return id=="Builder"
 elseif group=="Farm"then return kind=="Farm"
 elseif group=="Defenses"then return defenses[kind]==true end
 return false
end
local function targetMatches(group,target)
 if not group then return true end
 local id,kind=R.identity(target)
 if group=="Unit"then return id~=nil
 elseif group=="Building"then return kind~=nil
 elseif group=="Fortification"then return fortifications[kind]==true end
 return false
end
function R.modifier(C,id,subject,effect,near,context)
 local def=id and C.King.Perks[id];if not def then return 1 end
 local value=1;context=context or{}
 for _,m in def.Modifiers or{}do
  if m.Effect==effect and(m.Scope~="Aura"or near==true)and R.matches(C,m.Group,subject)
   and(not m.Category or context.Category==m.Category)and targetMatches(m.Target,context.Target)then value*=m.Multiplier end
 end
 return value
end
function R.auraApplies(C,id,subject)
 local def=id and C.King.Perks[id];if not def then return false end
 for _,m in def.Modifiers or{}do if m.Scope=="Aura"and R.matches(C,m.Group,subject)then return true end end
 return false
end
function R.unit(C,id,unitType)
 local u=C.Units[unitType];if not u then return nil end
 local function m(effect)return R.modifier(C,id,unitType,effect,false)end
 return {GoldCost=(u.GoldCost or 0)==0 and 0 or math.max(1,math.floor(u.GoldCost*m("GoldCost")+.5)),TrainTime=math.max(u.TrainTime==0 and 0 or 2,math.floor((u.TrainTime or 0)*m("TrainTime")*10+.5)/10),MaxHealth=math.floor((u.MaxHealth or 100)*m("MaxHealth")+.5),AttackDamage=(u.AttackDamage or 0)*m("Damage"),WalkSpeed=(u.WalkSpeed or 0)*m("MoveSpeed"),SplashRadius=(u.SplashRadius or 0)*m("SplashRadius"),Covenant=id}
end
function R.farmUpgradeCost(C,id,cost)
 local def=id and C.King.Perks[id];return math.max(1,math.floor(cost*(def and def.FarmUpgradeCost or 1)+.5))
end
function R.investmentProfit(C,id,researched)
 if C.FocusResearch145 then researched=false end -- Trade Routes now unlocks emergency principal recovery.
 local def=id and C.King.Perks[id]
 return researched and(def and def.InvestmentResearchProfit or C.Investments.ResearchedProfit)or(def and def.InvestmentProfit or C.Investments.Profit)
end
function R.spellPrepare(C,id,seconds)
 local def=id and C.King.Perks[id];return seconds*(def and def.SpellPrepare or 1)
end
function R.theft(C,id,gold,duration)
 local def=id and C.King.Perks[id];return math.floor(gold*(def and def.TheftGold or 1)+.5),duration*(def and def.TheftDuration or 1)
end
return R
