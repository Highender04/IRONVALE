-- Plays the original imported artist keyframes. Visuals never issue gameplay actions.
local Motion={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local ID=CFrame.identity
local cache={}
local misses={}
local replicated=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local function clip(source,name)
 local key=source.."/"..name
 if cache[key]then return cache[key]end
 if misses[key]and os.clock()-misses[key]<.5 then return end
 local library=replicated:FindFirstChild("RTSArtistClips93")
 local compact=replicated:FindFirstChild("RTSArtistClipData93")
 local compactFolder=compact and compact:FindFirstChild(source);local compactClip=compactFolder and compactFolder:FindFirstChild(name)
 if compactClip then local ok,data=pcall(require,compactClip);if ok then cache[key]=data;return data end end
 local folder=library and library:FindFirstChild(source)
 local seq=folder and folder:FindFirstChild(name)
 if not seq then misses[key]=os.clock();return end
 local frames=seq:GetKeyframes();table.sort(frames,function(a,b)return a.Time<b.Time end)
 local tracks={};local length=0
 for _,frame in frames do
  length=math.max(length,frame.Time)
  for _,pose in frame:GetDescendants()do if pose:IsA("Pose")then
   tracks[pose.Name]=tracks[pose.Name]or{}
   table.insert(tracks[pose.Name],{T=frame.Time,CF=pose.CFrame,Weight=pose.Weight})
  end end
 end
 local data={Tracks=tracks,Length=math.max(.001,length)};cache[key]=data;return data
end
local function sample(data,name,t,scale)
 local list=data and data.Tracks[name];if not list then return ID end
 local a,b=list[1],list[#list]
 if t<=a.T then b=a elseif t>=b.T then a=b else
  local low,high=1,#list
  while high-low>1 do local m=math.floor((high+low)/2);if list[m].T<=t then low=m else high=m end end
  a,b=list[low],list[high]
 end
 local cf=a.CF:Lerp(b.CF,a==b and 0 or math.clamp((t-a.T)/math.max(.00001,b.T-a.T),0,1))
 return C(cf.Position*scale)*cf.Rotation
end
local function actor(m)
 local source=m:GetAttribute("ArtistClip93")
 if not source then return end
 local bones={};for _,d in m:GetDescendants()do if d:IsA("Bone")then bones[d.Name]=d end end
 return {Model=m,Source=source,Scale=m:GetAttribute("ArtistClipScale93")or 1,Bones=bones}
end
function Motion.attach(r)
 if not r.Artist97Binding then local newer=script.Parent:FindFirstChild("RTSArtistMotion97");if newer and require(newer).attach(r)then return true end end
 if not r.Model:GetAttribute("RTS_ArtistRoster93")then return false end
 local s={Time=0,Distance=0,Timer=0,Actors={},Equipment={},Rigid={},Special={},Motors={},Kind=r.Model:GetAttribute("RTS_UnitType")or r.Model.Name}
 for _,m in r.Model:GetChildren()do if m:IsA("Model")then
  local a=actor(m);if a then
   -- RPG exports include independent IK feet. Follow the deforming calf endpoint
   -- so the visible stance stays on its original gameplay ground plane.
   if a.Source:sub(1,3)=="RPG"and not a.Model:GetAttribute("ArtistMounted93")then
    a.GroundFeet={}
    for _,side in ipairs({"L","R"})do
     local leg,foot=a.Bones["LowerLeg."..side],a.Bones["Foot."..side]
     if leg and foot then
      a.GroundFeet[#a.GroundFeet+1]={Leg=leg,Local=leg.WorldCFrame:ToObjectSpace(foot.WorldCFrame)}
      local h=(foot.WorldPosition-a.Model.PrimaryPart.Position):Dot(r.Model.PrimaryPart.CFrame.UpVector)
      a.GroundRest=math.min(a.GroundRest or math.huge,h)
     end
    end
    for _,j in r.Model.PrimaryPart:GetChildren()do if j:IsA("Motor6D")and j.Part1==a.Model.PrimaryPart then a.GroundJoint=j;break end end
   end
   s.Actors[#s.Actors+1]=a
   for _,p in m:GetDescendants()do if p:IsA("BasePart")then
    local name=p:GetAttribute("ArtistRigidBone93");local b=name and a.Bones[name]
    local offset=p:GetAttribute("ArtistRigidOffset93")
    if b and offset then s.Rigid[#s.Rigid+1]={Part=p,Bone=b,Offset=offset}end
   end end
  end
  local target=m:FindFirstChild("ArtistBone93");local offset=m:FindFirstChild("ArtistOffset93")
  if target and target.Value and offset then
   local joint
   for _,j in r.Model.PrimaryPart:GetChildren()do if j:IsA("Motor6D")and j.Part1==m.PrimaryPart then joint=j;break end end
   s.Equipment[#s.Equipment+1]={Model=m,Bone=target.Value,Offset=offset.Value,Joint=joint}
  end
 end end
 for _,j in r.Model:GetDescendants()do if j:IsA("Motor6D")and (j.Name:sub(1,9)=="Artist93_"or j.Name:sub(1,9)=="Artist96_")then
  s.Motors[#s.Motors+1]=j
 end end
 local body=r.Model:FindFirstChild("ArtistBody93")
 if body then
  for _,p in r.Model:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("ArtistSpecialBone93")then
   local b
   for _,d in body:GetDescendants()do if d:IsA("Bone")and d.Name==p:GetAttribute("ArtistSpecialBone93")then b=d;break end end
   if b then s.Special[#s.Special+1]={Part=p,Bone=b,Offset=p:GetAttribute("ArtistSpecialOffset93")or ID}end
  end end
 end
 r.ArtistMotion93=s;r.Motion={Role=require(script.Parent.RTSUnitArt).Roles[s.Kind]or{},Distance=0}
 return true
end
local function choose(a,kind,moving,working,attacking)
 if a.Source=="Horse"or a.Source=="Wolf"then
  return moving and"Gallop"or attacking and(a.Source=="Wolf"and"Attack"or"Attack_Headbutt")or"Idle"
 elseif a.Source:sub(1,3)=="RPG"then
  return moving and"Run"or working and((kind=="Surgeon"or kind=="Hornbearer"or kind=="Wizard")and"Spell1"or"PickUp")or"Idle_Weapon"
 elseif a.Source=="KnightBody"then
  return moving and"Run"or"Idle_swordRight"
 else return moving and"Walk"or working and"Interact"or"Idle_Neutral"end
end
function Motion.render(r,dt,time,quality,camera,speed)
 if r.ArtistMotion97 and not r.Artist97Rendering then return require(script.Parent.RTSArtistMotion97).render(r,dt,time,quality,camera,speed)end
 local s=r.ArtistMotion93;if not s then return false end
 s.Time=r.Authoring and time or s.Time+dt;s.Distance=r.Authoring and math.max(0,speed)*time or s.Distance+math.max(0,speed)*dt;s.Timer+=dt
 local distance=camera and(camera.CFrame.Position-r.Model:GetPivot().Position).Magnitude or 0
 local rate=quality=="Low"and 12 or distance>150 and 10 or 30
 if s.Timer<1/rate then return true end
 local elapsed=s.Timer;s.Timer=0
 local m=r.Model;local now=workspace:GetServerTimeNow()
 local started=m:GetAttribute("RTS_ActionStartedAt")or 0
 local windup=math.max(.1,(m:GetAttribute("RTS_ActionImpactAt")or started+.25)-started)
 local duration=math.max(windup+.1,m:GetAttribute("RTS_ActionDuration")or 1.1)
 local age=now-started
 local attacking=m:GetAttribute("RTS_Attacking")==true and age>=0 and age<=duration
 local working=(m:GetAttribute("RTS_Constructing")or m:GetAttribute("RTS_Repairing")or m:GetAttribute("RTS_Healing"))and speed<.8
 local dead=(m:GetAttribute("RTS_Health")or 100)<=0
 local moving=speed>.35
 local roles=require(script.Parent.RTSUnitArt).Roles
 local role=roles[s.Kind]or{}
 for _,a in s.Actors do
  local mounted=a.Model:GetAttribute("ArtistMounted93")==true
  local animal=a.Source=="Horse"or a.Source=="Wolf"
  local animalStrike=animal and attacking and(s.Kind=="WarHound"or not role.Tool or(role.Tool~="Bow"and role.Tool~="Longbow"and role.Tool~="Crossbow"))
  local name=choose(a,s.Kind,moving and not mounted,working,animal and animalStrike or attacking)
  if animal and moving and speed<4 then name="Walk"end
  a.MoveBlend=r.Authoring and(moving and 1 or 0)or(a.MoveBlend or 0)+((moving and 1 or 0)-(a.MoveBlend or 0))*math.min(1,elapsed*12)
  if s.Kind=="Thief"and attacking then name="PickUp"end
  if dead then name="Death";s.DeadAt=s.DeadAt or s.Time end
  local base=clip(a.Source,name)or clip(a.Source,"Idle")
  local phase
  if dead then phase=math.min(base and base.Length or 1,s.Time-s.DeadAt)
  elseif animalStrike and not moving then
   local strike=age<windup and math.clamp(age/windup,0,1)*.45 or .45+math.clamp((age-windup)/math.max(.1,duration-windup),0,1)*.55
   phase=strike*(base and base.Length or 1)
  elseif moving and not mounted then phase=((s.Distance/(a.Source=="Horse"and 6 or a.Source=="Wolf"and 3.6 or 4.2))%1)*(base and base.Length or 1)
  else phase=(s.Time*(working and .9 or 1))%(base and base.Length or 1)end
  local attack
  if attacking and s.Kind~="Thief"and a.Source~="Horse"and a.Source~="Wolf"then
   local rpg={RPGWizard="Spell1",RPGCleric="Spell1",RPGRanger="Bow_Shoot",RPGRogue="Dagger_Attack"}
   local n=rpg[a.Source]or a.Source=="KnightBody"and"Run_swordAttack"or(role.Tool=="Bow"or role.Tool=="Longbow"or role.Tool=="Crossbow"or role.Tool=="Blowpipe"or role.Tool=="Staff")and"Gun_Shoot"or"Sword_Slash"
   attack=clip(a.Source,n)or clip(a.Source,"Interact")
   if role.Tool=="Spear"and a.Source:sub(1,3)=="RPG"then attack=clip("RPGRogue","Dagger_Attack")or attack end
  end
  local strikePhase=age<windup and math.clamp(age/windup,0,1)*.45 or .45+math.clamp((age-windup)/(duration-windup),0,1)*.55
  local alpha=r.Authoring and 1 or 1-math.exp(-18*elapsed)
  for name,b in a.Bones do
   local target=sample(base,name,phase,a.Scale)

   if moving and not mounted and a.MoveBlend<.999 then
    local restName=a.Source:sub(1,3)=="RPG"and"Idle"or a.Source=="KnightBody"and"Idle_swordRight"or(a.Source=="Horse"or a.Source=="Wolf")and"Idle"or"Idle_Neutral"
    local rest=clip(a.Source,restName)
    target=sample(rest,name,0,a.Scale):Lerp(target,a.MoveBlend)
   end

   if a.Source=="Horse"or a.Source=="Wolf"then
    -- These legacy exports store an authored reference pose, not identity deltas.
    -- Retarget against that reference rather than discarding their animation.
    local rest=sample(clip(a.Source,"Idle"),name,0,a.Scale)
    target=rest:Inverse()*target
    if name=="Body"then
     local v=target.Position
     target=C(math.clamp(v.X,-.12,.12),math.clamp(v.Y,-.30,.30),math.clamp(v.Z,-.30,.30))*target.Rotation
    end
   end
   if attack and(name:find("Arm")or name:find("Wrist")or name:find("Palm")or name:find("Fist")or name:find("Shoulder")or name=="Weapon.R"or name=="Neck"or name=="Abdomen"or name=="Torso"or name=="Chest"or name=="Head")then
    target=sample(attack,name,strikePhase*attack.Length,a.Scale)

   end
   if mounted and(name=="UpperLeg.L"or name=="UpperLeg.R")then
    target=target*A(1.0,0,name:sub(-1)=="L"and-.2 or .2)
   elseif mounted and(name=="LowerLeg.L"or name=="LowerLeg.R")then target=target*A(-1.05,0,0)end
   -- Retain authored joint translations; remove horizontal root motion only.
   if name=="Root"then target=C(0,target.Position.Y,0)*target.Rotation end
   b.Transform=b.Transform:Lerp(target,alpha)
  end
 end
 -- Vertical display-only stance correction. The gameplay anchor never moves.
 for _,a in s.Actors do if a.GroundJoint and a.GroundRest then
  local up=m.PrimaryPart.CFrame.UpVector
  local low=math.huge
  for _,f in a.GroundFeet do
   local point=(f.Leg.TransformedWorldCFrame*f.Local).Position
   low=math.min(low,(point-a.Model.PrimaryPart.Position):Dot(up))
  end
  local amount=dead and 0 or math.clamp(a.GroundRest-low,-.8,.8)
  local frame=a.GroundJoint.Part0.CFrame*a.GroundJoint.C0
  a.GroundJoint.Transform=C(frame:VectorToObjectSpace(up*amount))
 end end
 -- Existing mesh rigs have distinct wing chains. Animate their own joints.
 for _,j in s.Motors do
  local part=j.Part1
  if part then
   if j.Name:sub(1,9)=="Artist96_"then
    local ramp=attacking and(age<windup and math.clamp(age/windup,0,1)or math.max(0,1-(age-windup)/math.max(.1,duration-windup)))or 0
    local strike=attacking and math.exp(-math.max(0,age-windup)*12)or 0
    if j.Name:find("WheelZ",1,true)then j.Transform=A(0,0,-s.Distance/(j:GetAttribute("Artist98_WheelRadius")or .43))
    elseif j.Name:find("WheelX",1,true)then j.Transform=A(-s.Distance/(j:GetAttribute("Artist98_WheelRadius")or .43),0,0)
    elseif j.Name:find("RamSlideX",1,true)then j.Transform=C(attacking and(-.28*ramp+.50*strike)or 0,0,0)
    elseif j.Name:find("BallistaSlide",1,true)then j.Transform=C(0,0,.14*strike)
    elseif j.Name:find("ThrowX",1,true)then j.Transform=A((age<windup and-.18*ramp or .55*ramp),0,0)
    elseif j.Name:find("ThrowZ",1,true)then j.Transform=A(0,0,(age<windup and-.12*ramp or .50*ramp))end
   elseif part.Name=="LWing1"then j.Transform=A(0,0,math.sin(time*4.2)*.48)
   elseif part.Name=="RWing1"then j.Transform=A(0,0,-math.sin(time*4.2)*.48)
   elseif part.Name=="LWing2"then j.Transform=A(0,0,math.sin(time*4.2-.45)*.22)
   elseif part.Name=="RWing2"then j.Transform=A(0,0,-math.sin(time*4.2-.45)*.22)
   elseif part.Name:match("^Tail%d")then j.Transform=A(0,math.sin(time*1.9)*.025,0)
   elseif j.Name=="Artist93_Vessel"then
    local sailing=math.clamp(speed/6,0,1)
    local phase=s.Time*2.35
    j.Transform=C(0,math.sin(phase)*(.055+.15*sailing),0)
     *A(math.sin(phase*.8)*(.012+.04*sailing)-sailing*.022,0,math.cos(phase*.92)*(.018+.045*sailing))
   end
  end
 end
 local dragon=m:FindFirstChild("ArtistFlyer93")
 if s.Kind=="Wyvern"and dragon then
  if not s.Dragon then s.Dragon={};for _,b in dragon:GetDescendants()do if b:IsA("Bone")and(b.Name:match("^[lr]_clavicle")or b.Name:match("^[lr]_shoulder%.")or b.Name:match("^tail_0[1357]%."))then s.Dragon[#s.Dragon+1]=b end end end
  for _,b in s.Dragon do
   if b.Name:find("tail",1,true)then b.Transform=A(0,math.sin(time*1.5)*.025,0)
   else b.Transform=A(0,0,math.sin(time*3.2)*(b.Name:sub(1,1)=="l"and .28 or-.28))end
  end
 end
 local extra=script.Parent:FindFirstChild("RTSVehicleMotion98")
 if extra then require(extra).render(r,s,elapsed,time,speed,attacking,age,windup,duration,dead)end
 return true
end
function Motion.afterSolve(r)
 if r.ArtistMotion97 and not r.Artist97Solving then return require(script.Parent.RTSArtistMotion97).afterSolve(r)end
 local s=r.ArtistMotion93;if not s then return end
 for _,e in s.Rigid do if e.Part.Parent and e.Bone.Parent then e.Part.CFrame=e.Bone.TransformedWorldCFrame*e.Offset end end
 for _,e in s.Special do if e.Part.Parent and e.Bone.Parent then e.Part.CFrame=e.Bone.TransformedWorldCFrame*e.Offset end end
 for _,e in s.Equipment do if e.Model.Parent and e.Bone.Parent then
  local desired=e.Bone.TransformedWorldCFrame*e.Offset
  e.Model:PivotTo(desired)
  if e.Joint then e.Joint.C0=e.Joint.Part0.CFrame:ToObjectSpace(e.Model.PrimaryPart.CFrame)end
 end end
 local root=r.Model.PrimaryPart
 if root then
  local point
  local body=r.Model:FindFirstChild("ArtistBody93")
  if body then
   local hand=body:FindFirstChild("Fist.R",true)or body:FindFirstChild("Palm.R",true)or body:FindFirstChild("Wrist.R",true)
   if hand and hand:IsA("Bone")then point=hand.TransformedWorldCFrame.Position+root.CFrame.LookVector*.4 end
  end
  if not point then
   local cf,size=r.Model:GetBoundingBox()
   point=cf.Position+root.CFrame.LookVector*math.min(size.Z*.3,3)+root.CFrame.UpVector*math.min(size.Y*.2,1.6)
  end
  local engine=r.Model:FindFirstChild("ArtistEngine93")
  local chosen=engine and engine:FindFirstChild("ArtistLaunch98",true)
  if chosen and chosen:IsA("Attachment")then point=chosen.WorldPosition end
  local a=root:FindFirstChild("RTS_ArtistMuzzle96")or Instance.new("Attachment")
  a.Name="RTS_ArtistMuzzle96";a.Position=root.CFrame:PointToObjectSpace(point);a.Parent=root
 end

end
return Motion


