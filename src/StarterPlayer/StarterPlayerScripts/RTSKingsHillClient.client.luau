-- King's Hill (client): dresses up every King's Hill circle and plays the chest cutscene when one is won.
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local FX=require(RTS:WaitForChild("RTSKingsHillFX"))
local Event=RTS:WaitForChild("Events"):WaitForChild("KingsHillEvent")
local seen={}
local function try(o)
 if o.Name=="RTSKingsHill"and o:IsA("Model")and not seen[o]then
  seen[o]=true
  task.spawn(FX.decorate,o)
  o.AncestryChanged:Connect(function()if not o.Parent then seen[o]=nil end end)
 end
end
workspace.DescendantAdded:Connect(try)
for _,o in workspace:GetDescendants()do try(o)end
Event.OnClientEvent:Connect(function(kind,info)
 if kind=="Won"and typeof(info)=="table"and typeof(info.Centre)=="Vector3"then FX.cutscene(info)end
end)
