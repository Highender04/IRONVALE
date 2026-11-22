-- Additional workshop panels; the existing controller owns input, history and placement.
local M={}
function M.new(a)
 local E=a.E;local make,button,caption,ordered,list,entry=a.Make,a.Button,a.Caption,a.Ordered,a.List,a.Entry
 local P=a.Theme
 local x={}
 local selector=make("Frame",a.Root,{Name="SceneMode74",Position=UDim2.fromOffset(14,62),Size=UDim2.new(1,-28,0,34),BackgroundTransparency=1})
 local buttons={}
 for i,mode in {"Battlefield","Lobby"}do
  local b=button(selector,mode,mode,function()a.Switch(mode)end,34);b.Position=UDim2.new((i-1)*.5,0,0,0);b.Size=UDim2.new(.5,-4,1,0);buttons[mode]=b
 end
 local panel=ordered(make("Frame",a.Pages.Setup,{Name="LobbyTools74",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(panel);panel.LayoutOrder=1
 x.ActiveLabel=caption(panel,"ACTIVE LOBBY",24)
 x.OpenActive=ordered(button(panel,"EditActiveLobby113","Edit active lobby",function()a.Run("Open active lobby",function()
  local m=E.openActiveLobby();a.Loaded(m);a.Camera();a.RefreshLibrary()
  return "Active lobby opened in your own canvas. Your previous canvas is in Recovery drafts. Saving a draft does not replace the active lobby."
 end)end,42,true))
 ordered(button(panel,"OpenLobbyLibrary113","Browse saved lobbies",function()a.OpenLibrary()end,36))
 caption(panel,"Your lobby canvas is an independent draft. Objects → Lobby contains spawns and interaction markers. Use Save → Use as active lobby when your edits are ready.",64)
 ordered(button(panel,"ImportCourtyard74","New scene from the original courtyard",function()a.Run("Copy courtyard",function()a.Loaded(E.importCourtyard());a.Camera();return "Editable courtyard copied. Your previous lobby canvas is in Recovery drafts."end)end,40,true))
 ordered(button(panel,"CheckLobby74","Check spawns and interaction positions",function()a.Run("Check lobby",function()
  local result=E.validate(a.Working());x.Audit.Text=(result.Ready and"Positions are valid."or table.concat(result.Errors,"\n")).."\n"..table.concat(result.Warnings,"\n");return result.Ready and"Positions are valid. Activation also checks walking routes."or"Fix the issues listed in Lobby setup before activation."
 end)end,38))
 x.Audit=ordered(make("TextLabel",panel,{Name="LobbyDiagnostics",Text="Draft saving never requires these checks.",Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=P.Muted,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y}))
 caption(panel,"LOBBY LIGHTING & AMBIENCE",24)
 local clock=entry(panel,"Time of day ·0–24","16");local bright=entry(panel,"Brightness ·0.1–5","2");local fog=entry(panel,"Atmosphere ·0–0.65","0.22")
 local sound=entry(panel,"Optional ambience audio asset ID","");local volume=entry(panel,"Ambience volume ·0–0.6","0.15")
 ordered(button(panel,"ApplyLobbyEnvironment74","Apply lobby environment settings",function()a.Run("Lobby environment",function()
  E.setEnvironment(a.Working(),{ClockTime=clock.Text,Brightness=bright.Text,Atmosphere=fog.Text,Ambience=sound.Text,AmbienceVolume=volume.Text});return "Stored for lobby play. Battle lighting is restored when leaving the lobby. Audio must be permitted for this experience."
 end)end,42))
 local preview=ordered(make("Frame",a.Pages.Save,{Name="LobbyPreview74",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(preview);preview.LayoutOrder=1
 caption(preview,"LOBBY · draft saving and activation are separate",40)
 ordered(button(preview,"PreviewLobby74","Preview lobby",function()a.Stop();local ok,result=pcall(E.previewLobby,a.Working());a.Say(ok and"Preview copy opened at arrival height. Use Studio camera controls. End preview returns to your untouched canvas."or result,not ok)end,38))
 ordered(button(preview,"EndLobbyPreview74","End preview · return to my canvas",function()E.closePreview();a.Camera()end,34))
 ordered(button(preview,"ActivateLobby74","Use as active lobby",function()a.Run("Activate lobby",function()
  E.activateLobby(a.Working(),a.Name());a.RefreshLibrary();return "Active lobby snapshot saved. New servers use it after Save to Roblox and a later private publish. Existing matches and servers are unchanged."
 end)end,44,true))
 caption(preview,"Save draft does not change the active scene. Activation keeps the previous active snapshot in Lobby recovery. This workshop never publishes.",64)
 local trashTitle=caption(a.Pages.Save,"REMOVED SCENES · recoverable",26)
 local trash=ordered(make("Frame",a.Pages.Save,{Name="RemovedScenes74",Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(trash,6)
 function x:refreshRemoved()
  for _,o in trash:GetChildren()do if o:IsA("GuiObject")then o:Destroy()end end
  local entries=E.removed()
  for _,d in entries do button(trash,d.Id,"Restore · "..d.Name,function()a.Run("Restore scene",function()E.restoreRemoved(d.Id);a.RefreshLibrary();return "Restored to the saved library. Activation was not changed."end)end,38)end
  if #entries==0 then a.Text(trash,"Empty","Removed maps and lobbies can be restored here.",11,34,P.Muted)end
 end
 function x:libraryRow(parent,d,open)
  local row=make("Frame",parent,{Name=d.Name,Size=UDim2.new(1,0,0,58),BackgroundTransparency=1})
  local lobby=E.sceneMode()=="Lobby"
  local label=d.Name.." · "..(lobby and(d.Ready and"Active snapshot"or"Lobby draft")or(d.Mode.." · "..(d.Ready and"Enabled"or"Draft")))
  local b=button(row,"Open",label,open,58);b.Size=UDim2.new(.75,-4,1,0);b.TextSize=12
  local armed=0;local remove
  remove=button(row,"Remove","Remove",function()
   if os.clock()>armed then armed=os.clock()+8;remove.Text="Confirm\nremove";a.Say("Click Confirm remove within8seconds. The saved scene moves to Removed scenes; the open canvas and current matches are preserved.");return end
   a.Run("Remove scene",function()E.removeSaved(d.Name);a.RefreshLibrary();return "Removed from the library and future voting. Restore it below. An active lobby removal selects the original courtyard for future servers."end)
  end,58);remove.Position=UDim2.new(.75,0,0,0);remove.Size=UDim2.new(.25,0,1,0);remove.TextSize=11
 end
 function x:sync()
  local lobby=E.sceneMode()=="Lobby";panel.Visible=lobby;preview.Visible=lobby
  if lobby then
   local active=E.activeLobbyInfo()
   x.ActiveLabel.Text="ACTIVE LOBBY · "..active.Name
   x.OpenActive.Text=active.Available and("Edit active lobby · "..active.Name)or"No active lobby saved"
   x.OpenActive.Active=active.Available;x.OpenActive.AutoButtonColor=active.Available
  end
  for mode,b in buttons do b.BackgroundColor3=mode==E.sceneMode()and P.Gold or P.Raised;b.TextColor3=mode==E.sceneMode()and P.Ink or P.Text end
  local m=E.working();if m and lobby then
   if not clock:IsFocused()then clock.Text=tostring(m:GetAttribute("RTS_LobbyClockTime74")or 16)end
   if not bright:IsFocused()then bright.Text=tostring(m:GetAttribute("RTS_LobbyBrightness74")or 2)end
   if not fog:IsFocused()then fog.Text=tostring(m:GetAttribute("RTS_LobbyAtmosphere74")or .22)end
   if not sound:IsFocused()then sound.Text=tostring(m:GetAttribute("RTS_LobbyAmbience74")or"")end
   if not volume:IsFocused()then volume.Text=tostring(m:GetAttribute("RTS_LobbyAmbienceVolume74")or .15)end
  end
  for _,name in {"MissingStarts","StarterFarms","CopySharedCanvas"}do local o=a.Pages.Setup:FindFirstChild(name);if o then o.Visible=not lobby end end
  local save=a.Pages.Save:FindFirstChild("SavePlayable");if save then save.Visible=not lobby end
  local draft=a.Pages.Save:FindFirstChild("SaveDraft");if draft then draft.Text=lobby and"Save lobby draft"or"Save draft · keep out of voting"end
 end
 return x
end
return M