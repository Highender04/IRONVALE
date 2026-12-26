-- Shared original launch materials. Geometry and gameplay footprints remain authored by existing factories.
local Materials={}
Materials.Version=47
Materials.Definitions={
 Timber={Name="Ironvale47Timber",Base=Enum.Material.WoodPlanks,Tile=6,ColorMap="rbxassetid://128813652902609"},
 Iron={Name="Ironvale47Iron",Base=Enum.Material.Metal,Tile=2.5,ColorMap="rbxassetid://89255792805902"},
 Foliage={Name="Ironvale47Foliage",Base=Enum.Material.SmoothPlastic,Tile=7,ColorMap="rbxassetid://112913758844316"},
 Water={Name="Ironvale47Water",Base=Enum.Material.SmoothPlastic,Tile=24,ColorMap="rbxassetid://70632340637884"},
 RoofSlate={Name="Ironvale47RoofSlate",Base=Enum.Material.Slate,Tile=5,ColorMap="rbxassetid://96060087007375"},
 Leather={Name="Ironvale47Leather",Base=Enum.Material.Leather,Tile=2,ColorMap="rbxassetid://118458133285246"},
 Ashlar={Name="Ironvale47Ashlar",Base=Enum.Material.Limestone,Tile=7,ColorMap="rbxassetid://129518302998316"},
 Earth={Name="Ironvale47Earth",Base=Enum.Material.Ground,Tile=12,ColorMap="rbxassetid://73147730539279"},
 Meadow={Name="Ironvale47Meadow",Base=Enum.Material.Grass,Tile=10,ColorMap="rbxassetid://100640793344849"},
 Linen={Name="Ironvale47Linen",Base=Enum.Material.Fabric,Tile=2.5,ColorMap="rbxassetid://80888551031908"},
 Plaster={Name="Ironvale47Plaster",Base=Enum.Material.Plaster,Tile=5,ColorMap="rbxassetid://79075241634708"},
 Cliff={Name="Ironvale47Cliff",Base=Enum.Material.Slate,Tile=14,ColorMap="rbxassetid://89190826395719"},
 Terracotta={Name="Ironvale47Terracotta",Base=Enum.Material.ClayRoofTiles,Tile=5,ColorMap="rbxassetid://78860738807197"},
}
local function set(p,key)
 local d=Materials.Definitions[key];if not d then return end
 p.Material=d.Base;p.MaterialVariant=d.Name
 p:SetAttribute("RTS_ArtMaterial",key)
end
function Materials.apply(p,kind)
 if not p:IsA("BasePart")or p:GetAttribute("RTS_SurfaceOverride70")or p:GetAttribute("RTS_MountainMaterial71")or p:GetAttribute("RTS_MountainMaterial72")or p:GetAttribute("RTS_ImportedTree73")or p.Transparency>=1 or p.Material==Enum.Material.Neon then return end
 local n=p.Name:lower()
 local previous=p:GetAttribute("RTS_ArtMaterial")
 if previous and Materials.Definitions[previous]then set(p,previous);return end
 if n:find("water",1,true)or n=="river"then return end
 if n:find("canopy",1,true)or n:find("foliage",1,true)or n:find("leaf",1,true)or n=="crop"or n=="riverreed"then set(p,"Foliage")
 elseif n:find("roof",1,true)and not n:find("canvas",1,true)and not n:find("copper",1,true)then set(p,p.Material==Enum.Material.ClayRoofTiles and"Terracotta"or"RoofSlate")
 elseif n:find("cliff",1,true)or n:find("rock",1,true)or n:find("slateledge",1,true)or n=="islandslate"or n=="riverpebble"or n=="crossingnotch"or n=="crossingcap"then set(p,"Cliff")
 elseif p.Material==Enum.Material.Slate or p.Material==Enum.Material.Rock or p.Material==Enum.Material.Basalt or p.Material==Enum.Material.Granite or p.Material==Enum.Material.Pebble or p.Material==Enum.Material.Sandstone then set(p,"Cliff")
 elseif p.Material==Enum.Material.Grass or p.Material==Enum.Material.LeafyGrass then set(p,"Meadow")
 elseif p.Material==Enum.Material.Ground or p.Material==Enum.Material.Sand or p.Material==Enum.Material.Mud then set(p,"Earth")
 elseif p.Material==Enum.Material.Limestone or p.Material==Enum.Material.Cobblestone or p.Material==Enum.Material.Brick then set(p,"Ashlar")
 elseif p.Material==Enum.Material.ClayRoofTiles then set(p,"Terracotta")
 elseif p.Material==Enum.Material.RoofShingles then set(p,"RoofSlate")
 elseif p.Material==Enum.Material.Plaster then set(p,"Plaster")
 elseif n:find("belt",1,true)or n:find("apron",1,true)or n:find("saddle",1,true)or n:find("harness",1,true)or n:find("pouch",1,true)or p.Material==Enum.Material.Leather then set(p,"Leather")
 elseif p.Material==Enum.Material.Wood or p.Material==Enum.Material.WoodPlanks then set(p,"Timber")
 elseif p.Material==Enum.Material.Fabric then set(p,"Linen")
 elseif p.Material==Enum.Material.Metal then
  if not(n:find("crown",1,true)or n:find("guard",1,true)or n:find("gold",1,true))then set(p,"Iron")end
  p.Reflectance=.025
 end
end
function Materials.quality(model,quality)
 for _,p in ipairs(model:GetDescendants())do
  if p:IsA("BasePart")and not p:GetAttribute("RTS_SurfaceOverride70")then
   local key=p:GetAttribute("RTS_ArtMaterial");local d=key and Materials.Definitions[key]
   if d then p.MaterialVariant=quality=="Low"and""or d.Name end
  elseif p:IsA("Texture")and p.Name=="IronvaleWaterRipples"then
   p.Transparency=quality=="Low"and 1 or .32
  end
 end
end
-- Small scenery stops casting shadows: those cost the most and show the least, above all on phones.
local SHADOW_LIMIT={Low=8,Balanced=4,High=2} -- longest side in studs
function Materials.shadow(p,quality)
 if not p:IsA("BasePart")then return end
 local off=p:GetAttribute("RTS_ShadowOff26")==true;if not off and not p.CastShadow then return end
 local small=math.max(p.Size.X,p.Size.Y,p.Size.Z)<(SHADOW_LIMIT[quality]or 4)
 if small and not off then p:SetAttribute("RTS_ShadowOff26",true);p.CastShadow=false
 elseif off and not small then p:SetAttribute("RTS_ShadowOff26",nil);p.CastShadow=true end
end
function Materials.shadows(root,quality)for _,p in root:GetDescendants()do Materials.shadow(p,quality)end end
return Materials
