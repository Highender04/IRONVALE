-- Per-map construction intent; no new controls or persistent player data.
local Intent={};Intent.__index=Intent
function Intent.new()return setmetatable({Rotations={}},Intent)end
function Intent:bind(map)
 if self.Map~=map then self.Map=map;table.clear(self.Rotations)end
end
function Intent:remember(kind,rotation)
 if type(kind)=="string"and type(rotation)=="number"and rotation==rotation and math.abs(rotation)<math.huge then self.Rotations[kind]=rotation%360 end
end
function Intent:rotation(kind)return self.Rotations[kind]or 0 end
function Intent:markPlots(markers,selected,validColor,invalidColor)
 for plot,marker in markers do if plot.Parent and marker.Parent then
  local occupied=plot:GetAttribute("Occupied")==true
  local color=occupied and invalidColor or validColor
  local focused=plot==selected
  local fill=focused and .72 or .94;local outline=focused and .05 or .55
  if marker.FillColor~=color then marker.FillColor=color;marker.OutlineColor=color end
  if marker.FillTransparency~=fill then marker.FillTransparency=fill end
  if marker.OutlineTransparency~=outline then marker.OutlineTransparency=outline end
 end end
end
return Intent
