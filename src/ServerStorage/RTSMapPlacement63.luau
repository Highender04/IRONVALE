-- Exact rotated geometry extents shared by previews and authored stamps.
local G={}
function G.bottom(model)
 local y=math.huge
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p.Transparency<.99 then
  local c,s=p.CFrame,p.Size
  local r=(math.abs(c.RightVector.Y)*s.X+math.abs(c.UpVector.Y)*s.Y+math.abs(c.LookVector.Y)*s.Z)/2
  y=math.min(y,p.Position.Y-r)
 end end
 return y<math.huge and y or model:GetPivot().Position.Y
end
function G.normalize(model,id)
 -- Bridge/cave height is part of their authored structure, never re-ground a live bridge.
 local bottom=G.bottom(model);local embed=(id=="Mountain"or id=="Ridge"or id=="CragRidge"or id=="AlpinePeak")and .12 or 0
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then p.CFrame+=Vector3.new(0,-bottom-embed,0)end end
 model.WorldPivot=CFrame.identity;model:SetAttribute("RTS_GroundAnchor63",true)
 return model
end
return G