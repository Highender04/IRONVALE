-- Player-facing names for maps whose Studio template name is a file name ("Map by quinten200411").
-- The template names stay as they are: RTSCampaign, RTSOpeningGround160 and the naval map lists use them as keys.
-- The maker is credited in the map inspector instead of the title.
local N={}
N.Names={
 ["Map by quinten200411"]={Name="Tidewater Crossing",Author="quinten200411"},
 ["Volcano 1v1 By lightburt"]={Name="Volcano Pass",Author="lightburt"},
 ["Rocky Forest 2v2 by LightBurt"]={Name="Rocky Forest",Author="LightBurt"},
 ["saltwind coast"]={Name="Saltwind Coast"},
}
local function base(name)return(tostring(name or""):gsub("^Solo_",""))end
function N.display(name)
 local key=base(name)
 local entry=N.Names[key]
 return entry and entry.Name or(key:gsub("(%l)(%u)","%1 %2"))
end
function N.author(name)local entry=N.Names[base(name)];return entry and entry.Author end
function N.test()
 assert(N.display("Solo_Map by quinten200411")=="Tidewater Crossing"and N.author("Map by quinten200411")=="quinten200411")
 assert(N.display("SnowyValley")=="Snowy Valley"and N.display("Pine Highlands")=="Pine Highlands"and N.author("Pine Highlands")==nil)
 return "RTSMapNames216: 2/2 checks passed"
end
return N
