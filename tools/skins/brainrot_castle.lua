-- Builds the Brainrot Castle skin model into ReplicatedStorage.RTS.StudSkins190 as StudVoxel_BrainrotCastle.
-- RTSSkinView189 fits it to the castle footprint and recolours every "TeamCloth" part to the owner's team.
-- Original design: candy-coloured keep with googly eyes and a toothy grin, a shark fin on the roof,
-- four towers topped with cappuccino cups and toast battlements.
-- Run in Studio (Edit): require(<module with this source>).build()
-- Studio content: the owner saves the place to keep it.
local B={}
local rgb=Color3.fromRGB
local M=Enum.Material
function B.build()
 local skins=game.ReplicatedStorage.RTS:FindFirstChild("StudSkins190");assert(skins,"ReplicatedStorage.RTS.StudSkins190 not found")
 local m=Instance.new("Model");m.Name="StudVoxel_BrainrotCastle"
 local function add(name,size,cf,color,material,shape)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or M.SmoothPlastic
  if shape then p.Shape=shape end
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Parent=m;return p
 end
 local C,V=CFrame.new,Vector3.new
 local pink,mint,cream,brown,gold=rgb(240,128,190),rgb(110,214,196),rgb(248,244,236),rgb(166,98,44),rgb(255,206,60)
 -- ground plate and curtain walls
 add("Plinth",V(40,1,40),C(0,.5,0),rgb(120,190,96),M.Grass)
 for _,s in {-1,1}do
  add("Wall",V(34,7,2.4),C(0,4.5,s*17),mint)
  add("Wall",V(2.4,7,34),C(s*17,4.5,0),mint)
  for i=-3,3 do -- toast battlements
   add("ToastMerlon",V(2.6,2.4,2.8),C(i*4.6,9.2,s*17),rgb(240,200,120))
   add("ToastMerlon",V(2.8,2.4,2.6),C(s*17,9.2,i*4.6),rgb(240,200,120))
  end
 end
 add("Gate",V(7,6,.6),C(0,4,-17.5),brown,M.WoodPlanks)
 add("GateArch",V(8.4,1.2,.8),C(0,7.3,-17.6),pink)
 -- corner towers with cappuccino-cup tops and team flags
 for _,x in {-17,17}do for _,z in {-17,17}do
  add("Tower",V(6.5,14,6.5),C(x,8,z),pink)
  add("TowerBand",V(6.8,1,6.8),C(x,12,z),gold,M.Metal)
  add("Cup",V(7,4,7),C(x,17,z),cream)
  add("CupStripe",V(7.2,.8,7.2),C(x,16,z),mint)
  add("Foam",V(6.4,.8,6.4),C(x,19.4,z),rgb(196,150,104))
  add("CupHandle",V(1,3,2.6),C(x+(x>0 and 3.9 or -3.9),17,z),cream)
  add("FlagPole",V(.4,6,.4),C(x,22.6,z),rgb(70,60,50),M.Wood)
  add("Flag_TeamCloth",V(.2,2.4,3.6),C(x,24.2,z+1.9),rgb(56,88,123),M.Fabric)
 end end
 -- the keep: a big goofy face
 add("Keep",V(16,16,14),C(0,9,2),pink)
 add("KeepRoof",V(17,1.4,15),C(0,17.7,2),mint)
 for _,s in {-1,1}do
  add("EyeWhite",V(5.6,5.6,5.6),C(s*3.8,12.2,-4.4),rgb(255,255,255),nil,Enum.PartType.Ball)
  add("Pupil",V(2.4,2.4,2.4),C(s*2.6,11.6,-6.9),rgb(16,16,20),nil,Enum.PartType.Ball)
  add("Brow",V(4.6,.8,.8),C(s*3.8,15.6,-5.2)*CFrame.Angles(0,0,math.rad(s*-14)),brown)
 end
 add("Mouth",V(10,3.2,.6),C(0,5.6,-5.2),rgb(150,30,44))
 for i=-3,3 do add("Tooth",V(1.1,1.2,.5),C(i*1.35,6.7,-5.55),rgb(255,255,255))end
 add("Tongue",V(4,1,.5),C(0,4.4,-5.5),rgb(240,110,130))
 -- shark fin on the roof
 add("SharkFin",V(1.2,6,7),C(0,21,4),rgb(92,132,176))
 add("SharkFinTip",V(1.2,3,3.4),C(0,25.2,5.8),rgb(92,132,176))
 for _,s in {-1,1}do add("Banner_TeamCloth",V(3,5,.3),C(s*8,5,-18.4),rgb(56,88,123),M.Fabric)end
 m.PrimaryPart=m:FindFirstChild("Plinth")
 local old=skins:FindFirstChild(m.Name);if old then old:Destroy()end
 m.Parent=skins
 return "built "..m.Name.." ("..#m:GetChildren().." parts)"
end
return B
