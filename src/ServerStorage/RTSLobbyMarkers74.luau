local Rules=require(script.Parent.RTSLobbySceneRules74)
local M={}
local V=Vector3.new
function M.make(id)
 local d=assert(Rules.Definitions[id],"Choose a lobby marker.")
 local m=Instance.new("Model");m.Name=d.Name
 m:SetAttribute("RTS_MapBuilderObject",true);m:SetAttribute("RTS_MapObjectType","LobbyMarker");m:SetAttribute("RTS_EditorAsset57",id);m:SetAttribute("RTS_LobbyMarker74",id)
 local color=id=="LobbySpawn"and Color3.fromRGB(99,190,151)or d.Camera and Color3.fromRGB(147,171,218)or Color3.fromRGB(207,172,91)
 local p=Instance.new("Part");p.Name="Anchor";p.Size=V(5,.2,5);p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.Transparency=.35;p.Color=color;p.Material=Enum.Material.Neon;p:SetAttribute("RTS_LobbyAnchor74",true);p.Parent=m
 local arrow=Instance.new("WedgePart");arrow.Name="Facing";arrow.Size=V(2,.35,3);arrow.CFrame=CFrame.new(0,.4,-3.5)*CFrame.Angles(0,math.pi,0);arrow.Color=color;arrow.Anchored=true;arrow.CanCollide=false;arrow.CanTouch=false;arrow.CanQuery=false;arrow:SetAttribute("RTS_LobbyHelper74",true);arrow.Parent=m
 if d.Action then
  local circle=Instance.new("Part");circle.Name="Interaction radius ·14stud";circle.Shape=Enum.PartType.Cylinder;circle.Size=V(.08,28,28);circle.CFrame=CFrame.new(0,.08,0)*CFrame.Angles(0,0,math.pi/2);circle.Anchored=true;circle.CanCollide=false;circle.CanTouch=false;circle.CanQuery=false;circle.Transparency=.9;circle.Color=color;circle.Material=Enum.Material.Neon;circle:SetAttribute("RTS_LobbyHelper74",true);circle.Parent=m
 end
 local gui=Instance.new("BillboardGui");gui.Name="Editor label";gui.Size=UDim2.fromOffset(170,40);gui.StudsOffset=V(0,3,0);gui.AlwaysOnTop=true;gui.MaxDistance=150;gui:SetAttribute("RTS_LobbyHelper74",true);gui.Parent=p
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(25,31,30);label.BackgroundTransparency=.2;label.TextColor3=color;label.Font=Enum.Font.BuilderSansBold;label.TextSize=12;label.Text=d.Name.."\n"..(d.Action and"Interact within14studs"or d.Camera and"Arrow = camera direction"or"Arrow = arrival direction");label.Parent=gui
 m.PrimaryPart=p;m.WorldPivot=CFrame.identity;return m
end
return M