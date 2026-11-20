-- Existing Creator Store geometry only. No generated meshes are used by this module.
-- Artist sources and replacement coverage are recorded in ServerStorage.RTS92ArtistAssetReport.
local Art={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local function library()
 local storage=game:FindFirstChild("ServerStorage")
 return storage and storage:FindFirstChild("RTSArtistLibrary92")
end
local function hidden(p)
 if p and p:IsA("BasePart")then p.Transparency=1;p.CanQuery=false end
end
local function cleanPart(source)
 local p=source:Clone()
 for _,d in p:GetDescendants()do
  if not(d:IsA("DataModelMesh")or d:IsA("SurfaceAppearance")or d:IsA("Decal")or d:IsA("Texture"))then d:Destroy()end
 end
 for k in p:GetAttributes()do p:SetAttribute(k,nil)end
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.Anchored=false
 return p
end
local function bind(model,source,anchor,offset,size,name)
 if not source or not anchor then return end
 local p=cleanPart(source);p.Name=name or("Artist92_"..source.Name)
 p.Size=size or source.Size;p.CFrame=anchor.CFrame*(offset or C());p.Parent=model
 local weld=Instance.new("WeldConstraint");weld.Part0=anchor;weld.Part1=p;weld.Parent=anchor
 return p
end
local function scaledCF(cf,factor)return C(cf.Position*factor)*cf.Rotation end
local function bindDonor(model,source,donor,anchor,factor,name)
 local cf=scaledCF(donor.CFrame:ToObjectSpace(source.CFrame),factor)
 local p=bind(model,source,anchor,cf,source.Size*factor,name)
 if p then for _,m in p:GetChildren()do if m:IsA("SpecialMesh")then m.Scale*=factor;m.Offset*=factor end end end
 return p
end
local function hideNames(model,names)
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and names[p.Name]then hidden(p)end end
end
local bodyNames={
 Torso="UpperTorso",Pelvis="LowerTorso",
 LUpperArm="LeftUpperArm",RUpperArm="RightUpperArm",
 LForearm="LeftLowerArm",RForearm="RightLowerArm",
 LHand="LeftHand",RHand="RightHand",
 LThigh="LeftUpperLeg",RThigh="RightUpperLeg",
 LShin="LeftLowerLeg",RShin="RightLowerLeg",LFoot="LeftFoot",RFoot="RightFoot",
}
local function human(model,role,store)
 local donor=store:FindFirstChild("RangerEquipment");if not donor then return end
 -- Reuse downloaded articulated body segments on the established animation anchors.
 for targetName,sourceName in bodyNames do
  local target=model:FindFirstChild(targetName,true);local source=donor:FindFirstChild(sourceName,true)
  if target and source then
   local p=bind(model,source,target,C(),target.Size,"ArtistBody92_"..targetName)
   if p then p.Color=target.Color;p.Material=target.Material;hidden(target)end
  end
 end
 local head=model:FindFirstChild("Head",true);local torso=model:FindFirstChild("Torso",true)
 local knight=store:FindFirstChild("KnightEquipment");if not head or not torso or not knight then return end
 if role.Armor then
  local source=knight:FindFirstChild("ChestPlate",true);local donorTorso=knight:FindFirstChild("Torso",true)
  if source and donorTorso then
   bindDonor(model,source,donorTorso,torso,.74,"ArtistArmor92_Chest")
   hideNames(model,{ShoulderPlate=true})
   for _,side in {"L","R"}do
    local arm=model:FindFirstChild(side.."UpperArm",true)
    local sourceArm=knight:FindFirstChild(side=="L"and"Left Arm"or"Right Arm",true)
    local pauldron=sourceArm and sourceArm:FindFirstChild(side=="L"and"LeftShoulderPlate"or"RightShoulderPlate")
    if arm and pauldron then bindDonor(model,pauldron,sourceArm,arm,.54,"ArtistArmor92_"..side.."Shoulder")end
    if role.Armor=="Plate"then
     local leg=model:FindFirstChild(side.."Shin",true)
     local sourceLeg=knight:FindFirstChild(side=="L"and"Left Leg"or"Right Leg",true)
     local guard=sourceLeg and sourceLeg:FindFirstChild(side=="L"and"LeftKneeGuard"or"RightKneeGuard")
     if leg and guard then
      local p=bind(model,guard,leg,C(0,.29,-.05),guard.Size*.43,"ArtistArmor92_"..side.."Knee")
      if p then p.CFrame=leg.CFrame*C(0,.29,-.05)*(sourceLeg.CFrame:ToObjectSpace(guard.CFrame)).Rotation end
     end
    end
   end
  end
 end
 if role.Hat=="Visor"then
  local source=knight:FindFirstChild("Helmet",true);local donorHead=knight:FindFirstChild("Head",true)
  if source and donorHead and bindDonor(model,source,donorHead,head,.91,"ArtistArmor92_Helmet")then
   hideNames(model,{HelmetDome=true,HelmetBand=true,NasalGuard=true,Visor=true,EyeSlit=true,VisorBreath=true})
  end
 elseif role.Hat=="Hood"then
  local hood=donor:FindFirstChild("Hood");local handle=hood and hood:FindFirstChild("Handle")
  local sourceHead=donor:FindFirstChild("Head")
  if handle and sourceHead then
   local p=bindDonor(model,handle,sourceHead,head,.74,"ArtistCloth92_Hood")
   if p then
    p.Color=role.Cloth=="Scholar"and Color3.fromRGB(69,82,110)or Color3.fromRGB(83,104,72)
    local cloth=p:FindFirstChildWhichIsA("SpecialMesh");if cloth then cloth.TextureId="";cloth.VertexColor=Vector3.new(1,1,1)end
    hideNames(model,{CapCrown=true,HoodBack=true,HoodSide=true})
   end
  end
 end
end
local function equipment(model,role,store)
 local weapons=store:FindFirstChild("Weapons");local hand=model:FindFirstChild("RHand",true)
 if hand and weapons then
  local id,factor,offset
  if role.Tool=="Sword"then id,factor,offset="Sword",.78,C(0,1.15,0)*A(math.pi/2,0,0)
  elseif role.Tool=="ShortSword"then id,factor,offset="Knife",1.25,C(0,.85,0)*A(math.pi/2,0,0)
  elseif role.Tool=="Staff"then id,factor,offset="Staff",.95,C(0,1.1,0)*A(math.pi/2,0,0)
  elseif role.Tool=="Bow"or role.Tool=="Longbow"then id,factor,offset="Bow",role.Tool=="Longbow"and 1.12 or .84,C(0,0,-.18)*A(-math.pi/2,0,0)end
  local source=id and weapons:FindFirstChild(id)
  if source and bind(model,source,hand,offset,source.Size*factor,"ArtistWeapon92_"..id)then
   if id=="Sword"or id=="Knife"then hideNames(model,{SwordGrip=true,SwordGuard=true,SwordBlade=true,SwordFuller=true,SwordPoint=true,SwordPommel=true})
   elseif id=="Bow"then hideNames(model,{BowLimb=true,BowGrip=true})
   elseif id=="Staff"then
    hideNames(model,{AshStaff=true,StaffBinding=true,StaffEmber=true,StaffShaft=true,StaffHead=true,StaffFinial=true,StaffOrb=true,StaffBand=true})
    local projectile=model:FindFirstChild("RTS_ProjectileMuzzle",true);local rendered=model:FindFirstChild("ArtistWeapon92_Staff")
    if projectile and rendered then projectile.Parent=hand;projectile.Position=hand.CFrame:PointToObjectSpace(rendered.CFrame:PointToWorldSpace(V(0,0,-rendered.Size.Z*.46)))end
   end
  end
 end
 local shield=model:FindFirstChild("Shield",true)
 if shield then
  local source
  local factor
  if role.Shield=="Round"then source=weapons and weapons:FindFirstChild("Shield");factor=.42
  else local knight=store:FindFirstChild("KnightEquipment");source=knight and knight:FindFirstChild("Meshes/MedivalShield",true);factor=role.Shield=="Tower"and .74 or .56 end
  if source and bind(model,source,shield,C(0,0,-.05),source.Size*factor,"ArtistShield92")then
   hideNames(model,{Shield=true,ShieldBoss=true,ShieldRimTop=true,ShieldRim=true,ShieldCharge=true,ShieldPaint=true,KitePoint=true})
  end
 end
end
local function horse(model,store)
 local donor=store:FindFirstChild("HorseEquipment")
 local body=model:FindFirstChild("HorseBody",true)
 local origin=donor and donor:FindFirstChild("Torso")
 if not body or not origin then return end
 local motor={}
 for _,m in model:GetDescendants()do if m:IsA("Motor6D")then motor[m.Name]=m.Part1 end end
 local map={Torso=body,Head=model:FindFirstChild("HorseHead",true),Tail=model:FindFirstChild("HorseTail",true),
 Saddle=body,Rein=model:FindFirstChild("HorseHead",true),Eyes=model:FindFirstChild("HorseHead",true),Mane=body,
 LeftFore=motor.HorseFLHip,RightFore=motor.HorseFRHip,LeftHind=motor.HorseHLHip,RightHind=motor.HorseHRHip,
 LFCannon=motor.HorseFLKnee,RFCannon=motor.HorseFRKnee,LHCannon=motor.HorseHLKnee,RHCannon=motor.HorseHRKnee,
 ["Left Arm"]=motor.HorseFLAnkle,["Right Arm"]=motor.HorseFRAnkle,["Left Leg"]=motor.HorseHLAnkle,["Right Leg"]=motor.HorseHRAnkle}
 local original={}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then original[#original+1]=p end end
 local frame=body.CFrame*A(0,math.pi,0);local count=0
 for name,anchor in map do
  local source=donor:FindFirstChild(name)
  if source and source:IsA("BasePart")and anchor then
   local desired=frame*scaledCF(origin.CFrame:ToObjectSpace(source.CFrame),.56)
   local p=bind(model,source,anchor,anchor.CFrame:ToObjectSpace(desired),source.Size*.56,"ArtistHorse92_"..name)
   if p then
    for _,m in p:GetChildren()do if m:IsA("SpecialMesh")then m.Scale*=.56;m.Offset*=.56 end end
    count+=1
   end
  end
 end
 if count>10 then for _,p in original do
  local n=p.Name
  if n:match("^Horse")or n=="Mane"or n=="Noseband"or n=="BridleCheek"or n=="Saddle"or n=="SaddleCantle"or n=="SaddleGirth"or n=="StirrupLeather"or n=="StirrupIron"or n=="Chamfron"then hidden(p)end
 end end
end
local function siegeWheels(model,store)
 local source=store:FindFirstChild("SiegeWheelEquipment");local rim=source and source:FindFirstChild("Rim")
 if not rim then return end
 local wheels={};for _,p in model:GetDescendants()do if p:IsA("BasePart")and p.Name=="Wheel"then wheels[#wheels+1]=p end end
 for _,wheel in wheels do
  local factor=math.max(wheel.Size.Y,wheel.Size.Z)/math.max(rim.Size.X,rim.Size.Y)
  local orientation=A(0,math.pi/2,0)
  for _,src in source:GetChildren()do if src:IsA("BasePart")then
   bind(model,src,wheel,orientation*scaledCF(rim.CFrame:ToObjectSpace(src.CFrame),factor),src.Size*factor,"ArtistSiege92_"..src.Name)
  end end
  hidden(wheel)
 end
 hideNames(model,{WheelSpoke=true})
end
function Art.unit(model,kind,team)
 if model:FindFirstChild("ArtistModel92")then return end
 local store=library();if not store then return end
 local roles=require(script.Parent.RTSUnitArt).Roles;local role=roles[kind]
 if not role or role.Beast then return end
 local marker=Instance.new("Folder");marker.Name="ArtistModel92";marker.Parent=model
 if role.Siege then siegeWheels(model,store);return end
 human(model,role,store)
 equipment(model,role,store)
 if role.Mounted then horse(model,store)end
end
local retained={Banner=true,Flag=true,Target=true,Anvil=true,MedicalCross=true,MedicalBoard=true,Trough=true,Hay=true,StallDivider=true}
local function retain(p)
 for token in retained do if p.Name:find(token,1,true)then return true end end
 return false
end
local building0
function Art.building(model,kind)
 local r=building0(model,kind)
 local newer=script.Parent:FindFirstChild("RTSArchitecture98") -- pass189: stud overlay for field kinds (Well, yards)
 if newer then local a=require(newer);if a.studOverlay then a.studOverlay(model,kind)end end
 return r
end
building0=function(model,kind)
 local newer=script.Parent:FindFirstChild("RTSArchitecture98")
 if newer then
  local architecture=require(newer)
  if architecture.usesNative(kind)then
   architecture.styleNative(model,kind)
   if kind=="Outpost"and model.PrimaryPart and not model.PrimaryPart:FindFirstChild("RTS_ArtistMuzzle92")then
    local muzzle=Instance.new("Attachment")
    muzzle.Name="RTS_ArtistMuzzle92";muzzle.Position=V(0,7.72326851,-2.32800794);muzzle.Parent=model.PrimaryPart
   end
   return false
  end
  if architecture.building(model,kind)then return true end
 end
 local store=library();local source=store and store:FindFirstChild(kind);local root=model.PrimaryPart
 if not source or not root or kind=="Castle"or model:FindFirstChild("ArtistArchitecture92")then return false end
 local def=require(script.Parent.Constants).Buildings[kind];if not def then return false end
 local originals={};local floor=math.huge
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then
  originals[#originals+1]=p
  if p.Transparency<1 then
   local cf=root.CFrame:ToObjectSpace(p.CFrame)
   local extent=math.abs(cf.RightVector.Y)*p.Size.X/2+math.abs(cf.UpVector.Y)*p.Size.Y/2+math.abs(cf.LookVector.Y)*p.Size.Z/2
   floor=math.min(floor,cf.Y-extent)
  end
 end end
 if floor==math.huge then floor=-root.Size.Y/2 end
 local group=Instance.new("Model");group.Name="ArtistArchitecture92";group.Parent=model
 local baseSize
 local function layer(asset,number)
  local rendered=asset:Clone();rendered.Name="ArtistLevel92_"..number
  local _,size=rendered:GetBoundingBox()
  local factor=math.min(def.Size.X*.97/size.X,def.Size.Z*.97/size.Z,def.Size.Y*1.20/size.Y)
  rendered:ScaleTo(rendered:GetScale()*factor)
  local bounds,s=rendered:GetBoundingBox()
  rendered:PivotTo(root.CFrame*C(0,floor+s.Y/2,0)*bounds:ToObjectSpace(rendered:GetPivot()))
  for _,p in rendered:GetDescendants()do if p:IsA("BasePart")then
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=true
   p:SetAttribute("RTS_ArtistOpacity92",p.Transparency)
  end end
  require(script.Parent.RTSMedievalStyle95).model(rendered,kind)
 rendered.Parent=group
  return s
 end
 baseSize=layer(source,1)
 local upgrade=store:FindFirstChild(kind.."_Level2")
 if upgrade then layer(upgrade,2)end
 for _,p in originals do if not retain(p)then p.Transparency=1 end end
 Art.level(model,model:GetAttribute("RTS_Level")or 1)
 -- Cosmetic origin follows the imported firing deck/upper room, not the hidden old roof.
 if kind=="Watchtower"or kind=="WallTower"or kind=="WizardTower"or kind=="Keep"or kind=="Outpost"or kind=="SkywardTower"then
  local a=Instance.new("Attachment");a.Name="RTS_ArtistMuzzle92";a.Position=V(0,floor+baseSize.Y*(kind=="WizardTower"and .64 or kind=="SkywardTower"and .94 or .77),-math.min(baseSize.Z*.12,1));a.Parent=root
 end
 return true
end
function Art.level(model,level)
 local newer=script.Parent:FindFirstChild("RTSArchitecture98");if newer and require(newer).level(model,level)then return end
 local f=model:FindFirstChild("ArtistArchitecture92");if not f then return end
 local chosen=level>=2 and f:FindFirstChild("ArtistLevel92_2")or f:FindFirstChild("ArtistLevel92_1")
 for _,layer in f:GetChildren()do
  for _,p in layer:GetDescendants()do if p:IsA("BasePart")then
   p.Transparency=(layer==chosen and not p:GetAttribute("RTS_StudNativeHidden189"))and(p:GetAttribute("RTS_ArtistOpacity92")or 0)or 1 -- pass189: stud overlay keeps the old art hidden
   p.CanQuery=layer==chosen
  end end
 end
 f:SetAttribute("DisplayedLevel92",level)
end
return Art
