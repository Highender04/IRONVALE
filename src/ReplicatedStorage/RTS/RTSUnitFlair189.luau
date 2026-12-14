-- pass189: extra character animation layered on top of RTSUnitMotion poses: seeded idle actions for every
-- land unit, attacks for kits that had none (thief, workers, bola, wizard), a mounted lunge and a horse fall.
-- Cosmetic only; runs inside Motion.render after the base pose and before the motor blend.
-- Rig conventions: Shoulder +X raises the arm forward/up, Elbow +X bends, Spine -X leans forward,
-- Neck +X looks down and +Y turns to the unit's left. Horse/Hound neck -X lifts the head.
local F={}
local A,V=CFrame.Angles,Vector3.new
local ID=CFrame.identity
local TAU=math.pi*2
local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
local function env(u)if u<=0 or u>=1 then return 0 end;if u<.22 then return smooth(u/.22)elseif u>.78 then return smooth((1-u)/.22)end;return 1 end
local function add(s,name,x,y,z,off)s.Pose[name]=(s.Pose[name]or ID)*(off and CFrame.new(off)or ID)*A(x or 0,y or 0,z or 0)end
local ik={Crossbow=true,Halberd=true,Blowpipe=true}

-- shared human actions: e = envelope 0..1, u = progress 0..1
local function lookAround(s,e,u)add(s,"Neck",-.05*e,math.sin(u*TAU)*.75*e,0);add(s,"Spine",0,math.sin(u*TAU)*.12*e,0)end
local function stretch(s,e)add(s,"Spine",.12*e,0,0);add(s,"RShoulder",1.1*e,0,.25*e);add(s,"LShoulder",1.1*e,0,-.25*e);add(s,"Neck",-.18*e,0,0)end
local function shiftWeight(s,e,u)local w=math.sin(u*math.pi)*e;add(s,"Root",0,0,.07*w,V(.06*w,0,0));add(s,"RHip",0,0,-.05*w);add(s,"LKnee",.18*w,0,0)end
local function swordCheck(s,e,u)add(s,"RShoulder",.55*e,0,0);add(s,"RElbow",.45*e,0,0);add(s,"RWrist",0,0,math.sin(u*TAU*1.5)*.6*e);add(s,"Neck",.22*e,-.35*e,0)end
local function shieldTap(s,e,u)local k=math.abs(math.sin(u*TAU*2))*e;add(s,"RShoulder",.7*k,-.3*k,0);add(s,"RElbow",.6*k,0,0)end
local function testDraw(s,e)add(s,"LShoulder",1.15*e,0,0);add(s,"RShoulder",1.05*e,.55*e,0);add(s,"RElbow",1.35*e,0,0);add(s,"Neck",0,-.2*e,0)end
local function shadeEyes(s,e,u)add(s,"RShoulder",1.55*e,.2*e,0);add(s,"RElbow",1.85*e,0,0);add(s,"Neck",-.08*e,math.sin(u*TAU)*.5*e,0)end
local function staffRaise(s,e,u)add(s,"RShoulder",1.25*e,0,.1*e);add(s,"RElbow",-.2*e,0,0);add(s,"LShoulder",.8*e,0,-.2*e);add(s,"Neck",-.25*e,0,0);add(s,"Spine",.06*e,0,0)end
local function wipeBrow(s,e,u)add(s,"LShoulder",1.7*e,0,-.15*e);add(s,"LElbow",1.95*e,0,0);add(s,"LWrist",0,math.sin(u*TAU*2)*.4*e,0);add(s,"Neck",-.08*e,0,0)end
local function plantPole(s,e,u)local k=math.sin(u*math.pi)*e;add(s,"Root",0,0,0,V(0,-.07*k,0));add(s,"RKnee",.25*k,0,0);add(s,"LKnee",.25*k,0,0);add(s,"Neck",.1*k,0,0)end

local sets={
 Sword={lookAround,swordCheck,stretch,shiftWeight},
 Shield={lookAround,shieldTap,swordCheck,shiftWeight},
 Pole={lookAround,plantPole,shiftWeight},
 Bow={lookAround,testDraw,shadeEyes,shiftWeight},
 Aim={lookAround,shiftWeight},               -- IK-held kits: keep the arms on their solver
 Caster={lookAround,staffRaise,stretch},
 Worker={wipeBrow,lookAround,stretch},
 Generic={lookAround,stretch,shiftWeight},
}
local function setFor(role)
 local t=role.Tool
 if ik[t]then return sets.Aim end
 if role.Shield then return sets.Shield end
 if t=="Sword"or t=="ShortSword"then return sets.Sword end
 if t=="Spear"then return sets.Pole end
 if t=="Bow"or t=="Longbow"then return sets.Bow end
 if t=="Staff"then return sets.Caster end
 if t=="Hammer"or t=="Mallet"then return sets.Worker end
 return sets.Generic
end
-- horse and hound actions
local function headToss(s,e,u)local k=math.sin(u*TAU*1.5)*e;add(s,"HorseNeck",-.30*k,0,0);add(s,"HorseHead",.25*k,0,0)end
local function stomp(s,e,u)local k=math.max(0,math.sin(u*TAU*2))*e;add(s,"HorseFLHip",.45*k,0,0);add(s,"HorseFLKnee",.95*k,0,0)end
local function graze(s,e,u)add(s,"HorseNeck",.85*e,0,0);add(s,"HorseHead",.35*e+math.sin(u*TAU*3)*.05*e,0,0)end
local function sniff(s,e,u)add(s,"HoundNeck",.45*e,math.sin(u*TAU*2)*.3*e,0);add(s,"HoundTail",0,math.sin(u*TAU*6)*.4*e,0)end
local function wag(s,e,u)add(s,"HoundTail",-.35*e,math.sin(u*TAU*9)*.6*e,0);add(s,"HoundNeck",-.15*e,0,0)end
local function scratch(s,e,u)local k=e*(.5+.5*math.sin(u*TAU*8));add(s,"HoundHRHip",.85*e,0,0);add(s,"HoundHRKnee",.5+.6*k,0,0);add(s,"HoundNeck",.1*e,-.45*e,0);add(s,"HoundBody",0,0,.08*e)end

function F.apply(r,s,c)
 local role=s.Role or{}
 local model=r.Model
 if c.hp<=0 then
  if role.Mounted then
   local dead=math.clamp((c.time-(r.DeathAt or c.time))/.7,0,1)
   add(s,"HorseBody",0,0,1.35*smooth(dead),V(0,-.9*smooth(dead),0))
  end
  return
 end
 local seed=s.Seed or 0
 -- ---- attacks for kits without one
 if c.attacking then
  local a,rel=c.anticipate,c.release
  -- pass 225: melee and caster kits pick one of three swings per attack (from the swing's start time and the unit's
  -- seed), so a line of soldiers never moves in step. Variant 0 keeps RTSUnitMotion's original swing.
  local v=model:GetAttribute("RTS_SwingForce225")or(math.floor((model:GetAttribute("RTS_ActionStartedAt")or 0)*10)+seed)%3
  local foot=not role.Mounted
  if foot and v==1 and(role.Tool=="Sword"or role.Tool=="ShortSword")then -- flat slash from the right across the body
   s.Pose.RShoulder=A(.25+rel*1.2,0,.15+a*1.2-rel*1.05);s.Pose.RElbow=A(.35-rel*.2,0,0);s.Pose.RWrist=A(-.55,0,-rel*.35)
   add(s,"Spine",0,a*.35-rel*.55,0)
  elseif foot and v==2 and(role.Tool=="Sword"or role.Tool=="ShortSword")then -- lunging thrust
   s.Pose.RShoulder=A(.12-a*.47+rel*1.75,0,.08);s.Pose.RElbow=A(1.05+a*.55-rel*1.45,0,0);s.Pose.RWrist=A(-1.1-a*.35-rel*.2,0,0)
   add(s,"Spine",-rel*.18,a*-.15+rel*.12,0,V(0,0,-rel*.25));add(s,"RHip",rel*.3,0,0);add(s,"LKnee",rel*.3,0,0)
  elseif foot and v==1 and role.Tool=="Spear"then -- overhand stab, spear raised over the shoulder
   s.Pose.RShoulder=A(.12+a*2.2-rel*.6,0,.12);s.Pose.RElbow=A(1.16-a*.4+rel*.3,0,0);s.Pose.RWrist=A(-1.3+a*.6,0,0)
   add(s,"Spine",a*.06-rel*.16,0,0)
  elseif foot and v==2 and role.Tool=="Spear"then -- low lunge: the base thrust with a deep forward step
   add(s,"Spine",-rel*.22,0,0,V(0,-rel*.2,-rel*.3));add(s,"RHip",rel*.45,0,0);add(s,"RKnee",rel*.4,0,0);add(s,"LKnee",rel*.25,0,0)
  end
  if foot and role.Shield and v==2 then -- shield bash: the shield arm drives forward with the shoulder
   add(s,"LShoulder",rel*.9,0,0);add(s,"LElbow",-rel*.4,0,0);add(s,"Spine",-rel*.12,-rel*.2,0)
  end
  if role.Mounted and(role.Tool=="Sword"or role.Tool=="Spear")then
   add(s,"HorseBody",-rel*.10+a*.05,0,0);add(s,"HorseNeck",-rel*.18,0,0);add(s,"Spine",-rel*.16,0,0)
  end
  if s.Kind=="Thief"and(model:GetAttribute("RTS_StealingUntil")or 0)<=workspace:GetServerTimeNow()then
   s.Pose.RShoulder=A(.15-a*.55+rel*1.55,0,.1);s.Pose.RElbow=A(1.25+a*.35-rel*1.15,0,0);s.Pose.RWrist=A(-.9-rel*.4,0,0)
   add(s,"Spine",-rel*.22,rel*.18,0);add(s,"RHip",rel*.35,0,0);add(s,"LKnee",rel*.35,0,0)
  elseif(role.Tool=="Hammer"or role.Tool=="Mallet")and not c.work then
   s.Pose.RShoulder=A(.45-a*1.05+rel*.95,0,.12);s.Pose.RElbow=A(1.15+a*.85-rel*.55,0,0);s.Pose.RWrist=A(-1.6-a*.3,0,0)
   add(s,"Spine",-.06-rel*.16,a*-.12,0)
  elseif role.Tool=="Bola"then
   local spin=c.age<c.windup and c.age*18 or 0
   s.Pose.RShoulder=A(2.55*a-rel*1.4,0,.15);s.Pose.RElbow=A(.35,0,0);s.Pose.RWrist=A(0,spin,0)
   add(s,"Spine",a*.08-rel*.2,rel*.25,0);add(s,"Neck",-a*.15,0,0)
  elseif role.Tool=="Staff"and v==1 then -- pass 225: palm push, the free hand throws the spell forward
   s.Pose.RShoulder=A(.35+a*.4,0,.12);s.Pose.RElbow=A(.6,0,0);s.Pose.RWrist=A(-.5,0,0)
   s.Pose.LShoulder=A(.4+a*.5+rel*1.1,-.2+rel*.2,-.15);s.Pose.LElbow=A(1.4-a*.2-rel*1.2,0,0)
   add(s,"Spine",a*.1-rel*.18,a*.25-rel*.3,0)
  elseif role.Tool=="Staff"and v==2 then -- staff swept up overhead with both hands, then down
   s.Pose.RShoulder=A(.2+a*2.7-rel*1.6,0,.12);s.Pose.RElbow=A(.3,0,0);s.Pose.RWrist=A(-.5,0,0)
   s.Pose.LShoulder=A(.2+a*2.5-rel*1.4,0,-.12);s.Pose.LElbow=A(.4,0,0)
   add(s,"Spine",a*.12-rel*.24,0,0);add(s,"Neck",-a*.25+rel*.15,0,0)
  elseif role.Tool=="Staff"then
   s.Pose.RShoulder=A(.2+a*2.25-rel*1.0,0,.12);s.Pose.RElbow=A(.45-a*.35+rel*.2,0,0);s.Pose.RWrist=A(-.5,0,0)
   s.Pose.LShoulder=A(.3+a*1.0+rel*.45,-.15,-.15);s.Pose.LElbow=A(.9-a*.6,0,0)
   add(s,"Spine",a*.08-rel*.2,0,0);add(s,"Neck",-a*.2+rel*.1,0,0)
  end
  return
 end
 -- pass 225: each foot soldier has its own walk, from an upright march to a heavy forward lean with a bigger arm swing
 if c.walk>.08 and not role.Beast and not role.Siege and not role.Mounted then
  local k=(seed%5)/4;local w=c.walk;local swing=-math.sin(s.Stride or 0)*w*(k-.5)*.3 -- in step with the base arm swing
  add(s,"Spine",-.09*k*w,0,0);add(s,"Neck",.07*k*w,0,0)
  if not ik[role.Tool]then add(s,"RShoulder",swing,0,0);add(s,"LShoulder",-swing,0,0)end
 end
 -- ---- idle actions: only when standing, not working, not healing, not mid-special
 if c.walk>.08 or c.work or c.healing then return end
 local now=c.now
 local forced=model:GetAttribute("RTS_IdleForce189")
 local period=7+(seed%600)/100;local dur=2.6
 local phase=(now+seed*.37)%period
 local u=forced and .5 or phase/dur
 if not forced and phase>=dur then return end
 local pick=forced or (math.floor((now+seed*.37)/period)+seed)
 local e=env(u)
 if role.Beast then
  local list={sniff,wag,scratch};list[pick%#list+1](s,e,u);return
 end
 if role.Siege then
  for i=1,(s.Kind=="BatteringRam"and 2 or 1)do
   local pre="Crew"..i.."_"
   if (pick+i)%2==0 then add(s,pre.."Neck",-.05*e,math.sin(u*TAU)*.7*e,0)
   else add(s,pre.."LShoulder",1.6*e,0,-.15*e);add(s,pre.."LElbow",1.9*e,0,0);add(s,pre.."Neck",-.08*e,0,0)end
  end
  return
 end
 if role.Mounted then
  local list={headToss,stomp,graze};list[pick%#list+1](s,e,u)
  add(s,"Neck",-.05*e,math.sin(u*TAU)*.5*e*(pick%2),0)
  return
 end
 local list=setFor(role)
 list[pick%#list+1](s,e,u)
end
return F
