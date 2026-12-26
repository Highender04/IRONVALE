-- Existing opening guide: derive one next action from the player's live, public state.
local Guide={}
local Http=game:GetService("HttpService")
local C=require(script.Parent.Constants)
local OpeningGround=require(script.Parent.RTSOpeningGround160)
local progress=setmetatable({},{__mode="k"})
Guide.AssaultArmy=8
Guide.Total=6
Guide.Rewards={20,30,30,60} -- match gold for steps 1-4 of the guided match; paid by the server (V9.runTutorial)
function Guide.isCombat(kind)
 local d=C.Units[kind]
 return d~=nil and d.CanAttackUnits==true and(d.AttackDamage or 0)>0 and not d.Companion and d.CombatClass~="Support"and kind~="King"and kind~="Commander"
end
function Guide.collect(player)
 local at=game.ReplicatedStorage.RTS:GetAttribute("RTS_MatchStartedAt")
 local s={Units={},Buildings={},Sites={},Queued={},Army=0,QueuedArmy=0}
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
   if kind=="Blacksmith"and b:GetAttribute("RTS_Researching")then s.Forging=b:GetAttribute("RTS_ResearchProgress")or 0 end
  end
 end
 local map=workspace:FindFirstChild("RTSMap")
 s.Guided=player:GetAttribute("RTS_GuidedOpening149")==true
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
  end
 end
 record.Farm=record.Farm or(s.Buildings.Farm or 0)>0
 record.Expanded=record.Expanded or (s.Buildings.Farm or 0)>=2
 if s.Guided and player:GetAttribute("RTS_GuideFight149")==at then record.Fought=true end
 if s.Guided and at and player:GetAttribute("RTS_GuideBeaten36")==at then record.Beaten=true end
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
-- Pass 236: six steps. Beat the raiders, two Farms, Blacksmith, better blades, an army, then the enemy Castle.
function Guide.evaluate(s,C)
 local done=s.Progress or{}
 local function step(index,title,text,action,model,button)
  return {Step=index,Total=Guide.Total,Title=title,Text=text,Action=action,Model=model,Button=button or"Show me",Reward=s.Guided and Guide.Rewards[index]or nil}end
 -- Every building needs a Builder first, so a lost one is replaced inside the same step.
 local function build(kind,index,title,text,model)
  local site=s.Sites[kind]
  if site then
   local status=site.Status
   local caption=status=="Waiting for Builder"and"Waiting for a nearby Builder."
    or status=="Builder approaching"and"Your Builder is on the way."
    or status=="Queued for Builder"and"Your Builder finishes another job first."
    or(status=="Clear site"or status=="Clear the site")and"Something is in the way. Move your troops off the plot."
    or"Building: "..math.floor(site.Progress*100).."%"
   return step(index,title,caption,"Guide:Site:"..kind,model)
  end
  if(s.Units.Builder or 0)==0 then
   if(s.Queued.Builder or 0)>0 then return step(index,title,s.BuilderStatus=="Exit blocked"and"Your Builder is ready. Clear the Castle exit."or"Your Builder is training: "..math.floor((s.BuilderProgress or 0)*100).."%","Guide:Train:Builder","hammer")end
   return step(index,title,"You need a Builder first. Train one at your Castle for "..C.Units.Builder.GoldCost.." gold.","Guide:Train:Builder","hammer")
  end
  return step(index,title,text,"Guide:Build:"..kind,model)
 end
 local function recruit(index,title,text)
  local housing=s.Capacity and s.Capacity.Units
  if s.ArmyExitBlocked then text="A new troop is ready. Move your troops away from the exit."
  elseif housing and housing.Current>=housing.Cap and s.QueuedArmy==0 then
   return build("House",index,title,"No room for more troops. Build a House for "..C.Buildings.House.HousingBonus.." more.","hammer")
  end
  return step(index,title,text,"Guide:Train:Swordsman","helmet","Recruit")
 end
 if not s.Guided and done.Moved and done.Fought and done.Farm and done.Recruited then
  return {Step=Guide.Total,Total=Guide.Total,Title="You are ready",Text="Protect your Farms, grow and destroy every enemy Castle.",Model="castle",Button="Done",Complete=true}
 end
 if s.Guided and not done.Beaten then
  if s.Army<1 then return recruit(1,"Beat the raiders",s.QueuedArmy>0 and"Your troop is training."or"Raiders are coming. Recruit a Swordsman at your Castle.")end
  return step(1,"Beat the raiders",done.Fought and"Fight! Your troops strike on their own."or done.AtPass and"Good. Hold here, the raiders are almost at the pass."or"Raiders are coming! Press Defend to send your troops to the pass.","Guide:Defend","helmet","Defend")
 elseif not s.Guided and not done.Recruited then
  return recruit(1,"Get your first troop",s.QueuedArmy>0 and"Your troop is training."or"Recruit a Swordsman at your Castle.")
 end
 if s.Guided and done.Ready then return step(6,"Attack!","Your army is ready. Send everyone at the enemy Castle!","Guide:Assault","castle","Attack!")end
 if not done.Expanded then
  return build("Farm",2,"Build two Farms","Farms earn gold all battle. Built: "..(s.Buildings.Farm or 0).." of 2. A Farm costs "..C.Buildings.Farm.GoldCost.." gold.","wheat")
 end
 if not s.Forged then
  if(s.Buildings.Blacksmith or 0)==0 then
   return build("Blacksmith",3,"Build a Blacksmith","It makes your whole army stronger. It costs "..C.Buildings.Blacksmith.GoldCost.." gold.","anvil")
  end
  if s.Forging then return step(4,"Forge better blades","Your blades are in the fire: "..math.floor(s.Forging*100).."%","Guide:Research","blade2","Look")end
  return step(4,"Forge better blades","Open the forge and buy Blades. All your Swordsmen will hit harder.","Guide:Research","blade2","Open forge")
 end
 if s.Army<Guide.AssaultArmy then
  return recruit(5,"Recruit an army","Troops: "..s.Army.." of "..Guide.AssaultArmy..(s.QueuedArmy>0 and", "..s.QueuedArmy.." in training."or". Recruit more at your Castle."))
 end
 return step(6,"Attack!","Send your army at the enemy. Destroy every enemy Castle.","Guide:Army","castle","Attack!")
end
-- Self-check: the guided path in order, and what happens when a Builder, a roof or the army is missing.
function Guide.test()
 local s={Units={Swordsman=2,Builder=1},Buildings={},Sites={},Queued={},Army=2,QueuedArmy=0,Guided=true,Progress={}}
 local function is(index,action)local r=Guide.evaluate(s,C);assert(r.Step==index and r.Action==action and r.Title and r.Model,index.." "..tostring(r.Action))return r end
 assert(is(1,"Guide:Defend").Reward==20)
 s.Army=0;is(1,"Guide:Train:Swordsman");s.Army=2
 s.Progress.Beaten=true;is(2,"Guide:Build:Farm")
 s.Units.Builder=nil;is(2,"Guide:Train:Builder");s.Units.Builder=1
 s.Sites.Farm={Progress=.5};is(2,"Guide:Site:Farm");s.Sites={}
 s.Progress.Expanded=true;is(3,"Guide:Build:Blacksmith")
 s.Buildings.Blacksmith=1;is(4,"Guide:Research")
 s.Forged=true;assert(is(5,"Guide:Train:Swordsman").Reward==nil)
 s.Capacity={Units={Current=10,Cap=10}};is(5,"Guide:Build:House")
 s.Progress.Ready=true;is(6,"Guide:Assault")
 s.Guided=false;s.Progress={};s.Capacity=nil;assert(is(1,"Guide:Train:Swordsman").Reward==nil)
 s.Progress={Moved=true,Fought=true,Farm=true,Recruited=true};assert(Guide.evaluate(s,C).Complete)
 return "RTSOpeningGuide: 13/13 checks passed"
end
return Guide
