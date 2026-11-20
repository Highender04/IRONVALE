-- Server-only playtest controls. No profile currency, arbitrary code or unit-limit bypass.
local Players=game:GetService("Players")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local Config=require(script.Parent.RTSAdminConfig89)
local G={};local options
local ranks={Moderator=1,Admin=2,Owner=3}
local actions={AddMatchGold=true,SetMatchGold=true,HealArmy=true,HealCastle=true,RepairBase=true,StopArmy=true}
function G.rank(p)
 if typeof(p)~="Instance"or not p:IsA("Player")or p.Parent~=Players then return 0 end
 if game.CreatorType==Enum.CreatorType.User and p.UserId==game.CreatorId then return 3 end
 return ranks[Config.Admins[p.UserId]]or 0
end
function G.configure(o)options=o;RTS:SetAttribute("RTS_AdminAssisted131",false)end
function G.isAction(action)return actions[action]==true end
function G.amount(value,setting)
 return typeof(value)=="number"and value==value and value%1==0 and value>=(setting and 0 or 1)and value<=(setting and 1000000 or 10000)
end
function G.describe(p)
 local active=options and options.Active(p)==true
 return {Active=active==true,Gold=active and options.State(p).Gold or nil,Assisted=RTS:GetAttribute("RTS_AdminAssisted131")==true}
end
function G.execute(caller,action,target,value)
 local rank=G.rank(caller)
 if rank<2 or not actions[action]then return false,"Admin permission is required."end
 if G.rank(target)>=rank and target~=caller then return false,"Choose yourself or a player with a lower admin rank."end
 if typeof(target)~="Instance"or not target:IsA("Player")or target.Parent~=Players then return false,"Choose a connected player."end
 if not options or not options.Active(target)then return false,"This player is not in an active match."end
 local state=options.State(target)
 if not state or(state.PlayerSlot or 0)<=0 then return false,"This player has no battlefield."end
 if(action=="AddMatchGold"or action=="SetMatchGold")and not G.amount(value,action=="SetMatchGold")then return false,"Use whole gold amounts: add1–10000 or set0–1000000."end
 local targets={}
 local function collect(folder,castle)
  for _,m in folder:GetChildren()do
   if m:IsA("Model")and m:GetAttribute("RTS_OwnerUserId")==target.UserId and(m:GetAttribute("RTS_Health")or 0)>0
    and m:GetAttribute("RTS_UnderConstruction")~=true then
    if not castle or m:GetAttribute("RTS_BuildingType")=="Castle"then targets[#targets+1]=m end
   end
  end
 end
 if action=="HealArmy"or action=="StopArmy"then collect(options.Units)
 elseif action=="HealCastle"then collect(options.Castles,true)
 elseif action=="RepairBase"then collect(options.Buildings);collect(options.Castles,true)end
 if action~="AddMatchGold"and action~="SetMatchGold"and#targets==0 then return false,"No eligible living targets."end
 -- Entire round becomes a playtest; no match XP, wins, medals or contract progress
 -- can be earned after introducing assisted resources/health.
 RTS:SetAttribute("RTS_AdminAssisted131",true)
 if action=="AddMatchGold"then state.Gold=math.clamp(state.Gold+value,0,1000000)
 elseif action=="SetMatchGold"then state.Gold=value
 elseif action=="StopArmy"then for _,m in targets do options.Stop(m)end
 else for _,m in targets do m:SetAttribute("RTS_Health",m:GetAttribute("RTS_MaxHealth")or m:GetAttribute("RTS_Health"))end end
 options.Send()
 return true,(action=="AddMatchGold"or action=="SetMatchGold")and("Match gold: "..math.floor(state.Gold))or(#targets.." objects updated.")
end
return G
