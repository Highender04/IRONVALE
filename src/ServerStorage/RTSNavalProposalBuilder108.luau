-- Editor-only naval design proposals. Never referenced by gameplay or production.
local B={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local SS=game.ServerStorage;local R=game.ReplicatedStorage.RTS
local timber=Color3.fromRGB(143,106,66);local dark=Color3.fromRGB(70,51,34);local iron=Color3.fromRGB(69,79,84);local brass=Color3.fromRGB(193,156,83);local linen=Color3.fromRGB(219,209,176)
B.Order={'FishingBoat','Ferry','RiverScout','ArrowGalley','FireBarge','PatrolShip','Destroyer','Cruiser','Battleship','AdmiralShip'}
B.Designs={
 FishingBoat={Name='Fishing Skiff',Note='Open fishing boat · net boom and baskets',W=2.8,L=5.3,D=1},
 Ferry={Name='River Transport',Note='Broad passenger deck · canopy and loading ramp',W=4.6,L=8.8,D=1.35},
 RiverScout={Name='River Scout',Note='Narrow hull · single lateen sail and lookout',W=2.7,L=7.8,D=1.1},
 ArrowGalley={Name='River Patrol Boat',Note='Long rowing galley · twin ballistas',W=3.8,L=10,D=1.3},
 FireBarge={Name='River Gunboat',Note='Low armored hull · heavy bow bombard · no mainsail',W=4.8,L=8.5,D=1.7},
 PatrolShip={Name='Patrol Ship',Note='Single square sail · one bow gun',W=4.6,L=11,D=1.7},
 Destroyer={Name='Destroyer',Note='Long hunter hull · twin forward guns and lateen rig',W=5.4,L=15,D=1.9},
 Cruiser={Name='Cruiser',Note='Two-masted broadside ship · six guns',W=7,L=19,D=2.5},
 Battleship={Name='Battleship',Note='Three-masted flagship · twelve broadside guns',W=9.2,L=25,D=3.2},
 AdmiralShip={Name='Admiral Ship',Note='Unarmed command ship · covered chart deck and admiral pennants',W=6.6,L=17,D=2.4},
}
local function part(m,name,size,cf,color,mat,shape)
 local p=Instance.new(shape=='Wedge'and'WedgePart'or'Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color or timber;p.Material=mat or Enum.Material.WoodPlanks
 if shape=='Cylinder'then p.Shape=Enum.PartType.Cylinder elseif shape=='Ball'then p.Shape=Enum.PartType.Ball end
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
 if mat~=Enum.Material.Fabric then require(R.RTSMaterials).apply(p,'Building')end
 p.Parent=m;return p
end
local function beam(m,name,a,b,width,color,mat)
 return part(m,name,V(width,width,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,mat)
end
local function mesh(m,source,name,size,cf,color)
 local p=source:Clone();p.Name=name
 for _,child in p:GetChildren()do if not(child:IsA('SurfaceAppearance')or child:IsA('DataModelMesh')or child:IsA('Texture')or child:IsA('Decal'))then child:Destroy()end end
 p.Size=size;p.CFrame=cf;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 local skin=p:FindFirstChildWhichIsA('SurfaceAppearance');if skin and color then skin.Color=color;p.Color=Color3.new(1,1,1)end
 p.Parent=m;return p
end
local function rail(m,w,l,y,zcenter)
 zcenter=zcenter or 0
 for _,side in {-1,1}do
  for i=0,5 do part(m,'Rail upright',V(.09,.75,.09),C(side*w/2,y+.37,zcenter-l/2+i*l/5),dark)end
  part(m,'Handrail',V(.12,.12,l),C(side*w/2,y+.77,zcenter),dark)
 end
end
local function barrel(m,at,scale)
 scale=scale or 1
 part(m,'Powder barrel',V(.9,1.05,.9)*scale,C(at),dark,Enum.Material.WoodPlanks,'Ball')
 for _,y in {-.32,.32}do part(m,'Barrel iron hoop',V(.94,.08,.94)*scale,C(at+V(0,y*scale,0)),iron,Enum.Material.Metal)end
end
local function cannon(m,at,heading,scale)
 scale=scale or 1;local cf=C(at)*A(0,heading,0)
 part(m,'Gun carriage',V(.62,.3,1.05)*scale,cf*C(0,.15*scale,.12*scale),dark)
 for _,s in {-1,1}do for _,z in {-.23,.4}do part(m,'Gun wheel',V(.12,.32,.32)*scale,cf*C(s*.38*scale,.16*scale,z*scale),dark,Enum.Material.Wood,'Cylinder')end end
 part(m,'Bronze bombard',V(1.6,.36,.36)*scale,cf*C(0,.5*scale,-.35*scale)*A(0,math.pi/2,0),iron,Enum.Material.Metal,'Cylinder')
 part(m,'Muzzle rim',V(.12,.46,.46)*scale,cf*C(0,.5*scale,-1.12*scale)*A(0,math.pi/2,0),brass,Enum.Material.Metal,'Cylinder')
 part(m,'Muzzle bore',V(.125,.28,.28)*scale,cf*C(0,.5*scale,-1.15*scale)*A(0,math.pi/2,0),Color3.fromRGB(28,30,29),Enum.Material.SmoothPlastic,'Cylinder')
end
local function ballista(m,at,width)
 local cf=C(at);part(m,'Ballista trestle',V(width*.45,.5,.7),cf*C(0,.25,0),dark)
 part(m,'Ballista stock',V(.2,.25,1.9),cf*C(0,.7,-.2),timber)
 for _,s in {-1,1}do beam(m,'Ballista bow arm',cf*V(0,.73,-.65),cf*V(s*width/2,.73,-.35),.14,dark)end
 beam(m,'Ballista bowstring',cf*V(-width/2,.73,-.35),cf*V(width/2,.73,-.35),.025,linen,Enum.Material.Fabric)
 beam(m,'Loaded bolt',cf*V(0,.9,-1.25),cf*V(0,.9,.5),.055,iron,Enum.Material.Metal)
end
local function oars(m,w,l,count,y)
 for _,s in {-1,1}do for i=1,count do
  local z=-l*.3+(i-1)*l*.6/math.max(1,count-1)
  beam(m,'Galley sweep',V(s*w*.38,y,z),V(s*(w*.5+1.6),y-.2,z+.55),.085,timber)
  part(m,'Oar blade',V(.18,.08,.65),C(s*(w*.5+1.65),y-.2,z+.55)*A(0,s*.4,0),dark)
 end end
end
local function mast(m,x,z,height,width,style,color)
 local y=.55
 part(m,'Timber mast',V(.16,height,.16),C(x,y+height/2,z),dark)
 if style=='Lateen'then
  beam(m,'Lateen yard',V(x-width*.48,y+height*.45,z),V(x+width*.48,y+height*.98,z),.11,timber)
  part(m,'Triangular lateen canvas',V(width,height*.46,.055),C(x,y+height*.61,z)*A(0,math.pi/2,0),color or linen,Enum.Material.Fabric,'Wedge')
 else
  local source=SS.RTSArtistLibrary93['ship-medium']:FindFirstChild('ship-medium_mesh1',true)
  mesh(m,source,'Textured square sail',V(width,height*.58,.12),C(x,y+height*.62,z),color or linen)
  part(m,'Square sail yard',V(width*1.03,.11,.11),C(x,y+height*.94,z),dark)
 end
 for _,side in {-1,1}do beam(m,'Standing rigging',V(x,y+height*.85,z),V(side*math.min(width*.5,2.5),.55,z+.65),.026,dark,Enum.Material.Fabric)end
 part(m,'Team pennant',V(.75,.32,.035),C(x+.36,y+height-.12,z),Color3.fromRGB(64,106,157),Enum.Material.Fabric)
end
function B.ship(kind)
 local d=assert(B.Designs[kind]);local w,l,depth=d.W,d.L,d.D
 local m=Instance.new('Model');m.Name=kind
 local root=part(m,'ProposalRoot',V(.05,.05,.05),C(),dark);root.Transparency=1;m.PrimaryPart=root
 local source=SS.RTSArtistLibrary93['boat-row-large']:FindFirstChild('boat-row-large_mesh0',true)
 mesh(m,source,'Artist timber hull',V(w,depth,l),C(0,-depth*.28,0),kind=='FireBarge'and Color3.fromRGB(134,130,121)or nil)
 part(m,'Working deck',V(w*.7,.15,l*.7),C(0,.22,0),timber)
 for _,s in {-1,1}do part(m,'Dark gunwale',V(.14,.18,l*.62),C(s*w*.4,.43,0),dark)end
 beam(m,'Raked bow stem',V(0,-depth*.25,-l*.48),V(0,.63,-l*.43),.18,dark)
 if kind=='FishingBoat'then
  oars(m,w,l,1,.45)
  for _,x in {-.85,.85}do beam(m,'Net boom frame',V(x,.4,l*.2),V(x*.7,2.15,l*.2),.12,dark)end
  beam(m,'Fishing boom',V(-.6,2.1,l*.2),V(.6,2.1,l*.2),.12,dark)
  for i=0,5 do beam(m,'Hanging net cord',V(-.7+i*.28,1.95,l*.23),V(-.7+i*.28,.65,l*.23),.018,Color3.fromRGB(150,159,125),Enum.Material.Fabric)end
  for i=0,5 do beam(m,'Net weave',V(-.7,.65+i*.25,l*.23),V(.7,.65+i*.25,l*.23),.018,Color3.fromRGB(150,159,125),Enum.Material.Fabric)end
  for _,z in {-.9,0,.9}do barrel(m,V(-w*.22,.7,z),.5)end
 elseif kind=='Ferry'then
  for i=1,4 do part(m,'Passenger bench',V(w*.68,.18,.45),C(0,.62,-l*.26+(i-1)*l*.17),dark)end
  for _,x in {-w*.32,w*.32}do for _,z in {-1.7,1.7}do part(m,'Canopy post',V(.12,2,.12),C(x,1.3,z),dark)end end
  part(m,'Passenger canvas awning',V(w*.72,.13,3.9),C(0,2.35,0),linen,Enum.Material.Fabric)
  part(m,'Boarding ramp',V(w*.55,.17,2.5),C(0,.12,-l*.51)*A(-.12,0,0),timber)
  for _,x in {-w*.26,w*.26}do beam(m,'Ramp rail',V(x,.3,-l*.42),V(x,.1,-l*.64),.08,dark)end
 elseif kind=='RiverScout'then
  mast(m,0,l*.05,4.4,w*.9,'Lateen')
  part(m,'Lookout seat',V(w*.58,.18,.55),C(0,.7,l*.28),dark)
  ballista(m,V(0,.3,-l*.28),w*.53)
  beam(m,'Scout bowsprit',V(0,.45,-l*.25),V(0,.7,-l*.62),.12,dark)
 elseif kind=='ArrowGalley'then
  oars(m,w,l,5,.45);mast(m,0,0,3.7,w*.85,'Lateen')
  ballista(m,V(0,.35,-l*.31),w*.8);ballista(m,V(0,.35,l*.29),w*.8)
  for _,x in {-w*.32,w*.32}do part(m,'Galley shield rail',V(.12,.48,l*.5),C(x,.69,0),Color3.fromRGB(116,82,51))end
 elseif kind=='FireBarge'then
  cannon(m,V(0,.38,-l*.18),0,1.8)
  for _,s in {-1,1}do part(m,'Armored bulwark',V(.22,.8,l*.58),C(s*w*.39,.72,0),iron,Enum.Material.Metal)end
  for _,x in {-1.15,0,1.15}do barrel(m,V(x,.85,l*.3),.75)end
  part(m,'Gunboat stern shelter',V(w*.64,.35,l*.17),C(0,1.8,l*.3),dark)
  for _,x in {-w*.27,w*.27}do part(m,'Shelter post',V(.12,1.3,.12),C(x,1.05,l*.3),dark)end
 elseif kind=='PatrolShip'then
  mast(m,0,l*.06,5.4,w*.92,'Square');cannon(m,V(0,.35,-l*.29),0,1)
  part(m,'Small stern cabin',V(w*.52,1.3,l*.18),C(0,.94,l*.28),timber)
  part(m,'Cabin roof',V(w*.6,.16,l*.22),C(0,1.67,l*.28),dark)
 elseif kind=='Destroyer'then
  mast(m,0,l*.16,5.7,w*.85,'Lateen')
  for _,x in {-w*.19,w*.19}do cannon(m,V(x,.32,-l*.28),0,1.05)end
  beam(m,'Hunter ram',V(0,.35,-l*.3),V(0,.1,-l*.59),.28,iron,Enum.Material.Metal)
  part(m,'Low stern command deck',V(w*.64,.65,l*.23),C(0,.6,l*.29),dark);rail(m,w*.62,l*.2,.93,l*.29)
 elseif kind=='Cruiser'or kind=='Battleship'then
  local battleship=kind=='Battleship';local mastCount=battleship and 3 or 2
  for i=1,mastCount do local z=-l*.25+(i-1)*l*.48/(mastCount-1);mast(m,0,z,(battleship and 8.7 or 7.2)-(i==mastCount and .8 or 0),w*(battleship and .83 or .9),'Square')end
  local guns=battleship and 6 or 3
  for _,side in {-1,1}do for i=1,guns do cannon(m,V(side*w*.29,.37,-l*.28+(i-1)*l*.5/(guns-1)),side*math.pi/2,battleship and 1.25 or 1.1)end end
  part(m,'Raised sterncastle',V(w*.66,battleship and 1.5 or 1,l*.17),C(0,battleship and .98 or .74,l*.32),timber)
  local top=battleship and 1.74 or 1.25;part(m,'Sterncastle balcony',V(w*.78,.18,l*.21),C(0,top,l*.31),dark);rail(m,w*.77,l*.2,top,l*.31)
  if battleship then for _,x in {-w*.18,w*.18}do cannon(m,V(x,.35,-l*.36),0,1.15)end;part(m,'Armored stern roof',V(w*.55,.25,l*.1),C(0,3.5,l*.35),iron,Enum.Material.Metal)end
 elseif kind=='AdmiralShip'then
  mast(m,0,-l*.22,7,w*.86,'Square',Color3.fromRGB(229,212,164));mast(m,0,l*.13,6.3,w*.8,'Lateen',Color3.fromRGB(226,204,133))
  part(m,'Command quarterdeck',V(w*.78,1.3,l*.28),C(0,.9,l*.27),timber)
  rail(m,w*.8,l*.28,1.55,l*.27)
  for _,x in {-w*.3,w*.3}do for _,z in {l*.17,l*.36}do part(m,'Canopy pillar',V(.15,1.65,.15),C(x,2.35,z),dark)end end
  part(m,'Admiralty canopy',V(w*.74,.2,l*.25),C(0,3.2,l*.27),Color3.fromRGB(74,100,130),Enum.Material.Fabric)
  part(m,'Brass canopy ridge',V(.15,.13,l*.28),C(0,3.35,l*.27),brass,Enum.Material.Metal)
  part(m,'Chart table',V(1.7,.7,1.1),C(0,1,-l*.33),dark);part(m,'Parchment charts',V(1.5,.025,.95),C(0,1.37,-l*.33),linen,Enum.Material.Fabric)
  for _,x in {-w*.34,w*.34}do
   part(m,'Admiral standard pole',V(.1,2.8,.1),C(x,2.9,l*.38),dark)
   part(m,'Admiral double pennant',V(.9,.65,.04),C(x+.4,4,l*.38),brass,Enum.Material.Fabric)
   part(m,'Admiral standard stripe',V(.9,.12,.045),C(x+.4,4,l*.38),Color3.fromRGB(57,87,120),Enum.Material.Fabric)
  end
 end
 m:SetAttribute('RTS_Proposal108',true);m:SetAttribute('RTS_ProposalFor108',kind);m:SetAttribute('RTS_ProposalApproved108',false);m:SetAttribute('RTS_ProposalName108',d.Name);m:SetAttribute('RTS_ProposalNote108',d.Note)
 return m
end
function B.fishing()
 local m=Instance.new('Model');m.Name='FishingSpot'
 local p=part(m,'Fishing water',V(8,.16,8),C(),Color3.fromRGB(61,127,151),Enum.Material.Glass);p.Transparency=.16;m.PrimaryPart=p
 local F=require(R.RTSFishingView107);local record=F.make(m);F.pose(record,p.CFrame*C(0,.2,0),V(8,.1,8),0,0)
 for _,x in {-3.7,3.7}do for i=1,3 do part(m,'Shore reed',V(.045,.65+i*.12,.045),C(x,.32,-2+i*.28)*A(0,0,x>0 and-.2 or .2),Color3.fromRGB(111,136,84),Enum.Material.Grass)end end
 m:SetAttribute('RTS_Proposal108',true);m:SetAttribute('RTS_ProposalFor108','FishingSpot');m:SetAttribute('RTS_ProposalName108','Fishing Spot');m:SetAttribute('RTS_ProposalNote108','Existing fishing visual · four swimming fish');m:SetAttribute('RTS_ProposalFishing108',true)
 return m
end
return B
