-- All Farm plots are ordinary neutral plots. Legacy central ids remain loadable.
local F={}
function F.apply(m)
 local count=0
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and(p:GetAttribute("RTS_MapObjectType")=="FarmPlot"or p:GetAttribute("RTS_ObjectType")=="FarmSpot")then
  if p:GetAttribute("RTS_CentralContested")or p:GetAttribute("RTS_EditorAsset57")=="CentralFarm"then
   p:SetAttribute("RTS_CentralContested",nil);p:SetAttribute("RTS_EditorAsset57","FarmPlot");p.Color=Color3.fromRGB(113,83,47)
   if p.Name=="Contested Farm"or p.Name=="CentralFarm"then p.Name="Farm plot"end;count+=1
  end
 end end
 m:SetAttribute("RTS_CentralFarmCount",nil);return count
end
return F