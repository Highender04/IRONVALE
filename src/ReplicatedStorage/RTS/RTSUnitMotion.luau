-- Action-driven animation for lightweight miniature rigs; no gameplay decisions.
local Motion={}
local Roles=require(script.Parent.RTSUnitArt).Roles
local C=CFrame.new
local A=CFrame.Angles
local V=Vector3.new
local ID=CFrame.identity
local TAU=math.pi*2
local skins={Color3.fromRGB(215,175,137),Color3.fromRGB(184,137,102),Color3.fromRGB(137,94,68),Color3.fromRGB(230,190,151),Color3.fromRGB(165,119,85)}
local hair={Color3.fromRGB(74,50,36),Color3.fromRGB(47,39,32),Color3.fromRGB(129,93,52),Color3.fromRGB(113,100,84)}
local skinNames={Head=true,Ear=true,Nose=true,LHand=true,RHand=true}
local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
local function mix(a,b,t)return a+(b-a)*t end
local function strideLength(role)return role.Beast and 3 or role.Mounted and 4.2 or role.Siege and 2.7 or 3.8 end
local floorBudget,floorFrame=0,-1
local function floorTarget(r,rest,target,quality,distance)
 if r.Authoring or quality=="Low"or distance>90 then return target end
 local t=os.clock();local frame=math.floor(t*30)
 if frame~=floorFrame then floorFrame=frame;floorBudget=8 end
 if t-(rest.SampleAt or -math.huge)>.16 and floorBudget>0 then
  floorBudget-=1;rest.SampleAt=t
  local map=workspace:FindFirstChild("RTSMap")
  if map then
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map};params.RespectCanCollide=true
   local hit=workspace:Raycast(target+V(0,1.2,0),V(0,-2.6,0),params)
   rest.GroundY=hit and hit.Normal.Y>.65 and hit.Position.Y+(rest.SoleOffset or .18)or nil
  end
 end
 if rest.GroundY then return V(target.X,target.Y+math.clamp(rest.GroundY-target.Y,-.55,.55),target.Z)end
 return target
end
function Motion.attach(r)
 if require(script.Parent.RTSArtistMotion93).attach(r)then
  -- Bone.Transform is not replicated with the public blueprint. Pose each local
  -- clone immediately, before its first rendered frame or LOD animation tick.
  Motion.render(r,1,0,"High",nil,0)
  return
 end
 if not r.Model:FindFirstChild("ArtRig28")then return end
 local seed=0;local id=tostring(r.Model:GetAttribute("RTS_NetworkId")or r.Model.Name)
 for i=1,#id do seed=(seed*31+string.byte(id,i))%65521 end
 local kind=r.Model:GetAttribute("RTS_UnitType")or r.Model.Name
 local state={Phase=seed*.017,Stride=seed*.13,Distance=seed%100*.01,Wheel=0,Timer=0,Blend=0,Pose={},Kind=kind,Role=Roles[kind]or{},Seed=seed,Arrows={},Eyes={},Stone=nil}
 for _,p in r.Parts do
  local n=p.Name:match("^[^_]+_(.+)$")or p.Name
  if skinNames[n]and not state.Role.Beast then p.Color=skins[seed%#skins+1]
  elseif n=="LForearm"or n=="RForearm"then
   if p.Material==Enum.Material.SmoothPlastic then p.Color=skins[seed%#skins+1]end
  elseif p.Name=="Eye"then state.Eyes[#state.Eyes+1]={Part=p,Size=p.Size}
  elseif p.Name=="Brow"or p.Name=="HairNape"or p.Name=="Beard"then p.Color=hair[math.floor(seed/3)%#hair+1]
  elseif p.Name=="HeldArrow"or p.Name=="ArrowFletching"or p.Name=="HeldBolt"then state.Arrows[#state.Arrows+1]=p
  elseif p.Name=="LoadedStone"then state.Stone=p end
 end
 state.Feet={}
 for _,p in r.Parts do if p.Name=="LFoot"or p.Name=="RFoot"then
  state.Feet[p.Name:sub(1,1)]=p
  local y=r.Model.PrimaryPart.CFrame:PointToObjectSpace(p.Position).Y-p.Size.Y/2
  state.RestFloor=math.min(state.RestFloor or math.huge,y)
 end end
 if r.Model:FindFirstChild("StudUnit189")then state.Arrows={};state.Stone=nil;state.Eyes={}end -- pass189: stud art carries its own arrows/stone/eyes; never re-show the hidden rig props
 state.LegRest={};state.ParentMotor={}
 for name,j in r.Motors do
  if j.Part1 then state.ParentMotor[j.Part1]=name end
  local base=name:match("^(.*)Hip$")
  local knee=base and r.Motors[base.."Knee"];local ankle=base and r.Motors[base.."Ankle"]
  if knee and ankle and ankle.Part0 then
   local rest=ankle.Part0.CFrame*ankle.C0
   local sole=ankle.Part1 and(ankle.Part1.Position.Y-ankle.Part1.Size.Y/2)or(rest.Position.Y-.18)
   state.LegRest[base]={Rest=r.Model.PrimaryPart.CFrame:ToObjectSpace(rest),SoleOffset=math.clamp(rest.Position.Y-sole,.05,.4)}
  end
 end
 state.Stride=state.Distance/strideLength(state.Role)*TAU
 r.Motion=state
 Motion.render(r,1,0,"High",nil,0)
end
local function set(s,name,x,y,z,offset)
 s.Pose[name]=(offset and C(offset)or ID)*A(x or 0,y or 0,z or 0)
end
-- pass 227: the ram's iron cap hits; dust, splinters, a thud and a small shake (client only, never in authored poses)
local function ramSlam(r,s)
 if r.Authoring or not game:GetService("RunService"):IsClient()or not r.Model:IsDescendantOf(workspace)then return end
 s.RamCap=s.RamCap and s.RamCap.Parent and s.RamCap or r.Model:FindFirstChild("RamIronCap",true)
 local cap,root=s.RamCap,r.Model.PrimaryPart
 if not cap or not root then return end
 local ok,FX=pcall(require,script.Parent.RTSBattleFX)
 if ok then FX.ram(cap.Position+root.CFrame.LookVector*.7,root.CFrame.LookVector)end
end
local function attackEnvelope(age,windup)
 if age<0 or age>windup+.68 then return 0,0 end
 if age<windup*.72 then return smooth(age/(windup*.72)),0 end
 if age<windup then return 1,smooth((age-windup*.72)/(windup*.28))end
 return 1-smooth((age-windup)/.68),1-smooth(math.max(0,age-windup-.09)/.52)
end
local function jointFrame(r,s,name,parent)
 local j=r.Motors[name]
 return j and parent*j.C0*(s.Pose[name]or ID)*j.C1:Inverse()or parent
end
local function torsoFrame(r,s)
 local cf=r.Model.PrimaryPart.CFrame
 cf=jointFrame(r,s,"Root",cf)
 return jointFrame(r,s,"Spine",cf)
end
local function handFrame(r,s,side,torso)
 local cf=jointFrame(r,s,side.."Shoulder",torso)
 cf=jointFrame(r,s,side.."Elbow",cf)
 return jointFrame(r,s,side.."Wrist",cf)
end
local function armIK(r,s,side,torso,goal,rotation)
 local shoulder,elbow,wrist=r.Motors[side.."Shoulder"],r.Motors[side.."Elbow"],r.Motors[side.."Wrist"]
 if not shoulder or not elbow or not wrist then return end
 local base=torso*shoulder.C0
 local origin=base.Position
 local delta=goal-origin;local distance=delta.Magnitude
 if distance<.05 then return end
 local l1=(shoulder.C1:Inverse()*elbow.C0).Position.Magnitude
 local l2=(elbow.C1:Inverse()*wrist.C0).Position.Magnitude
 local d=math.clamp(distance,math.abs(l1-l2)+.025,l1+l2-.025)
 local direction=delta.Unit
 local pole=torso.RightVector*(side=="R"and 1 or -1)*.8-torso.UpVector*.55
 pole-=direction*pole:Dot(direction)
 if pole.Magnitude<.05 then pole=torso.UpVector:Cross(direction)end
 pole=pole.Unit
 local c=math.clamp((l1*l1+d*d-l2*l2)/(2*l1*d),-1,1)
 local mid=origin+direction*(c*l1)+pole*(math.sqrt(1-c*c)*l1)
 local endAt=origin+direction*d
 local upper=(mid-origin).Unit;local lower=(endAt-mid).Unit
 local axis=upper:Cross(lower)
 if axis.Magnitude<.01 then axis=torso.RightVector else axis=axis.Unit end
 local up=-upper;local back=axis:Cross(up).Unit
 local first=CFrame.fromMatrix(origin,axis,up,back)
 s.Pose[side.."Shoulder"]=base:ToObjectSpace(first)
 local upperCF=first*shoulder.C1:Inverse()
 local secondBase=upperCF*elbow.C0
 local second=CFrame.fromMatrix(mid,axis,-lower,axis:Cross(-lower).Unit)
 s.Pose[side.."Elbow"]=secondBase:ToObjectSpace(second)
 local lowerCF=second*elbow.C1:Inverse()
 local wristBase=lowerCF*wrist.C0
 local desired=CFrame.new(endAt)*(rotation or torso.Rotation)
 -- The palm centre is slightly below the wrist.
 desired+=desired.UpVector*.12
 s.Pose[side.."Wrist"]=wristBase:ToObjectSpace(desired)
end
-- Plant feet during stance and lift during recovery, using the authored limb lengths.
-- Root distance drives phase; attack/repair state never changes movement speed.
local function frameOf(r,s,part,cache)
 if part==r.Model.PrimaryPart then return part.CFrame end
 if cache[part]then return cache[part]end
 local name=s.ParentMotor[part];local j=name and r.Motors[name]
 local cf=j and frameOf(r,s,j.Part0,cache)*j.C0*(s.Pose[name]or ID)*j.C1:Inverse()or part.CFrame
 cache[part]=cf;return cf
end
local function plantFeet(r,s,walk,speed,quality,distance)
 local root=r.Model.PrimaryPart.CFrame;local cache={}
 for base,rest in s.LegRest do
  if s.Role.Mounted and(base=="L"or base=="R")then continue end
  local hip,knee,ankle=r.Motors[base.."Hip"],r.Motors[base.."Knee"],r.Motors[base.."Ankle"]
  local horse=base:sub(1,5)=="Horse";local hound=base:sub(1,5)=="Hound";local crew=base:sub(1,4)=="Crew"
  local stride=strideLength(s.Role)
  local offset=base:sub(-1)=="L"and .5 or 0
  if horse or hound then
   local id=base:sub(6)
   offset=(id=="FL"or id=="HR")and 0 or .5
   if horse then
    local canter=math.clamp((speed-14)/10,0,1)
    local fast=({FL=2/3,HR=0,FR=1/3,HL=1/3})[id]or offset
    offset=mix(offset,fast,canter)
   end
  end
  local phase=(s.Distance/stride+offset)%1
  local stance=.50;local z,lift
  if phase<stance then z=(phase-stance*.5)*stride;lift=0
  else local t=(phase-stance)/(1-stance);z=(stance*.5-smooth(t)*stance)*stride;lift=math.sin(t*math.pi)*(horse and .30 or hound and .20 or crew and .16 or .25)end
  local target=(root*(rest.Rest+C(0,lift*walk,z*walk).Position)).Position
  local contact=target-V(0,lift*walk,0)
  local planted=walk>.25 and speed>.3 and phase<stance and not r.Authoring
  if planted then
   if not rest.Plant or not rest.WasPlanted or(root.Position-(rest.RootAt or root.Position)).Magnitude>stride
    or root.LookVector:Dot(rest.Forward or root.LookVector)<.78 then
    rest.Plant=contact;rest.RootAt=root.Position;rest.Forward=root.LookVector
   end
   if (rest.Plant-contact).Magnitude<stride*.6 then contact=rest.Plant else rest.Plant=contact end
  else rest.Plant=nil end
  rest.WasPlanted=planted
  local grounded=floorTarget(r,rest,contact,quality,distance)
  target=grounded+V(0,lift*walk,0)
  local parent=frameOf(r,s,hip.Part0,cache);local hipBase=parent*hip.C0
  local origin=hipBase.Position;local delta=target-origin
  local l1=(hip.C1:Inverse()*knee.C0).Position.Magnitude;local l2=(knee.C1:Inverse()*ankle.C0).Position.Magnitude
  if delta.Magnitude<.02 or l1<.02 or l2<.02 then continue end
  local d=math.clamp(delta.Magnitude,math.abs(l1-l2)+.015,l1+l2-.015);local direction=delta.Unit
  local sign=(horse or hound)and base:sub(6,6)=="F"and -1 or 1
  local pole=root.LookVector*sign;pole-=direction*pole:Dot(direction)
  if pole.Magnitude<.02 then pole=root.RightVector:Cross(direction)end;pole=pole.Unit
  local cosine=math.clamp((l1*l1+d*d-l2*l2)/(2*l1*d),-1,1)
  local mid=origin+direction*cosine*l1+pole*math.sqrt(1-cosine*cosine)*l1
  local upper=(mid-origin).Unit;local lower=(origin+direction*d-mid).Unit
  local right=root.RightVector;right=right-upper*right:Dot(upper);if right.Magnitude<.01 then right=root.LookVector:Cross(upper)end;right=right.Unit
  local first=CFrame.fromMatrix(origin,right,-upper,right:Cross(-upper))
  s.Pose[base.."Hip"]=hipBase:ToObjectSpace(first)
  local secondBase=first*hip.C1:Inverse()*knee.C0
  local right2=right-lower*right:Dot(lower);if right2.Magnitude<.01 then right2=root.LookVector:Cross(lower)end;right2=right2.Unit
  local second=CFrame.fromMatrix(mid,right2,-lower,right2:Cross(-lower))
  s.Pose[base.."Knee"]=secondBase:ToObjectSpace(second)
  local ankleBase=second*knee.C1:Inverse()*ankle.C0
  s.Pose[base.."Ankle"]=ankleBase:ToObjectSpace(CFrame.new(origin+direction*d)*root.Rotation*rest.Rest.Rotation)
 end
end

function Motion.render(r,dt,time,quality,camera,speed)
 if require(script.Parent.RTSArtistMotion93).render(r,dt,time,quality,camera,speed)then Motion.solve(r);require(script.Parent.RTSArtistMotion93).afterSolve(r);return end
 local s=r.Motion;if not s then return end
 local model=r.Model;local role=s.Role
 local stride=strideLength(role)
 s.Distance+=math.max(0,speed)*dt
 local forward=r.Model.PrimaryPart.CFrame.LookVector
 if s.Forward then
  local yaw=math.atan2(s.Forward:Cross(forward).Y,math.clamp(s.Forward:Dot(forward),-1,1))/math.max(.001,dt)
  s.Turn=mix(s.Turn or 0,math.clamp(yaw,-3,3),1-math.exp(-8*dt))
 end
 s.Forward=forward
 s.Timer+=dt;s.Stride=s.Distance/stride*TAU
 s.Wheel+=speed*dt/.95
 local distance=camera and (camera.CFrame.Position-r.Target.Position).Magnitude or 0
 local rate=quality=="Low"and 12 or quality=="High"and 30 or 24
 if distance>180 then rate=quality=="Low"and 3 or 8 end
 if camera and distance>65 then
  local _,onScreen=camera:WorldToViewportPoint(r.Target.Position)
  if not onScreen then rate=3 end
 end
 if s.Timer<1/rate then return end
 local elapsed=s.Timer;s.Timer=0
 local now=time+s.Phase
 local blend=1-math.exp(-(speed>.55 and 16 or 12)*elapsed)
 s.Blend=mix(s.Blend,speed>.35 and math.clamp((speed-.35)/2.65,0,1)or 0,blend)
 local walk=s.Blend
 local breath=math.sin(now*1.85)
 local blink=(now%5.7)<.11
 if blink~=s.Blink then s.Blink=blink;for _,eye in s.Eyes do if eye.Part.Parent then eye.Part.Size=V(eye.Size.X,blink and .018 or eye.Size.Y,eye.Size.Z)end end end

 local step=math.sin(s.Stride)
 table.clear(s.Pose)
 local hp=model:GetAttribute("RTS_Health")or 0
 local hit=r.HurtAt and math.max(0,1-(time-r.HurtAt)/.19)or 0
 local actionAt=model:GetAttribute("RTS_ActionStartedAt")or 0
 local impact=model:GetAttribute("RTS_ActionImpactAt")or actionAt+.22
 local duration=model:GetAttribute("RTS_ActionDuration")or 1.1
 local age=workspace:GetServerTimeNow()-actionAt
 local attacking=model:GetAttribute("RTS_Attacking")==true and actionAt>0
 local windup=math.max(.12,impact-actionAt)
 local anticipate,release=0,0
 if attacking then anticipate,release=attackEnvelope(age,windup)end
 local work=model:GetAttribute("RTS_Constructing")==true or model:GetAttribute("RTS_Repairing")==true
 work=work and speed<.8 and hp>0
 local healing=model:GetAttribute("RTS_Healing")==true and speed<.8
 if role.Beast then
   set(s,"HoundBody",release*-.12,0,math.sin(s.Stride)*walk*.015,V(0,-walk*.35+math.sin(s.Stride*2)*walk*.035,-release*.18))
   set(s,"HoundNeck",-.08+anticipate*.18-release*.3,math.sin(now*.65)*.09*(1-walk),0)
   set(s,"HoundTail",walk*.15,math.sin(now*4.2)*(.15+walk*.14),0)
   set(s,"HoundEarL",math.sin(now*1.8)*.05,0,-.04);set(s,"HoundEarR",math.sin(now*1.7+.6)*.06,0,.04)
   for i,id in {"FL","HR","FR","HL"}do
    local gait=math.sin(s.Stride+(i<=2 and 0 or math.pi))
    set(s,"Hound"..id.."Hip",gait*walk*.62,0,0)
    set(s,"Hound"..id.."Knee",math.max(0,-gait)*walk*.75,0,0)
   end
   if hp<=0 then set(s,"HoundBody",0,0,1.2,V(0,-.5,0))end
  elseif role.Siege then
   local recoil=release*(s.Kind=="BatteringRam"and .034 or .065)
   -- pass 227: every siege engine reacts to its own shot: the catapult bucks, the trebuchet rocks, the ram lunges
   local after=attacking and age-windup or -1;local settle=after>0 and math.max(0,1-after/1.2)or 0
   local wobble=after>0 and math.sin(after*(s.Kind=="Trebuchet"and 7 or 15))*settle or 0
   local pitch,lift,push=anticipate*.035-recoil,0,release*.11
   if s.Kind=="BatteringRam"then pitch=anticipate*.03-release*.05;push=-release*.32+wobble*.08
   elseif s.Kind=="Trebuchet"then pitch+=wobble*.09;push+=wobble*.12
   elseif s.Kind=="Catapult"then pitch+=-release*.1+wobble*.05;lift=release*.18 end
   set(s,"SiegeBody",pitch,0,math.sin(s.Stride*2)*walk*.016,V(0,math.sin(s.Stride*3)*walk*.025+lift,push))
  for name in r.Motors do if name:sub(1,6)=="Wheel_"then set(s,name,s.Wheel,0,0)end end
  if s.Kind=="Ballista"then
   set(s,"BallistaRecoil",0,0,0,V(0,0,release*.42))
  elseif s.Kind=="BatteringRam"then
   -- pass 227: a long pull back, a hard slam past the old stop, and a short bounce off the wall
   local bounce=after>0 and math.sin(after*26)*.22*math.max(0,1-after/.4)or 0
   set(s,"RamStrike",0,0,0,V(0,0,anticipate*(1-release)*1.15-release*1.75+bounce))
   if attacking and after>=0 and after<.5 and s.RamSlam~=actionAt then s.RamSlam=actionAt;ramSlam(r,s)end
  else
   local deployed=1
   if s.Kind=="Trebuchet"then
    if model:GetAttribute("RTS_Deploying")then deployed=math.clamp((workspace:GetServerTimeNow()-(model:GetAttribute("RTS_DeployStartedAt")or workspace:GetServerTimeNow()))/math.max(.1,model:GetAttribute("RTS_DeployDuration")or 4),0,1)
    elseif model:GetAttribute("RTS_Packing")then deployed=1-math.clamp((workspace:GetServerTimeNow()-(model:GetAttribute("RTS_PackStartedAt")or workspace:GetServerTimeNow()))/math.max(.1,model:GetAttribute("RTS_PackDuration")or 2),0,1)
    else deployed=model:GetAttribute("RTS_Deployed")==true and 1 or 0 end
    set(s,"SiegeMast",(1-smooth(deployed))*.95,0,0)
   end
   local swing=anticipate*.15-release*1.95+(after>0 and math.sin(after*20)*.14*math.max(0,1-after/.5)or 0) -- pass 227: the arm shudders against its stop
   local fold=(1-smooth(deployed))
   set(s,"SiegeArm",swing-fold*.70,0,0)
   local angle=swing-.30+fold*.25
   set(s,"CounterweightSwing",-angle,0,0)
   set(s,"SlingSwing",-angle+math.sin(now*2.5)*.025,0,0)
   local loading=attacking and age>windup+.35 and age<duration*.95
   if loading then s.Winch=(s.Winch or 0)+elapsed*2.4 end
   set(s,"Winch",s.Winch or 0,0,0)

   if s.Stone then s.Stone.Transparency=attacking and age>=windup and age<duration*.70 and 1 or 0 end
  end
  if hp<=0 then set(s,"SiegeBody",.04,0,.08,V(0,-.25,0))end
  for index=1,(s.Kind=="BatteringRam"and 2 or 1)do
   local pre="Crew"..index.."_"
   set(s,pre.."Root",0,0,0,V(0,-math.cos(s.Stride*2)*walk*.035,0))
   set(s,pre.."Spine",-.08-anticipate*.12,0,0)
   set(s,pre.."Neck",anticipate*.10,math.sin(now*.6+index)*.03,0)
   set(s,pre.."RHip",step*.55*walk,0,0);set(s,pre.."LHip",-step*.55*walk,0,0)
   set(s,pre.."RKnee",math.max(0,-step)*walk,0,0);set(s,pre.."LKnee",math.max(0,step)*walk,0,0)
   set(s,pre.."RAnkle",(-step*.55-math.max(0,-step))*walk,0,0)
   set(s,pre.."LAnkle",(step*.55-math.max(0,step))*walk,0,0)
   set(s,pre.."RShoulder",.25+anticipate*.60-step*walk*.20,0,.08)
   set(s,pre.."LShoulder",.25+anticipate*.50+step*walk*.20,0,-.08)
   set(s,pre.."RElbow",.50+anticipate*.30,0,0);set(s,pre.."LElbow",.50+anticipate*.30,0,0)
   set(s,pre.."RWrist",-.65,0,0);set(s,pre.."LWrist",-.65,0,0)
   if s.Kind=="BatteringRam"and attacking then -- pass 227: the crew hauls back, then drives forward with the beam
    set(s,pre.."Spine",-.1+anticipate*.18-release*.42,0,0)
    set(s,pre.."RShoulder",1.1-anticipate*.6+release*.5,0,.08);set(s,pre.."LShoulder",1.1-anticipate*.6+release*.5,0,-.08)
    set(s,pre.."RElbow",.3+anticipate*.5,0,0);set(s,pre.."LElbow",.3+anticipate*.5,0,0)
    set(s,pre.."RHip",-release*.35,0,0);set(s,pre.."LKnee",release*.4+anticipate*.2,0,0)
   end
   if s.Kind~="BatteringRam"and attacking and age>windup+.35 and age<duration*.95 then
    set(s,pre.."LShoulder",1.25+math.sin((s.Winch or 0))*.16,0,-.1)
    set(s,pre.."LElbow",.80+math.cos((s.Winch or 0))*.12,0,0)
    set(s,pre.."LWrist",-2.0,0,0)
   end

  end

 else
  set(s,"Root",0,math.sin(now*.43)*.025*(1-walk),0,V(0,-walk*.12-math.cos(s.Stride*2)*walk*.025+breath*.012,0))
  set(s,"Spine",-.085*walk+hit*.16,math.sin(s.Stride)*walk*.025,math.sin(s.Stride)*walk*.025,V(0,breath*.012,0))
  set(s,"Neck",.01+hit*-.12,math.sin(now*.43)*.055*(1-walk),breath*.012)
  set(s,"RHip",step*.60*walk,0,0)
  set(s,"LHip",-step*.60*walk,0,0)
  set(s,"RKnee",math.max(0,-step)*1.65*walk,0,0)
  set(s,"LKnee",math.max(0,step)*1.65*walk,0,0)
  set(s,"LAnkle",(step*.60-math.max(0,step)*1.65)*walk,0,0)
  set(s,"RAnkle",(-step*.60-math.max(0,-step)*1.65)*walk,0,0)
  set(s,"RShoulder",-.30*step*walk+.10,0,.06)
  set(s,"LShoulder",.30*step*walk+.10,0,-.06)
  set(s,"RElbow",.18+walk*.10,0,0)
  set(s,"LElbow",.18+walk*.10,0,0)
  set(s,"RWrist",0,0,0);set(s,"LWrist",0,0,0)
  if role.Tool=="Sword"or role.Tool=="ShortSword"then
   set(s,"RShoulder",.12-step*walk*.11,0,.08)
   set(s,"RElbow",1.05,0,0);set(s,"RWrist",-1.1,0,0)
   if attacking then
    set(s,"Spine",-.08+release*-.16,anticipate*-.20+release*.38,release*-.06)
    set(s,"RShoulder",mix(.12,-.62,anticipate)+release*1.88,release*-.18,.08+anticipate*.27-release*.40)
    set(s,"RElbow",1.05+anticipate*.52-release*1.08,0,0)
    set(s,"RWrist",-1.10-anticipate*.45-release*1.10,0,release*-.22)
   end
  elseif role.Tool=="Spear"or role.Tool=="Halberd"then
   set(s,"RShoulder",.12,0,.04);set(s,"RElbow",1.16,0,0);set(s,"RWrist",-1.30,0,0)
   if role.Tool=="Halberd"then
    set(s,"LShoulder",.40,-.40,-.1);set(s,"LElbow",1.25,0,0);set(s,"LWrist",-1.45,0,0)
   end
   if attacking then
    set(s,"Spine",-release*.14,release*.10,0)
    set(s,"RShoulder",.12-anticipate*.33+release*1.36,release*.05,0)
    set(s,"RElbow",1.16+anticipate*.40-release*1.35,0,0)
    set(s,"RWrist",-1.30-anticipate*1.18-release*.17,0,0)
    if role.Tool=="Halberd"then
     set(s,"LShoulder",.40+release*.50,-.45,-.12);set(s,"LElbow",1.25-release*.60,0,0)
    end
   end
  elseif role.Tool=="Bow"or role.Tool=="Longbow"then
   local ready=attacking and 1 or walk*.25
   set(s,"LShoulder",mix(.20,1.48,ready),-.08,-.11)
   set(s,"LElbow",.22,0,0);set(s,"LWrist",mix(-.35,-1.47,ready),0,0)
   set(s,"RShoulder",mix(.1,1.10,anticipate),anticipate*.72,.08)
   set(s,"RElbow",mix(.30,1.70,anticipate)-release*.40,0,0)
   set(s,"RWrist",-anticipate*1.60,0,0)
   set(s,"BowDraw",0,0,0,V(.95*anticipate*(age<windup and 1 or math.exp(-(age-windup)*35)),.40*anticipate*(age<windup and 1 or math.exp(-(age-windup)*35)),.65*anticipate*(age<windup and 1 or math.exp(-(age-windup)*35))))
   set(s,"Neck",.02,ready*-.16,0)
   for _,p in s.Arrows do p.Transparency=attacking and age>=windup and age<duration*.63 and 1 or 0 end
  elseif role.Tool=="Staff"then
   set(s,"RShoulder",.2-anticipate*.6+release*.9,0,.12)
   set(s,"RElbow",.5+anticipate*.9-release*.6,0,0);set(s,"RWrist",-.55-release*.3,0,0)
   if attacking then set(s,"LShoulder",.6+anticipate*.7,-.2,-.15);set(s,"LElbow",.8,0,0);set(s,"Spine",-release*.08,release*.12,0)end
  elseif role.Tool=="Crossbow"then
   set(s,"RShoulder",.55+anticipate*.15,0,.08);set(s,"RElbow",.9,0,0);set(s,"RWrist",-1.45-anticipate*.15,0,0)
   set(s,"LShoulder",.8,-.55,-.12);set(s,"LElbow",.70,0,0);set(s,"LWrist",-1.5,0,0)
   set(s,"Spine",-.03,0,0,V(0,0,release*.035))
   if attacking and age>windup+.25 and age<duration*.80 then
    local reload=math.sin(math.pi*math.clamp((age-windup-.25)/math.max(.25,duration*.8-windup-.25),0,1))
    set(s,"RShoulder",.55-reload*.24,.15*reload,.10)
    set(s,"RElbow",.90+reload*.35,0,0)
   end
   for _,p in s.Arrows do p.Transparency=attacking and age>=windup and age<duration*.75 and 1 or 0 end
  end
  if role.Shield then
   -- Mirror Guard: the shield snaps up and forward for a moment when it reflects (RTS_MirrorFlashAt, server time)
   local flashAt=model:GetAttribute("RTS_MirrorFlashAt")
   local raise=flashAt and math.clamp(1-(workspace:GetServerTimeNow()-flashAt)/.45,0,1)or 0
   set(s,"LShoulder",.18+anticipate*.16+raise*.85,-.12,-.18)
   set(s,"LElbow",.70+anticipate*.10-raise*.35,0,0);set(s,"LWrist",-.88-anticipate*.16,0,0)
  end
  if role.Tool=="Hammer"or role.Tool=="Mallet"then
   set(s,"RElbow",.70,0,0);set(s,"RWrist",-.75,0,0)
   if work then
    local t=(now%1.02)/1.02
    local lift=t<.65 and smooth(t/.65)or 1-smooth((t-.65)/.35)
    set(s,"Spine",-.14+lift*.04,0,0)
    set(s,"RShoulder",.45+lift*-.90,0,.12)
    set(s,"RElbow",1.18+lift*.80,0,0);set(s,"RWrist",-1.8-lift*.3,0,0)
    set(s,"LShoulder",.62,-.15,-.12);set(s,"LElbow",.84,0,0)
    set(s,"Neck",.17,0,0)
   end
  elseif healing then
   -- tending a wound: crouch (plantFeet bends the knees to keep the feet down), lean in,
   -- both hands wrap a bandage in small alternating circles, head bobs as it checks the work
   local t=now*5.2;local l,rr=math.sin(t),math.sin(t+math.pi);local lc,rc=math.cos(t),math.cos(t+math.pi)
   set(s,"Root",0,0,0,V(0,-.6,0))
   set(s,"Spine",-.34+math.sin(now*1.6)*.03,0,0);set(s,"Neck",.30+math.sin(now*2.6)*.05,math.sin(now*.9)*.14,0)
   set(s,"LShoulder",.95+l*.16,-.18,-.10+lc*.08);set(s,"RShoulder",.92+rr*.16,.18,.10-rc*.08)
   set(s,"LElbow",.80-l*.22,0,0);set(s,"RElbow",.80-rr*.22,0,0)
   set(s,"LWrist",-.85,l*.35,0);set(s,"RWrist",-.85,rr*.35,0)
  end
  if role.Cape then
   set(s,"CapeTop",walk*.12+breath*.012,math.sin(now*1.3)*.018,0)
   set(s,"CapeBottom",walk*.15+math.sin(now*2.1)*.025,math.sin(now*1.4)*.035,0)
  end
  if role.Mounted then
   local canter=math.clamp((speed-14)/10,0,1)
   local ride=math.sin(s.Stride*1.1)
   set(s,"Root",ride*walk*.025,0,0,V(0,math.cos(s.Stride*2)*walk*.055,0))
   set(s,"RHip",0,0,.13);set(s,"LHip",0,0,-.13)
   set(s,"RKnee",.18,0,0);set(s,"LKnee",.18,0,0)
   set(s,"RAnkle",-.18,0,0);set(s,"LAnkle",-.18,0,0)
   set(s,"Spine",-.04-walk*.06+ride*walk*.025,0,0)
   set(s,"HorseBody",ride*walk*.025,0,math.sin(s.Stride*.5)*walk*.015,V(0,-walk*.28+math.cos(s.Stride*2)*walk*.035,0))
   set(s,"HorseNeck",ride*walk*.055+math.sin(now*.8)*.015,0,0)
   set(s,"HorseHead",-ride*walk*.03,math.sin(now*.7)*.02*(1-walk)-(s.Turn or 0)*.018,0)
   set(s,"HorseEarL",math.sin(now*1.3)*.025,0,.025);set(s,"HorseEarR",math.sin(now*1.4+.7)*.03,0,-.025)
   set(s,"HorseTail",.05+walk*.16,math.sin(now*1.5)*.12,math.sin(s.Stride)*walk*.03)
   for i,id in {"FL","HR","FR","HL"}do
    -- Diagonal trot at low speed, blending to the rear-pair-leading three-beat canter.
    local trot=({0,0,math.pi,math.pi})[i]
    local fast=({TAU*2/3,0,TAU/3,TAU/3})[i]
    local phase=s.Stride+mix(trot,fast,canter)
    local gait=math.sin(phase)
    set(s,"Horse"..id.."Hip",gait*walk*(.35+canter*.22),0,0)
    set(s,"Horse"..id.."Knee",math.max(0,-gait)*walk*(.45+canter*.30),0,0)
    set(s,"Horse"..id.."Ankle",(-gait*(.35+canter*.22)-math.max(0,-gait)*(.45+canter*.30))*walk*.80,0,0)
   end
  end
  if hp<=0 then
   local dead=math.clamp((time-(r.DeathAt or time))/.55,0,1)
   r.DeathAt=r.DeathAt or time
   set(s,"Root",.22*dead,0,1.18*smooth(dead),V(0,-1.30*smooth(dead),0))
   set(s,"Spine",.27,0,0);set(s,"Neck",.16,.1,0)
   set(s,"RShoulder",.25,0,.45);set(s,"LShoulder",.10,0,-.45)
  end
 end
 if hp>0 and(distance<150 or r.Authoring)then plantFeet(r,s,walk,speed,quality,distance)end
 if not role.Beast and not role.Siege and hp>0 then
  local torso=torsoFrame(r,s)
  if(role.Tool=="Bow"or role.Tool=="Longbow")and anticipate>.04 then
   local left=handFrame(r,s,"L",torso)
   local target=(left*C(.95*anticipate,.40*anticipate,.25+.65*anticipate)).Position
   armIK(r,s,"R",torso,target,torso.Rotation)
  elseif role.Tool=="Crossbow"then
   local reload=attacking and age>windup+.25 and age<duration*.80 and math.sin(math.pi*math.clamp((age-windup-.25)/math.max(.25,duration*.8-windup-.25),0,1))or 0
   local rightGoal=(torso*C(.25,-.30-reload*.10,-.92+reload*.25)).Position
   armIK(r,s,"R",torso,rightGoal,torso.Rotation)
   local right=handFrame(r,s,"R",torso)
   armIK(r,s,"L",torso,(right*C(-.20,.07,-.28)).Position,torso.Rotation)
  elseif role.Tool=="Halberd"then
   local reach=anticipate
   local goal=(torso*C(.10,-.40+release*.15,-.70-release*.10)).Position
   armIK(r,s,"R",torso,goal,torso.Rotation*A(-reach*1.3,0,0))
   local right=handFrame(r,s,"R",torso)
   armIK(r,s,"L",torso,(right*C(0,.50,0)).Position,torso.Rotation)
  end
 end
 if s.Kind=="Thief"and(model:GetAttribute("RTS_StealingUntil")or 0)>workspace:GetServerTimeNow()then
  set(s,"Spine",-.3,0,0);set(s,"RShoulder",.8+math.sin(time*7)*.12,0,0);set(s,"RElbow",1.1,0,0);set(s,"LShoulder",.7,0,0)
 elseif s.Kind=="Hornbearer"and(model:GetAttribute("RTS_HornPlayingUntil")or 0)>workspace:GetServerTimeNow()then
  local torso=torsoFrame(r,s)
  armIK(r,s,"R",torso,(torso*C(.28,1.08,-.68)).Position,torso.Rotation*A(-1.3,0,0))
  set(s,"Neck",-.12,0,0);set(s,"Spine",-.08,0,0)
 elseif s.Kind=="BeastTamer"then
  local torso=torsoFrame(r,s)
  local aim=attacking and 1 or 0
  armIK(r,s,"R",torso,(torso*C(.30,-.24+aim*1.22,-.66-aim*.12)).Position,torso.Rotation*A(-1.57*aim,0,.1*(1-aim)))
  if aim>0 then
   local hand=handFrame(r,s,"R",torso)
   armIK(r,s,"L",torso,(hand*C(0,.78,0)).Position,torso.Rotation*A(-1.57,0,0))
   set(s,"Neck",-.06,0,0);set(s,"Spine",-.03,release*.025,0)
  end
 elseif s.Kind=="Bola"and attacking then
  set(s,"RShoulder",-.45-anticipate*1.7+release*1.3,0,.4);set(s,"RElbow",.6,0,0)
 end
 if hp>0 and not role.Siege then
  local name=role.Beast and"HoundBody"or"Root"
  s.Pose[name]=(s.Pose[name]or ID)*A(0,-(s.Turn or 0)*.025*walk,-(s.Turn or 0)*.035*walk)
 end
 local flair=script.Parent:FindFirstChild("RTSUnitFlair189") -- pass189 idle actions + missing attacks
 if flair then require(flair).apply(r,s,{now=now,time=time,walk=walk,attacking=attacking,anticipate=anticipate,release=release,age=age,windup=windup,duration=duration,hp=hp,work=work,healing=healing})end
 local contact=attacking and age>=windup-.045 and age<=windup+.085
 local alpha=(hp<=0 or contact)and 1 or 1-math.exp(-22*elapsed)
 for name,motor in r.Motors do
  if motor.Parent then local planted=walk>.01 and(name:match("Hip$")or name:match("Knee$")or name:match("Ankle$"))and not(role.Mounted and(name=="LHip"or name=="RHip"or name=="LKnee"or name=="RKnee"or name=="LAnkle"or name=="RAnkle"))
   motor.Transform=motor.Transform:Lerp(s.Pose[name]or ID,planted and 1 or alpha)end
 end
end
function Motion.solve(r)
 if not r.Model.PrimaryPart then return end
 if not r.Solver then
  local children,welds={},{}
  for _,j in r.Motors do if j.Part0 and j.Part1 then children[j.Part0]=children[j.Part0]or{};children[j.Part0][#children[j.Part0]+1]=j end end
  for _,p in r.Parts do for _,w in p:GetChildren()do
   if w:IsA("WeldConstraint")and w.Part0 and w.Part1 then
    welds[#welds+1]={w.Part0,w.Part1,w.Part0.CFrame:ToObjectSpace(w.Part1.CFrame)}
   end
  end end
  r.Solver={Children=children,Welds=welds}
 end
 local function solve(p)
  for _,j in r.Solver.Children[p]or{}do
   if j.Part1 and j.Part1.Parent then j.Part1.CFrame=p.CFrame*j.C0*j.Transform*j.C1:Inverse();solve(j.Part1)end
  end
 end
 solve(r.Model.PrimaryPart)
 for _=1,4 do for _,w in r.Solver.Welds do w[2].CFrame=w[1].CFrame*w[3]end end
end
-- Static authoring pose: solve the hierarchy so Edit mode and portraits show the same stance.
function Motion.pose(model,kind,atTime,speed,action)
 local motors={};local parts={};for _,d in model:GetDescendants()do if d:IsA("Motor6D")then motors[d.Name]=d elseif d:IsA("BasePart")then parts[#parts+1]=d end end
 model:SetAttribute("RTS_UnitType",kind);model:SetAttribute("RTS_Health",100)
 local r={Model=model,Parts=parts,Motors=motors,Target=model:GetPivot(),Authoring=true}
 Motion.attach(r)
 if not r.Motion then return r end
 local strideLength=strideLength(r.Motion.Role)
 r.Motion.Distance=(atTime or 0)*(speed or 0)-(speed or 0)
 r.Motion.Stride=(atTime or 0)*(speed or 0)/strideLength*TAU-(speed or 0)/strideLength*TAU
 model:SetAttribute("RTS_Attacking",false)
 if action then
  local now=workspace:GetServerTimeNow();local sample=typeof(action)=="table"and action or {}
  model:SetAttribute("RTS_Attacking",true);model:SetAttribute("RTS_ActionStartedAt",now-(atTime or .1))
  model:SetAttribute("RTS_ActionImpactAt",now-(atTime or .1)+(sample.Windup or .28))
  model:SetAttribute("RTS_ActionDuration",sample.Duration or 1.1)
 end
 Motion.render(r,1,atTime or 0,"High",nil,speed or 0)
 Motion.solve(r)
 if r.ArtistMotion93 then require(script.Parent.RTSArtistMotion93).afterSolve(r)end
 return r
end
return Motion
