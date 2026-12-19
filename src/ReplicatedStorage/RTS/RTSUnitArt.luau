local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Authored miniature unit silhouettes. Used only for public visual blueprints and portraits.
local Art={}
Art.Version=81
local Materials=require(script.Parent.RTSMaterials)
local V=Vector3.new
local C=CFrame.new
local A=CFrame.Angles
local P={
 Steel=Color3.fromRGB(176,185,188),Mail=Color3.fromRGB(102,117,124),Edge=Color3.fromRGB(213,214,201),
 Skin=Color3.fromRGB(215,175,137),Hair=Color3.fromRGB(77,52,37),Leather=Color3.fromRGB(99,67,43),
 Wood=Color3.fromRGB(145,112,74),DarkWood=Color3.fromRGB(85,64,46),Cream=Color3.fromRGB(229,218,185),
 Boot=Color3.fromRGB(64,49,40),Gold=Color3.fromRGB(207,168,80),Dark=Color3.fromRGB(39,38,36),
}
Art.Roles={
 Builder={Hat="Cap",Cloth="Cream",Tool="Hammer",Apron=true},
 Repairman={Hat="RolledCap",Cloth="Olive",Tool="Mallet",Apron=true,Beard=true},
 Surgeon={Hat="LinenCap",Cloth="Cream",Tool="Medicine",Cape=true},
 Swordsman={Hat="Nasal",Armor="Mail",Tool="Sword",Shield="Kite"},
 Spearman={Hat="Nasal",Cloth="Team",Tool="Spear",Shield="Round"},
 Shieldman={Hat="Kettle",Armor="Mail",Tool="ShortSword",Shield="Tower"},
 Halberdier={Hat="Sallet",Armor="Mail",Tool="Halberd"},
 Bowman={Hat="Hood",Cloth="Team",Tool="Bow",Quiver=true},
 Longbowman={Hat="ArcherCap",Cloth="Olive",Tool="Longbow",Quiver=true},
 Crossbowman={Hat="Kettle",Armor="Brigandine",Tool="Crossbow",Quiver=true},
 Scout={Hat="Hood",Cloth="Olive",Tool="Spear",Mounted=true,Coat="Dun"},
 LightCavalry={Hat="Nasal",Cloth="Team",Tool="Sword",Shield="Round",Mounted=true,Coat="Chestnut"},
 Knight={Hat="Visor",Armor="Plate",Tool="Sword",Shield="Kite",Mounted=true,Coat="Bay"},
 MountedArcher={Hat="ArcherCap",Cloth="Olive",Tool="Bow",Quiver=true,Mounted=true,Coat="Bay"},
 King={Hat="Crown",Armor="Plate",Tool="Sword",Cape=true,Beard=true},
 BatteringRam={Siege=true},Catapult={Siege=true},Trebuchet={Siege=true},WarWagon={Siege=true},
 SiegeCrew={Hat="Cap",Cloth="Cream",Apron=true},
}
Art.Roles.Wizard={Hat="Hood",Cloth="Scholar",Tool="Staff",Cape=true}
Art.Roles.MirrorGuard={Hat="Visor",Armor="Plate",Tool="ShortSword",Shield="Tower",Cape=true}
Art.Roles.Bandit={Hat="Hood",Cloth="Olive",Tool="ShortSword"}
Art.Roles.Thief={Hat="Hood",Cloth="Olive",Tool="None"}
Art.Roles.Commander={Hat="Nasal",Armor="Mail",Tool="Sword",Cape=true}
Art.Roles.Hornbearer={Hat="Cap",Cloth="Team",Tool="Horn",Cape=true}
Art.Roles.Bola={Hat="Hood",Cloth="Olive",Tool="Bola"}
Art.Roles.Ballista={Siege=true}
Art.Roles.BeastTamer={Hat="Hood",Cloth="Olive",Tool="Blowpipe",Cape=true}
Art.Roles.WarHound={Beast=true}
-- Marines reuse the Swordsman and Crossbowman rigs; their stud art is StudVoxel_Marine/_MarineGunner.
Art.Roles.Marine=Art.Roles.Swordsman
Art.Roles.MarineGunner=Art.Roles.Crossbowman
local function material(p,m)
 p.Material=m or Enum.Material.SmoothPlastic
 Materials.apply(p,"Unit")
end
local function part(model,name,size,cf,color,mat,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color or P.Dark
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=size.X*size.Y*size.Z>.20;p.CastShadow=size.X*size.Y*size.Z>.12
 if shape then p.Shape=shape end
 material(p,mat);p.Parent=model;return p
end
local function link(parent,child,name,cf)
 local j=Instance.new("Motor6D");j.Name=name;j.Part0=parent;j.Part1=child
 j.C0=parent.CFrame:ToObjectSpace(cf);j.C1=child.CFrame:ToObjectSpace(cf);j.Parent=parent;return j
end
local function fixed(parent,name,size,offset,color,mat,shape)
 local p=part(parent.Parent,name,size,parent.CFrame*offset,color,mat,shape)
 local w=Instance.new("WeldConstraint");w.Part0=parent;w.Part1=p;w.Parent=p;return p
end
local function beam(model,name,a,b,color,width)
 local b0=Instance.new("Beam");b0.Name=name;b0.Attachment0=a;b0.Attachment1=b;b0.Width0=width;b0.Width1=width
 b0.Color=ColorSequence.new(color);b0.FaceCamera=true;b0.Segments=1;b0.LightInfluence=1;b0.Parent=model;return b0
end
local function at(p,pos)
 local a=Instance.new("Attachment");a.Position=pos or V();a.Parent=p;return a
end
local function rod(parent,name,a,b,width,color,mat)
 local d=b-a
 return fixed(parent,name,V(width,width,d.Magnitude),CFrame.lookAt((a+b)*.5,b),color,mat)
end
local function pointPair(parent,name,width,height,depth,offset,color,mat,down)
 local sign=down and 1 or -1
 for side=-1,1,2 do
  local rotation=CFrame.fromMatrix(V(),V(0,0,side),V(side,0,0),V(0,sign,0))
  if sign<0 then rotation=CFrame.fromMatrix(V(),V(0,0,-side),V(side,0,0),V(0,-1,0))end
  local p=fixed(parent,name,V(depth,width/2,height),offset*C(side*width/4,0,0)*rotation,color,mat)
  local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Wedge;mesh.Parent=p
 end
end
local function shield(hand,style,team)
 local round=style=="Round"
 local h=style=="Tower"and 2.15 or 1.30
 local face=fixed(hand,"Shield",round and V(.18,1.32,1.32)or V(.9,h,.18),C(-.12,style=="Kite"and .22 or 0,-.30)*A(0,-.20,-.08),team,Enum.Material.Fabric,round and Enum.PartType.Cylinder or nil)
 if round then
  fixed(face,"ShieldBoss",V(.12,.25,.25),C(.15,0,0),P.Steel,Enum.Material.Metal,Enum.PartType.Ball)
  fixed(face,"ShieldPaint",V(.035,.9,.10),C(.105,0,0),P.Cream,Enum.Material.Fabric)
 else
  fixed(face,"ShieldBoss",V(.25,.25,.12),C(0,0,-.14),P.Steel,Enum.Material.Metal,Enum.PartType.Ball)
  fixed(face,"ShieldRimTop",V(.98,.075,.12),C(0,h/2,-.11),P.Edge,Enum.Material.Metal)
  for _,x in {-.5,.5}do fixed(face,"ShieldRim",V(.065,h,.12),C(x*.90,0,-.11),P.Edge,Enum.Material.Metal)end
  fixed(face,"ShieldCharge",V(.13,h*.66,.05),C(0,0,-.13),P.Cream,Enum.Material.Fabric)
  if style=="Kite"then pointPair(face,"KitePoint",.9,.55,.18,C(0,-h/2-.275,0),team,Enum.Material.Fabric,true)end
 end
end
local function blade(hand,short,royal)
 local len=short and 1.55 or 2.15
 fixed(hand,"SwordGrip",V(.16,.62,.18),C(0,.05,0),P.Leather,Enum.Material.Leather)
 fixed(hand,"SwordGuard",V(.72,.11,.20),C(0,.40,0),royal and P.Gold or P.Steel,Enum.Material.Metal)
 fixed(hand,"SwordBlade",V(.20,len,.09),C(0,.46+len/2,0),P.Edge,Enum.Material.Metal)
 fixed(hand,"SwordFuller",V(.045,len*.84,.015),C(0,.46+len/2,-.055),P.Steel,Enum.Material.Metal)
 pointPair(hand,"SwordPoint",.20,.30,.09,C(0,.46+len+.15,0),P.Edge,Enum.Material.Metal,false)
 fixed(hand,"SwordPommel",V(.24,.24,.24),C(0,-.34,0),royal and P.Gold or P.Steel,Enum.Material.Metal,Enum.PartType.Ball)
end
local function bow(hand,long)
 local h=long and 2.35 or 1.65
 local prev=V(0,0,-.18);local tips={}
 for side=-1,1,2 do
  prev=V(0,0,-.18)
  for n=1,3 do
   local point=V(0,side*h*n/3,-.18+.47*(n/3)^2)
   rod(hand,"BowLimb",prev,point,.105,P.Wood,Enum.Material.Wood)
   prev=point
  end
  tips[#tips+1]=at(hand,prev)
 end
 local nock=part(hand.Parent,"BowNock",V(.06,.06,.06),hand.CFrame*C(0,0,.25),P.Cream)
 nock.Transparency=1;link(hand,nock,"BowDraw",nock.CFrame)
 local middle=at(nock)
 beam(hand.Parent,"BowString",tips[1],middle,P.Cream,.025)
 beam(hand.Parent,"BowString",middle,tips[2],P.Cream,.025)
 fixed(hand,"BowGrip",V(.15,.40,.18),C(0,0,-.18),P.Leather,Enum.Material.Leather)
 local arrow=fixed(nock,"HeldArrow",V(.055,.055,2.5),C(0,0,-.95),P.Wood,Enum.Material.Wood)
 fixed(arrow,"ArrowFletching",V(.19,.09,.33),C(0,0,1.05),P.Cream,Enum.Material.Fabric)
end
local function crossbow(hand)
 local stock=fixed(hand,"CrossbowStock",V(.23,.26,2.05),C(0,.07,-.57),P.Wood,Enum.Material.Wood)
 rod(stock,"CrossbowLimb",V(-1.05,0,-.58),V(0,0,-.90),.11,P.Mail,Enum.Material.Metal)
 rod(stock,"CrossbowLimb",V(0,0,-.90),V(1.05,0,-.58),.11,P.Mail,Enum.Material.Metal)
 local mid=at(stock,V(0,.16,.45))
 beam(hand.Parent,"CrossbowString",at(stock,V(-1.05,0,-.58)),mid,P.Cream,.025)
 beam(hand.Parent,"CrossbowString",mid,at(stock,V(1.05,0,-.58)),P.Cream,.025)
 fixed(stock,"HeldBolt",V(.055,.06,1.3),C(0,.19,-.15),P.Edge,Enum.Material.Metal)
 fixed(stock,"CrossbowStirrup",V(.62,.1,.28),C(0,0,-1.18),P.Mail,Enum.Material.Metal)
end
local function pole(hand,halberd)
 local shaft=fixed(hand,"PoleShaft",V(.13,5.5,.13),C(0,1.05,0),P.Wood,Enum.Material.Wood)
 pointPair(shaft,"SpearBlade",.28,.82,.10,C(0,3.10,0),P.Edge,Enum.Material.Metal,false)
 if halberd then
  local axe=fixed(shaft,"HalberdAxe",V(.80,.75,.12),C(.37,2.62,0)*A(0,0,-.15),P.Steel,Enum.Material.Metal)
  local bevel=Instance.new("SpecialMesh");bevel.MeshType=Enum.MeshType.Wedge;bevel.Parent=axe
  fixed(shaft,"HalberdHook",V(.60,.12,.14),C(-.28,2.72,0)*A(0,0,.28),P.Mail,Enum.Material.Metal)
 end
 fixed(shaft,"PoleGrip",V(.18,.65,.18),C(0,-1.05,0),P.Leather,Enum.Material.Leather)
end
local function helmet(head,kind,team)
 if kind=="Crown"then
  fixed(head,"RoyalCirclet",V(1.35,.20,1.22),C(0,.46,0),P.Gold,Enum.Material.Metal)
  for x=-1,1 do fixed(head,"CrownFleur",V(.18,.42,.16),C(x*.48,.70,-.43),P.Gold,Enum.Material.Metal)end
  fixed(head,"CrownJewel",V(.19,.23,.09),C(0,.48,-.65),Color3.fromRGB(99,143,158),Enum.Material.Glass)
 elseif kind=="Nasal"or kind=="Kettle"or kind=="Sallet"or kind=="Visor"then
  fixed(head,"HelmetDome",V(1.46,.92,1.39),C(0,.48,.02),P.Steel,Enum.Material.Metal,Enum.PartType.Ball)
  if kind=="Kettle"then
   fixed(head,"KettleBrim",V(.12,1.84,1.80),C(0,.35,0)*A(0,0,math.pi/2),P.Mail,Enum.Material.Metal,Enum.PartType.Cylinder)
  elseif kind=="Sallet"then
   fixed(head,"SalletTail",V(1.30,.38,.65),C(0,.20,.62)*A(-.30,0,0),P.Mail,Enum.Material.Metal)
  else
   fixed(head,"HelmetBand",V(1.39,.13,1.35),C(0,.29,.02),P.Mail,Enum.Material.Metal)
   fixed(head,"NasalGuard",V(.10,.58,.09),C(0,.05,-.65),P.Steel,Enum.Material.Metal)
  end
  if kind=="Visor"then
   fixed(head,"Visor",V(1.23,.70,.18),C(0,-.02,-.57),P.Steel,Enum.Material.Metal)
   fixed(head,"EyeSlit",V(.85,.055,.025),C(0,.17,-.68),P.Dark)
   for x=-1,1 do fixed(head,"VisorBreath",V(.035,.12,.025),C(x*.20,-.12,-.68),P.Dark)end
  end
 else
  local color=kind=="LinenCap"and P.Cream or kind=="Hood"and team:Lerp(P.Dark,.30)or kind=="ArcherCap"and Color3.fromRGB(90,105,69)or P.Leather
  fixed(head,"CapCrown",V(1.40,.55,1.37),C(0,.58,.06)*A(0,0,kind=="RolledCap"and -.12 or .06),color,Enum.Material.Fabric,Enum.PartType.Ball)
  if kind=="Hood"then
   fixed(head,"HoodBack",V(1.35,1.30,.22),C(0,.05,.60),color,Enum.Material.Fabric)
   for _,x in {-1,1}do fixed(head,"HoodSide",V(.19,.95,.86),C(x*.64,-.02,.19),color,Enum.Material.Fabric)end
  elseif kind=="ArcherCap"then
   fixed(head,"CapBrim",V(1.40,.09,.54),C(0,.36,-.47)*A(.1,0,-.06),color,Enum.Material.Fabric)
  else
   fixed(head,"CapSeam",V(1.31,.10,1.28),C(0,.39,.04),color:Lerp(P.Cream,.20),Enum.Material.Fabric)
  end
 end
end
local function human(model,root,kind,team,offset,prefix)
 local role=Art.Roles[kind]or Art.Roles.Swordsman
 local base=root.CFrame*C(offset or V());prefix=prefix or ""
 local function body(name,size,pos,color,mat)
  local p=part(model,prefix..name,size,base*C(pos),color,mat);p.CanQuery=true;return p
 end
 local cloth=role.Cloth=="Cream"and P.Cream or role.Cloth=="Olive"and Color3.fromRGB(115,123,83)or role.Cloth=="Scholar"and Color3.fromRGB(62,73,102)or team
 local mail=role.Armor=="Plate"and P.Steel or role.Armor=="Mail"and P.Mail or cloth
 local pelvis=body("Pelvis",V(1.30,.50,.72),V(0,-.63,0),P.Leather,Enum.Material.Leather)
 local torso=body("Torso",V(1.50,1.48,.86),V(0,.29,0),mail,role.Armor and Enum.Material.Metal or Enum.Material.Fabric)
 link(root,pelvis,prefix.."Root",base*C(0,-.72,0))
 link(pelvis,torso,prefix.."Spine",base*C(0,-.47,0))
 local sculpt=Instance.new("SpecialMesh");sculpt.MeshType=Enum.MeshType.Torso;sculpt.Parent=torso
 local head=body("Head",V(1.12,1.24,1.08),V(0,1.77,-.01),P.Skin)
 local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Head;mesh.Scale=V(1,1,1);mesh.Parent=head
 link(torso,head,prefix.."Neck",base*C(0,1.12,0))
 for _,x in {-1,1}do
  fixed(head,"Ear",V(.16,.29,.20),C(x*.62,-.04,.02),P.Skin,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
  fixed(head,"Eye",V(.085,.11,.035),C(x*.21,.10,-.54),P.Dark)
  fixed(head,"Brow",V(.23,.045,.035),C(x*.21,.25,-.55)*A(0,0,x*.06),P.Hair)
 end
 local nose=fixed(head,"Nose",V(.14,.19,.16),C(0,-.04,-.58),P.Skin)
 local nm=Instance.new("SpecialMesh");nm.MeshType=Enum.MeshType.Wedge;nm.Parent=nose
 fixed(head,"Mouth",V(.22,.035,.025),C(0,-.26,-.54),Color3.fromRGB(126,82,64))
 fixed(head,"HairNape",V(1.06,.46,.22),C(0,.12,.51),P.Hair)
 if role.Beard then
  fixed(head,"Beard",V(.69,.38,.19),C(0,-.40,-.49),kind=="King"and Color3.fromRGB(101,87,71)or P.Hair)
 end
 helmet(head,role.Hat,kind=="Wizard"and Color3.fromRGB(79,97,125)or team)
 if kind=="Wizard"then
  fixed(torso,"ScholarCollar",V(1.13,.16,.91),C(0,.62,0),P.Cream,Enum.Material.Fabric)
  fixed(torso,"ScholarClasp",V(.18,.24,.08),C(0,.42,-.47),P.Gold,Enum.Material.Metal)
 elseif kind=="Commander"then
  fixed(head,"OfficerHorsehair",V(.25,.38,1.15),C(0,1,.07),team,Enum.Material.Fabric)
 elseif kind=="Thief"then
  fixed(head,"FaceWrap",V(.95,.24,.12),C(0,-.22,-.58),Color3.fromRGB(74,79,57),Enum.Material.Fabric)
 end
 fixed(torso,"Belt",V(1.56,.18,.85),C(0,-.61,0),P.Leather,Enum.Material.Leather)
 fixed(torso,"Buckle",V(.21,.20,.07),C(0,-.61,-.46),P.Gold,Enum.Material.Metal)
 fixed(torso,"Tabard",V(.82,1.12,.045),C(0,-.03,-.46),team,Enum.Material.Fabric)
 if role.Armor then
  for _,x in {-1,1}do fixed(torso,"ShoulderPlate",V(.52,.28,.72),C(x*.80,.63,0)*A(0,0,x*-.20),P.Steel,Enum.Material.Metal,Enum.PartType.Ball)end
 end
 for _,x in {-1,1}do
  local skirt=fixed(pelvis,"CoatHem",V(.59,.61,.79),C(x*.34,-.36,0)*A(0,0,x*.08),team,Enum.Material.Fabric)
 end
 if role.Apron then
  fixed(torso,"LeatherApron",V(.93,1.52,.08),C(0,-.38,-.47),P.Leather,Enum.Material.Leather)
  fixed(torso,"ApronStrap",V(.12,1.0,.07),C(-.26,.48,-.47)*A(0,0,-.3),P.Leather,Enum.Material.Leather)
  fixed(pelvis,"ToolPouch",V(.41,.46,.32),C(-.77,-.10,.12),P.Leather,Enum.Material.Leather)
 end
 if kind=="Surgeon"then
  fixed(torso,"HealerMarkV",V(.15,.55,.05),C(0,.06,-.48),Color3.fromRGB(147,52,43),Enum.Material.Fabric)
  fixed(torso,"HealerMarkH",V(.48,.15,.05),C(0,.06,-.49),Color3.fromRGB(147,52,43),Enum.Material.Fabric)
  fixed(pelvis,"MedicineBag",V(.58,.59,.31),C(-.75,-.15,.1),P.Leather,Enum.Material.Leather)
 end
 local hands={}
 for _,side in {-1,1}do
  local name=side==-1 and "L"or"R"
  local shoulder=V(side*.93,.65,0)
  local upper=body(name.."UpperArm",V(.49,.86,.56),V(side*.97,.21,0),role.Armor=="Plate"and P.Steel or role.Armor and P.Mail or cloth,role.Armor and Enum.Material.Metal or Enum.Material.Fabric)
  link(torso,upper,prefix..name.."Shoulder",base*C(shoulder))
  local fore=body(name.."Forearm",V(.43,.72,.46),V(side*1.01,-.55,-.07),role.Armor=="Plate"and P.Steel or role.Armor and P.Leather or P.Skin,role.Armor=="Plate"and Enum.Material.Metal or role.Armor and Enum.Material.Leather or Enum.Material.SmoothPlastic)
  link(upper,fore,prefix..name.."Elbow",base*C(side*1.0,-.22,0))
  local hand=part(model,prefix..name.."Hand",V(.42,.38,.43),fore.CFrame*C(0,-.48,-.02),P.Skin,Enum.Material.SmoothPlastic,Enum.PartType.Ball);link(fore,hand,prefix..name.."Wrist",fore.CFrame*C(0,-.36,0));hands[name]=hand
  fixed(fore,"Cuff",V(.46,.12,.49),C(0,-.28,0),P.Leather,Enum.Material.Leather)
  local mounted=role.Mounted
  local thighPos=mounted and V(side*.66,-.96,-.24)or V(side*.39,-1.25,0)
  local shinPos=mounted and V(side*.83,-1.58,-.44)or V(side*.39,-2.10,.02)
  local thigh=body(name.."Thigh",V(.55,.91,.60),thighPos,P.Leather,Enum.Material.Fabric)
  if mounted then thigh.CFrame=thigh.CFrame*A(-.58,0,side*.16)end
  link(pelvis,thigh,prefix..name.."Hip",base*C(side*.42,-.81,0))
  local shin=body(name.."Shin",V(.47,.88,.51),shinPos,role.Armor=="Plate"and P.Steel or P.Boot,role.Armor=="Plate"and Enum.Material.Metal or Enum.Material.Leather)
  link(thigh,shin,prefix..name.."Knee",base*C(thighPos+V(0,-.40,0)))
  local boot=part(model,prefix..name.."Foot",V(.51,.36,.81),shin.CFrame*C(0,-.47,-.13),P.Boot,Enum.Material.Leather);link(shin,boot,prefix..name.."Ankle",shin.CFrame*C(0,-.37,0))
  fixed(shin,"BootCuff",V(.52,.16,.55),C(0,.33,0),P.Leather,Enum.Material.Leather)
  fixed(boot,"ToeCap",V(.46,.12,.28),C(0,-.03,-.27),role.Armor=="Plate"and P.Mail or P.Leather,role.Armor=="Plate"and Enum.Material.Metal or Enum.Material.Leather)
 end
 if role.Cape then
  local upper=part(model,"CapeUpper",V(1.50,1.0,.075),torso.CFrame*C(0,.05,.57)*A(.12,0,0),kind=="King"and team:Lerp(P.Dark,.12)or kind=="BeastTamer"and Color3.fromRGB(76,91,56)or P.Cream,Enum.Material.Fabric)
  link(torso,upper,prefix.."CapeTop",torso.CFrame*C(0,.56,.47))
  local lower=part(model,"CapeLower",V(1.66,1.15,.075),upper.CFrame*C(0,-1.03,.1),upper.Color,Enum.Material.Fabric)
  link(upper,lower,prefix.."CapeBottom",upper.CFrame*C(0,-.48,0))
  if kind=="King"then fixed(torso,"RoyalChain",V(.95,.10,.065),C(0,.43,-.49),P.Gold,Enum.Material.Metal)end
 end
 if role.Quiver then
  local q=fixed(torso,"Quiver",V(.48,1.44,.43),C(.51,-.10,.64)*A(0,0,-.18),P.Leather,Enum.Material.Leather)
  for n=-1,1 do
   fixed(q,"QuiverArrow",V(.045,1.78,.045),C(n*.11,.30,0),P.Wood,Enum.Material.Wood)
   fixed(q,"QuiverFeather",V(.13,.30,.06),C(n*.11,1.10,0),P.Cream,Enum.Material.Fabric)
  end
 end
 if role.Tool=="Sword"or role.Tool=="ShortSword"then blade(hands.R,role.Tool=="ShortSword",kind=="King")
 elseif role.Tool=="Spear"or role.Tool=="Halberd"then pole(hands.R,role.Tool=="Halberd")
 elseif role.Tool=="Bow"or role.Tool=="Longbow"then bow(hands.L,role.Tool=="Longbow")
 elseif role.Tool=="Blowpipe"then
  local pipe=fixed(hands.R,"Blowpipe",V(.14,2.1,.14),C(0,.65,0),P.DarkWood,Enum.Material.Wood)
  for _,y in {-.5,.2,1.2}do fixed(pipe,"PipeBinding",V(.19,.09,.19),C(0,y,0),P.Cream,Enum.Material.Fabric)end
  local bag=fixed(pelvis,"DartSatchel",V(.48,.62,.40),C(-.72,-.1,.15),P.Leather,Enum.Material.Leather)
  for i=-1,1 do fixed(bag,"DartFletching",V(.10,.27,.07),C(i*.12,.38,0),P.Cream,Enum.Material.Fabric)end
  fixed(torso,"HandlerClasp",V(.22,.16,.1),C(0,.58,-.49),P.Gold,Enum.Material.Metal)
 elseif role.Tool=="Crossbow"then crossbow(hands.R)
 elseif role.Tool=="Hammer"or role.Tool=="Mallet"then
  fixed(hands.R,"HammerHandle",V(.13,1.38,.13),C(0,.28,0),P.Wood,Enum.Material.Wood)
  fixed(hands.R,"HammerHead",V(.67,.30,.35),C(0,1.01,0),role.Tool=="Mallet"and P.DarkWood or P.Mail,role.Tool=="Mallet"and Enum.Material.Wood or Enum.Material.Metal)
 elseif role.Tool=="Medicine"then fixed(hands.L,"BandageRoll",V(.24,.36,.36),C(0,-.13,0),P.Cream,Enum.Material.Fabric,Enum.PartType.Cylinder)end
 if role.Shield then shield(hands.L,role.Shield,team)end
 return torso,head,hands
end
local function horse(model,root,role,team,hands)
 local coat=role.Coat=="Dun"and Color3.fromRGB(167,139,96)or role.Coat=="Chestnut"and Color3.fromRGB(132,80,50)or Color3.fromRGB(89,66,49)
 local body=part(model,"HorseBody",V(1.86,1.64,3.65),root.CFrame*C(0,-.50,.30),coat,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 link(root,body,"HorseBody",root.CFrame*C(0,-.55,.2))
 local chest=fixed(body,"HorseChest",V(1.75,1.65,1.43),C(0,.08,-1.10),coat,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 local neck=part(model,"HorseNeck",V(.88,1.88,1.03),body.CFrame*C(0,.78,-1.57)*A(-.37,0,0),coat,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 link(body,neck,"HorseNeck",body.CFrame*C(0,.32,-1.25))
 local head=part(model,"HorseHead",V(.77,.87,1.72),neck.CFrame*C(0,.79,-.57)*A(.18,0,0),coat,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 link(neck,head,"HorseHead",neck.CFrame*C(0,.68,-.35))
 fixed(head,"HorseMuzzle",V(.78,.55,.74),C(0,-.15,-.63),coat:Lerp(P.Dark,.25),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 for _,side in {-1,1}do
  local ear=part(model,"HorseEar",V(.21,.48,.24),head.CFrame*C(side*.26,.52,.35)*A(-.10,0,side*-.14),coat)
  link(head,ear,side<0 and"HorseEarL"or"HorseEarR",head.CFrame*C(side*.26,.34,.35))
  fixed(head,"HorseEye",V(.06,.11,.15),C(side*.405,.08,-.08),P.Dark,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
  fixed(head,"BridleCheek",V(.055,.65,.08),C(side*.42,-.02,-.28)*A(.25,0,0),P.Leather,Enum.Material.Leather)
 end
 fixed(head,"Noseband",V(.83,.12,.11),C(0,-.08,-.93),P.Leather,Enum.Material.Leather)
 fixed(neck,"Mane",V(.27,1.7,.21),C(0,.0,.46),P.Dark,Enum.Material.Fabric)
 local tail=part(model,"HorseTail",V(.31,1.16,.34),body.CFrame*C(0,-.05,1.90)*A(.30,0,0),P.Dark)
 link(body,tail,"HorseTail",body.CFrame*C(0,.43,1.59))
 fixed(body,"SaddleCloth",V(2.07,.17,1.67),C(0,.78,.15),team,Enum.Material.Fabric)
 fixed(body,"Saddle",V(1.31,.23,1.05),C(0,.91,.10),P.Leather,Enum.Material.Leather)
 fixed(body,"SaddleCantle",V(1.36,.30,.24),C(0,1.08,.64),P.Leather,Enum.Material.Leather)
 fixed(body,"SaddleGirth",V(1.98,.12,.20),C(0,-.68,.15),P.Leather,Enum.Material.Leather)
 for _,side in {-1,1}do
  fixed(body,"StirrupLeather",V(.08,.95,.10),C(side*.98,.22,.02),P.Leather,Enum.Material.Leather)
  fixed(body,"StirrupIron",V(.12,.12,.43),C(side*.98,-.29,-.10),P.Mail,Enum.Material.Metal)
 end
 if role.Armor=="Plate"then
  fixed(body,"HorseBarding",V(1.97,.46,1.00),C(0,.30,-1.19),team,Enum.Material.Fabric)
  fixed(head,"Chamfron",V(.44,.60,.11),C(0,.13,-.74),P.Steel,Enum.Material.Metal)
 end
 for _,side in {-1,1}do
  for _,front in {true,false}do
   local id=(front and "F"or"H")..(side<0 and "L"or"R")
   local z=front and -1.02 or 1.45
   local hip=body.CFrame*C(side*.64,-.48,z)
   local upper=part(model,"HorseUpperLeg",V(.41,.92,.48),hip*C(0,-.40,0),coat)
   link(body,upper,"Horse"..id.."Hip",hip)
   local knee=hip*C(0,-.85,0)
   local lower=part(model,"HorseCannon",V(.27,1.00,.30),knee*C(0,-.46,0),coat:Lerp(P.Dark,.12))
   link(upper,lower,"Horse"..id.."Knee",knee)
   local hoof=part(model,"Hoof",V(.38,.31,.52),lower.CFrame*C(0,-.57,-.06),P.Boot);link(lower,hoof,"Horse"..id.."Ankle",lower.CFrame*C(0,-.48,0))
  end
 end
 for _,side in {-1,1}do beam(model,"Reins",at(head,V(side*.40,-.16,-.40)),at(hands.L,V(side*.11,0,0)),P.Leather,.035)end
end
local function siege(model,root,kind,team)
 local chassis=part(model,"SiegeChassis",V(4.30,.45,6.5),root.CFrame*C(0,-1.0,0),P.Wood,Enum.Material.WoodPlanks)
 link(root,chassis,"SiegeBody",chassis.CFrame)
 for _,x in {-2.15,2.15}do
  fixed(chassis,"ChassisRail",V(.30,.5,6.8),C(x,-.08,0),P.DarkWood,Enum.Material.Wood)
  for _,z in {-2.25,2.25}do
   local wheel=part(model,"Wheel",V(.34,1.9,1.9),root.CFrame*C(x,-1.92,z),P.DarkWood,Enum.Material.Wood,Enum.PartType.Cylinder)
   link(root,wheel,"Wheel_"..x.."_"..z,wheel.CFrame)
   fixed(wheel,"WheelHub",V(.48,.35,.35),C(),P.Mail,Enum.Material.Metal,Enum.PartType.Cylinder)
   for n=0,2 do fixed(wheel,"WheelSpoke",V(.39,1.68,.105),A(n*math.pi/3,0,0),P.Wood,Enum.Material.Wood)end
  end
 end
 if kind=="BatteringRam"then
  for _,x in {-1.8,1.8}do for _,z in {-2.3,2.3}do fixed(chassis,"RamFrame",V(.30,3.0,.30),C(x,1.6,z),P.DarkWood,Enum.Material.Wood)end end
  for _,side in {-1,1}do fixed(chassis,"RamCover",V(2.25,.20,7.3),C(side*1.03,3.35,0)*A(0,0,side*-.32),Color3.fromRGB(137,107,73),Enum.Material.Leather)end
  local log=part(model,"RamBeam",V(.88,.88,8.0),chassis.CFrame*C(0,1.4,-.9),P.Wood,Enum.Material.Wood)
  link(chassis,log,"RamStrike",log.CFrame)
  fixed(log,"RamIronCap",V(1.15,1.15,.74),C(0,0,-4.05),P.Mail,Enum.Material.Metal)
  for _,z in {-2,2}do
   for _,x in {-.4,.4}do beam(model,"RamHanger",at(chassis,V(x,2.8,z)),at(log,V(x,0,z+.9)),P.Mail,.045)end
  end
 elseif kind=="WarWagon"then -- closed archer cabin with arrow slits; the passengers shoot from inside
  for _,x in {-1.95,1.95}do fixed(chassis,"WagonWall",V(.32,2.6,6.1),C(x,1.52,0),P.Wood,Enum.Material.WoodPlanks)end
  for _,z in {-2.95,2.95}do fixed(chassis,"WagonWall",V(3.6,2.6,.32),C(0,1.52,z),P.Wood,Enum.Material.WoodPlanks)end
  for _,y in {.55,2.45}do fixed(chassis,"WagonBand",V(4.3,.16,6.5),C(0,y,0),P.Mail,Enum.Material.Metal)end
  for _,x in {-2.13,2.13}do for _,z in {-1.6,0,1.6}do fixed(chassis,"ArrowSlit",V(.06,.75,.22),C(x,1.75,z),P.Dark,Enum.Material.SmoothPlastic)end end
  fixed(chassis,"WagonRoof",V(4.5,.3,6.7),C(0,2.95,0),P.DarkWood,Enum.Material.WoodPlanks)
  for _,x in {-1.8,0,1.8}do fixed(chassis,"WagonCrenel",V(.7,.5,.7),C(x,3.35,-3.0),P.DarkWood,Enum.Material.WoodPlanks)end
  fixed(chassis,"WagonPlate",V(3.9,2.1,.18),C(0,1.4,-3.2),P.Mail,Enum.Material.Metal)
 else
  local pivotY=kind=="Trebuchet"and 4.8 or 1.55
  local frame=chassis
  if kind=="Trebuchet"then
   frame=part(model,"SiegeMast",V(.1,.1,.1),chassis.CFrame,P.Dark)
   frame.Transparency=1;frame.CanQuery=false
   link(chassis,frame,"SiegeMast",chassis.CFrame*C(0,.1,0))
  end

  for _,x in {-1.55,1.55}do
   rod(frame,"SiegeFrame",V(x,0,-2),V(x,pivotY,0),.34,P.DarkWood,Enum.Material.Wood)
   rod(frame,"SiegeFrame",V(x,0,2),V(x,pivotY,0),.34,P.DarkWood,Enum.Material.Wood)
  end
  fixed(frame,"ThrowAxle",V(3.7,.33,.33),C(0,pivotY,0),P.Mail,Enum.Material.Metal)
  local arm=part(model,"ThrowArm",V(.30,.35,kind=="Trebuchet"and 9.2 or 5.6),frame.CFrame*C(0,pivotY,kind=="Trebuchet"and .9 or .6)*A(-.30,0,0),P.Wood,Enum.Material.Wood)
  link(frame,arm,"SiegeArm",frame.CFrame*C(0,pivotY,0))
  if kind=="Catapult"then
   fixed(arm,"SpoonBowl",V(1.35,.42,1.28),C(0,.15,2.8),P.DarkWood,Enum.Material.WoodPlanks)
   fixed(arm,"LoadedStone",V(.76,.68,.76),C(0,.65,2.8),Color3.fromRGB(136,139,136),Enum.Material.Slate,Enum.PartType.Ball)
   fixed(chassis,"TorsionBundle",V(2.85,.57,.57),C(0,pivotY-.42,0),P.Cream,Enum.Material.Fabric)
  else
   local weight=part(model,"Counterweight",V(1.5,1.9,1.4),arm.CFrame*C(0,-.65,-3.6),P.DarkWood,Enum.Material.WoodPlanks)
   link(arm,weight,"CounterweightSwing",arm.CFrame*C(0,.02,-3.6))
   for _,x in {-.52,.52}do fixed(weight,"CrateIronBand",V(.11,1.94,1.44),C(x,0,0),P.Mail,Enum.Material.Metal)end
   fixed(weight,"CrateLid",V(1.6,.12,1.5),C(0,.99,0),P.Wood,Enum.Material.WoodPlanks)
   local sling=part(model,"SlingPouch",V(.90,.18,.68),arm.CFrame*C(0,-.48,4.7),P.Leather,Enum.Material.Leather)
   link(arm,sling,"SlingSwing",arm.CFrame*C(0,0,4.2))
   beam(model,"SlingCord",at(arm,V(0,0,4.25)),at(sling),P.Cream,.04)
  end
 end
 fixed(chassis,"SiegePennon",V(.05,.88,.76),C(2.05,1.9,2.2),team,Enum.Material.Fabric)
 if kind~="BatteringRam"and kind~="WarWagon"then
  local crank=part(model,"Winch",V(.40,.57,.57),chassis.CFrame*C(2.27,.55,1.35),P.DarkWood,Enum.Material.Wood,Enum.PartType.Cylinder)
  link(chassis,crank,"Winch",crank.CFrame)
  fixed(crank,"CrankArm",V(.10,.62,.10),C(.26,.24,0),P.Mail,Enum.Material.Metal)
  fixed(crank,"CrankHandle",V(.40,.13,.13),C(.43,.51,0),P.Wood,Enum.Material.Wood)
 end
 for index=1,(kind=="BatteringRam"and 2 or 1)do
  local side=index==1 and 1 or -1
  local crew=Instance.new("Model");crew.Name="SiegeCrew";crew.Parent=model
  local crewRoot=part(crew,"CrewRoot",V(2,2,1),root.CFrame,P.Dark);crewRoot.Transparency=1;crewRoot.CanQuery=false;crew.PrimaryPart=crewRoot
  human(crew,crewRoot,"SiegeCrew",team,V(),"Crew"..index.."_")
  crew:ScaleTo(.66)
  crew:PivotTo(root.CFrame*C(side*(kind=="BatteringRam"and 1.25 or 2.95),-.99,kind=="BatteringRam"and .5 or 1.35))
  link(root,crewRoot,"Crew"..index.."_Mount",crewRoot.CFrame)
 end

end
local function hound(model,root,team)
 local coat=Color3.fromRGB(120,94,68);local dark=Color3.fromRGB(62,50,43)
 local body=part(model,"HoundBody",V(1.05,.88,2.15),root.CFrame*C(0,-1.76,.1),coat,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 link(root,body,"HoundBody",body.CFrame)
 fixed(body,"HoundChest",V(.93,.9,.75),C(0,.05,-.65),coat:Lerp(P.Cream,.12),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 local head=part(model,"HoundHead",V(.73,.72,.91),body.CFrame*C(0,.48,-1.02),coat,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 link(body,head,"HoundNeck",body.CFrame*C(0,.26,-.88))
 fixed(head,"Muzzle",V(.48,.35,.72),C(0,-.12,-.55),dark,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 fixed(head,"Nose",V(.32,.22,.16),C(0,-.09,-.93),P.Dark,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 fixed(body,"TeamCollar",V(1.05,.13,.2),C(0,.35,-.87),team,Enum.Material.Fabric)
 fixed(body,"CollarRing",V(.18,.2,.13),C(0,.16,-1),P.Gold,Enum.Material.Metal)
 for _,side in {-1,1}do
  fixed(head,"Eye",V(.065,.10,.10),C(side*.35,.1,-.25),P.Dark,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
  local ear=part(model,"HoundEar",V(.20,.46,.30),head.CFrame*C(side*.28,.43,.10)*A(-.18,0,-side*.20),dark,Enum.Material.SmoothPlastic)
  link(head,ear,side==-1 and"HoundEarL"or"HoundEarR",head.CFrame*C(side*.28,.29,.1))
  for _,front in {true,false}do
   local id=(front and"F"or"H")..(side==-1 and"L"or"R")
   local x,z=side*.43,front and -.7 or .78
   local upper=part(model,"Hound"..id.."Leg",V(.26,.60,.34),body.CFrame*C(x,-.48,z),coat,Enum.Material.SmoothPlastic)
   link(body,upper,"Hound"..id.."Hip",body.CFrame*C(x,-.24,z))
   local shin=part(model,"Hound"..id.."Shin",V(.20,.49,.25),upper.CFrame*C(0,-.49,.03),dark,Enum.Material.SmoothPlastic)
   link(upper,shin,"Hound"..id.."Knee",upper.CFrame*C(0,-.27,0))
   local paw=part(model,"HoundPaw",V(.29,.20,.43),shin.CFrame*C(0,-.23,-.10),dark,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
   link(shin,paw,"Hound"..id.."Ankle",shin.CFrame*C(0,-.18,0))
  end
 end
 local tail=part(model,"HoundTail",V(.22,.28,1.10),body.CFrame*C(0,.23,1.36)*A(-.45,0,0),dark,Enum.Material.SmoothPlastic)
 link(body,tail,"HoundTail",body.CFrame*C(0,.20,.93))
end
function Art.rebuild(model,kind,teamId)
 local role=Art.Roles[kind];if not role then return model end
 local origin=model:GetPivot()
 model:ClearAllChildren()
 local hitSize=role.Beast and V(1.35,2.0,2.9)or role.Siege and V(4.8,3.2,6.6)or role.Mounted and V(2.4,4.4,4.2)or V(1.9,4.6,1.5)
 local definition=require(script.Parent.Constants).Units[kind]
 if definition and definition.CollisionSize then hitSize=definition.CollisionSize end
 local root=part(model,"HumanoidRootPart",hitSize,origin,P.Dark);root.Transparency=1;root.Anchored=true;root.CanQuery=true
 model.PrimaryPart=root
 local marker=Instance.new("Folder");marker.Name="ArtRig28";marker.Parent=model
 local team=TC.pick(teamId,Color3.fromRGB(60,94,138),Color3.fromRGB(158,62,50))
 if role.Beast then hound(model,root,team)
 elseif role.Siege then siege(model,root,kind=="Ballista"and"Catapult"or kind,team)
 else
  local torso,head,hands=human(model,root,kind,team,role.Mounted and V(0,1.2,.15)or V())
  if role.Mounted then horse(model,root,role,team,hands)end
 end
 -- Match the authored feet/wheels to the simulation root after R6 pivot normalization.
 local y=role.Beast and 0 or role.Siege and -.28 or role.Mounted and 0 or -.20
 if y~=0 then
  for _,o in model:GetDescendants()do
   if o:IsA("BasePart")and o~=root then o.CFrame+=root.CFrame.UpVector*y
   elseif o:IsA("Motor6D")and o.Part0==root then o.C0=C(0,y,0)*o.C0 end
  end
 end
 require(script.Parent.RTSArmyArt).unit(model,kind)
 require(script.Parent.RTSDevelopmentArt).unit(model,kind)
 local muzzleParts={Bowman={"HeldArrow",-1},Longbowman={"HeldArrow",-1},MountedArcher={"HeldArrow",-1},
  Crossbowman={"CrossbowStock",-1},Ballista={"LoadedBolt",-1},Catapult={"LoadedStone",0},Trebuchet={"LoadedStone",0},
  Wizard={"StaffEmber",0},BeastTamer={"Blowpipe",1},Bola={"RHand",0}}
 local muzzle=muzzleParts[kind]
 if muzzle then
  local p=model:FindFirstChild(muzzle[1],true)
  if p then
   local a=Instance.new("Attachment");a.Name="RTS_ProjectileMuzzle"
   a.Position=kind=="BeastTamer"and V(0,p.Size.Y*.5,0)or V(0,0,p.Size.Z*.5*muzzle[2])
   a.Parent=p
  end
 end
 model:SetAttribute("RTS_UnitArtVersion",Art.Version)
 return model
end
return Art
