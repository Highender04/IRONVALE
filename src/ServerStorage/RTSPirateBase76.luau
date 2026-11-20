-- An additional start-base option. The existing Castle placement remains authoritative.
local P={Id='PirateStronghold76'}
function P.extend(E)
 local A=require(game.ReplicatedStorage.RTS.RTSNavalArchitecture76)
 E.Catalog.Tools[P.Id]={Id=P.Id,Name='Pirate Stronghold',Category='Gameplay',Width=30,Depth=28,Height=20,Paint=false,Description='A pirate-style player starting base. Uses exactly the normal Castle health, player slot, recruitment, income and victory rules. One starting base per slot; the original Castle option remains available.'}
 if not table.find(E.Catalog.Order,P.Id)then table.insert(E.Catalog.Order,(table.find(E.Catalog.Order,'Castle')or #E.Catalog.Order)+1,P.Id)end
 local available,preview,measure,frame,canPlace,place=E.available,E.preview,E.measure,E.frame,E.canPlace,E.place
 function E.available(id)if id==P.Id then return E.sceneMode()=='Battlefield'end;return available(id)end
 local function team(o)
  local m=E.working();local mode=m and m:GetAttribute('RTS_GameMode')or'1v1';local per=mode=='3v3'and 3 or mode=='2v2'and 2 or 1
  return(o and o.Slot or 1)<=per and 1 or 2
 end
 function E.preview(id,biome,o)
  if id~=P.Id then return preview(id,biome,o)end
  local m=A.pirateBase(team(o));m:PivotTo(CFrame.identity);return m
 end
 function E.measure(id,biome,o)
  if id~=P.Id then return measure(id,biome,o)end
  local m=E.preview(id,biome,o);local cf,size=m:GetBoundingBox();m:Destroy();return{Centre=cf.Position,Size=size}
 end
 function E.frame(m,id,p,o)
  if id~=P.Id then return frame(m,id,p,o)end
  local _,_,cf=canPlace(m,'Castle',p,o);return cf*CFrame.new(0,.6,0)
 end
 function E.canPlace(m,id,p,o)
  if id~=P.Id then return canPlace(m,id,p,o)end
  if not E.available(id)then return false,'Player bases belong to Battlefield scenes.',CFrame.new(p)end
  local ok,why,cf=canPlace(m,'Castle',p,o);return ok,why,cf*CFrame.new(0,.6,0)
 end
 function E.place(m,id,p,o)
  if id~=P.Id then return place(m,id,p,o)end
  assert(not game.RunService:IsRunning(),'Stop Play before editing.');E.assertWorkspace(m)
  local ok,why=E.canPlace(m,id,p,o);assert(ok,why)
  local model=A.pirateBase(team(o))
  local success,classic=pcall(place,m,'Castle',p,o)
  if not success then model:Destroy();error(classic)end
  for key,value in classic:GetAttributes()do model:SetAttribute(key,value)end
  model.Name=classic.Name;model:PivotTo(classic:GetPivot())
  model:SetAttribute('RTS_EditorAsset57',P.Id);model:SetAttribute('RTS_CastleStyle76','Pirate');model:SetAttribute('RTS_DisplayName76','Pirate Stronghold')
  classic.Parent=nil;model.Parent=m.Static;E.touch(m);return model
 end
 return E
end
return P
