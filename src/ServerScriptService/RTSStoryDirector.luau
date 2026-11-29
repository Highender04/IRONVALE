-- Pass 212: when characters speak during a story battle. Pure logic: the server passes a snapshot of every Castle
-- each tick and gets back the events that just happened (each fires once per battle):
--  EnemyHalf: an enemy Castle drops below half health      EnemyDown: an enemy Castle falls while others still stand
--  AllyHurt: an allied bot's Castle drops below 60% (Who = that ally's character)   CastleLow: yours drops below 45%
-- castles = {{Side="Mine"|"Ally"|"Enemy", Share=health 0..1, Alive=bool, Who=cast id?}}
local D={}
function D.new()return{Fired={},EnemiesAlive=nil}end
function D.events(state,castles)
 local out={}
 local function fire(key,who)if not state.Fired[key]then state.Fired[key]=true;out[#out+1]={Key=key,Who=who}end end
 local enemiesAlive=0
 for _,c in castles do
  if c.Side=="Enemy"then
   if c.Alive then enemiesAlive+=1 end
   if c.Alive and c.Share<.5 then fire("EnemyHalf",c.Who)end
  elseif c.Side=="Ally"and c.Alive and c.Share<.6 then fire("AllyHurt",c.Who)
  elseif c.Side=="Mine"and c.Alive and c.Share<.45 then fire("CastleLow")end
 end
 if state.EnemiesAlive and enemiesAlive<state.EnemiesAlive and enemiesAlive>0 then fire("EnemyDown")end
 state.EnemiesAlive=enemiesAlive
 return out
end
function D.test()
 local s=D.new()
 local function keys(list)local t={};for _,e in list do t[#t+1]=e.Key..(e.Who and(":"..e.Who)or"")end;return table.concat(t,",")end
 assert(keys(D.events(s,{{Side="Mine",Share=1,Alive=true},{Side="Ally",Share=1,Alive=true,Who="Aldric"},{Side="Enemy",Share=1,Alive=true},{Side="Enemy",Share=1,Alive=true}}))=="")
 assert(keys(D.events(s,{{Side="Mine",Share=.4,Alive=true},{Side="Ally",Share=.5,Alive=true,Who="Aldric"},{Side="Enemy",Share=.3,Alive=true,Who="Hollis"},{Side="Enemy",Share=1,Alive=true}}))=="CastleLow,AllyHurt:Aldric,EnemyHalf:Hollis")
 assert(keys(D.events(s,{{Side="Mine",Share=.3,Alive=true},{Side="Enemy",Share=0,Alive=false},{Side="Enemy",Share=.2,Alive=true}}))=="EnemyDown") -- each event once
 local last=D.new();D.events(last,{{Side="Enemy",Share=1,Alive=true}})
 assert(keys(D.events(last,{{Side="Enemy",Share=0,Alive=false}}))=="") -- the last Castle falling is the victory, not EnemyDown
 return "RTSStoryDirector: 4/4 checks passed"
end
return D
