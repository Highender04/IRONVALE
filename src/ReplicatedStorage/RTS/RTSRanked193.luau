-- Pass 193: ranked ratings for the human multiplayer formats (1v1, 2v2, 3v3). Elo per format: everyone starts at
-- 1000; a match moves each player by K x (result - expected), where expected compares the two teams' average
-- ratings. Swiftplay, FFA, bot and story matches are not ranked. Shared by the server (scoring) and the client (tiers).
local R={}
R.Formats={"1v1","2v2","3v3"}
R.Start=1000
R.K=32;R.KNew=48;R.NewGames=10 -- the first ten games of a format move faster so new players find their level
R.Tiers={ -- {name, minimum rating, colour}
 {"Bronze",0,Color3.fromRGB(196,128,82)},{"Silver",1100,Color3.fromRGB(196,204,214)},{"Gold",1250,Color3.fromRGB(240,196,84)},
 {"Platinum",1400,Color3.fromRGB(120,214,208)},{"Diamond",1550,Color3.fromRGB(128,168,255)},{"Champion",1700,Color3.fromRGB(232,104,104)},
}
local ranked={["1v1"]=true,["2v2"]=true,["3v3"]=true}
function R.isRanked(mode)return typeof(mode)=="string"and ranked[mode]==true end
function R.tier(rating)
 local t=R.Tiers[1]
 for _,row in R.Tiers do if rating>=row[2]then t=row end end
 return t[1],t[3]
end
-- profile data: {[format]={R=rating,W=wins,L=losses}}; unknown formats and bad numbers are dropped
function R.normalize(raw)
 local out={}
 if typeof(raw)~="table"then return out end
 for _,f in R.Formats do
  local v=raw[f]
  if typeof(v)=="table"and typeof(v.R)=="number"and v.R==v.R then
   out[f]={R=math.clamp(math.floor(v.R+.5),0,5000),W=math.max(0,math.floor(tonumber(v.W)or 0)),L=math.max(0,math.floor(tonumber(v.L)or 0))}
  end
 end
 return out
end
function R.entry(data,format)return data and data[format]or{R=R.Start,W=0,L=0}end
function R.expected(mine,theirs)return 1/(1+10^((theirs-mine)/400))end
-- teams: {[teamId]=average rating}; returns the new rating for one player of team `team`
function R.delta(rating,games,teamAvg,otherAvg,won)
 local k=games<R.NewGames and R.KNew or R.K
 local d=math.floor(k*((won and 1 or 0)-R.expected(teamAvg,otherAvg))+.5)
 if won and d<1 then d=1 elseif not won and d>-1 then d=-1 end -- a result always moves you
 return math.max(0,rating+d)-rating
end
function R.label(entry)
 local name=R.tier(entry.R)
 return string.format("%s · %d",name,entry.R)
end
function R.test()
 assert(R.isRanked("2v2")and not R.isRanked("Swift1v1")and not R.isRanked("Singleplayer")and not R.isRanked("FFA"))
 assert(R.tier(0)=="Bronze"and R.tier(1100)=="Silver"and R.tier(1399)=="Gold"and R.tier(1800)=="Champion")
 assert(R.delta(1000,20,1000,1000,true)==16 and R.delta(1000,20,1000,1000,false)==-16)
 assert(R.delta(1000,0,1000,1000,true)==24) -- new players move faster
 assert(R.delta(1600,20,1600,1000,true)==1 and R.delta(1000,20,1000,1600,false)==-1) -- heavy favourite still moves
 assert(R.delta(5,20,1000,1000,false)==-5) -- never below zero
 local n=R.normalize({["1v1"]={R=1234.6,W=3,L=-2},["9v9"]={R=1},["2v2"]={R=0/0}})
 assert(n["1v1"].R==1235 and n["1v1"].L==0 and n["9v9"]==nil and n["2v2"]==nil)
 return "RTSRanked193: 6/6 checks passed"
end
return R
