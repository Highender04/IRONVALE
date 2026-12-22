-- Shared lobby/match format identity. Gameplay sizes still come from Constants.Match.Modes.
-- Swiftplay modes (Swift1v1, Swift2v2, SwiftFFA) reuse the normal battlefields with faster
-- economy and training (Constants.Match.Swiftplay). FFA is six single-player teams on FFA or 3v3 maps.
local Modes={}
local solo={Singleplayer="1v1",Singleplayer2v2="2v2",Singleplayer3v3="3v3"}
local swift={Swift1v1="1v1",Swift2v2="2v2",SwiftFFA="FFA"}
-- Co-op: a party of exactly two on one team against two bots.
local coop={Coop2v2="2v2"}
local valid={["1v1"]=true,["2v2"]=true,["3v3"]=true,FFA=true}
-- Authored map layouts. FFA plays its own maps (e.g. Sixfold Crown) and also seats one player
-- per castle of any 3v3 map.
local mapModes={FFA="3v3"}
local layoutModes={FFA={"FFA","3v3"}}
Modes.Formats={"1v1","2v2","3v3"}
Modes.SwiftFormats={"Swift1v1","Swift2v2","SwiftFFA"}
function Modes.battlefield(mode)
 if typeof(mode)~="string"then return nil end
 return solo[mode]or swift[mode]or coop[mode]or(valid[mode]and mode or nil)
end
function Modes.isSolo(mode)return typeof(mode)=="string"and solo[mode]~=nil end
function Modes.isCoop(mode)return typeof(mode)=="string"and coop[mode]~=nil end
-- Bots fill the empty seats (solo and co-op); bot matches pay Singleplayer rewards.
function Modes.hasBots(mode)return Modes.isSolo(mode)or Modes.isCoop(mode)end
function Modes.isSwift(mode)return typeof(mode)=="string"and swift[mode]~=nil end
-- Sudden death and time limit for a match; nil when a story chapter, siege or the sandbox sets its own goal.
function Modes.clock(constants,mode,campaign)
 if campaign then return nil end
 return Modes.isSwift(mode)and constants.Match.Swiftplay or constants.Match.Standard
end
-- Who wins on time: most castles standing, then the healthiest castles, then the most valuable army and town.
-- teams[id]={Castles,Share,Value}; nil on an exact tie.
function Modes.leader(teams)
 local best,tie=nil,false
 for id,t in teams do
  local b=best and teams[best]
  local d=not b and 1 or t.Castles-b.Castles
  if d==0 and math.abs(t.Share-b.Share)>1e-6 then d=t.Share-b.Share end
  if d==0 then d=t.Value-b.Value end
  if d>0 then best,tie=id,false elseif d==0 then tie=true end
 end
 return not tie and best or nil
end
function Modes.isFreeForAll(mode)return Modes.battlefield(mode)=="FFA"end
function Modes.mapMode(mode)
 local format=Modes.battlefield(mode)
 return format and(mapModes[format]or format)or nil
end
-- Every authored RTS_GameMode a match of this mode may be played on.
function Modes.mapModes(mode)
 local format=Modes.battlefield(mode)
 if not format then return {}end
 return layoutModes[format]or{format}
end
function Modes.soloMode(format)
 if format=="1v1"then return "Singleplayer"end
 if format=="2v2"or format=="3v3"then return "Singleplayer"..format end
 return nil
end
-- Humans per team. Free-for-all teams hold one player each.
function Modes.teamSize(mode)
 local format=Modes.battlefield(mode)
 if format=="FFA"then return 1 end
 return format and tonumber(format:sub(1,1))or nil
end
function Modes.requiredHumans(constants,mode)
 if Modes.isSolo(mode)then return 1 end
 if Modes.isCoop(mode)then return 2 end
 local format=Modes.battlefield(mode);local def=format and constants.Match.Modes[format]
 return def and def.RequiredPlayers or nil
end
-- Short card label: "1v1", "2v2", "FFA".
function Modes.short(mode)
 local format=Modes.battlefield(mode)
 return format or"Battle"
end
function Modes.label(mode)
 local format=Modes.battlefield(mode)
 if Modes.isSwift(mode)then return "Swiftplay · "..(format=="FFA"and"Free-for-all"or format)end
 if format=="FFA"then return "Free-for-all"end
 if Modes.isCoop(mode)then return format.." vs AI · co-op"end
 return Modes.isSolo(mode)and("Singleplayer · "..format)or format or"Battle"
end
function Modes.test()
 local C={Match={Modes={["2v2"]={RequiredPlayers=4}}}}
 assert(Modes.battlefield("Coop2v2")=="2v2"and Modes.isCoop("Coop2v2")and not Modes.isSolo("Coop2v2"))
 assert(Modes.hasBots("Coop2v2")and Modes.hasBots("Singleplayer")and not Modes.hasBots("2v2")and not Modes.hasBots("Swift1v1"))
 assert(Modes.requiredHumans(C,"Coop2v2")==2 and Modes.requiredHumans(C,"2v2")==4 and Modes.teamSize("Coop2v2")==2)
 assert(Modes.label("Coop2v2")=="2v2 vs AI · co-op"and Modes.label("2v2")=="2v2")
 local M={Match={Swiftplay={TimeLimitMinutes=15},Standard={TimeLimitMinutes=40}}}
 assert(Modes.clock(M,"Swift1v1").TimeLimitMinutes==15 and Modes.clock(M,"1v1").TimeLimitMinutes==40 and Modes.clock(M,"Singleplayer","Ch1")==nil)
 local function t(c,s,v)return {Castles=c,Share=s,Value=v}end
 assert(Modes.leader({t(1,1,50),t(2,.2,10)})==2 and Modes.leader({t(1,.9,10),t(1,.8,99)})==1)
 assert(Modes.leader({t(1,1,50),t(1,1,80)})==2 and Modes.leader({t(1,1,50),t(1,1,50)})==nil and Modes.leader({t(1,1,5),t(1,1,5),t(1,1,9)})==3)
 return "RTSMatchModes86: 7/7 checks passed"
end
return Modes
