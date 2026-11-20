-- Cosmetic motion on imported rigs. Never changes anchors, cooldowns or damage.
local Motion={}
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
local function setup(r,s)
 local q={Dragon={},Wings={},Legs={},Tail={},Rowers={},Sails={}}
 for _,d in r.Model:GetDescendants()do
  if d:IsA("Bone")and s.Kind=="Wyvern"then
   local n=d.Name
   if n:match("^[lr]_clavicle%.")or n:match("^[lr]_shoulder%.")or n:match("^[lr]_forearm%.")or n:match("^[lr]_hand%.")or n:match("^[lr]_hip%.")or n:match("^[lr]_knee%.")or n:match("^tail_%d+%.")or n:match("^neck_%d+%.")or n:match("^jaw_01%.")then q.Dragon[#q.Dragon+1]=d end
  elseif d:IsA("Motor6D")and d.Part1 then
   local n=d.Part1.Name
   if s.Kind=="Gryphon"then
    if n:match("^[LR]Wing[123]$")then q.Wings[#q.Wings+1]=d
    elseif n=="LUpperLeg"or n=="RUpperLeg"or n=="LLowerLeg"or n=="RLowerLeg"or n=="LArm"or n=="RArm"then q.Legs[#q.Legs+1]=d
    elseif n:match("^Tail%d")or n=="Neck1"or n=="Head"or n=="Jaw"then q.Tail[#q.Tail+1]=d end
   end
   if d.Name=="Artist93_Flyer"then q.Flyer=d end
   if d.Name=="Artist98_Rowers"then q.Rowers[#q.Rowers+1]=d end
   if d.Name:find("Artist98_Sail",1,true)==1 then q.Sails[#q.Sails+1]=d end
  end
 end
 s.Extra98=q;return q
end
function Motion.render(r,s,dt,time,speed,attacking,age,windup,duration,dead)
 local q=s.Extra98 or setup(r,s)
 local beat=time*(s.Kind=="Gryphon"and 4.1 or 3.2)
 if dead then s.VehicleDeadAt=s.VehicleDeadAt or s.Time else s.VehicleDeadAt=nil end
 local fall=dead and math.clamp((s.Time-(s.VehicleDeadAt or s.Time))/.7,0,1)or 0
 local hit=attacking and math.exp(-math.max(0,age-windup)*7)*smooth(age/windup)or 0
 if q.Flyer then q.Flyer.Transform=C(0,math.sin(beat)*.10-fall*.65,0)*A(-math.min(speed,14)*.005-hit*.10,0,math.sin(time*1.5)*.025+fall*.6)end
 for _,j in q.Wings do
  local index=tonumber(j.Part1.Name:sub(-1))or 1
  local side=j.Part1.Name:sub(1,1)=="L"and 1 or -1
  local angle=math.sin(beat-(index-1)*.42)*(index==1 and .46 or index==2 and .22 or .10)
  j.Transform=A(0,0,side*(angle+fall*.2))
 end
 for _,j in q.Legs do
  local lower=j.Part1.Name:find("Lower",1,true)
  j.Transform=A((lower and .28 or -.18)+hit*.12,0,0)
 end
 for _,j in q.Tail do
  local n=j.Part1.Name
  if n=="Jaw"then j.Transform=A(hit*.18,0,0)
  elseif n=="Head"or n=="Neck1"then j.Transform=A(-hit*.10+math.sin(time*1.4)*.018,0,0)
  else j.Transform=A(0,math.sin(time*1.7+(tonumber(n:match("%d+"))or 1)*.35)*.035,0)end
 end
 for _,b in q.Dragon do
  local n=b.Name;local sign=n:sub(1,1)=="l"and 1 or -1
  if n:find("clavicle",1,true)then b.Transform=A(0,0,sign*math.sin(beat)*.20)
  elseif n:find("shoulder",1,true)then b.Transform=A(0,0,sign*math.sin(beat-.25)*.20)
  elseif n:find("forearm",1,true)then b.Transform=A(0,0,sign*math.sin(beat-.55)*.12)
  elseif n:match("^[lr]_hand%.")then b.Transform=A(0,0,sign*math.sin(beat-.8)*.07)
  elseif n:match("^tail_")then local i=tonumber(n:match("_(%d+)"))or 1;b.Transform=A(0,math.sin(time*1.55-i*.18)*.018,0)
  elseif n:match("^neck_")then local i=tonumber(n:match("_(%d+)"))or 1;b.Transform=A(math.sin(time*1.3-i*.17)*.008-hit*.008,0,0)
  elseif n:match("^jaw_")then b.Transform=A(hit*.22,0,0)
  elseif n:match("^[lr]_hip%.")then b.Transform=A(-.20-hit*.10,0,0)
  elseif n:match("^[lr]_knee%.")then b.Transform=A(.26,0,0)end
 end
 for _,j in q.Rowers do
  local strength=math.clamp(speed/4,0,1)
  local phase=s.Distance/3.4*math.pi*2
  j.Transform=C(0,math.max(0,math.sin(phase))*.14*strength,0)*A(math.sin(phase)*.27*strength,math.cos(phase)*.22*strength,0)
 end
 local breeze=math.clamp(speed/6,0,1)
 for _,j in q.Sails do
  j.Transform=A(0,math.sin(time*1.8)*(.018+.045*breeze),math.sin(time*2.1)*(.014+.02*breeze))
 end
end
return Motion