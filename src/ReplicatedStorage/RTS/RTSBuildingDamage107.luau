-- Damage is derived solely from the existing replicated health and construction state.
local Damage={}
local function stage(m)
 if m:GetAttribute('RTS_UnderConstruction')then return 0 end
 local hp,max=m:GetAttribute('RTS_Health')or 0,m:GetAttribute('RTS_MaxHealth')or 1
 local ratio=hp/math.max(1,max)
 return ratio<=.3 and 3 or ratio<=.55 and 2 or ratio<=.8 and 1 or 0
end
Damage.stage=stage
function Damage.update(record)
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
