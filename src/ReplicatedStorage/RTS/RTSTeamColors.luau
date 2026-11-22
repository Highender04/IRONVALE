-- Team colours for up to six teams. Team 1 = blue, team 2 = red (each art module keeps its own
-- shades for these). Free-for-all teams 3-6 reuse the blue shade's saturation and brightness with
-- their own hue, so every model family stays consistent.
local T={}
T.Names={"Blue","Red","Green","Gold","Purple","Teal"}
T.Hues={nil,nil,.33,.12,.78,.48}
T.BrickColors={"Bright blue","Bright red","Bright green","Bright yellow","Royal purple","Teal"}
T.MaxTeams=6
function T.valid(team)return typeof(team)=="number"and team>=1 and team<=T.MaxTeams and team%1==0 end
-- blue/red are the module's own team-1/team-2 colours.
function T.pick(team,blue,red)
 if team==2 then return red end
 local hue=T.Hues[team]
 if not hue then return blue end
 local _,s,v=blue:ToHSV()
 return Color3.fromHSV(hue,math.max(s,.35),v)
end
function T.name(team)return T.Names[team]or"Neutral"end
function T.brickColor(team)return BrickColor.new(T.BrickColors[team]or"Medium stone grey")end
return T
