-- IRONVALE local Studio plugin. Project owns its UI and editable catalogue.
local controller;local source;local pending=false
local function start()
 if pending or game:GetService("RunService"):IsRunning()then return end
 local module=game:GetService("ServerStorage"):FindFirstChild("RTSMapWorkshopUI57")
 if not module or(module==source and controller)then return end
 pending=true
 if controller then controller.Destroy();controller=nil end
 source=module
 local ok,result=pcall(function()return require(module).new(plugin)end)
 if ok then controller=result else warn("[IRONVALE WORKSHOP]"..tostring(result));source=nil end
 pending=false
end
local added=game:GetService("ServerStorage").ChildAdded:Connect(function(x)if x.Name=="RTSMapWorkshopUI57"then task.defer(start)end end)
plugin.Unloading:Connect(function()added:Disconnect();if controller then controller.Destroy()end end)
task.defer(start)
