-- Damage is derived solely from the existing replicated health and construction state.
local Damage={}
local function stage(m)
 if m:GetAttribute('RTS_UnderConstruction')then return 0 end
 local hp,max=m:GetAttribute('RTS_Health')or 0,m:GetAttribute('RTS_MaxHealth')or 1
 local ratio=hp/math.max(1,max)
 return ratio<=.3 and 3 or ratio<=.55 and 2 or ratio<=.8 and 1 or 0
end
Damage.stage=stage
-- A castle's art is a few merged meshes, so no tower can be taken off it. Each stage instead blows masonry off a corner
-- and leaves a rubble pile there, with fire and smoke above it.
local CORNERS={Vector3.new(1,0,-1),Vector3.new(-1,0,1),Vector3.new(1,0,1)} -- where stage 1, 2 and 3 break
local STONE={Color3.fromRGB(121,131,139),Color3.fromRGB(92,102,112),Color3.fromRGB(74,80,86)}
local function emitter(parent,props)
 local e=Instance.new('ParticleEmitter');for k,v in props do e[k]=v end;e.Parent=parent
end
local function ramp(a,b)return NumberSequence.new(a,b)end
local function castle(record)
 local m=record.Model;local old=record.CastleDamage26;local now=stage(m)
 if old and old.Stage==now then return end
 if old and old.Folder then old.Folder:Destroy()end
 local state={Stage=now};record.CastleDamage26=state
 if now==0 then return end
 local cf,size=(m:FindFirstChild('ArtistArchitecture95')or m):GetBoundingBox()
 cf=CFrame.new(cf.Position)*m:GetPivot().Rotation
 local folder=Instance.new('Folder');folder.Name='CastleDamage26';folder.Parent=m;state.Folder=folder
 local rng=Random.new(26);local foot=-size.Y/2
 local function block(name,s,at,color)
  local p=Instance.new('Part');p.Name=name;p.Size=s;p.CFrame=at;p.Color=color;p.Material=Enum.Material.SmoothPlastic
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Parent=folder;return p
 end
 for n=1,now do
  local c=CORNERS[n];local out=Vector3.new(c.X*size.X*.5,0,c.Z*size.Z*.5)
  for _=1,7+n*2 do
   local s=rng:NextNumber(.7,2.2);local spread=Vector3.new(rng:NextNumber(-3.4,3.4),0,rng:NextNumber(-3.4,3.4))
   local lift=foot+s*.3+math.max(0,2-spread.Magnitude)*.5 -- higher in the middle of the pile
   block('Rubble',Vector3.new(s,s*.7,s*.9),cf*CFrame.new(out*.98+spread+Vector3.new(0,lift,0))*CFrame.Angles(rng:NextNumber(-.4,.4),rng:NextNumber(0,3),rng:NextNumber(-.4,.4)),STONE[rng:NextInteger(1,3)])
  end
  local seat=block('FireSeat',Vector3.new(4,.4,4),cf*CFrame.new(out*.62+Vector3.new(0,size.Y*.12,0)),STONE[3]);seat.Transparency=1
  emitter(seat,{Name='CastleFire',Texture='rbxasset://textures/particles/fire_main.dds',Color=ColorSequence.new(Color3.fromRGB(255,214,130),Color3.fromRGB(200,60,24)),LightEmission=.5,
   Rate=8+n*4,Lifetime=NumberRange.new(.5,.9),Speed=NumberRange.new(3,5),SpreadAngle=Vector2.new(14,14),Size=ramp(2,.3),Transparency=ramp(.1,1)})
  emitter(seat,{Name='CastleSmoke',Texture='rbxasset://textures/particles/smoke_main.dds',Color=ColorSequence.new(Color3.fromRGB(70,64,60)),
   Rate=2+n,Lifetime=NumberRange.new(3,4.5),Speed=NumberRange.new(4,6),SpreadAngle=Vector2.new(9,9),Size=ramp(1.5,7),Transparency=ramp(.45,1)})
  if n==3 then local l=Instance.new('PointLight');l.Color=Color3.fromRGB(255,140,60);l.Range=22;l.Brightness=1.6;l.Shadows=false;l.Parent=seat end
 end
 if old and now>old.Stage then -- only a fresh hit breaks masonry off; a castle first seen as a ruin just stands there
  local c=CORNERS[now]
  require(script.Parent.RTSBattleFX).breach((cf*CFrame.new(c.X*size.X*.42,size.Y*.1,c.Z*size.Z*.42)).Position,cf:VectorToWorldSpace(c),(cf*CFrame.new(0,foot,0)).Position.Y,STONE)
 end
end
function Damage.update(record)
 if record.Kind=='Castle'then return castle(record)end
 if record.Kind~='Building'then return end
 local m=record.Model;local level=m:GetAttribute('RTS_Level')or 1;local nextStage=stage(m)
 local state=record.BuildingDamage107
 if state and state.Stage==nextStage and state.Level==level then return end
 if state and state.Folder then state.Folder:Destroy()end
 record.BuildingDamage107={Stage=nextStage,Level=level}
 if nextStage==0 then return end
 local cf,size=m:GetBoundingBox();local folder=Instance.new('Folder');folder.Name='BuildingDamage107';folder.Parent=m
 record.BuildingDamage107.Folder=folder
 local function crack(name,s,at)
  local p=Instance.new('Part');p.Name=name;p.Size=s;p.CFrame=at;p.Color=Color3.fromRGB(59,53,46);p.Material=Enum.Material.Slate
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Parent=folder;return p
 end
 -- Fine irregular seam scars on every face, without changing the defensive silhouette.
 for _,axis in {'X','Z'}do for _,sign in {-1,1}do
  local width=axis=='X'and size.Z or size.X;local edge=(axis=='X'and size.X or size.Z)/2+.018
  for n=1,nextStage do
   local x=(n-(nextStage+1)/2)*width*.22;local h=math.min(size.Y*.24,2.8)
   for j=0,2 do
    local y=-size.Y*.08+j*h*.28;local sideways=x+(j%2==0 and-.12 or .12)
    local off=axis=='X'and Vector3.new(sign*edge,y,sideways)or Vector3.new(sideways,y,sign*edge)
    local s=axis=='X'and Vector3.new(.025,h*.42,.075)or Vector3.new(.075,h*.42,.025)
    crack('MasonryCrack',s,cf*CFrame.new(off)*CFrame.Angles(axis=='X'and .24 or 0,0,axis=='Z'and .24 or 0))
   end
  end
 end end
 if nextStage>=2 then
  local p=crack('DamageSmokeAnchor',Vector3.one*.02,cf*CFrame.new(0,size.Y*.35,0));p.Transparency=1
  local smoke=Instance.new('ParticleEmitter');smoke.Name='StructuralSmoke';smoke.Texture='rbxasset://textures/particles/smoke_main.dds';smoke.Color=ColorSequence.new(Color3.fromRGB(91,86,77))
  smoke.Rate=nextStage==3 and 3 or 1;smoke.Lifetime=NumberRange.new(1.5,2.5);smoke.Speed=NumberRange.new(.7,1.3);smoke.SpreadAngle=Vector2.new(12,12)
  smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,2)})
  smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)});smoke.Parent=p
 end
end
return Damage
