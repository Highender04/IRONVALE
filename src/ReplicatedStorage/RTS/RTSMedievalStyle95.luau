local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Shared low-poly medieval finish. Cosmetic only: never changes combat or collision.
local Style={Version=97}
local V,C=Vector3.new,CFrame.new
local fort={Castle=true,Wall=true,LinkedWall=true,WallTower=true,Gatehouse=true,Watchtower=true,Keep=true,Outpost=true,SkywardTower=true,WizardTower=true}
Style.Palette={Stone=Color3.fromRGB(89,99,110),Trim=Color3.fromRGB(121,131,139),Roof=Color3.fromRGB(64,77,94),Wood=Color3.fromRGB(109,79,52)}
local function stone(p)
 local material=p.Material
 local n=p.Name:lower()
 return material==Enum.Material.Cobblestone or material==Enum.Material.Limestone or material==Enum.Material.Brick or material==Enum.Material.Concrete or material==Enum.Material.Slate
  or n:find("stone",1,true)or n:find("merlon",1,true)or n:find("battlement",1,true)or n:find("buttress",1,true)or n:find("wallsegment",1,true)or n:find("wallcap",1,true)
end
function Style.part(p,kind)
 if not p:IsA("BasePart")or p.Transparency>=1 or p:GetAttribute("RTS_SurfaceOverride70")then return end
 local authored=p:GetAttribute("Artist98_Material")or p:GetAttribute("Artist97_Material")
 if authored then
  local tint
  if fort[kind]and authored=="Stone"then tint=kind=="WallTower"and Style.Palette.Trim or Style.Palette.Stone
  elseif fort[kind]and authored=="Stone_Light"then tint=kind=="WallTower"and Style.Palette.Stone or Style.Palette.Trim end
  if tint then
   local skin=p:FindFirstChildWhichIsA("SurfaceAppearance")
   if skin then skin.Color=tint;p.Color=Color3.new(1,1,1)else p.Color=tint end
  end
  p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";return
 end
 local n=p.Name:lower()
 if p:IsA("MeshPart")and n:find("tower",1,true)and fort[kind]then
  local skin=p:FindFirstChildWhichIsA("SurfaceAppearance")
  if not skin then skin=Instance.new("SurfaceAppearance");skin.ColorMap=p.TextureID;skin.Parent=p end
  skin.Color=Color3.fromRGB(125,140,155);p.Color=Color3.new(1,1,1);p.TextureID=""
  p.DoubleSided=true
 end
 if fort[kind]and not p:IsA("MeshPart")and stone(p)then
  p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant=""
  p.Color=(n:find("cap",1,true)or n:find("merlon",1,true)or n:find("trim",1,true))and Style.Palette.Trim or Style.Palette.Stone
 elseif n:find("roof",1,true)and not p:IsA("MeshPart")and not n:find("canvas",1,true)then
  p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant="";p.Color=Style.Palette.Roof
 elseif (p.Material==Enum.Material.Wood or p.Material==Enum.Material.WoodPlanks)and not p:IsA("MeshPart")then
  p.Material=Enum.Material.Wood;p.MaterialVariant=""
  if n:find("post",1,true)or n:find("timber",1,true)or n:find("beam",1,true)then p.Color=Style.Palette.Wood end
 end
end
function Style.model(m,kind)
 for _,p in m:GetDescendants()do Style.part(p,kind)end
end
local function teamColour(model)return TC.pick((model:GetAttribute("RTS_TeamId")or 1),Color3.fromRGB(52,99,148),Color3.fromRGB(160,66,56))end
-- pass189: stud-voxel castle. The previous castle art stays as an invisible ArtistLegacy95 measure layer so the
-- castle body, selection box and approach geometry are measured exactly as before. Server-only (art lives in ServerStorage).
function Style.studCastle(model)
 local existing=model:FindFirstChild("ArtistArchitecture95");local root=model.PrimaryPart
 if not existing or existing:GetAttribute("RTS_StudCastle189")or model:FindFirstChild("ArtistLegacy95")or not root then return false end
 local store=game:FindFirstChild("ServerStorage");local library=store and store:FindFirstChild("RTSArtistLibrary95")
 local source=library and library:FindFirstChild("StudVoxel_Castle");if not source then return false end
 existing.Name="ArtistLegacy95"
 for _,p in existing:GetDescendants()do if p:IsA("BasePart")then
  if p:GetAttribute("RTS_ArtistOpacity92")==nil then p:SetAttribute("RTS_ArtistOpacity92",p.Transparency)end
  p.Transparency=1;p.CanQuery=false;p.CanCollide=false;p.CanTouch=false;p.CastShadow=false
 end end
 local render=source:Clone();render.Name="ArtistArchitecture95";render:SetAttribute("RTS_StudCastle189",true)
 local _,size=render:GetBoundingBox()
 render:ScaleTo(render:GetScale()*math.min(root.Size.X*.98/size.X,root.Size.Z*.98/size.Z))
 local bounds,s=render:GetBoundingBox()
 render:PivotTo(root.CFrame*CFrame.new(0,-root.Size.Y/2+s.Y/2,0)*bounds:ToObjectSpace(render:GetPivot()))
 local tint=teamColour(model)
 for _,p in render:GetDescendants()do if p:IsA("BasePart")then
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  if p.Name=="TeamCloth"then p.Color=tint end
 end end
 render.Parent=model
 return true
end
function Style.studCastles(map)
 local n=0
 for _,m in map:GetDescendants()do if m:IsA("Model")and m:GetAttribute("RTS_BuildingType")=="Castle"then if Style.studCastle(m)then n+=1 end end end
 return n
end
function Style.castle(model)
 local existing=model:FindFirstChild("ArtistArchitecture95")
 if existing and existing:GetAttribute("RTS_StudCastle189")then
  local tint=teamColour(model)
  for _,p in existing:GetDescendants()do if p:IsA("BasePart")and p.Name=="TeamCloth"then p.Color=tint end end
  return true
 end
 if existing then
  Style.model(existing,"Castle")
  local team=model:GetAttribute("RTS_TeamId")or 1
  for _,p in existing:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_ArtistTeam95")then p.Color=TC.pick(team,Color3.fromRGB(52,99,148),Color3.fromRGB(160,66,56))end end
  return true
 end
 -- Preserve individually authored custom castles. Only migrate the standard Workshop castle.
 local root=model.PrimaryPart
 if not root or root.Name~="Courtyard"or not model:FindFirstChild("Keep")or not model:FindFirstChild("BackWall")then return false end
 local store=game:FindFirstChild("ServerStorage")
 local library=store and store:FindFirstChild("RTSArtistLibrary95")
 local source=library and library:FindFirstChild("Castle")
 if not source then return false end
 local original={}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then original[#original+1]=p end end
 local render=source:Clone();render.Name="ArtistArchitecture95"
 local _,size=render:GetBoundingBox()
 local factor=math.min(root.Size.X*.98/size.X,root.Size.Z*.98/size.Z)
 render:ScaleTo(render:GetScale()*factor)
 local bounds,s=render:GetBoundingBox()
 local cf=root.CFrame*C(0,-root.Size.Y/2+s.Y/2,0)*CFrame.Angles(0,math.pi,0)
 render:PivotTo(cf*bounds:ToObjectSpace(render:GetPivot()))
 Style.model(render,"Castle")
 local team=model:GetAttribute("RTS_TeamId")or 1
 for _,p in render:GetDescendants()do if p:IsA("BasePart")then
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  if p:GetAttribute("RTS_ArtistTeam95")then p.Color=TC.pick(team,Color3.fromRGB(52,99,148),Color3.fromRGB(160,66,56))end
 end end
 render.Parent=model
 for _,p in original do p:SetAttribute("RTS_OriginalOpacity95",p.Transparency);p:SetAttribute("RTS_ArtistHidden95",true);p.Transparency=1 end
 model:SetAttribute("RTS_MedievalStyle95",true)
 return true
end
function Style.castles(map)
 local n=0
 for _,m in map:GetDescendants()do if m:IsA("Model")and m:GetAttribute("RTS_BuildingType")=="Castle"then
  if Style.castle(m)then n+=1 end
 end end
 return n
end
return Style


