-- Pass 216: which input the player is mainly using right now. UserInputService.PreferredInput updates when a hybrid
-- device switches (touch laptop, tablet with a keyboard); TouchEnabled only says a touch screen exists.
local UIS=game:GetService("UserInputService")
local I={}
function I.touch()
 local ok,pref=pcall(function()return UIS.PreferredInput end)
 if ok and pref~=nil then return pref==Enum.PreferredInput.Touch end
 return UIS.TouchEnabled and not UIS.KeyboardEnabled -- older clients without PreferredInput
end
-- Calls fn(isTouch) whenever the preferred input changes. Returns the connection (nil if the property is missing).
function I.changed(fn)
 local ok,signal=pcall(function()return UIS:GetPropertyChangedSignal("PreferredInput")end)
 if not ok then return nil end
 return signal:Connect(function()fn(I.touch())end)
end
return I
