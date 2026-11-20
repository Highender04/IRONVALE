-- Studio-only editor for the final shared Constants table. No runtime override service.
local Core={}
local SS=game:GetService("ServerStorage")
local Http=game:GetService("HttpService")
local SES=game:GetService("ScriptEditorService")
local Run=game:GetService("RunService")
local BEGIN="-- BEGIN IRONVALE BALANCE WORKSHOP 77"
local ENDING="-- END IRONVALE BALANCE WORKSHOP 77"
local function key(path)local t={};for _,v in path do t[#t+1]=tostring(v)end;return table.concat(t,"/")end
Core.key=key
local function get(root,path)local x=root;for _,p in path do if type(x)~="table"then return nil end;x=x[p]end;return x end
Core.get=get
local function sourceOf(module)
 local ok,s=pcall(SES.GetEditorSource,SES,module);return ok and s or module.Source
end
local function strip(source)
 local a=source:find(BEGIN,1,true)
 if not a then return source end
 local b=assert(source:find(ENDING,a,true),"Incomplete Balance Workshop block; recover Constants before editing.")
 return source:sub(1,a-1)..source:sub(b+#ENDING)
end
Core.strip=strip
local function parsed(source)
 local json=source:match("%-%- BALANCE_DATA77 ([^\r\n]+)")
 return json and Http:JSONDecode(json)or{}
end
local function fresh(module,source)
 local c=Instance.new("ModuleScript");c.Name="__BalanceRead77_"..Http:GenerateGUID(false)
 c.Source=source;c.Parent=module.Parent
 local ok,result=pcall(require,c);c:Destroy()
 if not ok then error(result)end;return result
end
function Core.open(module)
 assert(not Run:IsRunning(),"Stop Play before changing balance.")
 module=module or game.ReplicatedStorage.RTS.Constants
 local source=sourceOf(module);local defaults=fresh(module,strip(source));local current=fresh(module,source)
 return{Module=module,Source=source,Defaults=defaults,Current=current,Edits=parsed(source)}
end
local function words(s)return(tostring(s):gsub("(%l)(%u)","%1 %2"):gsub("(%a)(%d)","%1 %2"))end
local function sorted(t)local a={};for k in t do a[#a+1]=k end;table.sort(a,function(x,y)return tostring(x)<tostring(y)end);return a end
local unitKeys={"GoldCost","Housing","TrainTime","MaxHealth","WalkSpeed","AttackDamage","AttackCooldown","AttackRange","MinAttackRange","AggroRange","VisionRadius","ProjectileSpeed","BuildingDamageMultiplier","DirectDamageTakenMultiplier","RangedDamageTakenMultiplier","SplashDamageTakenMultiplier","SplashRadius","SplashDamageMultiplier","ShieldPenetration","HealRange","HealPerSecond","AutoHealRadius","CannotHealTargetInCombatFor","DeployTime","PackTime","Ranged","CanTargetGround","CanTargetAir","CanTargetSea","CanAttackUnits","CanAttackBuildings","DamageCategory","BonusDamage"}
local buildingKeys={"GoldCost","BuildTime","BuildWeight","MaxHealth","Damage","SiegeDamage","AttackCooldown","AttackRange","VisionRadius","ProjectileSpeed","SplashRadius","SplashDamageMultiplier","HousingBonus","BuildCapacityBonus","GoldIncome","GarrisonCapacity","HealPerSecond","EntryRange","AutoReleaseHealthFraction","HealingRadius","HealingPerSecond","CombatLockSeconds","Radius","ProductionSpeedMultiplier","KingAuraRadiusBonus","LinkRange","WallHeight","WallThickness","WallMaxHealth","AutoOpenRange","CloseDelay","OpenSeconds","AttackSpeedBonusPerGarrison","CanTargetGround","CanTargetAir","CanTargetSea","DamageCategory","TriggerRadius107","TrapDamage107","TrapEdgeDamageMultiplier169"}
local abilityRoots={"Army","Theft","Repair","Beasts","Investments","Outpost","HighGroundVision","Economy","Building","UnitLimits","Selling","ConstructionExclusion","Healing","Wounded","Expansion"}
function Core.entities(snapshot,category)
 local C=snapshot.Current;local out={}
 if category=="Units"or category=="Buildings"then
  local roster=category=="Units"and C.Units or C.Buildings
  if category=="Buildings"then out[#out+1]={Id="Castle",Name=C.Castle.DisplayName,Path={"Castle"},Category=category}end
  for id,d in roster do
   if not d.Hidden then out[#out+1]={Id=id,Name=d.DisplayName or id,Path={category,id},Category=category}end
  end
 elseif category=="Abilities"then
  for _,id in abilityRoots do if C[id]then out[#out+1]={Id=id,Name=words(id),Path={id},Category=category}end end
  out[#out+1]={Id="TroopSpacing123",Name="Troop spacing",Path={"TerrainControls"},Category=category}
  for id,d in C.Spells or{}do out[#out+1]={Id="Spell_"..id,Name="Spell · "..d.Name,Path={"Spells",id},Category=category}end
 elseif category=="Research"then
  for id,d in C.Upgrades do out[#out+1]={Id=id,Name=d.DisplayName or id,Path={"Upgrades",id},Category=category}end
 end
 table.sort(out,function(a,b)return a.Name<b.Name end);return out
end
local function spec(path,value)
 local leaf=tostring(path[#path]);local label=words(leaf);local min,max,step=0,100000,.01;local unit=""
 if leaf:find("Cooldown")or leaf=="AttackCooldown"then min=.05;max=999;unit="seconds"
 elseif leaf:find("Time")or leaf:find("Duration")or leaf:find("Seconds")or leaf=="Prepare"or leaf=="Delay"or leaf=="DamageLock"or leaf=="Time"then max=3600;unit="seconds"
 elseif leaf:find("Range")or leaf:find("Radius")or leaf=="Leash"or leaf:find("Distance")then max=1000;unit="studs"
 elseif leaf=="WalkSpeed"then min=1;max=100;unit="studs / second"
 elseif leaf=="ProjectileSpeed"then min=1;max=500;unit="studs / second"
 elseif leaf=="TrapEdgeDamageMultiplier169"then max=1;unit="fraction (0–1)"
 elseif leaf:find("Multiplier")or leaf:find("Fraction")or leaf=="WarhornDamageTaken"or leaf=="HornDamage"then max=10;unit="multiplier"
 elseif leaf:find("Refund")or leaf=="ShieldPenetration"or leaf=="Profit"or leaf=="ResearchedProfit"or leaf=="FarmDiminishing"or leaf=="ExtraBuilderSpeed"then max=1;unit="fraction (0–1)"
 elseif leaf=="GoldIncome"or leaf=="FarmIncome"or leaf=="CastleIncome"or leaf=="KeepIncome"or leaf=="FishingPerSecond"or leaf=="Income"then max=100;unit="gold / minute"
 elseif leaf=="Housing"or leaf:find("Capacity")or leaf=="SiegeTotal"or leaf=="NormalPerType"or path[1]=="BuildingLimits"or path[2]=="Overrides"then max=200;step=1;unit="count"
 elseif leaf=="GoldCost"or leaf=="Cost"or leaf=="Gold"or leaf=="StartingGold"then unit="gold";step=1
 elseif leaf:find("Health")or leaf=="HP"then min=leaf=="MaxHealth"and 1 or 0;unit="HP";step=1 end
 if leaf=="BuildTime"or leaf=="TrainTime"or leaf=="ResearchTime"then min=.1 end
 if path[1]=="TerrainControls"then min=.35;max=24;unit="studs";step=.01 end
 if path[1]=="Upgrades"and path[3]=="Modifiers78"and leaf=="Value"then min=.5;max=1.6;unit="multiplier";step=.01 end
 if path[1]=="Building"and leaf=="GridSize"then min=1;max=8;step=1 end
 if leaf=="IncomeInterval"or leaf=="Tick"then min=.05;max=5 end
 if leaf=="MaxAssistBuilders"or leaf=="MaxWorkers"or leaf=="Count"or leaf=="Limit"or leaf=="SquadCapacity"then min=1;max=100;step=1;unit="count"end
 if path[1]=="UnitLimits"and path[2]=="Overrides"and(path[3]=="King"or path[3]=="Hornbearer")then min=1;max=1 end
 if path[1]=="BuildingLimits"and path[2]=="Warhorn"then min=1;max=1 end
 if leaf=="CanTargetAir"or leaf=="CanTargetGround"or leaf=="CanTargetSea"then unit="target permission"end
 return{Path=path,Key=key(path),Label=label,Value=value,Kind=type(value),Min=min,Max=max,Step=step,Unit=unit,Factor=unit=="gold / minute"and 60 or 1}
end
function Core.fields(snapshot,entity)
 local C=snapshot.Current;local data=get(C,entity.Path);local out={}
 local function add(path,value,label)
  if type(value)=="table"then
   for _,k in sorted(value)do
    local p=table.clone(path);p[#p+1]=k
    local v=value[k];if type(v)=="number"or type(v)=="boolean"or type(v)=="table"then add(p,v,(label and label.." · "or"")..words(k))end
   end
  elseif type(value)=="number"and value==value and math.abs(value)<math.huge or type(value)=="boolean"or path[#path]=="DamageCategory"then
   local field=spec(path,value);if label then field.Label=label end
   field.Default=get(snapshot.Defaults,path)
   if field.Default==nil and path[1]=="UnitLimits"and path[2]=="Overrides"then
    local d=snapshot.Defaults.Units[path[3]];field.Default=d and(d.CombatClass=="Siege"and snapshot.Defaults.UnitLimits.SiegeTotal or snapshot.Defaults.UnitLimits.NormalPerType)
   elseif field.Default==nil and type(value)=="boolean"then field.Default=path[#path]=="CanTargetGround"end
   out[#out+1]=field
  end
 end
 local keys=entity.Category=="Units"and unitKeys or entity.Category=="Buildings"and buildingKeys or nil
 if keys then
  for _,k in keys do
   local value=data[k]
   if value==nil and(k=="CanTargetAir"or k=="CanTargetSea"or k=="CanTargetGround")then value=k=="CanTargetGround"end
   if value~=nil and not(entity.Id=="Market"and k=="GoldIncome")then local path=table.clone(entity.Path);path[#path+1]=k;add(path,value)end
  end
  if entity.Category=="Units"then
   if entity.Id=="Repairman"or entity.Id=="Builder"then
    add({"Repair",entity.Id=="Builder"and"BuilderRate"or"RepairmanRate"},C.Repair[entity.Id=="Builder"and"BuilderRate"or"RepairmanRate"],"Repair · HP per second")
    add({"Repair","Range"},C.Repair.Range,"Repair · range")
   end
   local limit=C.UnitLimits.Overrides[entity.Id]or(data.CombatClass=="Siege"and C.UnitLimits.SiegeTotal or C.UnitLimits.NormalPerType)
   add({"UnitLimits","Overrides",entity.Id},limit,"Per-player type cap (shared siege cap still applies)")
  elseif entity.Id~="Castle"then
   if C.BuildingLimits[entity.Id]then add({"BuildingLimits",entity.Id},C.BuildingLimits[entity.Id],"Per-player building limit")end
   for i,row in C.BuildingLevels[entity.Id]or{}do add({"BuildingLevels",entity.Id,i},row,"Level "..(i+1))end
  end
 elseif entity.Category=="Research"then
  local costPath=table.clone(entity.Path);costPath[#costPath+1]="GoldCost";add(costPath,data.GoldCost,"Research cost")
  local timePath=table.clone(entity.Path);timePath[#timePath+1]="ResearchTime";add(timePath,data.ResearchTime,"Research duration")
  local effectPath=table.clone(entity.Path);effectPath[#effectPath+1]="Effects";add(effectPath,data.Effects,"Effect")
  local modifiersPath=table.clone(entity.Path);modifiersPath[#modifiersPath+1]="Modifiers78";add(modifiersPath,data.Modifiers78,"Doctrine modifier")
  local specialist=C.SpecialistResearch[entity.Id]
  if specialist then add({"SpecialistResearch",entity.Id,"Value"},specialist.Value,"Specialist effect magnitude")end
 else
  local omit={NavalMaps=true,MaxOrdersPerUnit=true,Amounts=false,GridSize=true} -- Gameplay has continuous placement; Workshop controls its own grid.
  for _,k in sorted(data)do
   if (entity.Id~="TroopSpacing123"or({FormationSpacing=true,FormationSeparation=true,FormationBodyRadii=true,SpreadFormationSpacing=true})[k])and not omit[k]and not(entity.Id=="Economy"and({FarmIncome=true,CastleIncome=true,KeepIncome=true,MarketIncome=true,FullIncomeMarkets=true,ExtraMarketIncomeMultiplier=true,IntervalsPerMinute=true,IncomeInterval=true})[k])and type(data[k])~="string"then local path=table.clone(entity.Path);path[#path+1]=k;add(path,data[k])end
  end
 end
 return out
end
function Core.validateField(field,value)
 if field.Kind=="boolean"then assert(type(value)=="boolean",field.Label.." must be On or Off.")
 elseif field.Kind=="string"then assert(value=="Direct"or value=="Splash","Choose Direct or Splash damage.")
 else
  assert(type(value)=="number"and value==value and math.abs(value)<math.huge,field.Label.." needs a finite number.")
  assert(value>=field.Min and value<=field.Max,string.format("%s must be between %g and %g.",field.Label,field.Min*field.Factor,field.Max*field.Factor))
  if field.Step==1 then assert(value%1==0,field.Label.." needs a whole number.")end
 end;return value
end
function Core.fieldMap(snapshot)
 local out={}
 for _,category in {"Units","Buildings","Abilities","Research"}do for _,entity in Core.entities(snapshot,category)do
  for _,f in Core.fields(snapshot,entity)do out[f.Key]=f end
 end end;return out
end
function Core.validate(snapshot,pending)
 local fields=Core.fieldMap(snapshot)
 for k,row in pending do
  local f=assert(fields[k],"That value is not editable: "..k);assert(key(row.Path)==k,"Invalid field path.");Core.validateField(f,row.Value)
 end
 local function v(path)local row=pending[key(path)];if row then return row.Value end;return get(snapshot.Current,path)end
 for id in snapshot.Current.Units do
  local range=v({"Units",id,"AttackRange"})or 0;local minimum=v({"Units",id,"MinAttackRange"})or 0
  assert(minimum<=range,id..": minimum range cannot exceed attack range.")
  if(v({"Units",id,"AttackDamage"})or 0)>0 then assert((v({"Units",id,"AttackCooldown"})or 0)>.0,id..": attacks need a positive interval.")end
 end
 assert((v({"Building","ExtraBuilderSpeed"})or 0)<=1,"Extra Builder contribution must not exceed 100%.")
 return true
end
local function literal(value)
 if type(value)=="string"then return string.format("%q",value)end
 return tostring(value)
end
function Core.render(source,edits)
 local clean=strip(source);assert(clean:match("return C%s*$"),"Constants must end with return C.")
 local rows={BEGIN,"-- BALANCE_DATA77 "..Http:JSONEncode(edits)}
 for _,k in sorted(edits)do
  local row=edits[k];local path="C"
  for _,part in row.Path do path..="["..literal(part).."]"end
  rows[#rows+1]=path.." = "..literal(row.Value)
 end
 -- Mirrors are derived from the effective catalog, never an independent gameplay store.
 rows[#rows+1]=[[
C.Economy.FarmIncome=C.Buildings.Farm.GoldIncome
C.Economy.CastleIncome=C.Castle.GoldIncome
C.Economy.KeepIncome=C.Buildings.Keep.GoldIncome
C.SingleplayerAI.StartingGold=C.Economy.StartingGold
for id in C.UnitPrices do if C.Units[id]then C.UnitPrices[id]=C.Units[id].GoldCost end end
for id in C.BuildingPrices do if C.Buildings[id]then C.BuildingPrices[id]=C.Buildings[id].GoldCost end end
for id,r in C.Garrison.Buildings do local d=id=="Castle"and C.Castle or C.Buildings[id];if d and d.GarrisonCapacity then r.Capacity=d.GarrisonCapacity end end
for id,r in C.SpecialistResearch do local u=C.Upgrades[id];if u then r.Cost=u.GoldCost;r.Time=u.ResearchTime end end
C.Pathfinding.FormationSpacing=C.TerrainControls.FormationSpacing
C.Formations.Spread.SpacingMultiplier=C.TerrainControls.SpreadFormationSpacing/C.Pathfinding.FormationSpacing
C.Outpost.Limit=C.BuildingLimits.Outpost
C.Army.WallRepairSeconds=C.Repair.WallSeconds
]]
 rows[#rows+1]=ENDING
 return clean:gsub("return C%s*$",function()return table.concat(rows,"\n").."\nreturn C\n"end)
end
function Core.apply(snapshot,pending)
 assert(not Run:IsRunning(),"Stop Play before applying balance.")
 assert(sourceOf(snapshot.Module)==snapshot.Source,"Constants changed in another editor. Reload before applying; your draft has been kept.")
 Core.validate(snapshot,pending)
 local edits=table.clone(snapshot.Edits)
 for k,row in pending do if row.Value==get(snapshot.Defaults,row.Path)then edits[k]=nil else edits[k]=row end end
 local source=Core.render(snapshot.Source,edits);local fn,err=loadstring(source);assert(fn,err)
 -- Evaluate before committing, so a bad path never damages the shared catalog.
 local candidate=fresh(snapshot.Module,source);assert(candidate.Units and candidate.Buildings,"Invalid balance catalog.")
 local history=game:GetService("ChangeHistoryService")
 local recording=history:TryBeginRecording("IronvaleBalance77","Apply IRONVALE balance changes")
 assert(recording,"Finish the current Studio operation before applying balance.")
 local ok,result=pcall(function()
  local root=SS:FindFirstChild("RTSBalanceBackups77")or Instance.new("Folder");root.Name="RTSBalanceBackups77";root.Parent=SS
  local b=Instance.new("Folder");b.Name=DateTime.now().UnixTimestampMillis.."_"..Http:GenerateGUID(false):sub(1,6);b.Parent=root
  local c=snapshot.Module:Clone();c.Name="Constants";c.Source=snapshot.Source;c.Parent=b
  local changes=Instance.new("StringValue");changes.Name="Edits";changes.Value=Http:JSONEncode(pending);changes.Parent=b
  SES:UpdateSourceAsync(snapshot.Module,function(old)assert(old==snapshot.Source,"Constants changed while applying.");return source end)
  b:SetAttribute("AppliedAt",DateTime.now():ToIsoDate())
 end)
 history:FinishRecording(recording,ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
 if not ok then error(result)end
 return Core.open(snapshot.Module)
end
return Core
