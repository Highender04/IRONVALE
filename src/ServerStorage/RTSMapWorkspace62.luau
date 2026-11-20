-- Separate per-collaborator authoring canvases. Saved battlefields stay at the origin.
local W={}
local V=Vector3.new
local ownerId,ownerName,origin
local mode="Battlefield"
local prefix="RTSMapBuilder_Working"
function W.mode()return mode end
function W.setMode(value)
 assert(not game.RunService:IsRunning(),"Stop Play before changing scene modes.")
 assert(value=="Battlefield"or value=="Lobby","Choose Battlefield or Lobby.")
 mode=value;prefix=value=="Lobby"and"RTSLobbyBuilder_Working"or"RTSMapBuilder_Working";origin=nil
 return W.info()
end
local function edit()assert(not game.RunService:IsRunning(),"Stop Play before editing maps.")end
function W.bind(id,name)
 edit();assert(type(id)=="number"and id>0 and id%1==0,"Sign into Studio before using Map Maker.")
 if ownerId~=id then origin=nil end
 ownerId=id;ownerName=name or tostring(id)
 local m=W.working();if m then origin=V(m.Ground.Position.X,0,m.Ground.Position.Z)end
 return W.info()
end
function W.name()return ownerId and(prefix.."_"..ownerId)or prefix end
function W.info()return {UserId=ownerId,UserName=ownerName,WorkingName=W.name(),SceneMode=mode}end
function W.working()
 local m=workspace:FindFirstChild(W.name())
 if m and ownerId and m:GetAttribute("RTS_EditorOwnerId62")~=ownerId then return nil end
 return m
end
function W.assertOwned(m)
 if ownerId then assert(m and m==W.working(),"That is another builder's canvas. Use Go to my map or open a copy in your workspace.")end
end
local function candidates()
 local out={}
 for _,m in workspace:GetChildren()do if m:IsA("Model")and m:FindFirstChild("Ground")and(m:GetAttribute("RTS_EditorOnly62")or m.Name:find("RTSMapBuilder_Working",1,true)==1 or m.Name:find("RTSLobbyBuilder_Working",1,true)==1)then out[#out+1]=m end end
 return out
end
local function conflict(at,ignore)
 for _,m in candidates()do if m~=ignore then local p=m.Ground.Position
  if math.abs(at.X-p.X)<1024 and math.abs(at.Z-p.Z)<1024 then return m end
 end end
end
local function choose(ignore)
 local seed=(ownerId or 0)%1024
 for step=0,1023 do
  local slot=(seed+step)%1024
  local at=V((slot%32-16)*1280,0,(math.floor(slot/32)+2)*1280)
  if not conflict(at,ignore)then return at end
 end
 error("No free authoring area. Archive unused working canvases before creating another.")
end
function W.origin()
 if not ownerId then return V()end
 local m=W.working()
 if m then origin=V(m.Ground.Position.X,0,m.Ground.Position.Z)end
 if not origin or conflict(origin,m)then origin=choose(m)end
 return origin
end
function W.prepare(m,at)
 assert(m and m:FindFirstChild("Ground"),"Map ground is missing.")
 require(script.Parent.RTSFarmPlotsNormal74).apply(m)
 require(game.ReplicatedStorage.RTS.RTSNavalRules).removeLegacyHarborLabels(m)
 m.Name=W.name()
 if ownerId then
  m:SetAttribute("RTS_EditorOwnerId62",ownerId);m:SetAttribute("RTS_EditorOwnerName62",ownerName)
  m:SetAttribute("RTS_EditorOnly62",true);m:SetAttribute("RTS_MapAuthorId62",ownerId);m:SetAttribute("RTS_MapAuthorName62",ownerName)
 end
 at=at or W.origin()
 local delta=V(at.X-m.Ground.Position.X,0,at.Z-m.Ground.Position.Z)
 if delta.Magnitude>.001 then m:PivotTo(m:GetPivot()+delta)end
 if ownerId then origin=at end
 require(game.ReplicatedStorage.RTS.RTSMedievalStyle95).castles(m);return m
end
function W.normalizedCopy(m)
 local copy=m:Clone();local g=copy.Ground;copy:PivotTo(copy:GetPivot()+V(-g.Position.X,0,-g.Position.Z))
 require(game.ReplicatedStorage.RTS.RTSNavalRules).removeLegacyHarborLabels(copy)
 for _,key in {"RTS_EditorOwnerId62","RTS_EditorOwnerName62","RTS_EditorOnly62"}do copy:SetAttribute(key,nil)end
 return copy
end
function W.checkSave(existing)
 if existing and ownerId then
  local author=existing:GetAttribute("RTS_MapAuthorId62")
  assert(not author or author==ownerId,"This name belongs to another builder's saved map. Choose a different map name to save your copy.")
 end
end
function W.reconcile()
 if not ownerId then return false end
 local m=W.working();if not m then return false end
 local at=V(m.Ground.Position.X,0,m.Ground.Position.Z)
 local other=conflict(at,m)
 if other then
  local otherId=other:GetAttribute("RTS_EditorOwnerId62")or 0
  -- Deterministic priority resolves simultaneous area allocation without moving a friend's map.
  if otherId<ownerId then W.prepare(m,choose(m));return true end
 end
 return false
end
return W
