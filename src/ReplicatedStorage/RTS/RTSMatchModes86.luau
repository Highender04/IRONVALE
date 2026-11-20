-- Shared lobby/match format identity. Gameplay sizes still come from Constants.Match.Modes.
local Modes={}
local solo={Singleplayer="1v1",Singleplayer2v2="2v2",Singleplayer3v3="3v3"}
local valid={["1v1"]=true,["2v2"]=true,["3v3"]=true}
Modes.Formats={"1v1","2v2","3v3"}
function Modes.battlefield(mode)
 if typeof(mode)~="string"then return nil end
 return solo[mode]or(valid[mode]and mode or nil)
end
function Modes.isSolo(mode)return typeof(mode)=="string"and solo[mode]~=nil end
function Modes.soloMode(format)
 if format=="1v1"then return "Singleplayer"end
 if format=="2v2"or format=="3v3"then return "Singleplayer"..format end
 return nil
end
function Modes.teamSize(mode)
 local format=Modes.battlefield(mode)
 return format and tonumber(format:sub(1,1))or nil
end
function Modes.requiredHumans(constants,mode)
 if Modes.isSolo(mode)then return 1 end
 local format=Modes.battlefield(mode);local def=format and constants.Match.Modes[format]
 return def and def.RequiredPlayers or nil
end
function Modes.label(mode)
 local format=Modes.battlefield(mode)
 return Modes.isSolo(mode)and("Singleplayer · "..format)or format or"Battle"
end
return Modes
