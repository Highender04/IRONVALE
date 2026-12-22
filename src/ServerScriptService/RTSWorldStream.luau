-- Authoritative physical objects stay under a non-replicated server Camera.
-- Only visible world state is sent to each participant.
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local Territory=require(script.Parent.Parent.ReplicatedStorage.RTS.RTSTerritory)
local Range=require(game.ReplicatedStorage.RTS.RTSRangeRules)
local C=require(game.ReplicatedStorage.RTS.Constants)
local Stream={}
Stream.__index=Stream
local function position(object)
	if object:IsA("Model") then return object:GetPivot().Position end
	if object:IsA("BasePart") then return object.Position end
end
local function event(folder,name,class)
	local r=folder:FindFirstChild(name)
	if not r then r=Instance.new(class);r.Name=name;r.Parent=folder end
	return r
end
local function same(a,b) return a==b end
function Stream.new(options)
	local self=setmetatable({Options=options,Objects={},Previous={},PreviousFarms={},Sources={},Templates={},Started=false,Epoch=0,Metrics={TickMs=0,Visible=0}},Stream)
 self.MaxUnitsPerOrder=(require(options.RTS.Constants).Selection or{}).MaxUnitsPerOrder or 128
	local events=options.RTS:WaitForChild("Events")
	self.Delta=event(events,"WorldDelta","RemoteEvent")
	self.GetWorld=event(events,"GetWorld","RemoteFunction")
	self.Assets=options.RTS:FindFirstChild("Visuals") or Instance.new("Folder");self.Assets.Name="Visuals";self.Assets.Parent=options.RTS
	self.GetWorld.OnServerInvoke=function(p)
		local now=os.clock();self.RequestTimes=self.RequestTimes or {}
		if now-(self.RequestTimes[p] or -math.huge)<0.8 then return nil end
		self.RequestTimes[p]=now;self.Previous[p]=nil;self.PreviousFarms[p]=nil
		return self:packet(p)
	end
	Players.PlayerRemoving:Connect(function(p) self.Previous[p]=nil;self.PreviousFarms[p]=nil;self.Sources[p]=nil;if self.Remembered then self.Remembered[p]=nil end;if self.RequestTimes then self.RequestTimes[p]=nil end;if self.HadEffects then self.HadEffects[p]=nil end end)
	Stream.Current=self
	return self
end

function Stream:templateKey(kind,typeName,team) return kind.."_"..typeName.."_"..tostring(team) end
-- Explicitly public, cosmetic-only rig metadata. Gameplay state remains stripped.
local cosmeticAttributes95={
 RTS_BodyCF99=true,RTS_BodySize99=true,RTS_SelectCF99=true,RTS_SelectSize99=true,RTS_LayoutScale99=true,
 RTS_BodyCF99_L1=true,RTS_BodySize99_L1=true,RTS_BodyCF99_L2=true,RTS_BodySize99_L2=true,
 RTS_NavigationRadius99=true,RTS_NavigationHeight99=true,RTS_FootprintLength99=true,RTS_ArchitecturalRole99=true,
 RTS_ArtistRoster97=true,Artist97_ClipFamily=true,Artist97_ClipScale=true,
 RTS_ArchitectureVersion98=true,RTS_ArtistHidden98=true,RTS_OriginalOpacity98=true,Artist98_Material=true,Artist98_WheelRadius=true,Artist98_DetailRest=true,Artist98_DetailSize=true,Artist97_Material=true,Artist97_Part=true,Artist97_RigidBone=true,Artist97_RigidOffset=true,
 RTS_ArtistRoster93=true,RTS_ArtistSource93=true,RTS_ArtistHidden93=true,RTS_ArtistOpacity93=true,
 RTS_ArtDetailVersion=true,RTS_ArtMaterial=true,RTS_ExpansionRest=true,RTS_ExpansionArt=true,
 RTS_ArtistOpacity92=true,ArtistClip93=true,ArtistClipScale93=true,ArtistSource93=true,
 ArtistMounted93=true,ArtistRigidBone93=true,ArtistRigidOffset93=true,
 ArtistSpecialBone93=true,ArtistSpecialOffset93=true,
 ArtistMechanism95=true,ArtistPivot95=true,ArtistAxis95=true,ArtistForward95=true,
 RTS_StudNativeHidden189=true,RTS_StudNativeArt189=true,RTS_StudCastle189=true,StudSway189=true,StudPiece189=true,StudFlicker189=true, -- pass189 stud overlay markers (RTSModelFit99 measures hidden natives)
}
function Stream:addTemplate(kind,typeName,team,model)
	local key=self:templateKey(kind,typeName,team)
	if self.Templates[key] then return end
	local clone=model:Clone();clone.Name=key;clone:SetAttribute("RTS_UnderConstruction",false)

	require(self.Options.RTS.RTSArtStyle).apply(clone,kind)
 if kind=="Unit"then require(self.Options.RTS.RTSUnitMotion).pose(clone,typeName,0,0)
 else require(self.Options.RTS.RTSModelFit99).building(clone,typeName)end
 local projectileOffset
 if kind=="Unit"then
  local C=require(self.Options.RTS.Constants);local def=C.Units[typeName]
  if def and def.Ranged then
   local posed=clone:Clone()
   local windup=require(self.Options.RTS.RTSActionTiming).windup(typeName,def,def.AttackCooldown)
   require(self.Options.RTS.RTSUnitMotion).pose(posed,typeName,windup,0,{Windup=windup,Duration=def.AttackCooldown})
   local muzzle=posed:FindFirstChild("RTS_ArtistMuzzle96",true)or posed:FindFirstChild("RTS_ProjectileMuzzle",true)
   if muzzle then projectileOffset=posed.PrimaryPart.CFrame:PointToObjectSpace(muzzle.WorldPosition)end
   posed:Destroy()
  end
 end
 local artistMuzzle=clone:FindFirstChild("RTS_ArtistMuzzle92",true)
 if artistMuzzle and clone.PrimaryPart then projectileOffset=clone.PrimaryPart.CFrame:PointToObjectSpace(artistMuzzle.WorldPosition)end
	for k in pairs(clone:GetAttributes()) do if k:sub(1,3)~="RBX"and not cosmeticAttributes95[k]then clone:SetAttribute(k,nil)end end
	for _,o in ipairs(clone:GetDescendants()) do
		for k in pairs(o:GetAttributes()) do if k:sub(1,3)~="RBX"and not cosmeticAttributes95[k]then o:SetAttribute(k,nil)end end
		if o:IsA("LuaSourceContainer") then o:Destroy()
		elseif o:IsA("BasePart") then o.Anchored=true;o.CanTouch=false
		elseif o:IsA("Humanoid") or o:IsA("BillboardGui") then o:Destroy()
		end
	end
 -- Public blueprints are built before the live server adds click targets.
 -- Fill small gaps in solid buildings so Wells and other low structures select reliably.
 if kind=="Building"and typeName~="Gatehouse"and typeName~="LinkedWall"and not clone:FindFirstChild("RTS_ClickTarget")then
  local cf,size=clone:GetBoundingBox()
  local target=Instance.new("Part");target.Name="RTS_ClickTarget"
  target.Size=size+Vector3.new(.6,.6,.6);target.CFrame=cf;target.Transparency=1
  target.Anchored=true;target.CanCollide=false;target.CanTouch=false;target.CanQuery=true;target.CastShadow=false;target.Parent=clone
 end
	clone:PivotTo(CFrame.new())
 if projectileOffset then clone:SetAttribute("RTS_ProjectileOffset",projectileOffset)end
	clone.Parent=self.Assets
	self.Templates[key]=clone
end

function Stream:register(model,kind)
	if not model:IsA("Model") then return end
 if kind=="Castle"then require(self.Options.RTS.RTSModelFit99).building(model,"Castle")
 elseif kind~="Unit"and model:GetAttribute("RTS_BuildingType")=="LinkedWall"then require(self.Options.RTS.RTSModelFit99).building(model,"LinkedWall")
 elseif kind~="Unit"then
  local key=self:templateKey(kind,model:GetAttribute("RTS_BuildingType"),model:GetAttribute("RTS_TeamId")or 1)
  require(self.Options.RTS.RTSModelFit99).fromTemplate(model,self.Templates[key])
 end
	local id=model:GetAttribute("RTS_NetworkId")
	if not id then id=HttpService:GenerateGUID(false);model:SetAttribute("RTS_NetworkId",id) end
	if kind~="Unit" then
		local _,size=require(self.Options.RTS.RTSObjectGeometry).bounds(model);local radius=math.min(64,math.max(size.X,size.Z)/2)
		model:SetAttribute("RTS_VisibilityRadius",radius)
		self.MaxTargetRadius=math.max(self.MaxTargetRadius or 0,radius)
	end
	if kind~="Unit"then require(script.Parent.RTSCollision).building(model)end
 if kind=="Castle"and model:GetAttribute("RTS_CastleStyle76")=="Pirate"then
  self:addTemplate("Castle","PirateStronghold76",model:GetAttribute("RTS_TeamId")or 1,model)
 end
 self.Objects[id]={Model=model,Kind=kind}
end

function Stream:resolve(value)
	if typeof(value)=="string" and #value<=48 then
		local record=self.Objects[value]
		return record and record.Model.Parent and record.Model or nil
	elseif typeof(value)=="Instance" then
		-- Authored farm plots remain public; private units/buildings require an id.
		if value:IsDescendantOf(self.Options.Map()) and value:GetAttribute("RTS_ObjectType")=="FarmSpot" then return value end
	end
end

function Stream:resolveList(values)
	if typeof(values)~="table" or #values>self.MaxUnitsPerOrder then return {} end
	local result={}
	for _,id in ipairs(values) do local model=self:resolve(id);if model then table.insert(result,model) end end
	return result
end

function Stream:bindCastles(castles)
	for _,castle in pairs(castles) do
		if castle and castle.Parent then self:register(castle,"Castle");castle.Parent=self.Options.Castles end
	end
	self.Sources={};self.TeamSources={}
end

function Stream:buildSources(p)
	local team=p:GetAttribute("RTS_TeamId") or 0
	local sources={}
 self.TeamSources=self.TeamSources or{}
 local shared=self.TeamSources[team]
 if shared and os.clock()-shared.At<.2 then self.Sources[p]=shared;return shared end
	if team<=0 then self.Sources[p]={Grid={},At=os.clock(),Team=team};return self.Sources[p] end
	for _,record in pairs(self.Objects) do
		local model=record.Model
		if model.Parent and model:GetAttribute("RTS_TeamId")==team
			and model:GetAttribute("RTS_Garrisoned")~=true and model:GetAttribute("RTS_UnderConstruction")~=true then
			local pos=position(model)
			if pos then table.insert(sources,{Position=pos,Radius=Range.vision(C,model)}) end
		end
	end
	-- The player avatar is a camera/controller, not a free scout. Only owned forces/structures grant vision.
	local grid={};local cell=32
	for _,s in ipairs(sources) do
		local padded=s.Radius+(self.MaxTargetRadius or 32)
		for x=math.floor((s.Position.X-padded)/cell),math.floor((s.Position.X+padded)/cell) do
			for z=math.floor((s.Position.Z-padded)/cell),math.floor((s.Position.Z+padded)/cell) do
				local key=x..":"..z;grid[key]=grid[key] or {};table.insert(grid[key],s)
			end
		end
	end
	self.Sources[p]={Grid=grid,At=os.clock(),Team=team}
 self.TeamSources[team]=self.Sources[p]
	return self.Sources[p]
end

function Stream:canSeePoint(p,pos)
 if not self.Options.Participant(p)then return false end
 local team=p:GetAttribute("RTS_TeamId")or 0
 if Territory.contains(self.Options.Map(),team,pos)then return true end
 local sources=self.Sources[p]
 if not sources or sources.Team~=team or os.clock()-sources.At>.2 then sources=self:buildSources(p)end
 local key=math.floor(pos.X/32)..":"..math.floor(pos.Z/32)
 for _,source in ipairs(sources.Grid[key]or{})do
  if Vector2.new(pos.X-source.Position.X,pos.Z-source.Position.Z).Magnitude<=source.Radius and require(self.Options.RTS.RTSTerrainRules).clearSight(self.Options.Map(),source.Position,pos)then return true end
 end
 return false
end

function Stream:recordSight(team,model,visible)
 self.SightCache=self.SightCache or{}
 self.SightCache[team]=self.SightCache[team]or setmetatable({},{__mode="k"})
 self.SightCache[team][model]={At=os.clock(),Visible=visible}
 return visible
end
function Stream:canSee(p,model)
	if not model or not model.Parent or not self.Options.Participant(p) then return false end
	local team=p:GetAttribute("RTS_TeamId") or 0
	if self.Options.TrapVisible and not self.Options.TrapVisible(p,model)then return false end
	if team>0 and model:GetAttribute("RTS_TeamId")==team then return true end
	if self.Options.Phase()=="Results" then return true end
 if self.Options.RTS:GetAttribute("RTS_Sandbox")~=nil then return true end -- pass 214: the Army Sandbox is watched, so both armies are in view
 -- story intro: the camera films the enemy Castle; its spot is public map layout, so lift the fog on it alone
 if model:GetAttribute("RTS_BuildingType")=="Castle"and(self.Options.RTS:GetAttribute("RTS_StoryRevealUntil")or 0)>workspace:GetServerTimeNow()then return true end
	if Territory.contains(self.Options.Map(),team,position(model))then return true end
	local cached=self.SightCache and self.SightCache[team]and self.SightCache[team][model]
 if cached and os.clock()-cached.At<.15 then return cached.Visible end
 local pos=position(model);if not pos then return false end
 local sources=self.Sources[p]
	if not sources or sources.Team~=team or os.clock()-sources.At>0.2 then sources=self:buildSources(p) end
 local terrain=require(self.Options.RTS.RTSTerrainRules)
 local cell=32
 for _,s in ipairs(sources.Grid[math.floor(pos.X/cell)..":"..math.floor(pos.Z/cell)] or {}) do
		local dx,dz=pos.X-s.Position.X,pos.Z-s.Position.Z
		local radius=s.Radius+(model:GetAttribute("RTS_VisibilityRadius") or (model:IsA("BasePart") and math.max(model.Size.X,model.Size.Z)/2 or 0))
		if dx*dx+dz*dz<=radius*radius then
   if terrain.clearSight(self.Options.Map(),s.Position,pos)then return self:recordSight(team,model,true)end
  end
	end
	return self:recordSight(team,model,false)
end

function Stream:packet(p)
	local previous=self.Previous[p] or {};local nextVisible={}
 local previousFarms=self.PreviousFarms[p]or{};local nextFarms={}
	local packet={Epoch=self.Epoch,Create={},Update={},Remove={},Effects={},Farms={}}
	local active=self.Options.Participant(p) and (self.Options.Phase()=="Playing" or self.Options.Phase()=="Results" or (self.Options.Phase()=="Countdown"and self.Options.RTS:GetAttribute("RTS_BattlePrepared")==true))
	if active then
		for id,record in pairs(self.Objects) do
			local model=record.Model
			if model.Parent and model:GetAttribute("RTS_Garrisoned")~=true and self:canSee(p,model) then
    local frame=self.FrameCache and self.FrameCache[id]
    if not frame then
     local attrs=model:GetAttributes();local public=table.clone(attrs)
     for _,key in {"RTS_ResearchLoadout147","RTS_GroupSlot101","RTS_GroupSize101","RTS_TravelFormation101","RTS_ManualReceipt101","RTS_ManualCommand101","RTS_MoveReceipt101","RTS_MoveStartedAt101","RTS_QueuedOrderCount101","RTS_AttackTarget","RTS_MoveRoute","RTS_RouteIndex","RTS_OrderDestination","RTS_QueuedDestinations","RTS_QueueTypes","RTS_QueueCount","RTS_TrainingType","RTS_TrainingProgress","RTS_ProductionStatus","RTS_Researching","RTS_ResearchProgress","RTS_Investments","RTS_RepairWorkStatus","RTS_RepairFailureUntil","RTS_RepairRetryAfter","RTS_ReinforcementStatus","RTS_AttackApproachStatus","RTS_QueuedOrders115","RTS_RallyCommanderId115","RTS_QueueGold115","RTS_GarrisonOccupants115","RTS_PassengerManifest115","RTS_AssistAnchor115","RTS_GuardTarget115","RTS_DefendAnchor115","RTS_DeliberateDefense115","RTS_PreparedSpell","RTS_SpellPreparedAt","RTS_SpellReadyAt","RTS_SpellCooldownUntil","RTS_SpellCooldownStarted","RTS_SpellGlobalReadyAt119","RTS_LastSpell"}do public[key]=nil end
     frame={CF=model:GetPivot(),Attributes=attrs,Public=public}
     if self.FrameCache then self.FrameCache[id]=frame end
    end
    local attrs=frame.Attributes.RTS_OwnerUserId==p.UserId and frame.Attributes or frame.Public
    local cf=frame.CF;local old=previous[id]
				local kind=record.Kind
				local typeName=kind=="Unit" and attrs.RTS_UnitType or attrs.RTS_BuildingType
				local visualType=kind=="Castle"and attrs.RTS_CastleStyle76=="Pirate"and"PirateStronghold76"or typeName
                local key=self:templateKey(kind,visualType,attrs.RTS_TeamId or 1)
				local state={CF=cf,Attributes=attrs,Key=key}
				nextVisible[id]=state
				if not old or old.Key~=key then
					table.insert(packet.Create,{Id=id,Kind=kind,Type=typeName,Key=key,CF=cf,Attributes=attrs})
				else
					local change={Id=id};local dirty=false
					if (old.CF.Position-cf.Position).Magnitude>0.025 or old.CF.LookVector:Dot(cf.LookVector)<0.9995 then change.CF=cf;dirty=true end
					local changed,removed={},{}
					for name,value in pairs(attrs) do if not same(old.Attributes[name],value) then changed[name]=value;dirty=true end end
					for name in pairs(old.Attributes) do if attrs[name]==nil then table.insert(removed,name);dirty=true end end
					if next(changed) then change.Attributes=changed end
					if #removed>0 then change.ClearAttributes=removed end
					if dirty then table.insert(packet.Update,change) end
				end
			end
		end
	end
	if active and self.Options.FarmOccupancy then
		local map=self.Options.Map();local plots=map and map:FindFirstChild("FarmSpots")
		for _,spot in ipairs(plots and plots:GetChildren() or {}) do
			if spot:IsA("BasePart")then
    local occupied=self:canSee(p,spot)and self.Options.FarmOccupancy[spot]==true
    nextFarms[spot.Name]=occupied
    if previousFarms[spot.Name]~=occupied then packet.Farms[spot.Name]=occupied end
   end
		end
	end
	if active and self.Options.Effects then
		for _,effect in ipairs(self.Options.Effects:GetChildren()) do
			if effect:IsA("BasePart") and #packet.Effects<120 and self:canSee(p,effect) then
    local from=effect:GetAttribute("RTS_LightningFrom")
    if from and (not self:canSeePoint(p,from) or not self:canSeePoint(p,effect:GetAttribute("RTS_LightningTo"))) then continue end
				local id=effect:GetAttribute("RTS_FXId")
				if not id then id=HttpService:GenerateGUID(false);effect:SetAttribute("RTS_FXId",id) end
				table.insert(packet.Effects,{Id=id,CF=effect.CFrame,Size=effect.Size,Color=effect.Color,Shape=effect.Shape.Name,Material=effect.Material.Name,Transparency=effect.Transparency,Trail181=effect:GetAttribute("RTS_ProjectileTrail181"),Arc=effect:GetAttribute("RTS_Arc"),Ring=effect:GetAttribute("RTS_TacticalRing")==true,Cue=effect:GetAttribute("RTS_SpellCue"),Spell119=effect:GetAttribute("RTS_Spell119"),Phase119=effect:GetAttribute("RTS_SpellPhase119"),Start119=effect:GetAttribute("RTS_SpellStart119"),End119=effect:GetAttribute("RTS_SpellEnd119"),Radius119=effect:GetAttribute("RTS_SpellRadius119")})
			end
		end
	end
 -- pass 231: an enemy building that slips back into the fog stays on that client as a faded ghost. If it is gone by the
 -- time the player sees the spot again, Forget clears it; until then the player is told nothing new.
 self.Remembered=self.Remembered or{}
 local memory=self.Remembered[p]or{};self.Remembered[p]=memory
 local revealed=not active or self.Options.Phase()=="Results"
 for id,at in memory do
  if nextVisible[id]then memory[id]=nil
  elseif revealed or not self.Objects[id]and self:canSeePoint(p,at)then
   memory[id]=nil;packet.Forget=packet.Forget or{};table.insert(packet.Forget,id)
  end
 end
	for id in pairs(previous) do if not nextVisible[id] then table.insert(packet.Remove,id)
		local record=not revealed and self.Objects[id]
		local def=record and record.Kind~="Unit"and C.Buildings[previous[id].Attributes.RTS_BuildingType]
		if record and record.Kind~="Unit"and record.Model.Parent and not(def and def.Trap)and previous[id].Attributes.RTS_TeamId~=p:GetAttribute("RTS_TeamId")then
			memory[id]=previous[id].CF.Position;packet.Remember=packet.Remember or{};table.insert(packet.Remember,id)
		end
		if self.Fallen and self.Fallen[id] then packet.Fallen=packet.Fallen or {};table.insert(packet.Fallen,id)end end end
	for name in previousFarms do if nextFarms[name]==nil then packet.Farms[name]=false end end
 self.PreviousFarms[p]=nextFarms
 self.Previous[p]=nextVisible
	return packet
end

function Stream:reset(epoch)
	self.Epoch=epoch or self.Epoch+1
	self.Previous={};self.PreviousFarms={};self.Remembered={};self.Sources={};self.TeamSources={};self.SightCache={}
	self.Delta:FireAllClients({Epoch=self.Epoch,Reset=true,Create={},Update={},Remove={}})
	for id,record in pairs(self.Objects) do if not record.Model.Parent then self.Objects[id]=nil end end
end

function Stream:start()
	if self.Started then return end;self.Started=true
	for _,folder in ipairs({self.Options.Units,self.Options.Buildings}) do
		local kind=folder==self.Options.Units and "Unit" or "Building"
		for _,model in ipairs(folder:GetChildren()) do self:register(model,kind) end
		folder.ChildAdded:Connect(function(model) self:register(model,kind) end)
	end
	task.spawn(function()
		while true do
			task.wait(0.1)
			debug.profilebegin("RTS_Visibility")
			local start=os.clock();local visible=0
   self.FrameCache={} -- Immutable snapshots shared across this tick; private order fields have a separate redacted table.
			-- pass 214: remember which objects were killed (health 0) rather than lost from sight, so clients can play the fall
			self.Fallen={}
			for id,record in pairs(self.Objects) do if not record.Model.Parent then
				if(record.Model:GetAttribute("RTS_Health")or 1)<=0 then self.Fallen[id]=true end
				self.Objects[id]=nil end end
			for _,p in ipairs(Players:GetPlayers()) do
				local packet=self:packet(p)
				visible+=#packet.Create+#packet.Update
				if next(packet.Farms)or packet.Forget or #packet.Create>0 or #packet.Update>0 or #packet.Remove>0 or #packet.Effects>0 or self.HadEffects and self.HadEffects[p] then self.Delta:FireClient(p,packet) end
				self.HadEffects=self.HadEffects or {};self.HadEffects[p]=#packet.Effects>0
			end
			self.FrameCache=nil
   self.Metrics.TickMs=(os.clock()-start)*1000;self.Metrics.Visible=visible
			debug.profileend()
		end
	end)
end
return Stream

