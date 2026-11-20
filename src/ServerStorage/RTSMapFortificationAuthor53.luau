-- Additive, idempotent editor correction; original map builders remain available.
local M={}
function M.apply(map)
 if map:GetAttribute("RTS_FortificationLayout53")then return {AlreadyAuthored=true}end
 local removed,ledges=0,0
 local decks={}
 if map:GetAttribute("RTS_GameMode")=="1v1"then
  for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_BridgeWalkable")then decks[#decks+1]=p end end
  if #decks==3 then
   local g=map.Ground
   table.sort(decks,function(a,b)return(a.Position-g.Position).Magnitude<(b.Position-g.Position).Magnitude end)
   local deck=decks[1];local crossing=deck.Parent
   assert(crossing:IsA("Model")and crossing.Name=="TacticalCrossing","Unexpected crossing container")
   -- Existing contested plots belong to the two retained flanks, never the removed deck.
   for _,plot in map.FarmSpots:GetChildren()do if plot:IsA("BasePart")then
    local q=deck.CFrame:PointToObjectSpace(plot.Position)
    assert(not(math.abs(q.X)<deck.Size.X/2 and math.abs(q.Z)<deck.Size.Z/2),"A Farm occupies the removed crossing")
   end end
   local routes=map.Static:FindFirstChild("ClearingRoutes50")
   if routes then for _,road in routes:GetChildren()do if road:IsA("BasePart")then
    local q=deck.CFrame:PointToObjectSpace(road.Position)
    if math.abs(q.X)<deck.Size.X/2 and math.abs(q.Z)<deck.Size.Z/2 then road:Destroy()end
   end end end
   crossing:Destroy();removed=1
  end
 end
 -- Broad, flat upper stone shelves can hold fortifications. Sheer faces, ramps and
 -- cave roofs remain restricted. Full footprint and worker access are still required.
 for _,cliff in map:GetDescendants()do if cliff:IsA("Model")and cliff:GetAttribute("RTS_Cliff50")then
  local top=-math.huge
  for _,p in cliff:GetChildren()do if p:IsA("BasePart")then top=math.max(top,p.Position.Y+p.Size.Y/2)end end
  for _,p in cliff:GetChildren()do if p:IsA("BasePart")and math.abs(p.CFrame.UpVector.Y)>.999 and math.abs(p.Position.Y+p.Size.Y/2-top)<.05 and math.min(p.Size.X,p.Size.Z)>=7.4 then
   p:SetAttribute("RTS_NoBuild",nil);p:SetAttribute("RTS_WalkSurface",true);p:SetAttribute("RTS_BuildSurface",true);ledges+=1
  end end
 end end
 local n=0;for _,p in map:GetDescendants()do if p:IsA("BasePart")and p:GetAttribute("RTS_BridgeWalkable")then n+=1 end end
 map:SetAttribute("RTS_BridgeCount",n);map:SetAttribute("RTS_BuildableLedges53",ledges)
 if removed>0 then
  local key=map.Name:gsub("^Solo_","")
  local descriptions={Mistfen="Two reed-lined flank causeways link the banks; the open middle river is a natural defensive barrier.",Frostford="Two ice-cut flank crossings approach sheltered fields; control the narrows and build into the high banks.",StonewakeFord="Two stone crossings flank the river barrier. Contest the crossing fields and use the rocky shoulders for defense."}
  if descriptions[key]then map:SetAttribute("RTS_Description",descriptions[key]);map:SetAttribute("RTS_TacticalIdentity",descriptions[key])end
  if key=="StonewakeFord"then map:SetAttribute("RTS_LayoutLandmark","The Paired Stone Ways")end
 end
 map:SetAttribute("RTS_MapContentVersion",(map:GetAttribute("RTS_MapContentVersion")or 0)+1)
 map:SetAttribute("RTS_FortificationLayout53",true)
 return {RemovedCrossings=removed,BridgeCount=n,BuildableLedges=ledges}
end
return M
