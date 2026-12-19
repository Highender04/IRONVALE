local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Licensed KayKit actors on the established gameplay anchors. Cosmetic only.
local Art={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local roles=require(script.Parent.RTSUnitArt).Roles
local sources={
 Builder="Barbarian",Repairman="Barbarian",Swordsman="Knight",Shieldman="Knight",Spearman="Knight",Halberdier="Knight",MirrorGuard="Knight",Commander="Knight",King="Knight",Knight="Knight",
 Bowman="Rogue",Longbowman="Rogue",Crossbowman="Rogue",MountedArcher="Rogue",BeastTamer="Rogue",Scout="Rogue",
 LightCavalry="Rogue_Hooded",Bandit="Rogue_Hooded",Thief="Rogue_Hooded",Bola="Rogue_Hooded",Wizard="Mage",Surgeon="Mage",Hornbearer="Mage",
}
local function link(a,b,name)
 local j=Instance.new("Motor6D");j.Name=name;j.Part0=a;j.Part1=b;j.C0=a.CFrame:ToObjectSpace(b.CFrame);j.Parent=a;return j
end
local function bounds(m)
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.98 then
  local h=p.Size/2
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=p.CFrame*V(x*h.X,y*h.Y,z*h.Z);lo=lo:Min(q);hi=hi:Max(q)end end end
 end end
 assert(lo.X<math.huge,"No visible artist geometry")
 return (lo+hi)/2,hi-lo
end
local function sanitize(m)
 for _,d in m:GetDescendants()do
  if d:IsA("LuaSourceContainer")or d:IsA("Humanoid")or d:IsA("AnimationController")or d:IsA("Constraint")or d:IsA("JointInstance")or d:IsA("Sound")or d:IsA("ParticleEmitter")or d.Name=="InitialPoses"then d:Destroy()
  elseif d:IsA("BasePart")then d.Anchored=false;d.Massless=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false end
 end
end
local function boneMap(m)
 local b={};for _,x in m:GetDescendants()do if x:IsA("Bone")then b[x.Name:match("__(.+)$")or x.Name]=x end end;return b
end
local function colorCloth(m,kind,team)
 local color=TC.pick(team,Color3.fromRGB(46,88,139),Color3.fromRGB(153,55,44))
 if kind=="King"or kind=="Commander"then color=TC.pick(team,Color3.fromRGB(39,69,112),Color3.fromRGB(137,42,34))end
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and(p:GetAttribute("Artist97_Part")or""):find("_Cape",1,true)then
  local skin=p:FindFirstChildWhichIsA("SurfaceAppearance")
  if skin then skin.ColorMap="";skin.Color=Color3.new(1,1,1)end
  if p:IsA("MeshPart")then p.TextureID=""end
  p.Color=color
 end end
end
local function propBone(name)
 if name:find("_Helmet",1,true)or name:find("_Hat",1,true)then return"head"end
 if name:find("_Cape",1,true)then return"chest"end
 if name:find("Offhand",1,true)or name:find("Shield",1,true)or name:find("Spellbook",1,true)then return"handslot.l"end
 return"handslot.r"
end
local function fitAndPlace(m,height,root,floor)
 local _,size=bounds(m);local factor=height/math.max(.01,size.Y);m:ScaleTo(m:GetScale()*factor)
 local center,sz=bounds(m)
 m:PivotTo(root.CFrame*C(0,floor+sz.Y/2,0)*C(-center)*m:GetPivot())
 return factor
end
local function accessory(model,actor,source,name,length,role)
 if not source then return end
 local isBow=role.Tool=="Bow"or role.Tool=="Longbow"
 local boneKey=isBow and"handslot.l"or"handslot.r"
 local b=boneMap(actor)[boneKey];if not b then return end
 local item=source:Clone();item.Name=name;sanitize(item)
 if not item.PrimaryPart then
  local center=bounds(item);local p=Instance.new("Part");p.Name="RootPart";p.Size=V(.01,.01,.01);p.Transparency=1;p.CFrame=C(center);p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true;p.Parent=item;item.PrimaryPart=p
 end
 local center,sz=bounds(item);item:ScaleTo(item:GetScale()*length/math.max(sz.X,sz.Y,sz.Z));center,sz=bounds(item)
 local orient=sz.Z>sz.Y and sz.Z>sz.X and A(math.pi/2,0,0)or sz.X>sz.Y and A(0,0,math.pi/2)or C()
 local raw=actor:FindFirstChild("KayKit_Knight__1H_Sword")or actor:FindFirstChild("KayKit_Rogue__Knife")or actor:FindFirstChild("KayKit_Barbarian__1H_Axe")
 local grip=b.WorldPosition
 local dir=isBow and model.PrimaryPart.CFrame.UpVector or raw and raw.CFrame.ZVector or model.PrimaryPart.CFrame.UpVector
 if not isBow and raw and dir:Dot(raw.Position-grip)<0 then dir=-dir end
 local right=model.PrimaryPart.CFrame.RightVector
 if math.abs(right:Dot(dir))>.95 then right=model.PrimaryPart.CFrame.LookVector end
 local back=right:Cross(dir).Unit;right=dir:Cross(back).Unit
 local frame=CFrame.fromMatrix(grip+dir*(isBow and 0 or length*.22),right,dir,back)
 item:PivotTo(frame*orient*C(-center)*item:GetPivot());item.Parent=model
 local root=item.PrimaryPart
 local bindIndex98=0
 for _,p in item:GetDescendants()do if p:IsA("BasePart")then
  p:SetAttribute("Artist97_RigidBone",boneKey);p:SetAttribute("Artist97_RigidOffset",b.WorldCFrame:ToObjectSpace(p.CFrame))
  p:SetAttribute("RTS_ArtistOpacity93",p.Transparency)
  if p~=root then bindIndex98+=1;link(root,p,"Artist97_"..name.."_"..p.Name.."_"..bindIndex98)end
 end end
 link(model.PrimaryPart,root,"Artist97_"..name)
end
local function horse(model,floor)
 local s=game.ServerStorage.RTSArtistLibrary93.Horse;if not s then return end
 local m=s:Clone();m.Name="ArtistHorse93";sanitize(m)
 m.PrimaryPart=m:FindFirstChild("RootPart",true)or m:FindFirstChildWhichIsA("BasePart",true)
 local _,size=bounds(m);local factor=4.0/size.Y;m:ScaleTo(m:GetScale()*factor)
 local center,sz=bounds(m);m:PivotTo(model.PrimaryPart.CFrame*C(0,floor+sz.Y/2,0)*C(-center)*m:GetPivot())
 m:SetAttribute("ArtistClip93","Horse");m:SetAttribute("ArtistClipScale93",factor);m:SetAttribute("ArtistSource93","Horse")
 for _,p in m:GetDescendants()do if p:IsA("BasePart")then
  local n=p:GetAttribute("ArtistRigidBone93");local b=n and m:FindFirstChild(n,true)
  if b and b:IsA("Bone")then p:SetAttribute("ArtistRigidOffset93",b.WorldCFrame:ToObjectSpace(p.CFrame))end
  p:SetAttribute("RTS_ArtistOpacity93",p.Transparency)
  if p~=m.PrimaryPart then link(m.PrimaryPart,p,"Artist93_Horse_"..p.Name)end
 end end
 m.Parent=model;link(model.PrimaryPart,m.PrimaryPart,"Artist93_Horse")
end
function Art.unit(model,kind,team,options)
 if model:FindFirstChild("ArtistBody97")then
  if kind=="King"then require(script.Parent.RTSKingRegalia109).apply(model,model.ArtistBody97)end
  return true
 end
 local family=sources[kind];local ss=game:FindFirstChild("ServerStorage");local lib=ss and ss:FindFirstChild("RTSArtistLibrary97")
 local source=family and lib and lib:FindFirstChild("KayKit_"..family)
 if not source or not model.PrimaryPart then return false end
 local role=roles[kind]or{};local old={}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then old[#old+1]=p end end
 local actor=source:Clone();actor.Name="ArtistBody97";sanitize(actor)
 local selected={}
 if family=="Knight"then
  if role.Tool=="Sword"or role.Tool=="ShortSword"or kind=="King"or kind=="Commander"then selected["1H_Sword"]=true end
  if role.Shield then selected[kind=="Shieldman"and"Rectangle_Shield"or"Badge_Shield"]=true end
 elseif role.Tool=="Crossbow"then selected["2H_Crossbow"]=true
 elseif family=="Mage"and kind=="Wizard"then selected["2H_Staff"]=true
 elseif kind=="Bandit"or kind=="LightCavalry"then selected.Knife=true end
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  local n=p:GetAttribute("Artist97_Part")
  if n then
   local body=n:find("_Arm",1,true)or n:find("_Leg",1,true)or n:find("_Body",1,true)or n:find("_Head",1,true)
   local clothing=n:find("_Helmet",1,true)or n:find("_Hat",1,true)or n:find("_Cape",1,true)
   if (kind=="Builder"or kind=="Repairman")and clothing then clothing=false end
   if (kind=="Surgeon"or kind=="Hornbearer")and n:find("_Hat",1,true)then clothing=false end
   if kind=="King"and n:find("_Helmet",1,true)then clothing=false end
   if not body and not clothing and not selected[n]then p.Transparency=1 end
  end
  p:SetAttribute("RTS_ArtistOpacity93",p.Transparency)
 end end
 local floor=-model.PrimaryPart.Size.Y/2
 local factor=fitAndPlace(actor,options and options.OnlyRider and 2.65 or role.Mounted and 3.1 or kind=="King"and 4.65 or 4.3,model.PrimaryPart,options and options.OnlyRider and 1.45 or role.Mounted and-.65 or floor)
 actor:SetAttribute("Artist97_ClipFamily",family:sub(1,5)=="Rogue"and"Rogue"or"Knight");actor:SetAttribute("Artist97_ClipScale",factor);actor:SetAttribute("ArtistMounted93",role.Mounted==true)
 colorCloth(actor,kind,team);actor.Parent=model
 local bones=boneMap(actor)
 for _,p in actor:GetDescendants()do if p:IsA("BasePart")then
  local n=p:GetAttribute("Artist97_Part")
  if n and not(n:find("_Arm",1,true)or n:find("_Leg",1,true)or n:find("_Body",1,true)or n:find("_Head",1,true))then
   local key=propBone(n);local b=bones[key]
   if b then p:SetAttribute("Artist97_RigidBone",key);p:SetAttribute("Artist97_RigidOffset",b.WorldCFrame:ToObjectSpace(p.CFrame))end
  end
  if p~=actor.PrimaryPart then link(actor.PrimaryPart,p,"Artist97_"..p.Name)end
 end end
 link(model.PrimaryPart,actor.PrimaryPart,"Artist97_Actor")
 if role.Mounted and not(options and options.OnlyRider)then horse(model,floor)end
 local libs=ss:FindFirstChild("RTSArtistLibrary93")
 local tools={Bow={"Bow",1.9},Longbow={"Bow",2.4},Spear={"Spear",3.6},Halberd={"Halberd",3.6},Hammer={"WarHammer",1.4}}
 local requested=tools[role.Tool]
 if kind=="Builder"or kind=="Repairman"then requested={"WarHammer",1.4}end
 if requested and libs then accessory(model,actor,libs:FindFirstChild(requested[1]),"ArtistTool97",requested[2],role)end
 local keep=role.Tool=="Horn"and{Horn=true,HornMouth=true}or role.Tool=="Blowpipe"and{Blowpipe=true,BlowpipeBinding=true}or role.Tool=="Bola"and{BolaCord=true,BolaWeight=true}or role.Tool=="Medicine"and{MedicineBag=true}or{}
 for _,p in (options and options.OnlyRider and{}or old)do
  if keep[p.Name]and bones["handslot.r"]then
   local hand=model:FindFirstChild("RHand");local off=hand and hand.CFrame:ToObjectSpace(p.CFrame)or C()
   p:SetAttribute("Artist97_RigidBone","handslot.r");p:SetAttribute("Artist97_RigidOffset",C(off.Position)*A(math.pi/2,0,0));p:SetAttribute("RTS_ArtistOpacity93",p.Transparency)
  else p.Transparency=1;p.CanQuery=false;p:SetAttribute("RTS_ArtistHidden93",true)end
 end
 if kind=="King"then require(script.Parent.RTSKingRegalia109).apply(model,actor)end
 model:SetAttribute("RTS_ArtistRoster97",true);model:SetAttribute("RTS_ArtistRoster93",true);model:SetAttribute("RTS_ArtistSource93","KayKit "..family)
 return true
end
function Art.rider(model,team)
 local ok=Art.unit(model,"Knight",team,{OnlyRider=true});if not ok then return false end
 local a=model:FindFirstChild("ArtistBody97");local mount=model:FindFirstChild("ArtistFlyer93")
 local seat=mount and mount:FindFirstChild("Torso",true);local hips=a and boneMap(a).hips
 if seat and hips then
  local target=seat.Position+model.PrimaryPart.CFrame.UpVector*.65
  a:PivotTo(C(target-hips.WorldPosition)*a:GetPivot())
  for _,j in model.PrimaryPart:GetChildren()do if j:IsA("Motor6D")and j.Part1==a.PrimaryPart then
   j.Part0=seat;j.C0=seat.CFrame:ToObjectSpace(a.PrimaryPart.CFrame);j.C1=C()
  end end
 end
 return true
end
return Art
