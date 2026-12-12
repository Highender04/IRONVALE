-- Shared by edit-mode activation and server spawning. No remotes or player economy.
local R={}
local V=Vector3.new
R.Definitions={
 LobbySpawn={Name="Lobby spawn",Description="Arrival and return point. Rotate the arrow to choose facing. Needs dry supported ground and headroom.",Required=true},
 LobbyParty={Name="Party table",Description="Opens the existing party controls. Moving this marker moves the interaction.",Action="Party"},
 LobbyPerks={Name="Covenant shrine",Description="Opens lobby perk selection. Existing match locking remains authoritative.",Action="Perks"},
 LobbyInfo={Name="Information board",Description="Opens the existing field manual.",Action="Info"},
 LobbyRanks={Name="Hall of Champions",Description="Optional. Opens the leaderboards; RTSLobbyRanks192 draws the top commanders on the Hall's screens.",Action="Ranks",Optional=true},
 -- optional stations that open the matching menus (Hilltop Keep lobby, pass 214)
 LobbyPlay={Name="War horn",Description="Optional. Opens Play (queue and modes).",Action="Play",Optional=true},
 LobbyShop={Name="Shop stall",Description="Optional. Opens the skin shop.",Action="Shop",Optional=true},
 LobbyPets={Name="Pet stall",Description="Optional. Opens your pets and chests.",Action="Pets",Optional=true},
 LobbyDaily={Name="Daily rewards",Description="Optional. Opens the daily reward.",Action="Daily",Optional=true},
 LobbyView={Name="Council camera",Description="Optional menu camera. Move up and rotate its arrow to frame your lobby. The first camera is used.",Camera=true}
}
R.Order={"LobbySpawn","LobbyParty","LobbyPerks","LobbyInfo","LobbyRanks","LobbyPlay","LobbyShop","LobbyPets","LobbyDaily","LobbyView"}
local legacyQueue={LobbyQueue1v1=true,LobbyQueue2v2=true,LobbyQueue3v3=true,LobbyPractice=true}

function R.clearQueueStations(scene)
 local markers=scene:FindFirstChild("Markers")
 if markers then
  for _,marker in markers:GetChildren() do
   if legacyQueue[marker:GetAttribute("RTS_LobbyMarker74")] then marker:Destroy() end
  end
 end

 local scenery=scene:FindFirstChild("Static")
 if not scenery then return end
 local citadel=scene:GetAttribute("RTS_LobbyRevision112")==1
 local original=scene:GetAttribute("UIRevision")=="74-default"
 for _,object in scenery:GetChildren() do
  local name=object.Name
  if (citadel and (name=="Banner pole" or name=="Council banner" or name=="Banner trim"))
   or (original and (name=="Banner" or name=="QueueStandard")) then
   object:Destroy()
  end
 end
end
function R.markers(m,id)
 local out={};local f=m:FindFirstChild("Markers")
 if f then for _,o in f:GetChildren()do if R.Definitions[o:GetAttribute("RTS_LobbyMarker74")]and(not id or o:GetAttribute("RTS_LobbyMarker74")==id)then out[#out+1]=o end end end
 table.sort(out,function(a,b)return a.Name<b.Name end);return out
end
function R.pose(m)return m:IsA("Model")and m:GetPivot()or m.CFrame end
function R.liquidAt(m,p)
 for _,o in m:GetDescendants()do
  if o:IsA("BasePart")and(o:GetAttribute("RTS_MapObjectType")=="Water"or o:GetAttribute("RTS_Lava63"))then
   local q=o.CFrame:PointToObjectSpace(p);local top=o.Position.Y+o.Size.Y/2
   if math.abs(q.X)<o.Size.X/2+1.8 and math.abs(q.Z)<o.Size.Z/2+1.8 and top>=p.Y-.5 and top<=p.Y+6 then return true end
  end
 end;return false
end
local function solids(m)
 local out={}
 for _,p in m:GetDescendants()do if p:IsA("BasePart")and p.CanCollide and p:GetAttribute("RTS_MapObjectType")~="Border"and not p:GetAttribute("RTS_LobbyHelper74")then out[#out+1]=p end end
 return out
end
function R.safePose(m,marker)
 if not m or not m:IsDescendantOf(workspace)then return nil,"Scene must be in a preview or editing canvas."end
 local cf=typeof(marker)=="CFrame"and marker or R.pose(marker);local p=cf.Position;local g=m:FindFirstChild("Ground")
 if g then local q=g.CFrame:PointToObjectSpace(p);if math.abs(q.X)>g.Size.X/2-3 or math.abs(q.Z)>g.Size.Z/2-3 then return nil,"Too close to the scene edge."end end
 local solid=solids(m);local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=solid;ray.RespectCanCollide=true
 local centre
 for _,delta in {V(),V(-1.7,0,-1.7),V(1.7,0,-1.7),V(-1.7,0,1.7),V(1.7,0,1.7)}do
  local hit=workspace:Raycast(p+delta+V(0,2,0),V(0,-7,0),ray)
  if not hit or hit.Normal.Y<.65 then return nil,"Needs supported, reasonably level ground."end
  if not centre then centre=hit.Position elseif math.abs(hit.Position.Y-centre.Y)>1.1 then return nil,"Ground is too uneven."end
 end
 if R.liquidAt(m,centre)then return nil,"Move away from water or lava."end
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances=solid;overlap.RespectCanCollide=true
 if #workspace:GetPartBoundsInBox(CFrame.new(centre+V(0,3.3,0)),V(3.8,5.6,3.8),overlap)>0 then return nil,"Not enough clear space above the ground."end
 return CFrame.new(p.X,centre.Y+3.5,p.Z)*cf.Rotation
end
function R.validSpawns(m)
 local out={};for _,v in R.markers(m,"LobbySpawn")do local cf=R.safePose(m,v);if cf then out[#out+1]=cf end end;return out
end
function R.check(m,paths)
 local out={Ready=false,Errors={},Warnings={},Spawns=0,Interactions=0}
 local spawns=R.validSpawns(m);out.Spawns=#spawns
 if #spawns==0 then out.Errors[#out.Errors+1]="Add at least one dry, supported Lobby spawn with clearance."end
 if #spawns<#R.markers(m,"LobbySpawn")then out.Warnings[#out.Warnings+1]="Some spawn markers are unsafe and will be skipped."end
 local routes={}
 for _,id in R.Order do local d=R.Definitions[id]
  if d.Action then
   local list=R.markers(m,id)
   if d.Optional and #list==0 then -- optional interaction not placed
   elseif #list~=1 then out.Errors[#out.Errors+1]=d.Name..": place exactly one marker."else
    local cf,why=R.safePose(m,list[1]);if not cf then out.Errors[#out.Errors+1]=d.Name..": "..why else routes[#routes+1]={Name=d.Name,Pose=cf};out.Interactions+=1 end
   end
  end
 end
 if #R.markers(m,"LobbyView")>1 then out.Warnings[#out.Warnings+1]="Multiple council cameras: only the first named camera is used."end
 if paths and #spawns>0 and #out.Errors==0 then
  local PS=game:GetService("PathfindingService")
  for _,route in routes do
   local path=PS:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,AgentCanClimb=false,WaypointSpacing=6})
   local ok=pcall(function()path:ComputeAsync(spawns[1].Position,route.Pose.Position)end)
   if not ok or path.Status~=Enum.PathStatus.Success then out.Errors[#out.Errors+1]="No walking route from the first spawn to "..route.Name.."."end
   path:Destroy();task.wait()
  end
 end
 out.Warnings[#out.Warnings+1]="Check walking routes, views and sound in Preview; an automatic route is not proof of a comfortable layout."
 out.Ready=#out.Errors==0;return out
end
function R.cleanRuntime(m)
 R.clearQueueStations(m)
 for _,o in m:GetDescendants()do
  if o:IsA("LuaSourceContainer")or o:IsA("RemoteEvent")or o:IsA("RemoteFunction")or o:IsA("BindableEvent")or o:IsA("BindableFunction")or o:IsA("SpawnLocation")or o:IsA("ProximityPrompt")or o:IsA("Sound")or o:IsA("BillboardGui")or o:IsA("SurfaceGui")or o:GetAttribute("RTS_LobbyHelper74")then o:Destroy()
  elseif o:IsA("BasePart")then
   o.Anchored=true;o.CanTouch=false
   if o:GetAttribute("RTS_LobbyAnchor74")then o.Transparency=1;o.CanCollide=false;o.CanQuery=false end
  end
 end
 local all=m:GetDescendants();all[#all+1]=m
 for _,o in all do
  for _,key in {"RTS_ObjectType","RTS_BuildingType","RTS_UnitType","RTS_OwnerUserId","RTS_PlayerSlot","RTS_TeamId","RTS_Health","RTS_MaxHealth","RTS_LaunchReady","RTS_EditorOnly62","RTS_EditorOwnerId62","RTS_EditorOwnerName62"}do o:SetAttribute(key,nil)end
  if o:GetAttribute("RTS_MapObjectType")=="Castle"then o:SetAttribute("RTS_MapObjectType","Scenery")end
 end
 return m
end
return R