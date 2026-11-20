-- General server notices. Contains no administrative roles, UI or permissions.
local Players=game:GetService("Players")
local StarterGui=game:GetService("StarterGui")
local event=game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("Events"):WaitForChild("SystemNotice89")
event.OnClientEvent:Connect(function(message)
 if typeof(message)~="string"or #message>1000 then return end
 task.spawn(function()
  for attempt=1,3 do
   local ok=pcall(function()StarterGui:SetCore("SendNotification",{Title="IRONVALE",Text=message,Duration=8})end)
   if ok then return end
   task.wait(.5)
  end
 end)
end)
