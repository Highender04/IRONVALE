-- Shared authored objectives for beginner matches. A Farm marker remains a normal buildable Farm.
local Ground = {}
local markers = {
 ["Pine Highlands"] = "PineField_Centre",
 ["Map by quinten200411"] = "Field_78dfb553",
}
function Ground.field(map)
 if not map then return nil end
 local plots = map:FindFirstChild("FarmSpots")
 if not plots then return nil end
 for _, plot in plots:GetChildren() do
  if plot:IsA("BasePart") and plot:GetAttribute("RTS_GuidedOpeningGround160") == true then return plot end
 end
 local name = markers[map:GetAttribute("RTS_MapName") or map.Name]
 local plot = name and plots:FindFirstChild(name)
 return plot and plot:IsA("BasePart") and plot or nil
end

function Ground.choose(catalog, templates)
 if not templates then return nil end
 local fallback
 for _, entry in catalog do
  if Ground.field(templates:FindFirstChild(entry.Name)) then
   if entry.Name == "Pine Highlands" then return entry end
   fallback = fallback or entry
  end
 end
 return fallback
end
return Ground
