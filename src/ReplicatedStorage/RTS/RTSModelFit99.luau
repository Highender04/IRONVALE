-- Shared authored-body, selection and physics bounds. Never measures invisible legacy art.
local Fit={}
local V,C=Vector3.new,CFrame.new
local R=game:GetService("RunService")
-- Pre-175 team-neutral gameplay bodies in primary-part coordinates. Visual
-- swaps for these types retain the matched live collision boxes per level.
local bodies175={
 SentryTower={{C(0,5.47,0),V(6.1,11.94,6.1)}},
 IronboltTower={{C(0,3.2,0),V(9.2,7.4,9.2)}},
 Armory={{C(0.00000000,2.24642444,0.00000000),V(9.74532795,5.49283743,13.5799627)}},
 Aviary={{C(0.00000000,3.18359184,0.00000000),V(11.6399546,12.3671455,9.82848644)},{C(0.00000000,3.32501221,0.00000000),V(7.43871307,12.6499996,7.43871307)}},
 Bank={{C(0.00000000,-1.53326416,0.00241088867),V(9.22826099,2.88943958,9.69515038)},{C(0.00000000,-1.51208496,0.00000000),V(9.44354439,2.93104267,9.70001698)}},
 Keep={{C(0.00000000,8.93751812,0.00000000),V(15.6112881,18.8457279,15.0302525)},{C(0.102233887,4.00412560,0.00000000),V(19.1953831,9.00821686,17.8578835)}},
 NavalResearch={{C(0.00000000,4.93978310,0.00000000),V(15.5200520,10.6795769,15.5200520)}},
 Outpost={{C(0.00000000,4.83978271,0.00000000),V(15.5200520,10.6795769,15.5200520)}},
 SpellFactory={{C(0.00000000,5.82501221,0.00000000),V(7.43871307,12.6499996,7.43871307)},{C(0.00000000,5.82501221,0.00000000),V(7.43871307,12.6499996,7.43871307)}},
 TrebuchetWorkshop={{C(0.588378906,4.21977520,0.189086914),V(12.5197811,9.43955040,11.1423435)}},
 Watchtower={{C(0.00000000,3.91809082,-0.195194721),V(7.75997829,9.83624077,6.15293646)},{C(0.179260254,5.28023148,0.0000214576721),V(7.40145683,12.5604324,5.68163586)}},
}
local function preservedBody(kind,level)
 local stages=bodies175[kind]
 return stages and (stages[level] or stages[1])
end
local function extent(part,frame,lo,hi)
 local h=part.Size/2
 for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
  local q=frame:PointToObjectSpace(part.CFrame*V(x*h.X,y*h.Y,z*h.Z));lo=lo:Min(q);hi=hi:Max(q)
 end end end
 return lo,hi
end
function Fit.measure(model,frame,predicate,authored)
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and(p~=model.PrimaryPart)and(p:GetAttribute("RTS_ArtistOpacity92")or p.Transparency)<.98 and(not predicate or predicate(p))then lo,hi=extent(p,frame,lo,hi)end end
 if lo.X==math.huge then return end
 return C((lo+hi)/2),hi-lo,lo,hi
end
local function visible(p)
 if p:GetAttribute("RTS_StudNativeArt189")then return false end -- pass189: stud overlay is look-only
 local t=p:GetAttribute("RTS_StudNativeHidden189")and(p:GetAttribute("RTS_OriginalOpacity98")or 0)or p.Transparency
 return t<.98 and p.Name~="RTS_ClickTarget"and p.Name~="RTS_BodyCollider99"
end
-- pass189: selection bounds of the previous art (legacy layer + retained details), as the original Fit.visible saw them.
function Fit.legacyVisible(model,legacy,level)
 local root=model.PrimaryPart;if not root then return end
 local layer;for i=level or 1,1,-1 do layer=legacy:FindFirstChild("LegacyLevel_"..i);if layer then break end end
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 if layer then for _,p in layer:GetDescendants()do if p:IsA("BasePart")and(p:GetAttribute("RTS_ArtistOpacity92")or 0)<.98 then lo,hi=extent(p,root.CFrame,lo,hi)end end end
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("Artist98_DetailRest")and(p:GetAttribute("RTS_OriginalOpacity98")or p.Transparency)<.98 then lo,hi=extent(p,root.CFrame,lo,hi)end end
 if lo.X==math.huge then return end
 return C((lo+hi)/2),hi-lo
end
function Fit.visible(model)
 local root=model.PrimaryPart;if not root then return end
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and visible(p)then lo,hi=extent(p,root.CFrame,lo,hi)end end
 if lo.X==math.huge then return end
 return C((lo+hi)/2),hi-lo
end
local function specs(model,kind,layer)
 local root=model.PrimaryPart
 local all,size=Fit.measure(layer,root.CFrame,nil,true);if not all then return end
 local cf,body=Fit.measure(layer,root.CFrame,function(p)
  local n=p:GetAttribute("Artist98_Material")or p:GetAttribute("Artist97_Material")
  return n=="Walls"or n=="Stone"or n=="Stone_Light"
 end,true)
 if not body or body.Y<size.Y*.28 then
  cf,body=Fit.measure(layer,root.CFrame,function(p)
   local n=p:GetAttribute("Artist98_Material")or p:GetAttribute("Artist97_Material")
   return n=="Wood"or n=="Wood_Light"or n=="Walls"
  end,true)
 end
 cf,body=cf or all,body or size
 -- Timber piers are part of a dock, not just the little masonry harbour office.
 if kind=="Dock"or kind=="OceanDock"then cf,body=all,size end
 if kind~="Farm"and cf.Y-body.Y/2>-root.Size.Y/2+.05 then
  local bottom=-root.Size.Y/2;local top=cf.Y+body.Y/2
  cf=C(cf.X,(top+bottom)/2,cf.Z);body=V(body.X,top-bottom,body.Z)
 end
 if kind=="Farm"then cf=C(all.X,-root.Size.Y/2+.16,all.Z);body=V(size.X,.32,size.Z)end
 return cf,body
end
local function attr(model,level,key)return model:GetAttribute("RTS_"..key.."99_L"..level)end
function Fit.select(model,cf,size)
 local root=model.PrimaryPart;if not root then return end
 local p=model:FindFirstChild("RTS_ClickTarget")or Instance.new("Part")
 p.Name="RTS_ClickTarget";p.Size=size+V(.2,.2,.2);p.CFrame=root.CFrame*cf;p.Transparency=1;p.CastShadow=false
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=true;p.Anchored=true;p.Parent=model
 model:SetAttribute("RTS_SelectCF99",cf);model:SetAttribute("RTS_SelectSize99",size)
 return p
end
local function collider(model,cf,size)
 local root=model.PrimaryPart;if not root then return end
 local p=model:FindFirstChild("RTS_BodyCollider99");local enabled=p and p.CanCollide
 if not p then p=Instance.new("Part");p.Name="RTS_BodyCollider99";p.Transparency=1;p.CastShadow=false;p.Parent=model end
 for _,part in model:GetDescendants()do if part:IsA("BasePart")and part~=p then part.CanCollide=false;part:SetAttribute("RTS_FinalCanCollide",false)end end
 p.Size=size;p.CFrame=root.CFrame*cf;p.Anchored=true;p.CanTouch=false;p.CanQuery=true
 p:SetAttribute("RTS_FinalCanCollide",true)
 local changed=p:GetAttribute("RTS_ColliderRevision99")~=size or p:GetAttribute("RTS_ColliderCF99")~=cf
 p:SetAttribute("RTS_ColliderRevision99",size);p:SetAttribute("RTS_ColliderCF99",cf)
 p.CanCollide=model:GetAttribute("RTS_UnderConstruction")~=true and(R:IsServer()or(enabled==true and not changed))
 pcall(function()p.CollisionGroup="RTSBuilding"..(model:GetAttribute("RTS_TeamId")or 1)end)
 local mod=p:FindFirstChildOfClass("PathfindingModifier")or Instance.new("PathfindingModifier")
 mod.Label="Building";mod.PassThrough=false;mod.Parent=p
end
function Fit.level(model,level,physical)
 level=math.clamp(math.floor(level or 1),1,2)
 local cf,size=attr(model,level,"BodyCF"),attr(model,level,"BodySize")
 if not size then cf,size=attr(model,1,"BodyCF"),attr(model,1,"BodySize")end
 if size and cf then
  model:SetAttribute("RTS_BodyCF99",cf);model:SetAttribute("RTS_BodySize99",size)
  if physical then collider(model,cf,size)end
 end
 if bodies175[model:GetAttribute("RTS_BuildingType")]or model:FindFirstChild("ArtistArchitecture92")or model:FindFirstChild("ArtistArchitecture95")or model:FindFirstChild("ArtistWarhorn99")then
 local legacy=model:FindFirstChild("ArtistLegacy189")
 local sc,ss
 local legacy95=model:FindFirstChild("ArtistLegacy95")
 if legacy then sc,ss=Fit.legacyVisible(model,legacy,level)
 elseif legacy95 then sc,ss=Fit.measure(legacy95,model.PrimaryPart.CFrame)
 else sc,ss=Fit.visible(model)end
 if sc then Fit.select(model,sc,ss)end
 end
end
function Fit.building(model,kind)
 local root=model.PrimaryPart;if not root then return end
 model:SetAttribute("RTS_LayoutScale99",kind=="Farm"and(model:GetAttribute("RTS_FarmScale68")or 1)or 1)
 local group=model:FindFirstChild("ArtistArchitecture92")
 if group then
  local legacy=model:FindFirstChild("ArtistLegacy189")
  for level=1,2 do local layer=group:FindFirstChild("ArtistLevel92_"..level)
   if legacy then layer=legacy:FindFirstChild("LegacyLevel_"..level)end -- pass189: measure the previous art, not the stud replacement
   if layer then
    local keep=preservedBody(kind,level)
    local cf,size
    if keep then cf,size=table.unpack(keep)else cf,size=specs(model,kind,layer)end
    if cf then model:SetAttribute("RTS_BodyCF99_L"..level,cf);model:SetAttribute("RTS_BodySize99_L"..level,size)end
    if kind=="WallTower"and level==1 then
     -- The connecting wall joins the main shaft, not projecting stairs or the roof.
     local socket,shaft=Fit.measure(layer,root.CFrame,function(p)
      return(p:GetAttribute("Artist98_Material")or p:GetAttribute("Artist97_Material"))=="Stone_Light"
     end,true)
     if socket and shaft then
      model:SetAttribute("RTS_WallSocketCF106",socket)
      model:SetAttribute("RTS_WallSocketSize106",shaft)
     end
    end
   end
  end
  Fit.level(model,model:GetAttribute("RTS_Level")or 1,true)
 elseif bodies175[kind] then
  for level,body in bodies175[kind] do
   model:SetAttribute("RTS_BodyCF99_L"..level,body[1]);model:SetAttribute("RTS_BodySize99_L"..level,body[2])
  end
  Fit.level(model,model:GetAttribute("RTS_Level")or 1,true)
 elseif kind=="Warhorn"then
  local cf,size=C(0,-root.Size.Y/2+3.8,0),V(10.4,7.6,10.4)
  model:SetAttribute("RTS_BodyCF99_L1",cf);model:SetAttribute("RTS_BodySize99_L1",size);Fit.level(model,1,true)
 elseif kind=="Castle"and model:FindFirstChild("ArtistArchitecture95")then
  local layer=model:FindFirstChild("ArtistLegacy95")or model.ArtistArchitecture95 -- pass189: stud castle measures the previous art
  local cf,size=Fit.measure(layer,root.CFrame,function(p)return p:GetAttribute("RTS_ArtistTeam95")~=true end)
  if not cf then cf,size=Fit.visible(model)end
  if cf then model:SetAttribute("RTS_BodyCF99_L1",cf);model:SetAttribute("RTS_BodySize99_L1",size);Fit.level(model,1,true)end
 else
  local cf,size=Fit.visible(model);if cf then
   Fit.select(model,cf,size)
   if kind=="Gatehouse"then
    local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
    for _,p in model:GetDescendants()do if p:IsA("BasePart")and p.CanCollide and p.Name~="RTS_ClickTarget"then lo,hi=extent(p,root.CFrame,lo,hi)end end
    if lo.X<math.huge then cf,size=C((lo+hi)/2),hi-lo end
   end
   model:SetAttribute("RTS_BodyCF99",cf);model:SetAttribute("RTS_BodySize99",size)
  end
 end
end
function Fit.fromTemplate(model,template)
 if not template or not model.PrimaryPart then return end
 local factor=model:GetAttribute("RTS_BuildingType")=="Farm"and((model:GetAttribute("RTS_FarmScale68")or 1)/(template:GetAttribute("RTS_LayoutScale99")or 1))or 1
 for _,key in {"RTS_WallSocketCF106","RTS_WallSocketSize106"}do
  model:SetAttribute(key,template:GetAttribute(key))
 end
 for level=1,2 do
  local cf,size=attr(template,level,"BodyCF"),attr(template,level,"BodySize")
  if cf then model:SetAttribute("RTS_BodyCF99_L"..level,C(cf.Position*factor)*cf.Rotation);model:SetAttribute("RTS_BodySize99_L"..level,size*factor)end
 end
 local sc,ss=template:GetAttribute("RTS_SelectCF99"),template:GetAttribute("RTS_SelectSize99")
 if ss then Fit.select(model,C(sc.Position*factor)*sc.Rotation,ss*factor)end
 local level=model:GetAttribute("RTS_Level")or 1
 local cf,size=attr(model,level,"BodyCF"),attr(model,level,"BodySize")
 if not size then cf,size=attr(model,1,"BodyCF"),attr(model,1,"BodySize")end
 if size then
  model:SetAttribute("RTS_BodyCF99",cf);model:SetAttribute("RTS_BodySize99",size);collider(model,cf,size)
 else
  local a,b=template:GetAttribute("RTS_BodyCF99"),template:GetAttribute("RTS_BodySize99")
  if a and b then model:SetAttribute("RTS_BodyCF99",C(a.Position*factor)*a.Rotation);model:SetAttribute("RTS_BodySize99",b*factor)end
 end
end
function Fit.unitFromTemplate(model,template)
 if not template then return end
 for _,key in {"RTS_BodyCF99","RTS_BodySize99"}do model:SetAttribute(key,template:GetAttribute(key))end
end
function Fit.unit(model,kind,simulation)
 local config=require(script.Parent.Constants);local shape=config.ModelDimensions99[kind]
 local root=model.PrimaryPart;if not root then return end
 if shape then
  root.Size=shape.Root
  model:SetAttribute("RTS_NavigationRadius99",config.Units[kind].NavigationRadius)
  model:SetAttribute("RTS_NavigationHeight99",shape.Body.Y+.8)
  model:SetAttribute("RTS_FootprintLength99",shape.Body.Z)
 end
 if simulation then return end
 local cf,size
 if shape then
  local fullCF,fullSize=Fit.visible(model);size=shape.Body
  if fullSize then size=V(math.min(size.X,fullSize.X),math.min(size.Y,fullSize.Y),math.min(size.Z,fullSize.Z))end
  cf=C(fullCF and fullCF.X or 0,-root.Size.Y/2+size.Y/2,fullCF and fullCF.Z or 0)
 else
  local actor=model:FindFirstChild("ArtistBody97")
  if actor then cf,size=Fit.measure(actor,root.CFrame,function(p)
   local n=p:GetAttribute("Artist97_Part")or""
   return n:find("_Body",1,true)or n:find("_Head",1,true)or n:find("_Arm",1,true)or n:find("_Leg",1,true)
  end)end
  if not cf then cf,size=Fit.visible(model)end
 end
 if not cf then cf,size=C(),root.Size end
 model:SetAttribute("RTS_BodyCF99",cf);model:SetAttribute("RTS_BodySize99",size)
 local sc,ss=Fit.visible(model);local p=Fit.select(model,sc or cf,ss or size)
 if p then p.Anchored=false;p.Massless=true
  local j=p:FindFirstChildOfClass("Motor6D")or Instance.new("Motor6D")
  j.Name="Selection99";j.Part0=root;j.Part1=p;j.C0=root.CFrame:ToObjectSpace(p.CFrame);j.Parent=p
 end
end
return Fit