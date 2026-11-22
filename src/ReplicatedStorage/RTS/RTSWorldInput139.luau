-- One pointer policy for existing battlefield controls; no player-facing UI.
local I={}
function I.blocks(object)
 local screen=object:FindFirstAncestorWhichIsA("ScreenGui")
 if not screen or not screen.Enabled then return false end
 -- Roblox's touch controls: the dynamic thumbstick zone covers the lower-left screen and must not eat world taps
 if screen.Name=="TouchGui"and screen.Parent and screen.Parent:IsA("PlayerGui")then return false end
 local current=object
 while current and current~=screen do
  if current:IsA("GuiObject")and not current.Visible then return false end
  if current:IsA("CanvasGroup")and current.GroupTransparency>=1 then return false end
  current=current.Parent
 end
 return object:IsA("GuiButton")or object:IsA("TextBox")or object:IsA("ScrollingFrame")
  or object.Active or object.BackgroundTransparency<.99
end
function I.at(player,position)
 if game:GetService("GuiService").MenuIsOpen or game:GetService("UserInputService"):GetFocusedTextBox()
  or player:GetAttribute("RTS_OverlayOpen")==true then return true end
 local gui=player:FindFirstChildOfClass("PlayerGui")
 if not gui or not position then return false end
 for _,object in gui:GetGuiObjectsAtPosition(position.X,position.Y)do
  if I.blocks(object)then return true end
 end
 return false
end
return I
