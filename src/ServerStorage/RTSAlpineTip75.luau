-- Complementary rock/snow geometry removes coincident Alpine Needle faces.
local F={}
local V=Vector3.new
function F.fix(m)
 if m:GetAttribute("RTS_AlpineTipFixed75")then return false end
 local p=m:FindFirstChild("Alpine horn");local cap=m:FindFirstChild("Snow follows summit")
 if not p or not cap then return false end
 local variant=math.clamp(math.floor((cap:GetAttribute("RTS_AlpineVariant75")or 0)+.5),1,3)
 if not cap:GetAttribute("RTS_AlpineVariant75")then
  local best
  for i=1,3 do
   local ratio=cap.Size/p.Size;local ref=script.Parent.RTSMountainShapes72["SnowCap"..i]:GetAttribute("RelativeSize72");local diff=(ratio-ref).Magnitude
   if not best or diff<best then variant=i;best=diff end
  end
 end
 local lib=script.Parent.RTSMountainShapes72
 local function fitted(template,name,colour,material,old)
  local q=lib[template..variant]:Clone();q.Name=name;q.Size=p.Size*q:GetAttribute("RelativeSize75");q.CFrame=p.CFrame*CFrame.new(q:GetAttribute("RelativeOffset75")*p.Size)
  q.Color=colour;q.Material=material;q.MaterialVariant=old.MaterialVariant;q.Transparency=old.Transparency;q.Reflectance=old.Reflectance;q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=true;q.CastShadow=old.CastShadow;q.UsePartColor=true
  for key,value in old:GetAttributes()do q:SetAttribute(key,value)end
  q:SetAttribute("RTS_MountainMaterial72",true);q.Parent=m;return q
 end
 fitted("AlpineLower75_","Alpine rock below snow",p.Color,p.Material,p)
 fitted("AlpineSnow75_","Snow follows summit",cap.Color,cap.Material,cap)
 cap.Parent=nil
 p.Transparency=1;p.CanQuery=false;p:SetAttribute("RTS_AlpineCollision75",true)
 m:SetAttribute("RTS_AlpineTipFixed75",true);m:SetAttribute("RTS_AlpineVariant75",variant);return true
end
return F