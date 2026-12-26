-- Shared, read-only wording for the research tree and the existing selection card.
local H=game:GetService("HttpService")
local F={}
local names={Fire="FIRE",Poison="VENOM",Bleed="BARBS",Frost="FROST",Lightning="STORM",Cleave="SWEEP",Pierce="PIERCE",Charge="CHARGE",FireCloud="WILDFIRE",PoisonCloud="PLAGUE",FrostCloud="WINTER",Quake="SHOCKWAVE",Ward="WARD",Reflect="THORNS",Heal="RECOVERY",Cleanse="CLEANSE",Foundation="FOUNDATION",RepairWard="REPAIR WARD",RecruitWard="MUSTER WARD",SelfWard="SMOKE",Sabotage="SABOTAGE",Snare="FROST NET"}
local counters={Fire="Cleanse the burn or withdraw. Repeated fire refreshes without stacking.",Poison="Cleanse or disengage. Poison refreshes without stacking.",Bleed="Cleanse or disengage. Bleeding refreshes without stacking.",Frost="Spread out and pressure the source. Victims briefly resist further frost.",Lightning="Spread formations and use solid cover to stop extra arcs.",Cleave="Spread the frontline and keep fragile troops behind it.",Pierce="Avoid lining troops up behind one another; use solid cover.",Charge="Screen with polearms and deny room for another charge.",FireCloud="Spread formations, cleanse burns and focus the fragile caster.",PoisonCloud="Spread ground troops, cleanse poison and raid the siege engine.",FrostCloud="Spread formations and pressure the caster during its recovery.",Quake="Spread ground troops and flank the siege engine.",Ward="Splash bypasses the ward. Sustained attacks exhaust its one-hit protection.",Reflect="Use ranged attacks or splash instead of feeding melee retaliation.",Heal="Keep pressure on wounded troops; new damage delays research healing.",Cleanse="Pressure the support unit and reapply effects after its pulse.",Foundation="Interrupt the Builders; the ward never replaces construction work.",RepairWard="Damage interrupts repair. Splash bypasses the ward.",RecruitWard="The equipment is once per life; sustained attacks or splash answer it.",SelfWard="Intercept the escaping Thief; the smoke does not grant invisibility.",Sabotage="Intercept the Thief before its stealing action completes.",Snare="Keep attacking at range or bring an escort; fishing boats remain vulnerable."}
function F.replacements(C,id,has)
 local found={};for _,other in C.FocusReplacedBy146 and C.FocusReplacedBy146[id]or{}do if has(other)then found[#found+1]=other end end;table.sort(found);return found
end
function F.completion(C,id,has)
 local r=C.Upgrades[id];local f=r and r.Focus145;local replacements=F.replacements(C,id,has)
 if #replacements==0 then return "Completed","Applies to current and future eligible troops."end
 local covered={};local labels={}
 for _,other in replacements do local q=C.Upgrades[other];labels[#labels+1]=q.DisplayName;for _,kind in q.Focus145.Kinds or{}do covered[kind]=true end end
 local all=#(f.Kinds or{})>0;for _,kind in f.Kinds or{}do if not covered[kind]then all=false end end
 return all and"Replaced"or"Completed",all and("Foundation unlocked. Its combat effect is replaced by "..table.concat(labels,", ")..".")or("Replaced for the affected unit types by "..table.concat(labels,", ").."; other eligible troops retain this technique.")
end
function F.explain(C,id)
 if id=="ExpandedTransportDecks"then return C.Upgrades[id].Description,"Instant · current and future ordinary transports","Secure the landing shore. Siege Ferry remains fixed at two siege engines."end
 local r=C.Upgrades[id];local f=r.Focus145;local e=f and f.Effect
 if not e then
  if f and f.Capability=="Crossbow142"then local t=C.TacticalResearch142
   if id=="WarArrows"then return "Crossbow bolts ignite a ground troop.",string.format("%g%% of bolt damage over %gs; refreshes without stacking.",100*t.BurnDamageFraction,t.BurnSeconds),counters.Fire end
   return "Crossbow bolts penetrate one additional ground troop behind the victim.",string.format("%g%% damage; up to %g studs behind the first target.",100*t.PierceDamageFraction,t.PierceDistance),counters.Pierce
  end
  return r.Description,"Instant unlock",id=="ObsidianHulls"and"Control safe landing sites. Foot troops still cannot cross lava."or"Escort valuable ships and exploit their positioning and production costs."
 end
 local text={
 Fire="Hits ignite an eligible target.",Poison="Hits poison a ground troop.",Bleed="Hits cause a bleeding wound.",Frost="Hits briefly slow an eligible enemy; attacking remains possible.",Lightning="Hits arc lightning into nearby visible enemies.",Cleave="A strike sweeps nearby ground enemies for splash damage.",Pierce="A bolt pierces additional ground troops in a narrow line.",Charge="Actual travel prepares an extra cavalry impact and brief slow.",
 FireCloud="Impacts spread burning damage among nearby ground troops.",PoisonCloud="Impacts spread poison among nearby ground troops.",FrostCloud="Impacts slow nearby ground troops.",Quake="An impact sends a splash shockwave through nearby troops and briefly slows them.",
 Ward=e.Trigger=="Defense"and"A rechargeable ward absorbs part of one eligible direct hit."or"Nearby allies receive a temporary one-hit ward.",Reflect="A close melee attacker receives a thorn retaliation.",
 Heal="Nearby wounded allies recover health outside combat.",Cleanse="A pulse removes research fire, poison, bleeding and frost.",Foundation="A working Builder wards nearby owned construction once per site.",RepairWard="An active Repairman can ward a nearby owned building.",RecruitWard="Production buildings equip nearby troops with a ward once per life.",
 SelfWard="A successful theft gives the Thief a short smoke ward.",Sabotage="A successful theft interrupts the robbed Farm's income.",Snare="An attacked Fishing Skiff slows a nearby attacking ship.",InvestmentRefund="Cancel an investment for its original principal, without profit."}
 local timing={}
 if e.Fraction and(e.Trigger=="Hit"or e.Mode=="Reflect")and e.Mode~="Frost"and e.Mode~="SelfWard"and e.Mode~="Sabotage"then timing[#timing+1]=string.format("%g%% hit damage",100*e.Fraction)end
 if e.Duration and(e.Mode=="Fire"or e.Mode=="Poison"or e.Mode=="Bleed"or e.Mode=="Frost"or e.Mode=="Charge"or e.Mode:find("Cloud")or e.Mode=="Sabotage"or e.Mode=="Snare")then timing[#timing+1]=e.Duration.."s effect"end
 if e.Every then timing[#timing+1]="every "..e.Every.." eligible hits"end
 if e.Travel then timing[#timing+1]=e.Travel.." studs of actual travel"end
 if e.Cooldown then timing[#timing+1]=e.Cooldown.."s recovery"end
 local area=e.Trigger=="Aura"or e.Mode=="Reflect"or e.Mode=="Snare"or e.Mode=="Lightning"or e.Mode=="Cleave"or e.Mode=="Pierce"or e.Mode=="Quake"or e.Mode:find("Cloud")
 if e.Radius and area then timing[#timing+1]=e.Radius..(e.Mode=="Pierce"and" stud penetration reach"or" stud radius")end
 if e.Targets and(e.Trigger~="Hit"or e.Mode=="Lightning"or e.Mode=="Cleave"or e.Mode=="Pierce"or e.Mode=="Quake"or e.Mode:find("Cloud"))then timing[#timing+1]="up to "..e.Targets..(e.Trigger=="Hit"and" extra targets"or" recipients")end
 if e.Mode=="Heal"then timing[#timing+1]=string.format("%g%% max HP",100*e.Fraction);timing[#timing+1]=C.FocusResearch145.RecoveryCombatLock.."s without damage; shared "..C.FocusResearch145.RecoveryRecipientSeconds.."s recipient recovery"end
 if e.Mode=="Ward"or e.Mode=="Foundation"or e.Mode=="RepairWard"or e.Mode=="RecruitWard"or e.Mode=="SelfWard"then
  timing[#timing+1]=string.format("allowance %g%% max HP; at most %g%% of one hit",100*(e.Fraction or C.FocusResearch145.WardFraction),100*C.FocusResearch145.WardAbsorbFraction)
  timing[#timing+1]="shared "..math.max(C.FocusResearch145.WardRecovery,e.Cooldown or 0).."s recipient recovery"
 end
 if e.Mode=="Frost"or e.Mode=="FrostCloud"or e.Mode=="Charge"or e.Mode=="Quake"then timing[#timing+1]=string.format("%g%% movement slow; %gs frost resistance",100*(1-C.FocusResearch145.SlowMultiplier),C.FocusResearch145.SlowImmunity)end
 if e.Duration and(e.Mode=="Ward"or e.Mode=="Foundation"or e.Mode=="RepairWard"or e.Mode=="RecruitWard"or e.Mode=="SelfWard")then timing[#timing+1]=e.Duration.."s ward duration"end
 if #timing==0 then timing[1]=e.Mode=="InvestmentRefund"and"Returns principal only; cancelled contracts earn no profit."or"Triggered capability."end
 local targetRule=e.BuildingOnly and(e.Mode=="Sabotage"or f.Kinds and f.Kinds[1]=="Thief")and" Farms only."or e.BuildingOnly and" Buildings only."or e.AirOnly and" Aircraft only."or e.MountedOnly and" Triggers on cavalry only."or e.GroundOrBuilding and" Ground troops and buildings."or e.SameLayer and" Secondary targets stay on the same movement layer."or e.Trigger=="Hit"and(e.Mode=="Fire"or e.Mode=="Bleed"or e.Mode=="Frost")and" Ground troops only."or""
 local guardRule=e.RangedOnly and" Direct ranged hits only."or e.SiegeOnly and" Direct siege hits only."or""
 local hornRule=e.HornOnly and" Requires the active mobile horn; unavailable while garrisoned."or""
 local counter=e.Mode=="Fire"and e.BuildingOnly and"Screen against the raider or siege engine. Fire expires; repair must wait until damage stops."or e.GroundOrBuilding and"Spread troops, protect buildings with anti-air and cleanse affected troops."or counters[e.Mode]or"Commit to the role and preserve its practical counters."
 return(text[e.Mode]or r.Description)..targetRule..guardRule..hornRule,table.concat(timing," · "),counter
end
function F.decode(model)
 local raw=model:GetAttribute("RTS_ResearchLoadout147");if type(raw)~="string"or #raw>8192 then return{}end
 local ok,rows=pcall(H.JSONDecode,H,raw);if not ok or type(rows)~="table"then return{}end
 local function number(v)if type(v)~="number"or v~=v or math.abs(v)==math.huge then return 0 end;return math.max(0,v)end
 local out={};for i,row in ipairs(rows)do if i>16 then break end;if type(row)=="table"and type(row[1])=="string"and#row[1]<=64 then out[#out+1]={row[1],number(row[2]),math.min(50,math.floor(number(row[3]))),row[4]==1 and 1 or 0,math.min(4,math.floor(number(row[5])))}end end;return out
end
function F.selection(C,model,now)
 local lines,brief={},nil
 for i,row in ipairs(F.decode(model))do if i>16 then break end
  local id=row[1];local r=type(id)=="string"and C.Upgrades[id];local e=r and r.Focus145 and r.Focus145.Effect
  if r then
   local remaining=math.max(0,math.ceil((tonumber(row[2])or 0)-now))
   local status=row[5]==1 and"Build to activate"or row[5]==2 and"Repair to activate"or row[5]==3 and"Sound mobile horn"or row[5]==4 and"Recover outside combat"
    or remaining>0 and(remaining.."s recovery")or row[4]==1 and"Move to charge"or(tonumber(row[3])or 0)>1 and(row[3].." hits to charge")or"Ready"
   if not e and r.Focus145 and r.Focus145.Capability=="Crossbow142"then status="Active ammunition";brief=brief or(id=="WarArrows"and"FIRE BOLTS"or"PIERCING BOLTS")end
   lines[#lines+1]=r.DisplayName.." — "..status
   if not brief and r.Forge and r.Forge.Choice then brief=require(script.Parent.RTSForge36).Choices[r.Forge.Choice].Name:upper()end
   if not brief and e and e.Trigger=="Hit"then brief=(names[e.Mode]or"TECHNIQUE").." "..(remaining>0 and(remaining.."s")or row[4]==1 and"MOVE"or(tonumber(row[3])or 0)>1 and(row[3].." HITS")or"READY")end
  end
 end
 return brief,#lines>0 and("ACTIVE RESEARCH\n"..table.concat(lines,"\n"))or""
end
function F.status(model,now,maximum)
 local out={}
 if(model:GetAttribute("RTS_SabotagedUntil145")or 0)>now then out[#out+1]="HARVEST STOPPED"end
 for _,entry in ipairs({{"RTS_BurningUntil142","BURNING"},{"RTS_PoisonUntil147","POISONED"},{"RTS_BleedUntil147","BLEEDING"},{"RTS_FocusFrostUntil145","FROST"},{"RTS_FocusWardUntil145","WARDED"}})do if(model:GetAttribute(entry[1])or 0)>now then out[#out+1]=entry[2]end end
 if maximum and#out>maximum then local extra=#out-maximum;while#out>maximum do table.remove(out)end;return table.concat(out," · ").." +"..extra end
 return table.concat(out," · ")
end
return F
