-- Lobby ambience only. RTSSceneView131/RTSEnvironment134 own the visual environment.
local S=game:GetService("SoundService")
local E={Active=false}
function E:update(enabled,scene,volume)
 enabled=enabled and scene and scene:GetAttribute("RTS_SceneKind74")=="Lobby"
 if not enabled then
  if self.Sound then self.Sound:Destroy();self.Sound=nil end
  self.Active=false;self.Id=nil;return
 end
 self.Active=true
 local id=tostring(scene:GetAttribute("RTS_LobbyAmbience74")or"9119383684")
 if id~=self.Id then
  self.Id=id;if self.Sound then self.Sound:Destroy();self.Sound=nil end
  if id:match("^%d+$")then local sound=Instance.new("Sound");sound.Name="Lobby ambience";sound.SoundId="rbxassetid://"..id;sound.Looped=true;sound.Volume=0;sound.Parent=S;sound:Play();self.Sound=sound end
 end
 if self.Sound then self.Sound.Volume=math.clamp(scene:GetAttribute("RTS_LobbyAmbienceVolume74")or .15,0,.6)*math.clamp(volume or .65,0,1)end
end
return E
