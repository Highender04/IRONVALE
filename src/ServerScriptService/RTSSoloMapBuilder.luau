-- Semantic compact practice layouts; original multiplayer templates are never edited.
local Builder={}
function Builder.build(source,destination)
 local count=0
 local compact=require(game.ServerStorage.RTSTacticalMapBuilder47)
 for _,original in source:GetChildren()do
  if original:GetAttribute("RTS_GameMode")~="1v1"or original:GetAttribute("RTS_LaunchReady")~=true then continue end
  local name="Solo_"..original.Name
  if not destination:FindFirstChild(name)then
   local map=compact.rebuild(original,"1v1",true);map.Name=name
   map:SetAttribute("RTS_MapName",name);map:SetAttribute("RTS_SourceMap",original.Name)
   map.Parent=destination;count+=1;task.wait()
  end
 end
 return count
end
return Builder
