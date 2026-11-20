-- KayKit's authored clips on native imported bones. Never issues gameplay actions.
local Motion={}
local C,V,A=CFrame.new,Vector3.new,CFrame.Angles
local R=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local cache={}
local function clip(family,name)
 local key=family.."/"..name
 if cache[key]then return cache[key]end
 local library=R:FindFirstChild("RTSArtistClipData97");local folder=library and library:FindFirstChild(family);local source=folder and folder:FindFirstChild(name)
 if not source then return end
 local ok,data=pcall(require,source);if ok then cache[key]=data;return data end
end
local function sample(data,name,t,scale)
 local list=data and data.Tracks[name];if not list then return CFrame.identity end
 local a,b=list[1],list[#list]
 if t<=a.T then b=a elseif t>=b.T then a=b else
  local low,high=1,#list
  while high-low>1 do local mid=math.floor((low+high)/2);if list[mid].T<=t then low=mid else high=mid end end
  a,b=list[low],list[high]
 end
 local value=a.CF:Lerp(b.CF,a==b and 0 or math.clamp((t-a.T)/math.max(.00001,b.T-a.T),0,1))
 return C(value.Position*scale)*value.Rotation
end
function Motion.attach(r)
 if not r.Model:GetAttribute("RTS_ArtistRoster97")then return false end
 local actor=r.Model:FindFirstChild("ArtistBody97");if not actor then return false end
 -- Reuse the existing horse/legacy mechanism renderer without recursing into this adapter.
 r.Artist97Binding=true;require(script.Parent.RTSArtistMotion93).attach(r);r.Artist97Binding=nil
 local s={Actor=actor,Family=actor:GetAttribute("Artist97_ClipFamily")or"Knight",Scale=actor:GetAttribute("Artist97_ClipScale")or 1,Bones={},Rigid={},Time=0,Distance=0,Timer=0,Kind=r.Model:GetAttribute("RTS_UnitType")or r.Model.Name,Mounted=actor:GetAttribute("ArtistMounted93")==true}
 for _,b in actor:GetDescendants()do if b:IsA("Bone")then
  local key=b.Name:match("__(.+)$")or b.Name;s.Bones[key]=s.Bones[key]or{};s.Bones[key][#s.Bones[key]+1]=b
 end end
 for _,p in r.Model:GetDescendants()do if p:IsA("BasePart")then
  local key=p:GetAttribute("Artist97_RigidBone");local list=key and s.Bones[key];local off=p:GetAttribute("Artist97_RigidOffset")
  if list and off then s.Rigid[#s.Rigid+1]={Part=p,Bone=list[1],Offset=off}end
 end end
 r.ArtistMotion97=s
 return true
end
local function upper(name)
 return name=="spine"or name=="chest"or name=="head"or name:find("arm",1,true)or name:find("hand",1,true)or name:find("wrist",1,true)or name:find("elbow",1,true)
end
local function actionName(s,role,working,attacking)
 if s.Kind=="Thief"then return"PickUp"end
 if s.Kind=="Bola"then return"Throw"end
 if s.Kind=="Wizard"then return"Spellcast_Shoot"end
 if s.Kind=="Surgeon"then return"Spellcasting"end
 if s.Kind=="Hornbearer"then return"Use_Item"end
 if working then return"Interact"end
 if role.Tool=="Bow"or role.Tool=="Longbow"or role.Tool=="Crossbow"or role.Tool=="Blowpipe"then return"2H_Ranged_Shoot"end
 if role.Tool=="Spear"or role.Tool=="Halberd"then return"2H_Melee_Attack_Stab"end
 return"1H_Melee_Attack_Chop"
end
function Motion.render(r,dt,time,quality,camera,speed)
 local s=r.ArtistMotion97;if not s then return false end
 r.Artist97Rendering=true;require(script.Parent.RTSArtistMotion93).render(r,dt,time,quality,camera,speed);r.Artist97Rendering=nil
 s.Time=r.Authoring and time or s.Time+dt;s.Distance=r.Authoring and math.max(0,speed)*time or s.Distance+math.max(0,speed)*dt;s.Timer+=dt
 local distance=camera and(camera.CFrame.Position-r.Model:GetPivot().Position).Magnitude or 0
 local rate=quality=="Low"and 12 or distance>150 and 10 or 30
 if s.Timer<1/rate then return true end
 local elapsed=s.Timer;s.Timer=0
 local m=r.Model;local now=workspace:GetServerTimeNow();local started=m:GetAttribute("RTS_ActionStartedAt")or 0
 local windup=math.max(.1,(m:GetAttribute("RTS_ActionImpactAt")or started+.25)-started)
 local duration=math.max(windup+.1,m:GetAttribute("RTS_ActionDuration")or 1.1);local age=now-started
 local attacking=m:GetAttribute("RTS_Attacking")==true and age>=0 and age<=duration
 local moving=speed>.35
 local gesture=(m:GetAttribute("RTS_HornPlayingUntil")or 0)>now and clip(s.Family,"Use_Item")or(m:GetAttribute("RTS_StealingUntil")or 0)>now and clip(s.Family,"PickUp")
 local working=(m:GetAttribute("RTS_Constructing")or m:GetAttribute("RTS_Repairing")or m:GetAttribute("RTS_Healing"))and not moving
 local buildingHammer=s.Kind=="Builder" and not moving and m:GetAttribute("RTS_Constructing")==true
 local hammer=buildingHammer and clip(s.Family,"1H_Melee_Attack_Chop")
 local dead=(m:GetAttribute("RTS_Health")or 100)<=0
 if dead then s.DeadAt=s.DeadAt or s.Time else s.DeadAt=nil end
 local idle=clip(s.Family,"Idle")
 local walk=clip(s.Family,"Running_A")or clip(s.Family,"Walking_A")
 local mountedPose=s.Mounted and clip(s.Family,"Sit_Chair_Pose")
 local base=dead and clip(s.Family,"Death_A")or gesture or hammer or working and clip(s.Family,actionName(s,{},true,false))or idle
 local basePhase=dead and math.min(base and base.Length or 1,s.Time-s.DeadAt)or s.Time%(base and base.Length or 1)
 if hammer and base==hammer then
  basePhase=(r.BuilderHammerPhase177 or s.Time%1.08/1.08)*hammer.Length
 end
 local walkPhase=(s.Distance/3.6%1)*(walk and walk.Length or 1)
 s.MoveBlend=r.Authoring and(moving and 1 or 0)or(s.MoveBlend or 0)+((moving and 1 or 0)-(s.MoveBlend or 0))*math.min(1,elapsed*12)
 local role=require(R.RTSUnitArt).Roles[s.Kind]or{}
 local attack=attacking and clip(s.Family,actionName(s,role,false,true))
 local strike=age<windup and math.clamp(age/windup,0,1)*.5 or .5+math.clamp((age-windup)/math.max(.1,duration-windup),0,1)*.5
 local alpha=r.Authoring and 1 or 1-math.exp(-22*elapsed)
 for name,list in pairs(s.Bones)do
  local target=sample(base,name,basePhase,s.Scale)
  if not dead and not working and not s.Mounted then target=target:Lerp(sample(walk,name,walkPhase,s.Scale),s.MoveBlend or 0)end
  if attack and not buildingHammer and(not moving or upper(name))and not dead then target=sample(attack,name,strike*attack.Length,s.Scale)end
  if s.Mounted and not dead then
   if name=="spine" or name=="chest" then
    local lean=math.clamp(speed/25,0,1)*.105
    local strikeLean=attack and math.max(0,1-math.abs(age-windup)/.2)*.085 or 0
    target*=A(lean+strikeLean,0,0)
   end
   if name:find("leg.",1,true)or name:find("foot.",1,true)or name:find("toes.",1,true)then target=sample(mountedPose,name,0,s.Scale)
    if name=="upperleg.l"or name=="upperleg.r"then target=target*A(0,0,name:sub(-1)=="l"and-.20 or .20)end
   end
  end
  if name=="root"then target=C(0,target.Position.Y,0)*target.Rotation end
  for _,b in list do b.Transform=b.Transform:Lerp(target,alpha)end
 end
 return true
end
function Motion.afterSolve(r)
 local s=r.ArtistMotion97;if not s then return end
 r.Artist97Solving=true;require(script.Parent.RTSArtistMotion93).afterSolve(r);r.Artist97Solving=nil
 for _,rig in s.Rigid do if rig.Part.Parent and rig.Bone.Parent then rig.Part.CFrame=rig.Bone.TransformedWorldCFrame*rig.Offset end end
 local root=r.Model.PrimaryPart;local hand=s.Bones["handslot.r"]or s.Bones["hand.r"]
 if root and hand then
  local a=root:FindFirstChild("RTS_ArtistMuzzle96")or Instance.new("Attachment");a.Name="RTS_ArtistMuzzle96";a.Position=root.CFrame:PointToObjectSpace(hand[1].TransformedWorldCFrame.Position+root.CFrame.LookVector*.35);a.Parent=root
 end
end
return Motion
