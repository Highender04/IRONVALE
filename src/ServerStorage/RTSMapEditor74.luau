-- Lobby facade: the established workshop still owns terrain, grids, surfaces and gizmos.
local B=require(script.Parent.RTSMapEditor64)
local W=require(script.Parent.RTSMapWorkspace62)
local R=require(script.Parent.RTSLobbySceneRules74)
local Markers=require(script.Parent.RTSLobbyMarkers74)
local E=setmetatable({Version="10.2.74"},{__index=B})
local SS=game.ServerStorage;local V=Vector3.new
local function folder(p,n)local f=p:FindFirstChild(n)or Instance.new("Folder");f.Name=n;f.Parent=p;return f end
local function edit(m)assert(not game.RunService:IsRunning(),"Stop Play before editing.");if m then B.assertWorkspace(m)end end
local function clean(n)n=tostring(n or""):gsub("[%c/\\]",""):gsub("^%s+",""):gsub("%s+$",""):sub(1,40);assert(n~="","Enter a scene name.");return n end
local function uid()return game.HttpService:GenerateGUID(false):sub(1,8)end
-- Normalize authored lobby art to the existing editor container contract.
local function lobbyStructure(m)
 if not m or m:GetAttribute("RTS_SceneKind74")~="Lobby"then return m end
 local scenery=m:FindFirstChild("Scenery")
 if scenery and not m:FindFirstChild("Static")then scenery.Name="Static"end
 for _,name in {"Static","TerrainTiles","FarmSpots","Markers","NavalSites"}do folder(m,name)end
 for _,o in m.Static:GetChildren()do
  if o:IsA("Model")or o:IsA("BasePart")then
   if o:GetAttribute("RTS_MapBuilderObject")==nil then o:SetAttribute("RTS_MapBuilderObject",true)end
   if o:GetAttribute("RTS_MapObjectType")==nil then o:SetAttribute("RTS_MapObjectType","Scenery")end
  end
 end
 return m
end
function E.sceneMode()return W.mode()end
function E.isLobby(m)return m and m:GetAttribute("RTS_SceneKind74")=="Lobby"or not m and W.mode()=="Lobby"end
function E.setSceneMode(mode)
 edit();local info=W.setMode(mode);if mode=="Lobby"then lobbyStructure(E.working())end;return info
end
E.Catalog=table.clone(B.Catalog);E.Catalog.Tools=table.clone(B.Catalog.Tools);E.Catalog.Order=table.clone(B.Catalog.Order);E.Catalog.Categories=table.clone(B.Catalog.Categories)
table.insert(E.Catalog.Categories,"Lobby")
for _,id in R.Order do local d=R.Definitions[id];E.Catalog.Tools[id]={Id=id,Name=d.Name,Description=d.Description,Category="Lobby",Width=5,Depth=5,Height=d.Camera and 20 or 0,Paint=false};E.Catalog.Order[#E.Catalog.Order+1]=id end
function E.available(id)
 local d=E.Catalog.Tools[id];if not d then return false end
 return E.sceneMode()=="Lobby"and d.Category~="Gameplay"or E.sceneMode()=="Battlefield"and d.Category~="Lobby"
end
function E.preview(id,biome,o)if R.Definitions[id]then return Markers.make(id)end;return B.preview(id,biome,o)end
function E.measure(id,biome,o)
 if R.Definitions[id]then return{Centre=V(),Size=V(5,.2,5)}end
 return B.measure(id,biome,o)
end
function E.frame(m,id,p,o)
 if not R.Definitions[id]then return B.frame(m,id,p,o)end
 o=o or{};local q=E.snap(p,o.SnapGrid==false and 0 or o.Grid or 4)
 local y=o.SurfaceSnap==false and(m.Ground.Position.Y+m.Ground.Size.Y/2+(o.PlacementHeight or 0))or p.Y
 if o.SurfaceSnap~=false then y=B.surface(m,q)end
 y+=.15+(o.VerticalOffset or 0)+(id=="LobbyView"and(o.Height or 20)or 0)
 return CFrame.new(q.X,y,q.Z)*CFrame.Angles(0,math.rad(o.Rotation or 0),0)
end
function E.canPlace(m,id,p,o)
 if not E.available(id)then return false,"This is not a tool for "..E.sceneMode()..".",CFrame.new(p)end
 if R.Definitions[id]then
  local cf=E.frame(m,id,p,o)
  if not B.inside(m,cf.Position,4)then return false,"Keep the marker inside the lobby.",cf end
  if id=="LobbyView"then return true,"Rotate the arrow to aim the council camera.",cf end
  local safe,why=R.safePose(m,cf)
  -- Drafts permit unfinished markers; activation performs the strict safety check.
  return true,safe and"Supported marker position."or("Draft warning: "..why),cf
 end
 return B.canPlace(m,id,p,o)
end
function E.place(m,id,p,o)
 edit(m);assert(E.available(id),"This tool belongs to the other scene mode.")
 if not R.Definitions[id]then return B.place(m,id,p,o)end
 local ok,why,cf=E.canPlace(m,id,p,o);assert(ok,why)
 if id~="LobbySpawn"and id~="LobbyView"then for _,old in R.markers(m,id)do old.Parent=nil end end
 local root=Markers.make(id);root.Name=root.Name.."_"..uid();root:PivotTo(cf);root.Parent=m.Markers;B.touch(m);return root
end
function E.configure(m,mode)edit(m);if E.isLobby(m)then return end;return B.configure(m,mode)end
function E.create(name,mode,w,d,o)
 edit();if W.mode()~="Lobby"then return B.create(name,mode,w,d,o)end
 o=table.clone(o or{});o.Starts=false;o.Farms=nil
 local m=B.create(name,"1v1",w,d,o);m:SetAttribute("RTS_SceneKind74","Lobby");m:SetAttribute("RTS_GameMode",nil);m:SetAttribute("RTS_LaunchReady",false)
 m:SetAttribute("RTS_LobbyClockTime74",16);m:SetAttribute("RTS_LobbyBrightness74",2);m:SetAttribute("RTS_LobbyAtmosphere74",.22);m:SetAttribute("RTS_LobbyAmbienceVolume74",.15)
 E.place(m,"LobbySpawn",m.Ground.Position+V(0,4,0),{})
 return m
end
local function recover(m,reason)
 local c=B.preserve(m,reason);c.Parent=folder(SS,"RTSLobbyDrafts");return c
end
function E.snapshot(m,automatic)
 if not E.isLobby(m)then return B.snapshot(m,automatic)end
 edit(m);local c=recover(m,automatic and"autosave"or"checkpoint")
 if automatic then
  local all={};for _,d in folder(SS,"RTSLobbyDrafts"):GetChildren()do if d:GetAttribute("RTS_DraftReason59")=="autosave"and d:GetAttribute("RTS_EditorOwnerId62")==W.info().UserId then all[#all+1]=d end end
  table.sort(all,function(a,b)return(a:GetAttribute("RTS_DraftCreatedAt59")or 0)>(b:GetAttribute("RTS_DraftCreatedAt59")or 0)end)
  for i=5,#all do all[i]:SetAttribute("RTS_DraftReason59","autosave_archived");all[i]:SetAttribute("RTS_RecoveryArchived95",true)end
 end;return c
end
function E.drafts()
 if W.mode()~="Lobby"then return B.drafts()end
 local out={};for _,m in folder(SS,"RTSLobbyDrafts"):GetChildren()do if m:IsA("Model")then out[#out+1]={Name=m.Name,Label=m:GetAttribute("RTS_MapName")or m.Name,Mode="Lobby",At=m:GetAttribute("RTS_DraftCreatedAt59")or 0}end end
 for _,m in folder(SS,"RTSLobbyHistory"):GetChildren()do if m:IsA("Model")then out[#out+1]={Name="History74:"..m.Name,Label="Previous version · "..(m:GetAttribute("RTS_MapName")or m.Name),Mode="Lobby",At=m:GetAttribute("RTS_LobbySavedAt74")or 0}end end
 table.sort(out,function(a,b)return a.At>b.At end);return out
end
local function openCopy(source)
 local old=E.working();local at=W.origin();if old then recover(old,"before_open");old.Parent=nil end
 local m=W.prepare(lobbyStructure(require(script.Parent.RTSArchiveStore95).copy(source)),at);m.Parent=workspace;return m
end
function E.load(name)
 if W.mode()~="Lobby"then return B.load(name)end
 edit();return openCopy(assert(folder(SS,"RTSLobbyScenes"):FindFirstChild(name),"Choose a saved lobby."))
end
function E.loadDraft(name)
 if W.mode()~="Lobby"then return B.loadDraft(name)end
 edit();if name:sub(1,10)=="History74:"then return openCopy(assert(folder(SS,"RTSLobbyHistory"):FindFirstChild(name:sub(11)),"Choose a previous lobby version."))end
 return openCopy(assert(folder(SS,"RTSLobbyDrafts"):FindFirstChild(name),"Choose a lobby recovery draft."))
end
local function activeValue()
 local f=folder(SS,"RTSLobbySettings");local v=f:FindFirstChild("ActiveLobby")or Instance.new("StringValue");v.Name="ActiveLobby";v.Parent=f;return v
end
-- Active snapshots are independent from library drafts and personal canvases.
function E.activeLobbyInfo()
 local f=SS:FindFirstChild("RTSLobbySettings")
 local value=f and f:FindFirstChild("ActiveLobby")
 local name=value and value.Value or ""
 local snapshot=f and f:FindFirstChild("ActiveScene")
 local lib=SS:FindFirstChild("RTSLobbyScenes")
 local source=snapshot or(lib and name~=""and lib:FindFirstChild(name))
 return {Name=name~=""and name or(source and source:GetAttribute("RTS_MapName")or"No active lobby"),Available=source~=nil and source:FindFirstChild("Ground")~=nil}
end
function E.openActiveLobby()
 edit();assert(W.mode()=="Lobby","Switch to Lobby first.")
 local f=SS:FindFirstChild("RTSLobbySettings")
 local info=E.activeLobbyInfo();assert(info.Available,"No active lobby is saved. Open a saved lobby or create one first.")
 local lib=SS:FindFirstChild("RTSLobbyScenes")
 local source=f and f:FindFirstChild("ActiveScene")or(lib and lib:FindFirstChild(info.Name))
 -- openCopy recovers only this builder's canvas before opening an independent copy.
 local m=openCopy(source);m:SetAttribute("RTS_MapName",info.Name)
 return m
end
local function checkName(name)
 name=clean(name);W.checkSave(folder(SS,"RTSLobbyScenes"):FindFirstChild(name));return name
end
function E.save(m,name,ready)
 if not E.isLobby(m)then return B.save(m,name,ready)end
 edit(m);lobbyStructure(m);name=checkName(name)
 -- Library drafts and the active snapshot are independent; saving never activates.
 local lib=folder(SS,"RTSLobbyScenes");local old=lib:FindFirstChild(name)
 if old then local c=require(script.Parent.RTSArchiveStore95).snapshot(old,nil,old.Name);c.Name=name.."_"..uid();c.Parent=folder(SS,"RTSLobbyHistory");old.Parent=nil end
 m:SetAttribute("RTS_MapName",name);m:SetAttribute("RTS_LobbySavedAt74",DateTime.now().UnixTimestampMillis)
 local c=W.normalizedCopy(m);c.Name=name;c:SetAttribute("RTS_LaunchReady",false);c:SetAttribute("RTS_GameMode",nil);c.Parent=lib
 return c,{Saved=true,Ready=false,Errors={},Warnings={"Draft saved; Use as active lobby validates and activates separately."}}
end
function E.list()
 if W.mode()~="Lobby"then return B.list()end
 local active=activeValue().Value;local out={}
 for _,m in folder(SS,"RTSLobbyScenes"):GetChildren()do if m:IsA("Model")then out[#out+1]={Name=m.Name,Mode="Lobby",Ready=active==m.Name,Author=m:GetAttribute("RTS_MapAuthorName62")}end end
 table.sort(out,function(a,b)return a.Name<b.Name end);return out
end
function E.validate(m)
 if E.isLobby(m)then return R.check(m,false)end;return B.validate(m)
end
function E.activateLobby(m,name)
 edit(m);assert(E.isLobby(m),"Switch to Lobby first.")
 local audit=R.check(m,true);assert(audit.Ready,table.concat(audit.Errors,"\n"))
 local c=E.save(m,name,false);local f=folder(SS,"RTSLobbySettings");local old=f:FindFirstChild("ActiveScene")
 if old then local history=old:Clone();history.Name=(activeValue().Value~=""and activeValue().Value or"Active").."_"..uid();history.Parent=folder(SS,"RTSLobbyHistory");old.Parent=nil end
 local snapshot=c:Clone();snapshot.Name="ActiveScene";snapshot.Parent=f;activeValue().Value=c.Name
 f:SetAttribute("ActivatedAt74",DateTime.now().UnixTimestampMillis);f:SetAttribute("ActivatedBy74",W.info().UserName)
 return audit
end
function E.importCourtyard()
 edit();assert(W.mode()=="Lobby","Switch to Lobby first.")
 local root=require(script.Parent.RTSLobbyDefault74).build()
 local g=root:FindFirstChild("CitadelGround");g.Name="Ground";root.PrimaryPart=g
 for _,o in root:GetDescendants()do if o:IsA("ProximityPrompt")or o:IsA("SpawnLocation")or o:IsA("BillboardGui")then o:Destroy()end end
 local static=Instance.new("Folder",root);static.Name="Static"
 for _,o in root:GetChildren()do if o~=g and o~=static then o.Parent=static;o:SetAttribute("RTS_MapBuilderObject",true);o:SetAttribute("RTS_MapObjectType","Scenery");if o:IsA("BasePart")and(o.Name=="Courtyard"or o.Name=="Crossway")then o:SetAttribute("RTS_WalkSurface",true);o:SetAttribute("RTS_BuildableSurface",true)end end end
 for _,n in {"TerrainTiles","Markers","FarmSpots"}do folder(root,n)end
 local old=E.working();if old then recover(old,"before_import");old.Parent=nil end
 root:SetAttribute("RTS_SceneKind74","Lobby");root:SetAttribute("RTS_MapName","My courtyard");root:SetAttribute("RTS_Biome","Greenlands");root:SetAttribute("RTS_HandAuthored55",true);root:SetAttribute("RTS_LobbyClockTime74",16);root:SetAttribute("RTS_LobbyAtmosphere74",.22);root:SetAttribute("RTS_LobbyBrightness74",2)
 W.prepare(root);root.Parent=workspace
 local origin=V(root.Ground.Position.X,0,root.Ground.Position.Z)
 local points={LobbySpawn=V(0,0,0),LobbyParty=V(-18,0,-25),LobbyPerks=V(18,0,-25),LobbyInfo=V(0,0,-42)}
 for id,p in points do E.place(root,id,origin+p,{})end
 local cam=Markers.make("LobbyView");cam:PivotTo(CFrame.lookAt(origin+V(-50,33,67),origin+V(-20,19,-45)));cam.Parent=root.Markers
 B.touch(root);return root
end
function E.stats(m)
 if not E.isLobby(m)then return B.stats(m)end
 local g=assert(m:FindFirstChild("Ground"),"Lobby ground is missing.")
 -- Read-only and tolerant of older Scenery-only drafts, including recovery copies.
 local s={Mode="Lobby",Biome=E.biome(m),Width=g.Size.X,Depth=g.Size.Z,Castles=0,Farms=0,Central=0,Objects=0,Parts=0,Spawns=#R.markers(m,"LobbySpawn"),Interactions=0}
 for _,name in {"Static","Scenery"}do local f=m:FindFirstChild(name);if f then s.Objects+=#f:GetChildren()end end
 for _,o in m:GetDescendants()do if o:IsA("BasePart")then s.Parts+=1 end end
 for _,d in R.markers(m)do if R.Definitions[d:GetAttribute("RTS_LobbyMarker74")].Action then s.Interactions+=1 end end
 return s
end
function E.setEnvironment(m,values)
 edit(m);assert(E.isLobby(m),"Switch to Lobby first.")
 for key,v in values do
  if key=="ClockTime"then v=math.clamp(tonumber(v)or 16,0,24)
  elseif key=="Brightness"then v=math.clamp(tonumber(v)or 2,.1,5)
  elseif key=="Atmosphere"then v=math.clamp(tonumber(v)or .22,0,.65)
  elseif key=="AmbienceVolume"then v=math.clamp(tonumber(v)or .15,0,.6)
  elseif key=="Ambience"then v=tostring(v or""):match("%d+")or""else error("Unknown lobby setting.")end
  m:SetAttribute("RTS_Lobby"..key.."74",v)
 end;B.touch(m)
end
function E.previewLobby(m)
 edit(m);assert(E.isLobby(m),"Switch to Lobby first.")
 -- A separate sanitized local preview clone keeps authoring history and saved scenes untouched.
 local prior=workspace:FindFirstChild("__RTSLobbyPreview74_"..tostring(W.info().UserId));if prior then prior.Parent=nil end
 local clone=R.cleanRuntime(W.normalizedCopy(m));clone.Name="__RTSLobbyPreview74_"..tostring(W.info().UserId);clone:SetAttribute("RTS_EditorOnly62",true);clone.Parent=workspace
 local slot=(W.info().UserId or 0)%1024;local at=V((slot%32-16)*1280,0,-5000-math.floor(slot/32)*1280);clone:PivotTo(clone:GetPivot()+at)
 local list=R.validSpawns(clone);local cf=list[1]
 if cf then workspace.CurrentCamera.CFrame=cf+V(0,2,0);workspace.CurrentCamera.Focus=cf*CFrame.new(0,0,-12)else local g=clone.Ground;workspace.CurrentCamera.CFrame=CFrame.lookAt(g.Position+V(80,70,80),g.Position)end
 return R.check(clone,false)
end
function E.closePreview()local p=workspace:FindFirstChild("__RTSLobbyPreview74");if p then p.Parent=nil end end
-- Recoverable removal: active runtime / current editing canvases are never replaced.
local function removalRoot()return folder(SS,"RTSWorkshopRemoved74")end
function E.removed()
 local out={};for _,r in removalRoot():GetChildren()do if r:GetAttribute("Kind74")==W.mode()then out[#out+1]={Id=r.Name,Name=r:GetAttribute("Title74"),At=r:GetAttribute("At74")}end end
 table.sort(out,function(a,b)return a.At>b.At end);return out
end
function E.removeSaved(name)
 edit();local lobby=W.mode()=="Lobby";local lib=folder(SS,lobby and"RTSLobbyScenes"or"RTSMaps")
 local source=assert(lib:FindFirstChild(name),"That saved scene no longer exists.");if W.info().UserId~=game.CreatorId then W.checkSave(source)end
 local r=Instance.new("Folder");r.Name=uid();r:SetAttribute("Kind74",W.mode());r:SetAttribute("Title74",name);r:SetAttribute("At74",DateTime.now().UnixTimestampMillis);r.Parent=removalRoot()
 source.Parent=r;source:SetAttribute("OriginalLibrary74",lib.Name)
 if lobby then
  if activeValue().Value==name then
   local live=SS.RTSLobbySettings:FindFirstChild("ActiveScene");if live then local c=live:Clone();c.Name="Active_before_remove_"..uid();c.Parent=folder(SS,"RTSLobbyHistory");live.Parent=nil end
   activeValue().Value=""
  end
 else
  local solos=SS:FindFirstChild("RTSSoloMaps");local solo=solos and solos:FindFirstChild("Solo_"..name)
  if solo then solo.Parent=r;solo:SetAttribute("OriginalLibrary74","RTSSoloMaps")end
  local a=SS:FindFirstChild("RTSMapSettings");a=a and a:FindFirstChild("ActiveMap");if a and a.Value==name then a.Value=""end
  local previews=(game.ServerStorage:FindFirstChild("RTSDeliveredAssets213")or game.ReplicatedStorage.RTS):FindFirstChild("MapPreviews");if previews then for _,id in {name,"Solo_"..name}do local v=previews:FindFirstChild(id);if v then v.Parent=nil end end end
 end
 return r.Name
end
function E.restoreRemoved(id)
 edit();local r=assert(removalRoot():FindFirstChild(id),"Choose a removed scene.");assert(r:GetAttribute("Kind74")==W.mode(),"Switch scene mode first.")
 for _,v in r:GetChildren()do local lib=folder(SS,v:GetAttribute("OriginalLibrary74"));assert(not lib:FindFirstChild(v.Name),"A scene with that name already exists. Rename that scene before restoring.")end
 for _,v in r:GetChildren()do local lib=folder(SS,v:GetAttribute("OriginalLibrary74"));v:SetAttribute("OriginalLibrary74",nil);v.Parent=lib end
 r.Parent=nil;return true
end
require(script.Parent.RTSPirateBase76).extend(E)
return E