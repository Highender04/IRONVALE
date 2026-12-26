-- Cinematic lobby camera; the battlefield retains the established player-follow camera.
local Players=game:GetService("Players");local Run=game:GetService("RunService");local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer;local UI=require(game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("IronvaleUI"))
local gui=UI.make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="RTSCourtyardGui",ResetOnSpawn=false,DisplayOrder=35})
local back=UI.action(gui,"ReturnCouncil","←  Home",function()player:SetAttribute("RTS_LobbyWalking",false)end)
back.Position=UDim2.new(1,-184,0,20);back.Size=UDim2.fromOffset(168,44)
local active=false;local controls;local t=0;local observedLobby;local signsConnection
local environment=require(game.ReplicatedStorage.RTS:WaitForChild("RTSLobbyEnvironment74"))
local life=require(game.ReplicatedStorage.RTS:WaitForChild("RTSLobbyLife26"))
local scenes=require(game.ReplicatedStorage.RTS:WaitForChild("RTSSceneView131")).new(player)
task.spawn(function()local m=player.PlayerScripts:WaitForChild("PlayerModule",20);if m then controls=require(m):GetControls()end end)
local blur=Instance.new("BlurEffect");blur.Name="IronvaleHomeFrost88";blur.Enabled=false;blur.Size=0;blur.Parent=workspace.CurrentCamera
local blurTarget=-1;local blurTween
local hiddenAvatar={};local avatarCharacter;local avatarConnection
local function restoreAvatar()
 if avatarConnection then avatarConnection:Disconnect();avatarConnection=nil end
 for part,value in hiddenAvatar do if part.Parent then part.LocalTransparencyModifier=value end end
 hiddenAvatar={};avatarCharacter=nil
end
local function hideAvatar()
 local char=player.Character;if char==avatarCharacter then return end
 restoreAvatar();avatarCharacter=char;if not char then return end
 local function hide(part)
  if part:IsA("BasePart")then hiddenAvatar[part]=part.LocalTransparencyModifier;part.LocalTransparencyModifier=1 end
 end
 for _,part in char:GetDescendants()do hide(part)end
 avatarConnection=char.DescendantAdded:Connect(hide)
end
local function restore()
 local cam=workspace.CurrentCamera;cam.CameraType=Enum.CameraType.Custom
 local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid");if hum then cam.CameraSubject=hum end
 if controls then controls:Enable()end;restoreAvatar()
 if blurTween then blurTween:Cancel();blurTween=nil end;blur.Enabled=false;blur.Size=0;blurTarget=-1
 local lobby=workspace:FindFirstChild("RTSLobby");if lobby then for _,x in lobby:GetDescendants()do if x:IsA("BillboardGui")then x.Enabled=true end end;lobby:SetAttribute("CinematicSignsHidden",nil)end
end
-- pass 214: on the first view of the courtyard the camera glides down from high above the walls (after the loading screen)
local arrivalStart,arrived=nil,false
local function arrival(final)
 if arrived or player:GetAttribute("RTS_ReducedMotion")==true then arrived=true;return final end
 local loading=player.PlayerGui:FindFirstChild("RTSLoadingScreen")
 local from=CFrame.lookAt(final.Position-final.LookVector*95+Vector3.new(0,70,0),final.Position+final.LookVector*60)
 if loading and loading.Enabled then return from end
 arrivalStart=arrivalStart or os.clock()
 local k=math.clamp((os.clock()-arrivalStart)/3.4,0,1);k=k*k*(3-2*k)
 if k>=1 then arrived=true end
 return from:Lerp(final,k)
end
local nextWorldUpdate=0
local sceneConnection=Run.Heartbeat:Connect(function()
 if os.clock()<nextWorldUpdate then return end;nextWorldUpdate=os.clock()+.2
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 scenes:update(phase)
 environment:update(phase=="Lobby",scenes:root("RTSLobby"),player:GetAttribute("RTS_SfxVolume")or .65)
 scenes:weather(phase)
 life.update(phase=="Lobby"and scenes:root("RTSLobby")or nil)
end)
Run:BindToRenderStep("IronvaleLobbyComposition",Enum.RenderPriority.Camera.Value+4,function(dt)
 local phase=player:GetAttribute("RTS_MatchPhase")or"Lobby"
 local desired=player:GetAttribute("RTS_LobbyCinematic")==true and phase=="Lobby"
 back.Visible=phase=="Lobby"and not desired
 local touch=player.PlayerGui:FindFirstChild("TouchGui");if touch then touch.Enabled=not desired end
 if desired then
  active=true;t+=math.min(dt,.05)
  if controls then controls:Disable()end;hideAvatar()
  local lobby=workspace:FindFirstChild("RTSLobby");if lobby and lobby~=observedLobby then observedLobby=lobby;if signsConnection then signsConnection:Disconnect()end;signsConnection=lobby.DescendantAdded:Connect(function(x)if active and x:IsA("BillboardGui")then x.Enabled=false end end)end;if lobby and not lobby:GetAttribute("CinematicSignsHidden")then for _,x in lobby:GetDescendants()do if x:IsA("BillboardGui")then x.Enabled=false end end;lobby:SetAttribute("CinematicSignsHidden",true)end
  local cam=workspace.CurrentCamera;cam.CameraType=Enum.CameraType.Scriptable;cam.FieldOfView=46
  local markers=lobby and lobby:FindFirstChild("Markers");local view
  if markers then for _,m in markers:GetChildren()do if m:GetAttribute("RTS_LobbyMarker74")=="LobbyView"then view=m;break end end end
  local base=view and view:GetPivot()or CFrame.lookAt(Vector3.new(-50,33,-1133),Vector3.new(-20,19,-1245))
  -- Reframe the authored view without moving its marker or altering the scene.
  local panorama=view and lobby:GetAttribute("RTS_UpperCitadel171")==true and cam.ViewportSize.X>=cam.ViewportSize.Y*1.3
  if panorama then base*=CFrame.new(-6,-1,-19) end
  cam.CFrame=arrival(base*CFrame.new(player:GetAttribute("RTS_ReducedMotion")==true and 0 or math.sin(t*.06)*.18,0,0))
  if blur.Parent~=cam then blur.Parent=cam end
  local page=player:GetAttribute("RTS_HomePage")or"Home"
  local target=0
  if target~=blurTarget then
   blurTarget=target;if blurTween then blurTween:Cancel()end;blur.Enabled=true
   blurTween=Tween:Create(blur,TweenInfo.new(player:GetAttribute("RTS_ReducedMotion")==true and 0 or .28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=target});blurTween:Play()
  end
 elseif active then active=false;restore();workspace.CurrentCamera.FieldOfView=70 end
end)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()if player:GetAttribute("RTS_MatchPhase")~="Lobby"then back.Visible=false;restore()end end)

script.Destroying:Once(function()
 Run:UnbindFromRenderStep("IronvaleLobbyComposition")
 sceneConnection:Disconnect()
 if signsConnection then signsConnection:Disconnect()end
 restore();life.update(nil);scenes:destroy();environment:update(false,nil,0);blur:Destroy();gui:Destroy()
end)

