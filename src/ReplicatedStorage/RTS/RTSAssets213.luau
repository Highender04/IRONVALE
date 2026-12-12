-- Pass 213 (client): on-demand visual assets from the server (see ServerScriptService.RTSAssetDelivery213).
-- find(kind,name) returns the delivered copy, or nil after asking the server for it; onArrive re-runs a draw when
-- new pieces land. Kinds: "MapPreviews" (by map name), "StudSkins190" ("StudVoxel_<name>").
local Players=game:GetService("Players")
local A={}
local asked={}
local function folder(kind)
 local gui=Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
 local root=gui and gui:FindFirstChild("RTSAssets213")
 return root and root:FindFirstChild(kind)
end
function A.request(kind,name)
 local key=kind.."\0"..name;local now=os.clock()
 if asked[key]and now-asked[key]<3 then return end -- still on its way: ask again only after a while
 asked[key]=now
 task.spawn(function()
  local events=script.Parent:WaitForChild("Events",10)
  local remote=events and events:WaitForChild("RequestAsset213",10)
  if remote then remote:FireServer(kind,name)end
 end)
end
function A.find(kind,name)
 local f=folder(kind);local o=f and f:FindFirstChild(name)
 if not o then A.request(kind,name)end
 return o
end
-- Calls back (at most twice a second) whenever pieces of this kind arrive.
function A.onArrive(kind,callback)
 task.spawn(function()
  local root=Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("RTSAssets213",math.huge)
  local f=root:WaitForChild(kind,math.huge)
  local queued=false
  f.ChildAdded:Connect(function()
   if queued then return end
   queued=true
   task.delay(.5,function()queued=false;callback()end)
  end)
 end)
end
return A
