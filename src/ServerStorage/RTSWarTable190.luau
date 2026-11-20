-- Edit-time tool (pass 190, "War Table" look): turns the flat stud-era plastic on maps and the lobby into
-- muted painted-miniature materials (grass, earth, sand, cobble, slate). Geometry, collision, physics
-- (CustomPhysicalProperties kept from pass 189), tags and liquids are untouched.
local M={}
local function rgb(r,g,b)return Color3.fromRGB(r,g,b)end
local function key(c)return math.floor(c.R*255+.5)..","..math.floor(c.G*255+.5)..","..math.floor(c.B*255+.5)end
local EXACT={
 ["86,168,64"]={"Grass",rgb(98,122,62)},["128,88,54"]={"Ground",rgb(116,92,64)},["112,78,50"]={"Mud",rgb(98,78,56)},
 ["226,206,150"]={"Sand",rgb(200,182,142)},["214,186,128"]={"Sandstone",rgb(184,160,120)},["236,241,246"]={"Snow",rgb(228,232,236)},
 ["180,220,240"]={"Ice",rgb(168,196,210)},["154,151,145"]={"Cobblestone",rgb(128,124,116)},["196,186,160"]={"Pavement",rgb(164,154,132)},
 ["200,174,124"]={"Ground",rgb(152,128,94)},
}
local function hsv(h,s,v)return Color3.fromHSV(h%1,math.clamp(s,0,1),math.clamp(v,0,1))end
function M.classify(p)
 local e=EXACT[key(p.Color)];if e then return e[1],e[2]end
 local h,s,v=p.Color:ToHSV()
 if s>.22 and h>.17 and h<.46 then return "Grass",hsv(.24,s*.5,v*.74)end
 if s<.14 then
  if v>.55 then return "Slate",hsv(.09,.08,v*.8)end
  return "Slate",hsv(h,s,v*.9)
 end
 if h>.03 and h<.17 then
  if v>.62 and s<.5 then return "Pavement",hsv(.1,s*.7,v*.82)end
  if s>.3 and v<.62 then return "Ground",hsv(h,s*.7,v*.88)end
  return "WoodPlanks",hsv(h,s*.75,v*.85)
 end
 return nil,p.Color:Lerp(Color3.new(v,v,v),.3)
end
local function isWater(p)
 return p:GetAttribute("RTS_MapObjectType")=="Water"or(p.Parent and p.Parent.Name:find("Liquid"))
end
function M.paint(p,stats)
 if not p:IsA("BasePart")or p:IsA("MeshPart")or p.Transparency>=.95 then return end
 if p.Material~=Enum.Material.SmoothPlastic or p:GetAttribute("RTS_Lava63")or p:GetAttribute("RTS_WarTable190")then return end
 if isWater(p)then
  local h,s,v=p.Color:ToHSV();p.Color=hsv(h,s*.55,v*.8);p:SetAttribute("RTS_WarTable190",true);stats.Water+=1;return
 end
 if p.CanCollide and not p:GetAttribute("RTS_StudPhysics189")then
  p.CustomPhysicalProperties=p.CurrentPhysicalProperties;p:SetAttribute("RTS_StudPhysics189",true)
 end
 p:SetAttribute("WT190_Prev",key(p.Color).."|"..p.Material.Name)
 local mat,c=M.classify(p)
 if p:IsA("UnionOperation")then p.UsePartColor=true end
 if mat then p.Material=Enum.Material[mat]end
 p.Color=c;p.MaterialVariant=""
 p:SetAttribute("RTS_SurfaceOverride70",true);p:SetAttribute("RTS_WarTable190",true)
 stats.Painted+=1
end
function M.convert(root)
 local stats={Painted=0,Water=0}
 for i,d in root:GetDescendants()do
  if d:IsA("BasePart")then
   local m=d:FindFirstAncestorWhichIsA("Model")
   local skip=false
   while m and m~=root do
    if m:GetAttribute("RTS_BuildingType")or m:GetAttribute("RTS_MapObjectType")=="Castle"or m:GetAttribute("RTS_StudArt189")then skip=true;break end
    m=m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")or nil
   end
   if not skip then M.paint(d,stats)end
  end
  if i%2000==0 then task.wait()end
 end
 root:SetAttribute("RTS_WarTable190",true)
 return stats
end
return M
