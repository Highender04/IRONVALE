-- Existing opening guide: derive one next action from the player's live, public state.
local Guide={}
local Http=game:GetService("HttpService")
local C=require(script.Parent.Constants)
local OpeningGround=require(script.Parent.RTSOpeningGround160)
local progress=setmetatable({},{__mode="k"})
Guide.AssaultArmy=8
function Guide.isCombat(kind)
 local d=C.Units[kind]
 return d~=nil and d.CanAttackUnits==true and(d.AttackDamage or 0)>0 and not d.Companion and d.CombatClass~="Support"and kind~="King"and kind~="Commander"
end
function Guide.collect(player)
 local at=game.ReplicatedStorage.RTS:GetAttribute("RTS_MatchStartedAt")
 local s={Units={},Buildings={},Sites={},Queued={},Army=0,QueuedArmy=0,PerkReviewed=at~=nil and player:GetAttribute("RTS_PerkReviewedMatch")==at}
 local units=workspace:FindFirstChild("RTSUnits")
 for _,u in units and units:GetChildren()or{}do
  if u:GetAttribute("RTS_OwnerUserId")==player.UserId and(u:GetAttribute("RTS_Health")or 0)>0 then
   local kind=u:GetAttribute("RTS_UnitType")
   if kind then s.Units[kind]=(s.Units[kind]or 0)+1
    if Guide.isCombat(kind)then s.Army+=1 end
   end
  end
 end
 local function producer(o)
  if o:GetAttribute("RTS_OwnerUserId")~=player.UserId then return end
  local raw=o:GetAttribute("RTS_QueueTypes")
  if typeof(raw)=="string"then local ok,list=pcall(Http.JSONDecode,Http,raw)
   if ok and typeof(list)=="table"then for _,kind in list do
    s.Queued[kind]=(s.Queued[kind]or 0)+1
    if Guide.isCombat(kind)then s.QueuedArmy+=1 end
   end end
  end
  local training=o:GetAttribute("RTS_TrainingType")
  if Guide.isCombat(training) and o:GetAttribute("RTS_ProductionStatus")=="Exit blocked" then s.ArmyExitBlocked=true end
  if training=="Builder"then s.BuilderProgress=o:GetAttribute("RTS_TrainingProgress")or 0;s.BuilderStatus=o:GetAttribute("RTS_ProductionStatus")end
 end
 local buildings=workspace:FindFirstChild("RTSBuildings")
 for _,b in buildings and buildings:GetChildren()or{}do
  if b:GetAttribute("RTS_OwnerUserId")==player.UserId and(b:GetAttribute("RTS_Health")or 0)>0 then
   local kind=b:GetAttribute("RTS_BuildingType")
   if kind then
    if b:GetAttribute("RTS_UnderConstruction")then
     local progress=b:GetAttribute("RTS_ConstructionProgress")or 0
     if not s.Sites[kind]or progress>s.Sites[kind].Progress then s.Sites[kind]={Progress=progress,Status=b:GetAttribute("RTS_ConstructionStatus")}end
    else s.Buildings[kind]=(s.Buildings[kind]or 0)+1 end
   end
   producer(b)
  end
 end
 local map=workspace:FindFirstChild("RTSMap")
 s.Guided=player:GetAttribute("RTS_GuidedOpening149")==true
 s.FightFirst=s.Guided and game.ReplicatedStorage.RTS:GetAttribute("RTS_FightFirst")==true
 s.HasRiver=map and(map:GetAttribute("RTS_WaterCount")or 0)>0 or false
 local static=map and map:FindFirstChild("Static")
 for _,o in static and static:GetChildren()or(map and map:GetChildren()or{})do if o:GetAttribute("RTS_BuildingType")=="Castle"and o:IsA("Model")then producer(o)end end
 local record=progress[player]
 if not record or record.Epoch~=at then record={Epoch=at,Positions=setmetatable({},{__mode="k"})};progress[player]=record end
 local pass = s.Guided and OpeningGround.field(map)
 for _, u in units and units:GetChildren() or {} do
  local kind = u:GetAttribute("RTS_UnitType")
  if not Guide.isCombat(kind) or (u:GetAttribute("RTS_Health") or 0)<=0 then continue end
  if u:GetAttribute("RTS_OwnerUserId")==player.UserId then
   if pass and (u:GetPivot().Position-pass.Position).Magnitude<=24 then record.AtPass=true;record.Moved=true end
  elseif s.Guided and u:GetAttribute("RTS_TeamId")~=player:GetAttribute("RTS_TeamId") then
   local def = C.Units[kind]
   if def.CombatClass=="Cavalry" or def.CombatClass=="RangedCavalry" then s.VisibleCavalry=true end
  end
 end
 record.Builder=record.Builder or(s.Units.Builder or 0)>0
 record.Farm=record.Farm or(s.Buildings.Farm or 0)>0
 record.Expanded=record.Expanded or (s.Buildings.Farm or 0)>=2 or not s.Guided and s.Army>=2
 if s.Guided and player:GetAttribute("RTS_GuideFight149")==at then record.Fought=true end
 record.Army=math.max(record.Army or 0,s.Army)
 record.Recruited=record.Recruited or s.Army>0
 -- pass 232: ready to storm at 8 troops; a beaten assault (under 3 left) goes back to recruiting
 record.Ready=s.Army>=(record.Ready and 3 or Guide.AssaultArmy)
 for _,u in units and units:GetChildren()or{}do if u:GetAttribute("RTS_OwnerUserId")==player.UserId and Guide.isCombat(u:GetAttribute("RTS_UnitType"))then
  local current=u:GetPivot().Position;local before=record.Positions[u];record.Positions[u]=current
  if u:GetAttribute("RTS_MoveReceipt101")and(u:GetAttribute("RTS_MoveStartedAt101")or 0)>=(at or math.huge)and before and(current-before).Magnitude>.8 then record.Moved=true end
  local impact=u:GetAttribute("RTS_ActionImpactAt")or 0
  if not s.Guided and impact>=(at or math.huge)and impact>0 and workspace:GetServerTimeNow()>=impact then record.Fought=true end
 end end
 s.Progress=record
 return s
end
function Guide.evaluate(s,C)
 local done=s.Progress or{}
 -- pass 231: fight first moves the two battle lessons (4, 5) ahead of Builder, Farm and recruiting (1-3)
 local function step(index,text,action,button)
  if s.FightFirst and index<=5 then index=index>=4 and index-3 or index+2 end
  return {Step=index,Total=8,Text=index.."/8  "..text,Action=action,Button=button or"Show"}end
 local function build(kind,index,text)
  local site=s.Sites[kind]
  if site then
   local status=site.Status
   local caption=status=="Waiting for Builder" and "Waiting for a nearby Builder."
    or status=="Builder approaching" and "Builder on the way."
    or status=="Queued for Builder" and "Waiting for the Builder’s current job."
    or (status=="Clear site" or status=="Clear the site") and "Site blocked. Move troops off the plot."
    or ("Building: "..math.floor(site.Progress*100).."%.")
   return step(index,C.Buildings[kind].DisplayName.." · "..caption,"Guide:Site:"..kind,"Site")
  end
  return step(index,text,"Guide:Build:"..kind)
 end
 if not s.Guided and done.Moved and done.Fought and done.Farm and done.Recruited then
  return {Step=8,Total=8,Text="Opening complete. Protect income, expand and destroy every enemy Castle.",Button="Done",Complete=true}
 end
 if s.FightFirst and not done.Fought and s.Army>0 then
  if not done.Moved and not done.AtPass then return step(4,"Select your two Swordsmen and move them to the pass in the middle.","Guide:Pass","Pass")end
  return step(5,"Enemy scouts are coming. Attack-move into them at the pass.","Guide:Army","Attack")
 end
 if(s.Units.Builder or 0)==0 and not done.Farm then
  if(s.Queued.Builder or 0)>0 then return step(1,s.BuilderStatus=="Exit blocked"and"Builder ready: clear the Castle exit."or("Builder training: "..math.floor((s.BuilderProgress or 0)*100).."%."),"Guide:Train:Builder","Castle")end
  return step(1,"Train a Builder at your Castle ("..C.Units.Builder.GoldCost.."G).","Guide:Train:Builder","Castle")
 end
 if not done.Farm and(s.Buildings.Farm or 0)==0 then return build("Farm",2,"Build on an empty Farm plot: "..C.Buildings.Farm.GoldCost.."G, "..string.format("%g",C.Economy.FarmIncome*60).."/min base.")end
 local housing=s.Capacity and s.Capacity.Units
 if housing and housing.Current>=housing.Cap and(s.QueuedArmy or 0)==0 and s.Army<(s.Guided and Guide.AssaultArmy or 4)and not done.Ready then
  return build("House",s.Guided and done.Fought and 7 or 3,"Housing is full, including queues. A House adds "..C.Buildings.House.HousingBonus.." slots.")
 end
 if s.Army<1 and (s.Guided or not done.Recruited) then
  local replacing=s.Guided and (done.Recruited or done.Fought)
  if s.ArmyExitBlocked then
   return step(3,"Recruit ready. Move friendly troops away from the recruitment exit.","Guide:Train:Swordsman","Recruit")
  end
  if s.QueuedArmy>0 then
   return step(3,replacing and "Your replacement is training. Regroup near your Castle." or "Your troop is training.","Guide:Train:Swordsman","Recruit")
  end
  if replacing then
   return step(3,"Recruit a replacement and regroup near your Castle.","Guide:Train:Swordsman","Recruit")
  end
  return step(3,"Recruit a Swordsman at your Castle.","Guide:Train:Swordsman","Recruit")
 end
 if s.Guided then
  -- Tutorial (first 5 minutes): build, economy, train, move, fight, then a bigger army and the enemy Castle (pass 232).
  if not done.Fought and not done.Moved and not done.AtPass then
   return step(4,"Select your Swordsman and move it to the pass in the middle.","Guide:Pass","Pass")
  end
  if s.VisibleCavalry and not done.Fought then
   return step(5,"Enemy cavalry is visible. Recruit Spearmen and keep them in front of ranged troops.","Guide:Train:Spearman","Recruit")
  end
  if not done.Fought then
   return step(5,"Enemy scouts are coming. Attack-move into them at the pass.","Guide:Army","Attack")
  end
  if not done.Ready then
   if not done.Expanded and (s.Units.Builder or 0)>0 then
    return build("Farm",6,"More gold, bigger army. Build a second Farm ("..C.Buildings.Farm.GoldCost.."G).")
   end
   return step(7,"Build an army at your Castle: "..s.Army.." of "..Guide.AssaultArmy.." troops"..((s.QueuedArmy or 0)>0 and" ("..s.QueuedArmy.." training)."or"."),"Guide:Train:Swordsman","Recruit")
  end
  return step(8,"Your army is ready. Press Attack and destroy the enemy Castle!","Guide:Assault","Attack!")
 end
 if not done.Expanded and(s.Buildings.Farm or 0)<2 and s.Army+(s.QueuedArmy or 0)<2 then
  return step(4,"Expand with another Farm, or recruit a second soldier for early pressure.","Guide:Train:Swordsman","Recruit")
 end
 if math.max(done.Army or 0,s.Army)<4 then
  return step(5,s.Army+s.QueuedArmy>=4 and("Troops training: "..s.Army.."/4 ready.")or("Prepare a small force ("..s.Army.."/4). Spears answer cavalry; protect ranged troops."),"Guide:Train:Swordsman","Recruit")
 end
 if not s.PerkReviewed then
  return step(6,"Your lobby covenant is locked. Review its strengths and which benefits need your King.","Guide:Perks","Covenant")
 end
 if not done.Moved then return step(7,"Select troops and move or attack-move. Shift queues waypoints; Stop cancels orders.","Guide:Army","Army")end
 return step(8,"Attack-move toward visible enemies. Keep supports protected. Destroy every enemy Castle.","Guide:Army","Army")
end
-- Self-check of the tutorial path (guided match): each lesson follows the previous one.
function Guide.test()
 local function at(over)
  local s={Units={Builder=1},Buildings={Farm=1},Sites={},Queued={},Army=1,QueuedArmy=0,Guided=true,Gold=0,Progress={Farm=true,Recruited=true}}
  for k,v in over do if k=="Progress"then for a,b in v do s.Progress[a]=b end else s[k]=v end end
  return Guide.evaluate(s,C)
 end
 assert(at({}).Action=="Guide:Pass")
 assert(at({Progress={Moved=true}}).Step==5)
 assert(at({Progress={Moved=true,Fought=true}}).Action=="Guide:Build:Farm"and at({Progress={Moved=true,Fought=true}}).Step==6)
 assert(at({Units={},Progress={Moved=true,Fought=true}}).Step==7)
 assert(at({Army=5,Progress={Moved=true,Fought=true,Expanded=true}}).Action=="Guide:Train:Swordsman")
 assert(at({Army=8,Progress={Moved=true,Fought=true,Expanded=true,Ready=true}}).Action=="Guide:Assault")
 assert(at({Army=7,Capacity={Units={Current=10,Cap=10}},Progress={Moved=true,Fought=true,Expanded=true}}).Action=="Guide:Build:House")
 local fresh={FightFirst=true,Units={Swordsman=2},Buildings={},Army=2,Progress={Farm=false}}
 local function first(progress)fresh.Progress={Farm=false};for k,v in progress do fresh.Progress[k]=v end;return at(fresh)end
 assert(first({}).Step==1 and first({}).Action=="Guide:Pass"and first({Moved=true}).Step==2)
 assert(first({Moved=true,Fought=true}).Step==3 and first({Moved=true,Fought=true}).Action=="Guide:Train:Builder")
 fresh.Units={Builder=1};assert(first({Moved=true,Fought=true}).Step==4)
 return "RTSOpeningGuide: 10/10 checks passed"
end
return Guide
