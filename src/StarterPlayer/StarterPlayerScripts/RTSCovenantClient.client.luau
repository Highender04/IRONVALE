-- One council modal, opened from the lobby or readiness screen. No floating duplicate banner.
local player=game.Players.LocalPlayer
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local gui=Instance.new("ScreenGui");gui.Name="RTSCovenantLobby";gui.ResetOnSpawn=false;gui.DisplayOrder=90;gui.Parent=player:WaitForChild("PlayerGui")
local trigger=Instance.new("TextButton");trigger.Visible=false;trigger.Parent=gui
local view=require(RTS:WaitForChild("RTSKingPerkView")).new({Gui=gui,Button=trigger,Constants=require(RTS.Constants),Lobby=true})
local event=Instance.new("BindableEvent");event.Name="RTSOpenCovenant";event.Parent=player.PlayerScripts
event.Event:Connect(function()
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 if phase=="Lobby"then
  local navigation=player.PlayerScripts:FindFirstChild("RTSHomeNavigate83")
  if navigation then navigation:Fire("Perks")else view:open()end
 elseif phase=="Ready"or phase=="Results"then view:open()end
end)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()
 local p=player:GetAttribute("RTS_MatchPhase");if p~="Lobby"and p~="Ready"and p~="Results"then view:close()end
end)
