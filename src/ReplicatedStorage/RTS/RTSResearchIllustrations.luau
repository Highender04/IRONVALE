-- Static research miniatures built from the game's low-poly visual vocabulary.
local Art = {}
local V = Vector3.new
local CF = CFrame.new
local RGB = Color3.fromRGB
local steel = RGB(169,185,196)
local iron = RGB(59,78,89)
local brass = RGB(209,168,92)
local leather = RGB(115,76,50)
local parchment = RGB(224,205,154)
local blue = RGB(57,105,151)
local stone = RGB(82,101,106)
local metal = Enum.Material.Metal
local wood = Enum.Material.Wood

local function part(model, name, size, cf, color, material, shape)
 local p = Instance.new("Part")
 p.Name = name
 p.Size = size
 p.CFrame = cf
 p.Color = color
 p.Material = material or Enum.Material.SmoothPlastic
 p.Shape = shape or Enum.PartType.Block
 p.Anchored = true
 p.CanCollide = false
 p.CanTouch = false
 p.CanQuery = false
 p.CastShadow = false
 p.Parent = model
 return p
end

local function rod(model, name, a, b, width, color, material)
 return part(model,name,V(width,width,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,material)
end

local function disc(model, name, at, diameter, thickness, color, material)
 return part(model,name,V(thickness,diameter,diameter),CF(at)*CFrame.Angles(0,0,math.pi/2),color,material,Enum.PartType.Cylinder)
end

local function stoneBase(model)
 disc(model,"Slate base",V(0,-1.30,0),2.80,.19,iron,Enum.Material.Slate)
 disc(model,"Chiseled rim",V(0,-1.18,0),2.60,.10,stone,Enum.Material.Slate)
end

local function wedge(model,name,size,cf,color,material)
 local p = Instance.new("WedgePart")
 p.Name = name
 p.Size = size
 p.CFrame = cf
 p.Color = color
 p.Material = material or metal
 p.Anchored = true
 p.CanCollide = false
 p.CanTouch = false
 p.CanQuery = false
 p.CastShadow = false
 p.Parent = model
 return p
end

local function sword(model, tint)
 local blade = CF(0,.05,0)*CFrame.Angles(0,0,-.48)
 part(model,"Steel blade",V(.37,1.51,.16),blade*CF(0,.4,0),steel,metal)
 wedge(model,"Blade tip",V(.37,.34,.16),blade*CF(0,1.29,0)*CFrame.Angles(0,math.pi,0),steel,metal)
 part(model,"Blade fuller",V(.075,1.24,.035),blade*CF(0,.42,-.095),tint,metal)
 part(model,"Guard",V(.90,.15,.28),blade*CF(0,-.39,0),brass,metal)
 part(model,"Hilt",V(.21,.54,.22),blade*CF(0,-.73,0),leather,wood)
 part(model,"Pommel",V(.29,.18,.3),blade*CF(0,-1.02,0),brass,metal)
end

local function arrows(model,tint,spears)
 for i=-1,1 do
  local stem=CF(i*.43,.03,i*.12)*CFrame.Angles(0,0,-.27+i*.18)
  part(model,"Shaft",V(.085,2.08,.085),stem,leather,wood)
  wedge(model,"Point",V(spears and .30 or .21,.46,.16),stem*CF(0,1.04,0)*CFrame.Angles(0,math.pi,0),tint,metal)
  if not spears then
   part(model,"Fletching",V(.32,.42,.075),stem*CF(0,-.71,0),tint,Enum.Material.Fabric)
  end
 end
end

local function shield(model,tint)
 local face = CF(0,.12,.02)*CFrame.Angles(-.12,0,.12)
 part(model,"Steel rim",V(1.52,1.49,.24),face*CF(0,.23,0),steel,metal)
 wedge(model,"Shield point",V(1.52,.54,.24),face*CF(0,-.70,0)*CFrame.Angles(0,0,math.pi),steel,metal)
 part(model,"Painted shield",V(1.27,1.28,.12),face*CF(0,.24,-.14),blue,wood)
 part(model,"Enamel crossbar",V(.75,.21,.07),face*CF(0,.32,-.22),tint,metal)
 part(model,"Enamel upright",V(.19,.84,.07),face*CF(0,.32,-.22),tint,metal)
 for _,x in {-.64,.64} do
  for _,y in {-.34,.83} do
   part(model,"Rivet",V(.12,.12,.12),face*CF(x,y,-.15),brass,metal,Enum.PartType.Ball)
  end
 end
end

local function book(model,tint)
 local cover=CF(0,.04,0)*CFrame.Angles(.25,.23,.18)
 part(model,"Parchment pages",V(1.56,2,.32),cover,parchment)
 for _,z in {-.24,.24} do
  part(model,"Bound cover",V(1.78,2.2,.16),cover*CF(0,0,z),leather,wood)
 end
 part(model,"Brass clasp",V(.25,.45,.18),cover*CF(.69,-.03,-.34),brass,metal)
 local points={V(0,.61,-.36),V(.49,0,-.36),V(0,-.61,-.36),V(-.49,0,-.36)}
 for i,a in points do
  rod(model,"Rune inlay",cover:PointToWorldSpace(a),cover:PointToWorldSpace(points[i%4+1]),.085,tint,metal)
 end
end

local function bottle(model,tint)
 disc(model,"Cut glass foot",V(0,-.93,0),1.06,.32,iron,metal)
 part(model,"Colored elixir",V(1.24,1.27,.90),CF(0,-.22,0),tint,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
 disc(model,"Bottle neck",V(0,.49,0),.43,.56,tint)
 disc(model,"Brass collar",V(0,.69,0),.52,.16,brass,metal)
 disc(model,"Cork",V(0,.91,0),.36,.28,leather,wood)
 part(model,"Apothecary seal",V(.37,.40,.08),CF(0,-.19,-.44),parchment)
end

local function arc(model,tint,a)
 local points={V(-.2,.94,-.45),V(.48,.73,-.54),V(.14,.28,-.63),V(.77,.42,-.59),V(.39,-.23,-.54)}
 for i=1,#points-1 do
  rod(model,"Lightning arc",a+points[i],a+points[i+1],.092,tint,Enum.Material.Neon)
 end
end

local function bolas(model,tint)
 local knot=V(0,.86,-.07)
 for i, at in {V(-.86,-.41,-.13),V(.65,-.65,.05),V(.03,-.93,-.39)} do
  rod(model,"Braided cord",knot,at,.074,leather,wood)
  part(model,"Bola weight",V(.43,.43,.43),CF(at),i==1 and brass or steel,metal,Enum.PartType.Ball)
 end
 part(model,"Cord knot",V(.23,.23,.23),CF(knot),brass,metal,Enum.PartType.Ball)
 arc(model,tint,V(.19,.18,0))
end

local function tower(model,tint)
 part(model,"Squared masonry",V(1.65,1.69,1.24),CF(0,-.19,0),stone,Enum.Material.Slate)
 part(model,"Cornice",V(1.83,.21,1.4),CF(0,.71,0),steel,Enum.Material.Slate)
 for _,x in {-.68,0,.68} do
  for _,z in {-.56,.56} do
   part(model,"Battlement",V(.34,.37,.29),CF(x,.98,z),steel,Enum.Material.Slate)
  end
 end
 part(model,"Tower banner",V(.56,.94,.08),CF(0,.27,-.66),tint,Enum.Material.Fabric)
 part(model,"Arrow slit",V(.13,.37,.08),CF(.57,.11,-.66),iron)
end

local function field(model,tint)
 part(model,"Furrowed earth",V(1.91,.24,1.49),CF(0,-.96,0),leather,Enum.Material.Ground)
 for _,x in {-.59,0,.59} do
  for _,z in {-.48,0,.48} do
   rod(model,"Wheat stalk",V(x,-.84,z),V(x+.16,.54,z),.07,brass)
   part(model,"Grain",V(.25,.42,.24),CF(x+.16,.61,z),tint,Enum.Material.SmoothPlastic,Enum.PartType.Ball)
  end
 end
end

local function fleet(model,tint,heavy)
 part(model,"Timber hull",V(1.18,.42,2.32),CF(0,-.61,0),leather,wood)
 wedge(model,"Prow",V(1.18,.42,.56),CF(0,-.61,-1.39)*CFrame.Angles(0,math.pi,0),leather,wood)
 part(model,"Trim",V(1.23,.13,2.23),CF(0,-.32,0),brass,metal)
 local height = heavy and 1.49 or 1.15
 rod(model,"Mast",V(0,-.33,0),V(0,height,.12),.12,leather,wood)
 part(model,"Sail",V(1.36,.91,.13),CF(0,.63,.06),tint,Enum.Material.Fabric)
 part(model,"Pennant",V(.44,.23,.08),CF(.25,height,.12),blue,Enum.Material.Fabric)
 if heavy then
  for _,z in {-.68,.59} do
   part(model,"Gun housing",V(.70,.31,.57),CF(0,-.10,z),iron,metal)
   rod(model,"Gun barrel",V(-.53,-.03,z),V(.53,-.03,z),.15,steel,metal)
  end
 end
end

local function wing(model,tint)
 for i=1,5 do
  local x=(i-3)*.29
  local length=1.72-math.abs(i-3)*.22
  local cf=CF(x,.17+x*.41,.05)*CFrame.Angles(0,0,-.66)
  wedge(model,"Faceted feather",V(.35,length,.15),cf,tint:Lerp(parchment,i*.08))
 end
 rod(model,"Brass pin",V(-.71,-.64,0),V(.69,.44,0),.14,brass,metal)
end

local function banner(model,tint)
 rod(model,"Standard pole",V(-.58,-1.09,.05),V(-.58,1.2,.05),.14,leather,wood)
 part(model,"Standard",V(1.49,1.26,.13),CF(.15,.52,.05),tint,Enum.Material.Fabric)
 part(model,"Standard trim",V(1.47,.12,.15),CF(.15,-.11,.05),brass,metal)
 part(model,"Finial",V(.24,.24,.24),CF(-.58,1.26,.05),brass,metal,Enum.PartType.Ball)
end

local function siege(model,tint)
 part(model,"Oak carriage",V(1.65,.34,1.72),CF(0,-.57,0),leather,wood)
 for _,x in {-.90,.90} do
  for _,z in {-.59,.59} do
   part(model,"Iron wheel",V(.18,.69,.69),CF(x,-.67,z),iron,metal,Enum.PartType.Cylinder)
  end
 end
 local arm=CF(0,.08,0)*CFrame.Angles(-.46,0,0)
 part(model,"Launcher arm",V(.26,.25,1.95),arm,leather,wood)
 part(model,"Stone shot",V(.68,.68,.68),arm*CF(0,.35,-.73),tint,Enum.Material.Slate,Enum.PartType.Ball)
end

local recipes={
 Infantry=sword,Archery=arrows,Cavalry=function(m,t)arrows(m,t,true)end,Siege=siege,
 Stewardship=field,Fortifications=tower,Arcana=book,Fieldcraft=bottle,Support=bottle,
 Leadership=banner,Naval=fleet,Aviation=wing,
}
local recipeByUpgrade={
 ExpandedTransportDecks=function(m,t)fleet(m,t,false);for i=-1,1 do part(m,"Passenger",V(.22,.36,.22),CF(i*.32,-.02,-.56),parchment)end end,
 BolaStorm145=bolas,SpearDrill=function(m,t)arrows(m,t,true)end,
 PikeOrder78=function(m,t)arrows(m,t,true)end,MasonTools=tower,SupplyDepots=tower,
 EmergencyWithdrawal=book,TradeRoutes=book,HullBracing=shield,NavalHullMastery76=shield,
 NavalGunnery76=function(m,t)fleet(m,t,true)end,CruiserDesign76=function(m,t)fleet(m,t,true)end,
 BattleshipDesign76=function(m,t)fleet(m,t,true)end,
}
local treatments={
 Poison=RGB(149,210,109),PoisonCloud=RGB(149,210,109),Frost=RGB(136,220,238),
 FrostCloud=RGB(136,220,238),Snare=RGB(136,220,238),Fire=RGB(245,151,72),
 FireCloud=RGB(245,151,72),Lightning=RGB(157,190,250),Bleed=RGB(202,102,105),
 Ward=RGB(222,199,132),SelfWard=RGB(169,188,193),
}

function Art.mount(parent, id, definition, tint)
 local existing=parent:FindFirstChild("ResearchIllustration")
 if existing and existing:GetAttribute("ResearchId")==id then return existing end
 if existing then existing:Destroy() end
 local e=definition.Focus145 and definition.Focus145.Effect
 local mode=e and e.Mode
 local recipe=recipeByUpgrade[id]
 if not recipe then
  recipe=definition.Branch78=="Infantry" and (mode=="Ward" or mode=="Reflect") and shield
   or recipes[definition.Branch78] or book
 end
 local color=treatments[mode] or (definition.Icon78=="Flame" and treatments.Fire) or tint or brass
 local view=Instance.new("ViewportFrame")
 view.Name="ResearchIllustration"
 view:SetAttribute("ResearchId",id)
 view.Position=UDim2.fromScale(.04,.04)
 view.Size=UDim2.fromScale(.92,.92)
 view.BackgroundTransparency=1
 view.Active=false
 view.ZIndex=parent.ZIndex+1
 view.Ambient=RGB(184,199,208)
 view.LightColor=RGB(255,237,203)
 view.LightDirection=V(-1,-1,-.75)
 local model=Instance.new("Model")
 model.Name="Miniature"
 model.Parent=view
 stoneBase(model)
 recipe(model,color)
 if mode=="Lightning" and recipe~=bolas then arc(model,color,V(.51,.04,0)) end
 local camera=Instance.new("Camera")
 camera.FieldOfView=34
 camera.CFrame=CFrame.lookAt(V(3.7,2.45,-5.2),V(0,-.03,0))
 camera.Parent=view
 view.CurrentCamera=camera
 view.Parent=parent
 return view
end

function Art.clear(parent)
 local current=parent:FindFirstChild("ResearchIllustration")
 if current then current:Destroy() end
end
return Art
