-- Pass 189 (client): applies a cosmetic skin to a rendered unit/building model. Reversible and idempotent.
-- Team colour is never replaced: cloth only lerps toward the skin tone, so blue/red armies stay readable.
local Cos=require(script.Parent:WaitForChild("RTSCosmetics189"))
local V={}
local SPARK="rbxasset://textures/particles/sparkles_main.dds"
local SMOKE="rbxasset://textures/particles/smoke_main.dds"
local FIRE="rbxasset://textures/particles/fire_main.dds"
local function c3(t)return Color3.fromRGB(t[1],t[2],t[3])end
local function seq(a,b)return ColorSequence.new(a,b or a)end
local function ns(...)local k={};local v={...};for i=1,#v,2 do k[#k+1]=NumberSequenceKeypoint.new(v[i],v[i+1])end;return NumberSequence.new(k)end
local P={
 Snow={Texture=SPARK,Color=seq(Color3.fromRGB(235,245,255)),Size=ns(0,.35,1,.15),Rate=3,Life={1.5,2.5},Speed={.5,1.5},Accel=Vector3.new(0,-1.2,0),Spread=180,Light=.3},
 Gold={Texture=SPARK,Color=seq(Color3.fromRGB(255,215,110),Color3.fromRGB(255,170,40)),Size=ns(0,.3,.5,.4,1,0),Rate=4,Life={.8,1.4},Speed={.5,1.5},Accel=Vector3.new(0,1,0),Spread=180,Light=.8},
 Ember={Texture=FIRE,Color=seq(Color3.fromRGB(255,170,60),Color3.fromRGB(255,60,20)),Size=ns(0,.3,1,0),Rate=4,Life={.7,1.3},Speed={1,2.5},Accel=Vector3.new(0,2,0),Spread=40,Light=1},
 Shadow={Texture=SMOKE,Color=seq(Color3.fromRGB(70,40,110),Color3.fromRGB(20,10,30)),Size=ns(0,1,1,2.2),Rate=3,Life={1.2,2},Speed={.3,.8},Accel=Vector3.new(0,.3,0),Spread=180,Light=0,Transparency=ns(0,.6,1,1)},
 Lantern={Texture=SPARK,Color=seq(Color3.fromRGB(255,190,90),Color3.fromRGB(255,120,170)),Size=ns(0,.8,.8,.7,1,0),Rate=1.5,Life={4,6},Speed={1.5,2.5},Accel=Vector3.new(0,.4,0),Spread=25,Light=1,Box=true},
 Snowfall={Texture=SPARK,Color=seq(Color3.fromRGB(240,248,255)),Size=ns(0,.5,1,.3),Rate=8,Life={3,4},Speed={1,2},Accel=Vector3.new(0,-2,0),Spread=180,Light=.2,Box=true,Above=true},
 Forge={Texture=FIRE,Color=seq(Color3.fromRGB(255,180,70),Color3.fromRGB(255,70,20)),Size=ns(0,.5,1,0),Rate=4,Life={1.2,2},Speed={2,4},Accel=Vector3.new(0,3,0),Spread=25,Light=1,Box=true,Smoke=true},
 Petals={Texture=SPARK,Color=seq(Color3.fromRGB(255,170,210),Color3.fromRGB(255,235,240)),Size=ns(0,.35,1,.25),Rate=3,Life={1.5,2.5},Speed={.5,1.2},Accel=Vector3.new(.4,-.8,0),Spread=180,Light=.4},
 Spark={Texture=SPARK,Color=seq(Color3.fromRGB(140,200,255),Color3.fromRGB(60,120,255)),Size=ns(0,.35,.3,.45,1,0),Rate=6,Life={.25,.5},Speed={2,4},Accel=Vector3.new(0,0,0),Spread=180,Light=1},
 Fireflies={Texture=SPARK,Color=seq(Color3.fromRGB(220,255,120),Color3.fromRGB(255,220,90)),Size=ns(0,.3,.5,.45,1,0),Rate=3,Life={3,5},Speed={.3,.8},Accel=Vector3.new(0,.15,0),Spread=180,Light=1,Box=true,Above=true},
 GoldDust={Texture=SPARK,Color=seq(Color3.fromRGB(255,225,130),Color3.fromRGB(255,180,60)),Size=ns(0,.5,.5,.6,1,0),Rate=5,Life={1.5,2.5},Speed={.5,1.5},Accel=Vector3.new(0,1,0),Spread=180,Light=.9,Box=true},
}
local function rnd(t)return NumberRange.new(t[1],t[2])end
local function emitter(parent,p,scale)
 local e=Instance.new("ParticleEmitter");e.Name="Skin189";e.Texture=p.Texture;e.Color=p.Color
 local sz={};for _,k in ipairs(p.Size.Keypoints)do sz[#sz+1]=NumberSequenceKeypoint.new(k.Time,k.Value*scale)end;e.Size=NumberSequence.new(sz)
 e.Rate=p.Rate;e.Lifetime=rnd(p.Life);local motion=math.min(scale,1.3);e.Speed=NumberRange.new(p.Speed[1]*motion,p.Speed[2]*motion);e.Acceleration=p.Accel*motion
 e.SpreadAngle=Vector2.new(p.Spread,p.Spread);e.LightEmission=p.Light;e.Transparency=p.Transparency or ns(0,.1,1,1)
 e.LockedToPart=false;e.Parent=parent
 return e
end
local function bounds(model)
 local ok,cf,size=pcall(model.GetBoundingBox,model)
 if ok then return cf,size end
end
local function isCloth(p)return p:IsA("BasePart")and p.Name:find("TeamCloth",1,true)~=nil end
local function isGlow(p)return p:IsA("BasePart")and(p.Name:find("_glow2",1,true)or(p.Material==Enum.Material.Neon and not isCloth(p)))end

-- Pass 190: model skins. A skin with Models={UnitType="LibraryName"} replaces the unit's whole stud model with
-- ReplicatedStorage.RTS.StudSkins190.StudVoxel_<LibraryName>, welded to the same rig anchors (animations unchanged).
local RIG={"Pelvis","Torso","Head","LUpperArm","RUpperArm","LForearm","RForearm","LHand","RHand","LThigh","RThigh","LShin","RShin","LFoot","RFoot"}
local function rigMap(model)
 local map={}
 local function skip(p)local a=model:FindFirstChild("StudUnit189");local b=model:FindFirstChild("Skin190Actor");return(a and p:IsDescendantOf(a))or(b and p:IsDescendantOf(b))end
 for _,d in model:GetDescendants()do
  if d:IsA("Motor6D")and d.Part1 and not skip(d.Part1)then map[d.Name]=d.Part1 end
 end
 for _,n in RIG do
  for _,p in model:GetDescendants()do if p.Name==n and p:IsA("BasePart")and not skip(p)then map[n]=p;break end end
 end
 return map
end
local function unitKind(model)return model:GetAttribute("RTS_UnitType")or model:GetAttribute("RTS_SkinPreviewKind190")end
-- Pass 213: skin models arrive on demand; the second result says one is on its way (callers wait instead of giving up).
local Assets=require(script.Parent:WaitForChild("RTSAssets213"))
function V.modelFor(skin,kind)
 local name=skin and skin.Models and kind and skin.Models[kind]
 if not name then return nil,false end
 local m=Assets.find("StudSkins190","StudVoxel_"..name)
 return m,m==nil
end
local function swapModel(model,skin)
 local kind=unitKind(model)
 local src,pending=V.modelFor(skin,kind)
 if not src then return pending and"wait"or"none"end
 local old=model:FindFirstChild("StudUnit189")
 if not old then return "wait"end
 local team
 for _,p in old:GetDescendants()do if p:IsA("BasePart")and p.Name:find("TeamCloth",1,true)then team=p.Color;break end end
 local map=rigMap(model)
 local actor=src:Clone();actor.Name="Skin190Actor"
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  local key,off=p:GetAttribute("RTS_StudKey189"),p:GetAttribute("RTS_StudOffset189")
  local anchor=key and map[key]
  if not anchor or typeof(off)~="CFrame"then actor:Destroy();return "wait"end
  p.CFrame=anchor.CFrame*off
  p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  if team and p.Name:find("TeamCloth",1,true)then p.Color=team end
  local w=Instance.new("WeldConstraint");w.Part0=anchor;w.Part1=p;w.Parent=p
 end end
 for _,p in old:GetDescendants()do if p:IsA("BasePart")then p:SetAttribute("Skin190_T",p.Transparency);p.Transparency=1 end end
 actor.Parent=model
 return "ok"
end

-- Pass 190: building model skins. The visible art (ArtistArchitecture92 levels / castle ArtistArchitecture95) is hidden
-- and the skin model is fitted to the same footprint, standing on the same ground. Colliders/selection are untouched.
local function artOf(model)return model:FindFirstChild("ArtistArchitecture92")or model:FindFirstChild("ArtistArchitecture95")end
local function visibleArt(art,actor)
 local t={}
 for _,p in art:GetDescendants()do
  if p:IsA("BasePart")and p.Transparency<1 and p:GetAttribute("Skin190_T")==nil and not(actor and p:IsDescendantOf(actor))then t[#t+1]=p end
 end
 return t
end
local function swapBuilding(model,skin)
 local kind=model:GetAttribute("RTS_BuildingType")or model:GetAttribute("RTS_SkinPreviewKind190")
 local src,pending=V.modelFor(skin,kind)
 if not src then return pending and"wait"or"none"end
 local art=artOf(model);if not art then return "wait"end
 local vis=visibleArt(art);if #vis==0 then return "wait"end
 local root=model.PrimaryPart or vis[1]
 local _,yaw=root.CFrame:ToOrientation()
 local frame=CFrame.new(root.Position)*CFrame.Angles(0,yaw,0)
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
 local team
 for _,p in vis do
  local cf=frame:ToObjectSpace(p.CFrame);local h=p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=cf*Vector3.new(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
  if not team and p.Name:find("TeamCloth",1,true)then team=p.Color end
 end
 if not team then team=(model:GetAttribute("RTS_TeamId")==2)and Color3.fromRGB(144,62,49)or Color3.fromRGB(56,88,123)end
 local actor=src:Clone();actor.Name="Skin190Actor"
 -- pass 213: a skin built on the building's own art (Brainrot Borgo) carries the same mesh: line it up with that mesh
 -- exactly (scale and facing), since the art's facing can differ from the root's yaw
 local byMesh={};for _,p in vis do if p:IsA("MeshPart")and p.MeshId~=""then byMesh[p.MeshId]=byMesh[p.MeshId]or p end end
 local base,match
 for _,p in actor:GetDescendants()do
  if p:IsA("MeshPart")and byMesh[p.MeshId]and(not base or p.Size.Magnitude>base.Size.Magnitude)then base,match=p,byMesh[p.MeshId]end
 end
 if base then
  actor:ScaleTo(actor:GetScale()*match.Size.X/base.Size.X)
  actor:PivotTo(match.CFrame*base.CFrame:ToObjectSpace(actor:GetPivot()))
 else
  local _,size=actor:GetBoundingBox()
  local want=hi-lo
  actor:ScaleTo(actor:GetScale()*math.min(want.X/size.X,want.Z/size.Z)*1.02)
  local cf;cf,size=actor:GetBoundingBox();actor.WorldPivot=cf
  actor:PivotTo(frame*CFrame.new((lo.X+hi.X)/2,lo.Y+size.Y/2,(lo.Z+hi.Z)/2))
 end
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  if p.Name:find("TeamCloth",1,true)then p.Color=team end
 end end
 for _,p in vis do p:SetAttribute("Skin190_T",p.Transparency);p.Transparency=1 end
 actor.Parent=model
 return "ok"
end
-- Brainrot boats: a ship has no stud rig, so the whole visible hull is hidden and the skin model is fitted to the
-- hull's footprint and welded to its root, so it sails, bobs and turns with the ship.
local function isShip(kind)return kind~=nil and table.find(Cos.ShipKinds or{},kind)~=nil end
local function shipArt(model,root,actor)
 local t={}
 for _,p in model:GetDescendants()do
  if p:IsA("BasePart")and p~=root and p.Transparency<1 and p:GetAttribute("Skin190_T")==nil and p.Name~="Skin189"and p.Name~="TeamDisc"and not(actor and p:IsDescendantOf(actor))then t[#t+1]=p end
 end
 return t
end
local function swapShip(model,skin)
 local src,pending=V.modelFor(skin,unitKind(model))
 if not src then return pending and"wait"or"none"end
 local root=model.PrimaryPart or model:FindFirstChild("HumanoidRootPart");if not root then return "wait"end
 local vis=shipArt(model,root);if #vis==0 then return "wait"end
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
 local team
 for _,p in vis do
  local cf=root.CFrame:ToObjectSpace(p.CFrame);local h=p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=cf*Vector3.new(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
  if not team and p.Name:find("TeamCloth",1,true)then team=p.Color end
 end
 if not team then team=(model:GetAttribute("RTS_TeamId")==2)and Color3.fromRGB(144,62,49)or Color3.fromRGB(56,88,123)end
 local actor=src:Clone();actor.Name="Skin190Actor"
 local _,size=actor:GetBoundingBox()
 local want=hi-lo
 actor:ScaleTo(actor:GetScale()*math.min(want.X/size.X,want.Z/size.Z)*1.05)
 local cf;cf,size=actor:GetBoundingBox();actor.WorldPivot=cf
 actor:PivotTo(root.CFrame*CFrame.new((lo.X+hi.X)/2,lo.Y+size.Y/2,(lo.Z+hi.Z)/2))
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
  if p.Name:find("TeamCloth",1,true)then p.Color=team end
  local w=Instance.new("WeldConstraint");w.Part0=root;w.Part1=p;w.Parent=p
 end end
 for _,p in vis do p:SetAttribute("Skin190_T",p.Transparency);p.Transparency=1 end
 actor.Parent=model
 return "ok"
end
-- art can switch level (or be rebuilt) after the skin went on: keep the original art hidden under the skin
function V.maintain(model)
 local actor=model:FindFirstChild("Skin190Actor")
 if not actor then return end
 if isShip(unitKind(model))then -- hull art can arrive or rebuild late: keep it hidden under the boat
  local root=model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
  if root then for _,p in shipArt(model,root,actor)do p:SetAttribute("Skin190_T",p.Transparency);p.Transparency=1 end end
  return
 end
 if not model:GetAttribute("RTS_BuildingType")then return end
 local art=artOf(model);if not art then return end
 for _,p in visibleArt(art,actor)do p:SetAttribute("Skin190_T",p.Transparency);p.Transparency=1 end
end

function V.clear(model)
 for _,d in model:GetDescendants()do
  if d.Name=="Skin189"and(d:IsA("ParticleEmitter")or d:IsA("Attachment")or d:IsA("BasePart"))then d:Destroy()
  elseif d:IsA("BasePart")then
   local c=d:GetAttribute("Skin189_Color");if c then d.Color=c;d:SetAttribute("Skin189_Color",nil)end
   local m=d:GetAttribute("Skin189_Material");if m then d.Material=Enum.Material[m];d:SetAttribute("Skin189_Material",nil)end
   local tx=d:GetAttribute("Skin189_Texture");if tx and d:IsA("MeshPart")then d.TextureID=tx;d:SetAttribute("Skin189_Texture",nil)end
  end
 end
 local sa=model:FindFirstChild("Skin190Actor");if sa then sa:Destroy()end
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then local t=p:GetAttribute("Skin190_T");if t then p.Transparency=t;p:SetAttribute("Skin190_T",nil)end end end
 model:SetAttribute("Skin189_Applied",nil)
end

-- particles=false for viewport previews (particles do not render there)
function V.apply(model,id,particles)
 if model:GetAttribute("Skin189_Applied")==id then return end
 V.clear(model)
 local skin=id and Cos.ById[id];if not skin or(skin.Default and not skin.Models)then return end -- the default set still swaps in the Blender castle
 if skin.Models then
  local r=(skin.Target=="Buildings"and swapBuilding or isShip(unitKind(model))and swapShip or swapModel)(model,skin)
  if r=="wait"then return end -- unit art not built yet: retried by the sweep
 end
 local glowIndex=0
 for _,d in model:GetDescendants()do
  if isCloth(d)then
   d:SetAttribute("Skin189_Color",d.Color);d:SetAttribute("Skin189_Material",d.Material.Name)
   if skin.ClothLerp then local l=skin.ClothLerp;d.Color=d.Color:Lerp(Color3.fromRGB(l[1],l[2],l[3]),l[4])end
   if skin.ClothMaterial then d.Material=Enum.Material[skin.ClothMaterial]end
  elseif skin.Tex and d:IsA("MeshPart")and d.TextureID~=""and d.Transparency<1 and not isGlow(d)then
   d:SetAttribute("Skin189_Texture",d.TextureID);d.TextureID=skin.Tex
   if skin.BodyMaterial then d:SetAttribute("Skin189_Material",d.Material.Name);d.Material=Enum.Material[skin.BodyMaterial]end
  elseif skin.Glow and isGlow(d)then
   glowIndex+=1
   d:SetAttribute("Skin189_Color",d.Color);d.Color=c3(skin.Glow[(glowIndex-1)%#skin.Glow+1])
  end
 end
 local preset=skin.Particle and P[skin.Particle]
 if preset and particles~=false then
  local cf,size=bounds(model)
  local root=model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart",true)
  if cf and root then
   local building=skin.Target=="Buildings"
   local scale=building and math.clamp(size.Magnitude/12,1.4,4.5)or 3
   local host
   if building then
    host=Instance.new("Part");host.Name="Skin189";host.Anchored=true;host.CanCollide=false;host.CanQuery=false;host.CanTouch=false
    host.Transparency=1;host.CastShadow=false
    host.Size=Vector3.new(math.max(2,size.X*.8),1,math.max(2,size.Z*.8))
    host.CFrame=CFrame.new(cf.Position+Vector3.new(0,preset.Above and size.Y*.5+3 or size.Y*.45,0))
    host.Parent=model
    host:SetAttribute("Skin189_Offset",root.CFrame:ToObjectSpace(host.CFrame))
    local link=Instance.new("ObjectValue");link.Name="Skin189Root";link.Value=root;link.Parent=host
   else
    host=Instance.new("Attachment");host.Name="Skin189"
    host.Parent=root;host.WorldPosition=cf.Position+Vector3.new(0,size.Y*.1,0)
   end
   local e=emitter(host,preset,scale)
   if building then e.Shape=Enum.ParticleEmitterShape.Box;e.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume;e.Rate=preset.Rate*scale*3 else e.Rate=preset.Rate*3 end
   e.LightEmission=math.max(e.LightEmission,.6);e.Brightness=2
   if preset.Smoke then emitter(host,P.Shadow,scale*.8).Rate=1.5 end
  end
 end
 model:SetAttribute("Skin189_Applied",id)
end
-- buildings can be re-placed after the effect is created; keep the emitter slab on its building
function V.follow(model)
 local host=model:FindFirstChild("Skin189")
 if host and host:IsA("BasePart")then
  local link=host:FindFirstChild("Skin189Root");local off=host:GetAttribute("Skin189_Offset")
  if link and link.Value and link.Value.Parent and off then
   local want=link.Value.CFrame*off
   if(host.Position-want.Position).Magnitude>.5 then host.CFrame=want end
  end
 end
end
V.Presets=P
return V
