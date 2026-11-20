-- Battlefield recovery retention. Quick copies and waiting-to-export copies stay packed.
local S = game:GetService("ServerStorage")
local H = game:GetService("HttpService")
local Encoding = game:GetService("EncodingService")
local Native = game:GetService("SerializationService")
local Store = require(script.Parent.RTSArchiveStore95)
local R = {Limit = 5, Identity = "RTS_MapRecoveryId160"}
local pendingName = "RTSMapArchivePending160"
local scheduled = {}

local function folder(name)
 local existing = S:FindFirstChild(name)
 if existing then return existing end
 local result = Instance.new("Folder")
 result.Name = name
 result.Parent = S
 return result
end

function R.identify(map)
 local id = map:GetAttribute(R.Identity)
 if not id then
  id = H:GenerateGUID(false)
  map:SetAttribute(R.Identity, id)
 end
 return id
end

function R.inherit(map, source)
 if source then map:SetAttribute(R.Identity, R.identify(source)) end
 return R.identify(map)
end

function R.time(draft)
 return draft:GetAttribute("RTS_DraftCreatedAt59") or draft:GetAttribute("RTS_EditedAt59") or 0
end

local function newest(a, b)
 if R.time(a) ~= R.time(b) then return R.time(a) > R.time(b) end
 return a.Name < b.Name
end

local function isManual(draft)
 local reason = draft:GetAttribute("RTS_DraftReason59")
 return reason == "checkpoint" or reason == "manual"
end

function R.keep(drafts, activeOwners)
 local ranked = table.clone(drafts)
 table.sort(ranked, newest)
 local keep, seen, count = {}, {}, 0
 local function add(draft)
  if not keep[draft] and count < R.Limit then
   keep[draft] = true
   count += 1
  end
 end
 for _, draft in ranked do
  local owner = draft:GetAttribute("RTS_EditorOwnerId62")
  if owner and activeOwners[owner] and not seen[owner] then
   add(draft)
   seen[owner] = true
  end
 end
 for _, draft in ranked do if isManual(draft) then add(draft) end end
 for _, draft in ranked do add(draft) end
 return keep
end

function R.activeOwners(id)
 local owners = {}
 for _, map in workspace:GetChildren() do
  if map:IsA("Model") and map.Name:match("^RTSMapBuilder_Working") and map:GetAttribute(R.Identity) == id then
   local owner = map:GetAttribute("RTS_EditorOwnerId62")
   if owner then owners[owner] = true end
  end
 end
 return owners
end

function R.trim(id)
 local quick = folder("RTSMapDrafts")
 local matching = {}
 for _, draft in quick:GetChildren() do
  if draft:IsA("Model") and draft:GetAttribute(R.Identity) == id then
   matching[#matching + 1] = draft
  end
 end
 if #matching <= R.Limit then return end
 local keep = R.keep(matching, R.activeOwners(id))
 local pending = folder(pendingName)
 for _, draft in matching do
  if not keep[draft] and draft.Parent == quick and Store.isPacked(draft) then
   draft.Parent = pending
  end
 end
end

function R.capture(map, reason, name)
 assert(not game:GetService("RunService"):IsRunning(), "Recovery is available in Studio Edit mode.")
 local lobby = map:GetAttribute("RTS_SceneKind74") == "Lobby"
 local id = not lobby and R.identify(map)
 local draft = Store.snapshot(map, nil, name)
 draft:SetAttribute("RTS_DraftCreatedAt59", DateTime.now().UnixTimestampMillis)
 draft:SetAttribute("RTS_DraftReason59", reason)
 draft.Parent = folder(lobby and "RTSLobbyDrafts" or "RTSMapDrafts")
 if id then R.trim(id) end
 return draft
end

-- Other Team Create clients may finish a capture at the same time. Reconcile received drafts
-- without yielding or deleting a recovery payload. Old clients can only add packed copies.
function R.watch()
 return folder("RTSMapDrafts").ChildAdded:Connect(function(draft)
  local id = draft:GetAttribute(R.Identity)
  if not id or scheduled[id] then return end
  scheduled[id] = true
  task.defer(function()
   scheduled[id] = nil
   R.trim(id)
  end)
 end)
end

function R.copyDraft(draft)
 local restored = Store.copy(draft)
 restored:SetAttribute(R.Identity, draft:GetAttribute(R.Identity))
 return restored
end

function R.payloadHash(draft)
 local payload = assert(draft:FindFirstChild("RTSArchivePayload95"), "Missing packed recovery data.")
 local chunks = {}
 for i = 1, payload:GetAttribute("Chunks95") do
  chunks[i] = assert(payload:FindFirstChild(string.format("%05d", i)), "Missing recovery chunk.").Value
 end
 local data = Encoding:Base64Decode(buffer.fromstring(table.concat(chunks)))
 assert(buffer.len(data) == payload:GetAttribute("Bytes95"), "Incomplete packed recovery data.")
 local digest = Encoding:ComputeBufferHash(data, Enum.HashAlgorithm.Sha256)
 local hex = {}
 for i = 0, buffer.len(digest) - 1 do hex[#hex + 1] = string.format("%02x", buffer.readu8(digest, i)) end
 return table.concat(hex)
end

function R.pendingCount()
 local pending = S:FindFirstChild(pendingName)
 return pending and #pending:GetChildren() or 0
end

function R.removeVerified(pending, originals, hashes)
 local removed = 0
 for draft, hash in originals do
  if draft.Parent == pending and hashes[draft.Name] == hash and R.payloadHash(draft) == hash then
   draft:Destroy()
   removed += 1
  end
 end
 return removed
end

-- File dialogs run only on explicit request. Cancellation or any validation error leaves
-- every pending copy in Studio. A draft added while the dialog is open is never purged.
function R.exportPending(plugin)
 local pending = S:FindFirstChild(pendingName)
 if not pending or #pending:GetChildren() == 0 then return "No older drafts waiting to export." end
 local originals, expected = {}, 0
 for _, draft in pending:GetChildren() do
  if Store.isPacked(draft) then
   originals[draft] = R.payloadHash(draft)
   expected += 1
  end
 end
 if expected == 0 then return "No packed drafts ready to export." end
 local selection = game:GetService("Selection")
 local before = selection:Get()
 selection:Set({pending})
 local ok, saved = pcall(plugin.PromptSaveSelectionAsync, plugin, "IRONVALE-MapDraftArchive-" .. os.date("!%Y-%m-%d-%H%M%S") .. ".rbxm")
 local current = selection:Get()
 if #current == 1 and current[1] == pending then
  local valid = {}
  for _, item in before do if item.Parent then valid[#valid + 1] = item end end
  selection:Set(valid)
 end
 assert(ok, saved)
 if not saved then return "Export cancelled. Recovery copies are still in Studio." end

 local file = game:GetService("StudioService"):PromptImportFileAsync({"rbxm", "rbxmx"})
 if not file then return "Archive saved. Select it for verification before removing copies from Studio." end
 local data = buffer.fromstring(file:GetBinaryContents())
 file:Destroy()
 local roots = Native:DeserializeInstancesAsync(data)
 local hashes = {}
 local matched, err = pcall(function()
  assert(#roots == 1 and roots[1].Name == pendingName, "Choose the archive that was just exported.")
  for _, draft in roots[1]:GetChildren() do
   if Store.isPacked(draft) then
    assert(not hashes[draft.Name], "Archive contains duplicate draft names.")
    hashes[draft.Name] = R.payloadHash(draft)
   end
  end
  for draft, hash in originals do
   assert(hashes[draft.Name] == hash, "Archive does not match all selected drafts. Recovery copies are still in Studio.")
  end
 end)
 for _, root in roots do root:Destroy() end
 assert(matched, err)

 local history = game:GetService("ChangeHistoryService")
 local recording = history:TryBeginRecording("IRONVALEArchive160", "Remove verified exported map drafts")
 if not recording then return "Archive verified. Close the active edit operation and export again to remove its copies." end
 local finished, removed = pcall(R.removeVerified, pending, originals, hashes)

 history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
 assert(finished, removed)
 return string.format("%d verified drafts moved to disk. Keep the archive with your project backups.", removed)
end

return R
