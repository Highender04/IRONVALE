-- Pass 213: keep the big visual libraries out of the join download. Everything in ReplicatedStorage is sent to a
-- player before they can play; the map previews (~7.9k parts) and the stud skin library (~5.7k parts, 3.7k meshes)
-- were most of it. They now live in ServerStorage.RTSDeliveredAssets213, and each player gets only the pieces they
-- look at, cloned into PlayerGui.RTSAssets213.<Kind> (PlayerGui replicates to its owner only).
-- Client side: ReplicatedStorage.RTS.RTSAssets213 (find / request / onArrive).
local SS=game:GetService("ServerStorage")
local Players=game:GetService("Players")
local D={}
D.Kinds={MapPreviews=true,StudSkins190=true}
D.PerTenSeconds=200 -- a shop page asks for a few dozen skins at once

local function store()
 local s=SS:FindFirstChild("RTSDeliveredAssets213")or Instance.new("Folder")
 s.Name="RTSDeliveredAssets213";s.Parent=SS;return s
end
-- The server-side library for a kind. A copy still in ReplicatedStorage (the edit place keeps them there) is moved in.
function D.folder(kind)
 assert(D.Kinds[kind],"unknown asset kind")
 local s=store();local f=s:FindFirstChild(kind)
 local rts=game.ReplicatedStorage:FindFirstChild("RTS");local old=rts and rts:FindFirstChild(kind)
 if old then
  if f then for _,c in old:GetChildren()do if not f:FindFirstChild(c.Name)then c.Parent=f end end;old:Destroy()
  else old.Parent=s;f=old end
 end
 if not f then f=Instance.new("Folder");f.Name=kind;f.Parent=s end
 return f
end
local function inbox(player,kind)
 local gui=player:FindFirstChildOfClass("PlayerGui");if not gui then return nil end
 local root=gui:FindFirstChild("RTSAssets213")or Instance.new("Folder");root.Name="RTSAssets213";root.Parent=gui
 local f=root:FindFirstChild(kind)or Instance.new("Folder");f.Name=kind;f.Parent=root;return f
end
local function current(have,src)
 -- map previews are rebuilt when a map changes; skins never change at runtime (both attributes nil = equal)
 return have:GetAttribute("RTS_PreviewVersion")==src:GetAttribute("RTS_PreviewVersion")and have:GetAttribute("RTS_ContentSource")==src:GetAttribute("RTS_ContentSource")
end
function D.give(player,kind,name)
 local lib=D.folder(kind);local out=inbox(player,kind)
 if not out then return false end
 local src=lib:FindFirstChild(name);if not src then return false end
 local have=out:FindFirstChild(name)
 if have and current(have,src)then return true end
 if have then have:Destroy()end
 src:Clone().Parent=out
 return true
end
function D.init(RTS)
 for kind in D.Kinds do D.folder(kind)end -- before anyone joins, so nobody downloads them on join
 local events=RTS:FindFirstChild("Events")or Instance.new("Folder");events.Name="Events";events.Parent=RTS
 local remote=events:FindFirstChild("RequestAsset213")or Instance.new("RemoteEvent");remote.Name="RequestAsset213";remote.Parent=events
 local budget={}
 remote.OnServerEvent:Connect(function(player,kind,name)
  if typeof(kind)~="string"or not D.Kinds[kind]or typeof(name)~="string"or #name==0 or #name>100 then return end
  local now=os.clock();local b=budget[player]
  if not b or now-b.At>10 then b={At=now,Count=0};budget[player]=b end
  b.Count+=1;if b.Count>D.PerTenSeconds then return end
  D.give(player,kind,name)
 end)
 Players.PlayerRemoving:Connect(function(p)budget[p]=nil end)
end
return D
