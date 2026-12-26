local UnitMotion=require(script.Parent.RTSUnitMotion)
local TacticalPresentation=require(script.Parent.RTSResearchPresentation142)
-- Local visual replicas interpolate only the state the server authorizes.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local GateVisual=require(script.Parent.RTSGateVisual)
local GateOpenSeconds=require(script.Parent.Constants).Buildings.Gatehouse.OpenSeconds
local OutpostArt=require(script.Parent.RTSOutpostArt177)
local IronboltArt=require(script.Parent.RTSIronboltArt185)
local Materials=require(script.Parent.RTSMaterials)
local Visual={}
-- Camera shake on big building hits (visual audit fix 5). The offset is taken off again before the
-- camera controller runs next frame, so it never accumulates into the player's view. Off with ReducedMotion.
local shakeUntil,shakeAmp,shakeApplied,shakeBound=0,0,nil,false
local function shake(amp)
 if Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true then return end
 shakeAmp=math.max(amp,os.clock()<shakeUntil and shakeAmp or 0);shakeUntil=os.clock()+.2
 if shakeBound then return end;shakeBound=true
 RunService:BindToRenderStep("RTS_HitShakeUndo",Enum.RenderPriority.First.Value,function()
  local cam=workspace.CurrentCamera;if shakeApplied and cam then cam.CFrame*=shakeApplied:Inverse()end;shakeApplied=nil
 end)
 RunService:BindToRenderStep("RTS_HitShake",Enum.RenderPriority.Camera.Value+1,function()
  local cam=workspace.CurrentCamera;local left=shakeUntil-os.clock()
  if not cam or left<=0 then return end
  local k=shakeAmp*left/.2;local t=os.clock()*40
  shakeApplied=CFrame.new(math.noise(t,1)*k,math.noise(t,2)*k,0);cam.CFrame*=shakeApplied
 end)
end
-- Dust under mounted units at a gallop (visual audit fix 5).
local Roles=require(script.Parent.RTSUnitArt).Roles
local function hoofDust(record,speed,quality,camera)
 local root=record.Model.PrimaryPart
 local role=Roles[record.Model:GetAttribute("RTS_UnitType")]
 if not root or not role or not role.Mounted then return end
 local on=speed>9 and camera and(camera.CFrame.Position-root.Position).Magnitude<180
 local dust=record.HoofDust
 if not dust then
  if not on then return end
  local feet=Instance.new("Attachment");feet.Name="HoofDust";feet.Position=Vector3.new(0,-root.Size.Y/2,1);feet.Parent=root
  dust=Instance.new("ParticleEmitter");dust.Name="HoofDust";dust.Texture="rbxasset://textures/particles/smoke_main.dds"
  dust.Color=ColorSequence.new(Color3.fromRGB(196,176,146));dust.Transparency=NumberSequence.new(.35,1)
  dust.Size=NumberSequence.new(.6,2.2);dust.Lifetime=NumberRange.new(.45,.7);dust.Speed=NumberRange.new(1,2.5)
  dust.SpreadAngle=Vector2.new(60,60);dust.Acceleration=Vector3.new(0,1.5,0);dust.EmissionDirection=Enum.NormalId.Top
  dust.LockedToPart=false;dust.Rate=0;dust.Parent=feet;record.HoofDust=dust
 end
 dust.Rate=on and(quality=="Low"and 6 or 14)or 0
end

Visual.__index=Visual
function Visual.new(RTS)
	local self=setmetatable({RTS=RTS,Objects={},Epoch=-1,Pending={},Timer=0,Metrics={Frames=0,RenderMs=0,PeakRenderMs=0,Objects=0}},Visual)
	self.Assets=RTS:WaitForChild("Visuals",60)
	self.Units=workspace:FindFirstChild("RTSUnits") or Instance.new("Folder");self.Units.Name="RTSUnits";self.Units.Parent=workspace
	self.Buildings=workspace:FindFirstChild("RTSBuildings") or Instance.new("Folder");self.Buildings.Name="RTSBuildings";self.Buildings.Parent=workspace
	self.Audio=require(RTS:WaitForChild("RTSAudio")).new()
	self.Life=require(RTS:WaitForChild("RTSLivingWorld")).new(require(RTS.Constants))
	self.FX=require(RTS:WaitForChild("RTSBattleFX"));self.FX.init({Shake=shake,Audio=self.Audio})
	self.Effects={}
	local E=RTS:WaitForChild("Events")
	E:WaitForChild("WorldDelta").OnClientEvent:Connect(function(packet) self:apply(packet) end)
	self.Assets.ChildAdded:Connect(function() self:retryPending() end)
	task.spawn(function()
		local ok,packet=pcall(function() return E:WaitForChild("GetWorld"):InvokeServer() end)
		if ok and packet then self:apply(packet) end
	end)
	RunService.RenderStepped:Connect(function(dt) self:render(dt) end)
	Visual.Current=self
	return self
end
function Visual:clear()
	for _,record in pairs(self.Objects) do record.Model:Destroy() end
	self.Objects={};self.Pending={}
	for _,ghost in self.Ghosts or{}do ghost:Destroy()end;self.Ghosts={}
	for _,r in pairs(self.Effects) do r.Part:Destroy() end;self.Effects={}
end
local function anchorBuildingHealth(record)
 local root=record.Model.PrimaryPart
 local top=root.Position.Y
 local minimum,maximum
 for _,part in record.Parts do
  if not part.Parent or part.Transparency>=.98 then continue end
  local cf,size=part.CFrame,part.Size
  local height=math.abs(cf.RightVector.Y)*size.X+math.abs(cf.UpVector.Y)*size.Y+math.abs(cf.LookVector.Y)*size.Z
  top=math.max(top,cf.Y+height/2)
  local relative=root.CFrame:ToObjectSpace(cf)
  local half=size/2
  local extent=Vector3.new(
   math.abs(relative.RightVector.X)*half.X+math.abs(relative.UpVector.X)*half.Y+math.abs(relative.LookVector.X)*half.Z,
   math.abs(relative.RightVector.Y)*half.X+math.abs(relative.UpVector.Y)*half.Y+math.abs(relative.LookVector.Y)*half.Z,
   math.abs(relative.RightVector.Z)*half.X+math.abs(relative.UpVector.Z)*half.Y+math.abs(relative.LookVector.Z)*half.Z)
  local low,high=relative.Position-extent,relative.Position+extent
  minimum=minimum and minimum:Min(low) or low
  maximum=maximum and maximum:Max(high) or high
 end
 record.HealthGui.StudsOffsetWorldSpace=Vector3.yAxis*(top-root.Position.Y+1.6)
 if minimum then
  local target=record.Model:FindFirstChild("RTS_ClickTarget")
  if not target then target=Instance.new("Part");target.Name="RTS_ClickTarget";target.Parent=record.Model end
  target.Transparency=1;target.Anchored=true
  target.CanCollide=false;target.CanTouch=false;target.CanQuery=true;target.CastShadow=false
  target.CFrame=root.CFrame*CFrame.new((minimum+maximum)/2)
  target.Size=(maximum-minimum):Max(Vector3.one*.1)+Vector3.one*.2
  target:SetAttribute("RTS_BuildingSelectionSurface",true)
 end
end

-- Only current server-authorized replicas contribute targets/health. No remembered enemy data.
function Visual:health(record,targeted)
 local m=record.Model;local hp=m:GetAttribute("RTS_Health")or 0;local maximum=math.max(.001,m:GetAttribute("RTS_MaxHealth")or 1)
 local building=record.Kind~="Unit"
 local under=m:GetAttribute("RTS_UnderConstruction")==true
 local damaged=hp<maximum
 record.HealthGui.Enabled=hp>0 and(damaged or record.Kind=="Castle"or under or targeted==true or m:FindFirstChild("RTS_Highlight")~=nil)
 record.HealthFill.Size=UDim2.fromScale(math.clamp(hp/maximum,0,1),1)
 record.HealthFill.BackgroundColor3=m:GetAttribute("RTS_TeamId")==Players.LocalPlayer:GetAttribute("RTS_TeamId")and Color3.fromRGB(87,184,116)or Color3.fromRGB(212,99,84)
 if not building then return end

 local hpText=string.format("%g / %g HP",math.round(hp*10)/10,math.round(maximum*10)/10)
 local construction
 if under then
  local status=m:GetAttribute("RTS_ConstructionStatus")
  if status=="Waiting for Builder" then
   construction="WAITING FOR BUILDER"
  elseif status=="Clear site" then
   construction="CLEAR THE SITE"
  else
   construction="BUILD "..math.floor((m:GetAttribute("RTS_ConstructionProgress")or 0)*100).."%"
  end
 end
 local hit=damaged and record.HealthLost and os.clock()<record.HealthLostUntil
 local detail=hit and ("−"..record.HealthLost.." HP") or damaged and construction
 record.HealthLabel.Text=under and not damaged and construction or hpText
 record.HealthDetail.Visible=detail~=nil and detail~=false
 if detail then record.HealthDetail.Text=detail end
 record.HealthDetail.TextColor3=hit and Color3.fromRGB(255,203,139) or Color3.fromRGB(226,212,178)
 record.HealthStroke.Color=hit and Color3.fromRGB(255,203,139) or Color3.fromRGB(123,126,116)
 record.HealthStroke.Transparency=hit and .08 or .45
end
function Visual:attackTargets111()
 local targets={};local owner=Players.LocalPlayer.UserId
 for _,r in self.Objects do
  if r.Kind=="Unit"and r.Model.Parent and r.Model:GetAttribute("RTS_OwnerUserId")==owner then
   local id=r.Model:GetAttribute("RTS_AttackTarget");if id then targets[tostring(id)]=true end
  end
 end
 return targets
end
function Visual:safeSolid(record,part,want)
 if not want then part.CanCollide=false;record.PendingCollision[part]=nil;return end
 local player=Players.LocalPlayer;local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local enemy=record.Model:GetAttribute("RTS_TeamId")~=player:GetAttribute("RTS_TeamId")
 if enemy and root and not part.CanCollide then
  local localPos=part.CFrame:PointToObjectSpace(root.Position);local half=part.Size/2+Vector3.new(1.8,2.6,1.8)
  if math.abs(localPos.X)<half.X and math.abs(localPos.Y)<half.Y and math.abs(localPos.Z)<half.Z then
   part.CanCollide=false;record.PendingCollision[part]=true;return
  end
 end
 part.CanCollide=true;record.PendingCollision[part]=nil
end
function Visual:attributes(record,attributes,clear)
	for _,name in ipairs(clear or {}) do record.Model:SetAttribute(name,nil) end
	for name,value in pairs(attributes or {}) do record.Model:SetAttribute(name,value) end
	local m=record.Model
 if attributes and attributes.RTS_PatrolAim177 and m:GetAttribute("RTS_BuildingType")=="Outpost" then
  OutpostArt.aim(m,attributes.RTS_PatrolAim177)
 end
 if attributes and m:GetAttribute("RTS_BuildingType")=="IronboltTower"then
  if attributes.RTS_IronboltAim185 then IronboltArt.aim(m,attributes.RTS_IronboltAim185)end
  if attributes.RTS_IronboltReloadAt185 then IronboltArt.reload(m,attributes.RTS_IronboltReloadAt185)end
 end
 local chainKind=m:GetAttribute("RTS_BuildingType")
 if chainKind=="HarborChainPost"or chainKind=="ChainBuoy"then require(self.RTS.RTSHarborChainArt).update(m)end
 local hornUntil=m:GetAttribute("RTS_HornPlayingUntil")or 0
 if hornUntil>(record.LastHornUntil or 0)and hornUntil>workspace:GetServerTimeNow()then self.Audio:play("FieldHorn",m:GetPivot().Position)end
 record.LastHornUntil=hornUntil
 local hornActive=m:GetAttribute("RTS_HornActive")==true
 if hornActive and not record.LastHornActive then self.Audio:play("Warhorn",m:GetPivot().Position)end
 record.LastHornActive=hornActive
 if m:GetAttribute("RTS_BuildingType")=="Keep"and not m:FindFirstChild("ArtistArchitecture92")then require(self.RTS.RTSArmyArt).keepLevel(m,m:GetAttribute("RTS_Level")or 1)end
 if record.Kind~="Unit"then
  local level=m:GetAttribute("RTS_Level")or 1
  if record.ArtLevel~=level then
   if record.ArtLevel and level>record.ArtLevel and m:GetAttribute("RTS_OwnerUserId")==Players.LocalPlayer.UserId then self.Audio:play("Upgrade",m:GetPivot().Position)end
   if m:FindFirstChild("ArtistArchitecture92")then
    require(self.RTS.RTSArtistModels92).level(m,level)
    for _,p in m.ArtistArchitecture92:GetDescendants()do if p:IsA("BasePart")then record.Transparencies[p]=p.Transparency end end
   else
    require(self.RTS.RTSDevelopmentArt).level(m,level,require(self.RTS.Constants));require(self.RTS.RTSFieldPresentation81).building(m,m:GetAttribute("RTS_BuildingType")or record.Kind,level)
   end
   record.ArtLevel=level
   -- Register new level pieces in transparency, quality and construction handling.
   for i=#record.Parts,1,-1 do local p=record.Parts[i];if not p.Parent then
    record.Transparencies[p]=nil;record.Collisions[p]=nil;record.PendingCollision[p]=nil;table.remove(record.Parts,i)
   end end
   for _,p in m:GetDescendants()do if p:IsA("BasePart")and record.Transparencies[p]==nil then
    table.insert(record.Parts,p);record.Transparencies[p]=p.Transparency;record.Collisions[p]=p.CanCollide
    p.CanTouch=false
   end end
   record.Under=nil
   Materials.quality(m,Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced")
  end
 end
 local team=m:GetAttribute("RTS_TeamId")
 -- Group ownership is applied before enabling replica collision. Never edit map ground here.
 if record.Kind~="Unit"and require(script.Parent.RTSTeamColors).valid(team)then for _,p in ipairs(record.Parts)do p.CollisionGroup=(require(script.Parent.RTSWallRules108).isWall(m:GetAttribute("RTS_BuildingType"))and"RTSWall"or"RTSBuilding")..team end end
	if record.Team~=team then
		record.Team=team
		if record.Disc then record.Disc.Color=require(script.Parent.RTSTeamColors).pick(team,Color3.fromRGB(45,110,210),Color3.fromRGB(200,50,45))end
		for _,p in ipairs(record.Parts)do if p.Name=="Banner" then p.Color=require(script.Parent.RTSTeamColors).pick(team,Color3.fromRGB(65,121,221),Color3.fromRGB(202,66,59)) end end
	end
	local hp,max=m:GetAttribute("RTS_Health") or 0,m:GetAttribute("RTS_MaxHealth") or 1
	if record.LastHealth and hp<record.LastHealth and record.Model.Parent then
  if record.Kind~="Unit" and hp>0 and record.LastMaxHealth==max then
   local lost=math.round((record.LastHealth-hp)*10)/10
   record.HealthLost=lost>0 and string.format("%g",lost) or "<0.1"
   record.HealthLostUntil=os.clock()+2.4
   local camera=workspace.CurrentCamera
   if(record.LastHealth-hp)>=max*.04 and camera and(camera.CFrame.Position-m:GetPivot().Position).Magnitude<200 then shake(record.Kind=="Castle"and .35 or .22)end
  end
		record.HurtAt=self.Life.Time
		self.Audio:play("Impact",record.Model:GetPivot().Position)
		local flash=record.HitFlash
  if not flash or not flash.Parent then
   flash=Instance.new("Highlight");flash.Name="HitFlash";flash.FillColor=Color3.fromRGB(255,207,138)
   flash.FillTransparency=.5;flash.OutlineTransparency=.6;flash.OutlineColor=Color3.new(1,1,1);flash.Parent=record.Model;record.HitFlash=flash -- .62: at .35 crowded fights flashed whole squads beige and hid team colour
  end
  record.HitFlashUntil=os.clock()+.16;flash.Enabled=true -- .5 fill + thin white outline for .16 s: the hit unit reads, its team colour still shows
  -- Battle feel: sparks on every hit; a heavy hit (a fifth of the unit's health or a kill) also pops its damage number
  -- (gold when your side dealt it, red when you took it) and a kill knocks the body back, away from the nearest enemy.
  if record.Kind=="Unit"and m.PrimaryPart then
   local pos=m.PrimaryPart.Position;local lost=record.LastHealth-hp
   local heavy=lost>=max*.2 or hp<=0
   self.FX.hit(pos,heavy)
   if heavy then
    local mine=team==Players.LocalPlayer:GetAttribute("RTS_TeamId")
    self.FX.number(pos,tostring(math.max(1,math.round(lost))),mine and Color3.fromRGB(255,120,100)or Color3.fromRGB(255,214,96))
   end
   if hp<=0 and not record.Knock then
    local best,dir=20,nil
    for _,o in self.Objects do
     if o.Kind=="Unit"and o~=record and o.Model:GetAttribute("RTS_TeamId")~=team and o.Model.PrimaryPart then
      local d=pos-o.Model.PrimaryPart.Position;d=Vector3.new(d.X,0,d.Z)
      if d.Magnitude<best and d.Magnitude>.05 then best,dir=d.Magnitude,d.Unit end
     end
    end
    record.Knock={Dir=dir or-m.PrimaryPart.CFrame.LookVector,At=os.clock()}
   end
  end
	end
	if record.LastHealth and hp>record.LastHealth+3 and record.Under~=true and m:GetAttribute("RTS_UnderConstruction")~=true then self.Audio:play("Healing",m:GetPivot().Position)end
 local rooted=m:GetAttribute("RTS_RootedUntil")or 0
 if rooted>(record.LastRooted81 or 0)and rooted>workspace:GetServerTimeNow()then self.Audio:play("Immobilized",m:GetPivot().Position)end
 record.LastRooted81=rooted
 local stealing=m:GetAttribute("RTS_StealingUntil")or 0
 if stealing>(record.LastStealing81 or 0)and stealing>workspace:GetServerTimeNow()then self.Audio:play("Theft",m:GetPivot().Position)end
 record.LastStealing81=stealing
 record.LastHealth=hp
 record.LastMaxHealth=max
 self:health(record,self.AttackTargets111 and self.AttackTargets111[tostring(m:GetAttribute("RTS_NetworkId"))])
 local under=m:GetAttribute("RTS_UnderConstruction")==true
	if under~=record.Under then
  if record.Under==true and not under and m:GetAttribute("RTS_OwnerUserId")==Players.LocalPlayer.UserId then self.Audio:play("Construction",m:GetPivot().Position)end
  if record.Under==true and not under then self.FX.built(m)end -- pass 214
		record.Under=under
  local scaffold=record.Life and record.Life.Scaffold
		for _,p in ipairs(record.Parts) do
			p.Transparency=p:GetAttribute("RTS_UpgradeHidden")==true and 1 or(under and math.max(record.Transparencies[p]or 0,.45)or record.Transparencies[p]or 0)
			self:safeSolid(record,p,record.Kind~="Unit" and not under and record.Collisions[p]==true)
   -- Some art, including Castle meshes, inherits CanQuery=false from decorative templates.
   if p.Transparency<.98 and p~=record.Disc and not (scaffold and table.find(scaffold,p)) then
    p.CanQuery=true
   end
		end
  if record.Kind~="Unit" then anchorBuildingHealth(record) end
	end
	require(self.RTS.RTSBuildingDamage107).update(record)
 local gate=m:FindFirstChild("GateDoor",true)
	if gate then local open=m:GetAttribute("RTS_GateOpen")==true;self:safeSolid(record,gate,not under and not open);gate.Transparency=1 end
end
function Visual:banner(record)
	if record.Kind~="Castle" and record.Model:GetAttribute("RTS_UnitType")~="King" then return end
	local owner=Players:GetPlayerByUserId(record.Model:GetAttribute("RTS_OwnerUserId") or 0)
	local theme=owner and owner:GetAttribute("RTS_BannerTheme") or "Royal Blue"
	if record.BannerTheme==theme then return end
	record.BannerTheme=theme
	local colors={["Royal Blue"]=Color3.fromRGB(69,116,193),["King's Gold"]=Color3.fromRGB(231,186,66),["War Banner"]=Color3.fromRGB(157,58,73),["Forest Guard"]=Color3.fromRGB(64,132,86)}
	local color=colors[theme] or colors["Royal Blue"]
	-- A small crest is cosmetic; team colors remain readable on every model.
	local root=record.Model.PrimaryPart
	if root and not record.Crest then
		local badge=Instance.new("BillboardGui");badge.Name="Heraldry";badge.Size=UDim2.fromOffset(13,17)
		badge.StudsOffset=Vector3.new(0,record.Kind=="Castle" and 15 or 5.5,0);badge.MaxDistance=145;badge.Parent=root
		local shield=Instance.new("Frame");shield.Size=UDim2.fromScale(1,1);shield.BorderSizePixel=1;shield.BorderColor3=Color3.fromRGB(230,213,160);shield.Parent=badge
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=shield
		record.Crest=shield
	end
	if record.Crest then record.Crest.BackgroundColor3=color end
end
-- pass 231: the last-seen look of an enemy building, grey and see-through. Pure scenery: no attributes, clicks or health.
function Visual:remember(id,model)
 self.Ghosts=self.Ghosts or{}
 if self.Ghosts[id]then self.Ghosts[id]:Destroy()end
 local ghost=model:Clone();ghost.Name="RememberedBuilding"
 for name in ghost:GetAttributes()do if name:sub(1,3)~="RBX"then ghost:SetAttribute(name,nil)end end
 for _,o in ghost:GetDescendants()do
  if o:IsA("BasePart")then
   if o.Transparency>=.98 then o.Transparency=1 else o.Transparency=math.max(o.Transparency,.45)end
   o.Color=o.Color:Lerp(Color3.fromRGB(120,125,135),.6);if o.Material==Enum.Material.Neon then o.Material=Enum.Material.SmoothPlastic end
   o.Anchored=true;o.CanCollide=false;o.CanQuery=false;o.CanTouch=false;o.CastShadow=false
  elseif o:IsA("BillboardGui")or o:IsA("Highlight")or o:IsA("ParticleEmitter")or o:IsA("Light")or o:IsA("Fire")or o:IsA("Smoke")or o:IsA("Sound")then o:Destroy()end
 end
 local folder=workspace:FindFirstChild("RTSRemembered")
 if not folder then folder=Instance.new("Folder");folder.Name="RTSRemembered";folder.Parent=workspace end
 ghost.Parent=folder;self.Ghosts[id]=ghost
end
function Visual:forget(id)
 local ghost=self.Ghosts and self.Ghosts[id]
 if ghost then ghost:Destroy();self.Ghosts[id]=nil end
end
function Visual:create(data)
	self:forget(data.Id)
	local template=self.Assets:FindFirstChild(data.Key)
	if not template then self.Pending[data.Id]=data;return end
	local old=self.Objects[data.Id];if old then old.Model:Destroy() end
	local m=template:Clone();m.Name=data.Type
 if data.Kind=="Unit"then require(self.RTS.RTSFieldPresentation81).unit(m,data.Type)end
 if data.Type=="Farm"then
  local a=data.Attributes or{}
  if not m:FindFirstChild("ArtistArchitecture92")then require(self.RTS.RTSFarmArt69).build(m,CFrame.new(0,-.35,0),a.RTS_FarmStyle69,a.RTS_FarmArtSeed69 or 1)end
  m:SetAttribute("RTS_FarmScale68",a.RTS_FarmScale68)
  m:ScaleTo(require(self.RTS.RTSFarmPlots68).scale(m))
 end
	if data.Type=="LinkedWall" then
		m:Destroy();m=Instance.new("Model");m.Name="LinkedWall"
		local a=data.Attributes;local length=a.RTS_WallLength or 12;local height=a.RTS_WallHeight or 8;local thickness=a.RTS_WallThickness or 2.2
		local function piece(name,size,cf)
			local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.Material=Enum.Material.Limestone;p.MaterialVariant="Ironvale27Ashlar";p.Color=Color3.fromRGB(207,215,222);Materials.apply(p,"Building");require(self.RTS.RTSMedievalStyle95).part(p,"LinkedWall");p.Parent=m;return p
		end
  local profile
  if a.RTS_WallProfile then local ok,value=pcall(function()return game.HttpService:JSONDecode(a.RTS_WallProfile)end);if ok then profile=value end end
  if profile then
   m.PrimaryPart=require(self.RTS.RTSWallGeometry).build({Length=length,Height=height,Thickness=thickness,Rows=profile},function(name,size,cf,solid)
    local p=piece(name,size,cf);p.CanCollide=solid;return p
   end)
  else
		m.PrimaryPart=piece("WallSegment",Vector3.new(thickness,height,length),CFrame.new())
		piece("WallCap",Vector3.new(thickness+0.5,0.55,length+0.25),CFrame.new(0,height/2+0.28,0))
		for z=-length/2+1.5,length/2-1,3.1 do piece("Merlon",Vector3.new(thickness+0.7,1.55,1.35),CFrame.new(0,height/2+1,z)) end
  end
	end
	if data.Type=="LinkedWall" then
		-- pass189: stud-voxel chunks tiled along each stepped row (look-only; the plain blocks stay, hidden)
		local art=self.RTS:FindFirstChild("StudArt189");local chunk=art and art:FindFirstChild("WallChunk")
		if chunk then
			local rows={}
			for _,p in ipairs(m:GetChildren())do
				if p:IsA("BasePart")and(p.Name=="WallSegment"or p.Name=="WallCap"or p.Name=="Merlon")then
					p.Transparency=1;p:SetAttribute("RTS_StudNativeHidden189",true)
					if p.Name=="WallSegment"then rows[#rows+1]=p end
				end
			end
			for _,seg in ipairs(rows)do
				local len=seg.Size.Z;local n=math.max(1,math.floor(len/4+.5));local step=len/n;local h=seg.Size.Y+1.78
				for i=0,n-1 do
					local c=chunk:Clone();c.Size=Vector3.new(seg.Size.X+.7,h,step+.02)
					c.CFrame=seg.CFrame*CFrame.new(0,.89,-len/2+step*(i+.5))
					c:SetAttribute("RTS_StudNativeArt189",true);c.Parent=m
				end
			end
		end
	end
	m:SetAttribute("RTS_NetworkId",data.Id)
	local record={Model=m,Kind=data.Kind,Target=data.CF,PreviousPosition=data.CF.Position,Parts={},Transparencies={},Collisions={},PendingCollision={},Motors={},WalkPhase=0,Under=nil}
	for _,o in ipairs(m:GetDescendants()) do
		if o:IsA("BasePart") then
			table.insert(record.Parts,o);record.Transparencies[o]=o.Transparency;record.Collisions[o]=o.CanCollide
			o.CanTouch=false
   if data.Kind~="Unit"then o.CanCollide=false end
			if data.Kind=="Unit" then o.CanCollide=false;o.Anchored=o==m.PrimaryPart or m:GetAttribute("RTS_ArtistRoster93")==true or(data.Attributes and data.Attributes.RTS_ExpansionArt==true);o.Massless=true end
		elseif o:IsA("Motor6D") then record.Motors[o.Name]=o end
	end
	local root=m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not root then m:Destroy();return end
	m.PrimaryPart=root;root.Anchored=true
	local health=Instance.new("BillboardGui");health.Name="Health";health.Size=data.Kind=="Unit"and UDim2.fromOffset(38,5)or UDim2.fromOffset(144,51);local bounds,size=m:GetBoundingBox();local head=m:FindFirstChild("Head",true);local height=data.Kind=="Unit"and(head and head.Position.Y-root.Position.Y+1.55 or math.max(4,bounds.Position.Y+size.Y/2-root.Position.Y+.8))or math.max(3,bounds.Position.Y+size.Y/2-root.Position.Y+1.4);if data.Type=="King"then height=math.max(height,bounds.Position.Y+size.Y/2-root.Position.Y+.65)end;health.StudsOffset=Vector3.new(0,height,0);health.AlwaysOnTop=true;health.MaxDistance=data.Kind=="Unit"and 180 or 0;health.Parent=root
	local bg=Instance.new("Frame");bg.Size=UDim2.new(1,0,0,5);bg.Position=UDim2.new(0,0,1,-5);bg.BorderSizePixel=0;bg.BackgroundColor3=Color3.fromRGB(35,32,28);bg.Parent=health
	local fill=Instance.new("Frame");fill.BorderSizePixel=0;fill.BackgroundColor3=Color3.fromRGB(87,184,116);fill.Parent=bg
	local text=Instance.new("TextLabel");text.BackgroundTransparency=1;text.Size=UDim2.new(1,0,0,15);text.Font=Enum.Font.BuilderSansBold;text.TextSize=10;text.TextColor3=Color3.new(1,1,1);text.TextStrokeTransparency=0.6;text.Visible=data.Kind~="Unit";text.Parent=health
 if data.Kind~="Unit"then
  text.Name="CurrentHealth";text.Position=UDim2.fromOffset(0,22)
  text.Size=UDim2.new(1,0,0,20);text.TextSize=16;text.Font=Enum.Font.FredokaOne;text.TextStrokeTransparency=.65
  text.BackgroundColor3=Color3.fromRGB(18,25,28);text.BackgroundTransparency=.08
  local detail=Instance.new("TextLabel");detail.Name="HealthDetail"
  detail.AnchorPoint=Vector2.new(.5,0);detail.Position=UDim2.fromScale(.5,0)
  detail.BackgroundColor3=text.BackgroundColor3;detail.BackgroundTransparency=.15
  detail.Size=UDim2.new(1,0,0,19);detail.Font=Enum.Font.FredokaOne;detail.TextSize=14
  detail.TextStrokeTransparency=.65;detail.Visible=false;detail.Parent=health
  record.HealthDetail=detail
  health.StudsOffset=Vector3.new(0,1,0)
  bg.Size=UDim2.new(1,0,0,9);bg.Position=UDim2.new(0,0,1,-9);bg.BackgroundColor3=Color3.fromRGB(18,25,28)
  local edge=Instance.new("UIStroke");edge.Color=Color3.fromRGB(123,126,116);edge.Transparency=.45;edge.Thickness=1.5;edge.Parent=bg
  record.HealthStroke=edge
  for _,x in {text,detail,bg,fill}do local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,3);corner.Parent=x end
 end
	record.HealthFill,record.HealthLabel,record.HealthGui=fill,text,health
	m:PivotTo(data.CF)
 if data.Kind=="Unit"then
  -- Team disc on the ground under the feet (visual audit fix 4): read the side of every unit at RTS zoom.
  -- Placed after the pivot so a ray finds the real ground; art feet can sink below it.
  local cf,sz=m:GetBoundingBox();local d=math.clamp(math.max(sz.X,sz.Z)*.9,2.6,8)
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={workspace:FindFirstChild("RTSMap")}
  local hit=workspace:Raycast(root.Position+Vector3.new(0,2,0),Vector3.new(0,-12,0),ray)
  local y=hit and hit.Position.Y+.08 or cf.Position.Y-sz.Y/2+.25
  local disc=Instance.new("Part");disc.Name="TeamDisc";disc.Shape=Enum.PartType.Cylinder;disc.Size=Vector3.new(.12,d,d)
  disc.CFrame=CFrame.new(root.Position.X,y,root.Position.Z)*CFrame.Angles(0,0,math.pi/2)
  disc.Material=Enum.Material.SmoothPlastic;disc.Color=Color3.fromRGB(45,110,210);disc.Transparency=.35
  disc.Anchored=false;disc.Massless=true;disc.CanCollide=false;disc.CanQuery=false;disc.CanTouch=false;disc.CastShadow=false
  local weld=Instance.new("WeldConstraint");weld.Part0=root;weld.Part1=disc;weld.Parent=disc;disc.Parent=m
  table.insert(record.Parts,disc);record.Transparencies[disc]=disc.Transparency;record.Collisions[disc]=false;record.Disc=disc
 end
	if data.Kind=="Castle" then
		local map=workspace:FindFirstChild("RTSMap");local static=map and map:FindFirstChild("Static")
		m.Parent=static or self.Buildings
	elseif data.Kind=="Unit" then m.Parent=self.Units else m.Parent=self.Buildings end
	self.Objects[data.Id]=record
	record.GateVisual=GateVisual.attach(m)
 self:attributes(record,data.Attributes)
 if record.GateVisual then GateVisual.render(record.GateVisual,1,GateOpenSeconds)end
	self.Life:attach(record)
 UnitMotion.attach(record)
 Materials.quality(m,Players.LocalPlayer:GetAttribute("RTS_Quality")or"Balanced")
 if data.Kind=="Unit"and not old and os.clock()>(self.QuietUntil or 0)and m:GetAttribute("RTS_OwnerUserId")==Players.LocalPlayer.UserId then self.Audio:play("Recruit",data.CF.Position)end -- not for the starting army
	self.Pending[data.Id]=nil
end
function Visual:retryPending()
	for _,data in pairs(self.Pending) do self:create(data) end
end
local shadowRay=RaycastParams.new();shadowRay.FilterType=Enum.RaycastFilterType.Include
local function projectileTrail(part,style)
 local colors={
  Ember={Color3.fromRGB(255,219,139),Color3.fromRGB(216,99,51),.13},
  Stone={Color3.fromRGB(226,214,192),Color3.fromRGB(176,164,146),.09}, -- short dust wake; .16 read as a grey pole
  Boulder={Color3.fromRGB(240,226,200),Color3.fromRGB(120,112,104),.45}, -- pass 227: siege stones leave a long smoke wake
  Powder={Color3.fromRGB(217,214,184),Color3.fromRGB(122,133,131),.13},
  Arcane={Color3.fromRGB(255,232,180),Color3.fromRGB(236,120,50),.2}, -- wizard fire orbs
 }
 colors.Shaft={Color3.fromRGB(255,246,220),Color3.fromRGB(205,190,160),.15,.14} -- plain arrows and bolts (visual audit fix 5)
 local palette=colors[style]
 if not palette then return end
 local a=Instance.new("Attachment");a.Position=Vector3.new(-(palette[4]or part.Size.X*.27),0,0);a.Parent=part
 local b=Instance.new("Attachment");b.Position=-a.Position;b.Parent=part
 local trail=Instance.new("Trail");trail.Name="ProjectileWake";trail.Attachment0=a;trail.Attachment1=b
 trail.FaceCamera=true;trail.Lifetime=palette[3];trail.MinLength=.15;trail.MaxLength=16
 trail.Color=ColorSequence.new(palette[1],palette[2]);trail.LightEmission=(style=="Ember"or style=="Arcane")and .34 or 0
 trail.WidthScale=NumberSequence.new(1,0);trail.Transparency=NumberSequence.new(.21,1);trail.Parent=part
end

-- Death poof: team-coloured voxel chunks burst from where a unit fell (RTSBattleFX particles, no parts).
-- Only for a unit whose last known health was 0, never for one that merely left vision.
function Visual:deathPoof(record)
 local root=record.Model.PrimaryPart
 if not root then return end
 self.FX.death(root.Position,record.Disc and record.Disc.Color or Color3.fromRGB(200,190,170),record.Knock and record.Knock.Dir)
end
function Visual:apply(packet)
	if typeof(packet)~="table" or (packet.Epoch or -1)<self.Epoch then return end
	if packet.Reset or packet.Epoch~=self.Epoch then self:clear();self.Epoch=packet.Epoch;self.QuietUntil=os.clock()+6 end
	local map=workspace:FindFirstChild("RTSMap");local plots=map and map:FindFirstChild("FarmSpots")
	for name,occupied in pairs(packet.Farms or {}) do
		local spot=plots and plots:FindFirstChild(name)
		if spot then spot:SetAttribute("Occupied",occupied);spot.Transparency=occupied and 1 or 0;local label=spot:FindFirstChild("FarmSpotLabel");if label then label.Enabled=not occupied end;for _,marker in spot:GetChildren()do if marker:IsA("BasePart")and marker.Name=="HarvestMarker"then marker.Transparency=occupied and 1 or 0 end end end
	end
	local seen={}
	for _,data in ipairs(packet.Effects or {}) do
		seen[data.Id]=true
		local r=self.Effects[data.Id]
		if not r then
			local part=Instance.new("Part");part.Name="Projectile";part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Size=data.Size;part.Color=data.Color;part.Material=(data.Material and Enum.Material[data.Material])or(data.Shape=="Ball"and Enum.Material.Slate or Enum.Material.Wood);part.Transparency=data.Transparency or 0;part.CFrame=data.CF
			local shape=Enum.PartType[data.Shape];if shape then part.Shape=shape end
			part.Parent=workspace
   local camera=workspace.CurrentCamera;local kind=self.FX.kind(data)
   local trailStyle=data.Trail181 or(kind=="Magic"and"Arcane")or(data.Shape=="Block"and data.Size.Z>=1 and data.Size.X<.5 and"Shaft")
   if trailStyle and camera and (camera.CFrame.Position-data.CF.Position).Magnitude<170
    and Players.LocalPlayer:GetAttribute("RTS_Quality")~="Low" then projectileTrail(part,trailStyle)end
   local spell119=data.Spell119 and require(self.RTS.RTSSpellPresentation119).mount(part,data)
   if not spell119 then require(self.RTS.RTSFieldEffectView).mount(part,data)end
   if data.Cue then self.Audio:play("Spell_"..data.Cue,data.CF.Position)end
   -- Battle feel: the flat neon splash disc becomes a siege blast; other flat markers a small pulse.
   if self.FX.flatMarker(data)then
    part.Transparency=1
    if self.FX.isSplash(data.Color)then self.FX.blast(data.CF.Position,data.Size.Y/2)else self.FX.pulse(data.CF.Position)end
   end
   local shadow
   if kind=="Stone"and typeof(data.Arc)=="Vector3"then
    self.FX.launch(data.CF.Position)
    -- Ground shadow under a lobbed stone, so the top-down camera can read where it will land. Child of the stone: destroyed with it.
    if Players.LocalPlayer:GetAttribute("RTS_Quality")~="Low"then
     shadow=Instance.new("Part");shadow.Name="StoneShadow";shadow.Anchored=true;shadow.CanCollide=false;shadow.CanQuery=false;shadow.CanTouch=false;shadow.CastShadow=false
     shadow.Transparency=1;shadow.Size=Vector3.new(2.6,.05,2.6);shadow.CFrame=CFrame.new(0,-500,0)
     local d=Instance.new("Decal");d.Face=Enum.NormalId.Top;d.Texture="rbxasset://textures/particles/smoke_main.dds";d.Color3=Color3.new(0,0,0);d.Parent=shadow
     shadow.Parent=part
    end
   end
			r={Part=part,Target=data.CF,Spell119=spell119,Kind=kind,Shadow=shadow,Start=data.CF.Position,Arc=typeof(data.Arc)=="Vector3"and data.Arc or nil,Base=data.CF};self.Effects[data.Id]=r
		else r.Target=data.CF end
	end
	for id,r in pairs(self.Effects) do if not seen[id] then
  -- A projectile that left the stream has landed: impact at its last authorised position.
  -- shortcut: a projectile that only left fog-of-war vision also gets an impact; add a server end flag if that shows.
  if r.Kind then local at=r.Target.Position;local d=at-r.Start;self.FX.landing(r.Kind,at,d.Magnitude>.01 and d.Unit or nil)end
  r.Part:Destroy();self.Effects[id]=nil end end
	local fallen={};for _,id in ipairs(packet.Fallen or {})do fallen[id]=true end -- pass 214: killed, not just out of sight
	for _,id in packet.Forget or{}do self:forget(id)end
	for _,id in packet.Remember or{}do local r=self.Objects[id];if r then self:remember(id,r.Model)end end
	for _,id in ipairs(packet.Remove or {}) do local r=self.Objects[id];if r then
		local dead=fallen[id]or(r.LastHealth or 1)<=0
		if r.Kind=="Unit"and dead then self:deathPoof(r)end
		if r.Kind~="Unit"and dead then self.FX.collapse(r.Model)else r.Model:Destroy()end -- pass 214: buildings fall down
		self.Objects[id]=nil end;self.Pending[id]=nil end
	for _,data in ipairs(packet.Create or {}) do self:create(data) end
	for _,data in ipairs(packet.Update or {}) do
		local r=self.Objects[data.Id]
		if r then if data.CF then r.Target=data.CF end;self:attributes(r,data.Attributes,data.ClearAttributes)
		elseif self.Pending[data.Id] then
			local pending=self.Pending[data.Id];if data.CF then pending.CF=data.CF end
			for k,v in pairs(data.Attributes or {}) do pending.Attributes[k]=v end
		end
	end
end
local function animateBuilderWork(record,elapsed,camera,quality,speed)
 local model=record.Model
 if model:GetAttribute("RTS_Constructing")~=true or (model:GetAttribute("RTS_Health")or 0)<=0 or speed>.35 then
  record.BuilderHammerPhase177=nil
  record.BuilderHammerTime177=nil
  return
 end
 local period=1.08
 local previous=record.BuilderHammerTime177 or 0
 local current=previous+elapsed
 record.BuilderHammerTime177=current
 record.BuilderHammerPhase177=current%period/period
 local strike=period*.52
 if math.floor((current-strike)/period)==math.floor((previous-strike)/period) then return end
 local root=model.PrimaryPart
 if not root or not camera or (camera.CFrame.Position-root.Position).Magnitude>160 then return end
 if not record.BuildDust177 then
  local contact=Instance.new("Attachment")
  contact.Name="HammerContact177"
  contact.Position=Vector3.new(.55,-2.35,-1.6)
  contact.Parent=root
  local dust=Instance.new("ParticleEmitter")
  dust.Name="BuildDust177"
  dust.Texture="rbxasset://textures/particles/smoke_main.dds"
  dust.Color=ColorSequence.new(Color3.fromRGB(182,160,132))
  dust.Transparency=NumberSequence.new{
   NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(.35,.54),NumberSequenceKeypoint.new(1,1),
  }
  dust.Size=NumberSequence.new(.22,1.02)
  dust.Lifetime=NumberRange.new(.22,.33)
  dust.Speed=NumberRange.new(1.3,3.1)
  dust.SpreadAngle=Vector2.new(42,42)
  dust.Acceleration=Vector3.new(0,2,0)
  dust.EmissionDirection=Enum.NormalId.Top
  dust.Rate=0
  dust.Parent=contact
  record.BuildDust177=dust
 end
 record.BuildDust177:Emit(quality=="Low" and 2 or 4)
end

function Visual:render(dt)
 self.Timer+=dt
 local detailed=self.Timer>=1/30
 local elapsed=self.Timer
 if detailed then self.Timer=0 end
 local frameDt=math.min(dt,.1)
 local renderAt=os.clock();local count=0
	if detailed then TacticalPresentation.beginFrame();self.Life:beginFrame(self.Objects,elapsed);self.AttackTargets111=self:attackTargets111()end
 -- Hide enemy avatars on the battlefield (visual audit fix 6); you still see yourself and your teammates.
 -- A player without a team (spectator) counts as not on your team.
 if detailed and os.clock()>=(self.AvatarAt or 0)then
  self.AvatarAt=os.clock()+1
  local me=Players.LocalPlayer
  local phase=me:GetAttribute("RTS_MatchPhase")
  local battle=phase=="Playing"or phase=="Results"
  if battle or self.AvatarsHidden then
   local myTeam=me:GetAttribute("RTS_TeamId")
   for _,player in Players:GetPlayers()do local c=player.Character
    local team=player:GetAttribute("RTS_TeamId")
    local hide=battle and player~=me and(team==nil or team~=myTeam)
    if c then for _,d in c:GetDescendants()do if d:IsA("BasePart")or d:IsA("Decal")then d.LocalTransparencyModifier=hide and 1 or 0 end end end
   end
   self.AvatarsHidden=battle
  end
 end
	debug.profilebegin("RTS_Visuals")
	self.FX.step(frameDt)
	for _,r in pairs(self.Effects) do
  if r.Arc then
   -- Lob: the streamed straight path plus a parabola; the nose follows the curve.
   r.Base=r.Base:Lerp(r.Target,1-math.exp(-25*frameDt))
   local e=(workspace:GetServerTimeNow()-r.Arc.Y)%1000;if e>500 then e=0 end -- small clock skew wraps to ~999
   local a=math.clamp(e/math.max(r.Arc.Z,.05),0,1)
   local at=r.Base.Position+Vector3.new(0,4*r.Arc.X*a*(1-a),0);local step=at-r.Part.Position
   r.Part.CFrame=step.Magnitude>.01 and CFrame.lookAt(at,at+step)or CFrame.new(at)
   if r.Shadow then
    local map=workspace:FindFirstChild("RTSMap");shadowRay.FilterDescendantsInstances=map and{map}or{}
    local hit=map and workspace:Raycast(at,Vector3.new(0,-60,0),shadowRay);local y=hit and hit.Position.Y or r.Base.Position.Y-1.5
    local h=math.max(0,at.Y-y);local w=2.8-math.clamp(h/12,0,1)*1.2 -- smaller and fainter the higher the stone
    r.Shadow.Size=Vector3.new(w,.05,w);r.Shadow.CFrame=CFrame.new(at.X,y+.08,at.Z);r.Shadow.Decal.Transparency=.35+.45*math.clamp(h/12,0,1)
   end
  else r.Part.CFrame=r.Part.CFrame:Lerp(r.Target,1-math.exp(-25*frameDt))end;if detailed and r.Spell119 then require(self.RTS.RTSSpellPresentation119).render(r.Spell119,workspace:GetServerTimeNow())end end
	local camera=workspace.CurrentCamera
	local quality=Players.LocalPlayer:GetAttribute("RTS_Quality") or "Balanced"
 if self.Quality~=quality then self.Quality=quality;for _,record in pairs(self.Objects)do Materials.quality(record.Model,quality)end end
	for _,r in pairs(self.Objects) do
		if r.Model.Parent then
   if r.HitFlash then r.HitFlash.Enabled=os.clock()<(r.HitFlashUntil or 0)end
   count+=1
   if detailed then self:banner(r)
   for part in pairs(r.PendingCollision)do if part.Parent then self:safeSolid(r,part,true)else r.PendingCollision[part]=nil end end
			self:health(r,self.AttackTargets111 and self.AttackTargets111[tostring(r.Model:GetAttribute("RTS_NetworkId"))])
   end
   local cf=r.Model:GetPivot()
   local goal=r.Target
   if r.Model:GetAttribute("RTS_Constructing")==true then
    local facing=r.Model:GetAttribute("RTS_BuildFacing177")
    if facing and facing.Magnitude>.01 then goal=CFrame.lookAt(goal.Position,goal.Position+facing) end
   end
   if r.Knock then -- death knockback: a 2-stud shove with a small hop while the fall pose plays
    local t=math.clamp((os.clock()-r.Knock.At)/.35,0,1)
    goal=goal+r.Knock.Dir*2*(1-(1-t)^2)+Vector3.yAxis*math.sin(math.pi*t)*1.1
   end
   local nextCF=cf:Lerp(goal,1-math.exp(-18*frameDt))
   if r.Kind=="Unit"then
    local delta=nextCF.Position-cf.Position;local flat=Vector3.new(delta.X,0,delta.Z)
    local limit=(r.Model:GetAttribute("RTS_AllowedWalkSpeed")or 14)*frameDt
    if flat.Magnitude>limit and flat.Magnitude<64 then local safe=flat.Unit*limit;nextCF=CFrame.new(cf.Position+Vector3.new(safe.X,delta.Y,safe.Z))*nextCF.Rotation end
   end
			if (cf.Position-nextCF.Position).Magnitude>0.005 or cf.LookVector:Dot(nextCF.LookVector)<0.9999 then r.Model:PivotTo(nextCF) end
   local movement=nextCF.Position-r.PreviousPosition
   r.MotionDistance100=(r.MotionDistance100 or 0)+Vector3.new(movement.X,0,movement.Z).Magnitude
   r.PreviousPosition=nextCF.Position
   if detailed then
   local speed=r.MotionDistance100/math.max(.001,elapsed);r.MotionDistance100=0
			if r.GateVisual then GateVisual.render(r.GateVisual,elapsed,GateOpenSeconds)end
			if not r.Motion then self.Life:render(r,quality,camera,speed)end
   if r.Kind=="Building"or r.Kind=="Castle"then TacticalPresentation.renderBuilding(r,quality,camera)end -- pass 201: burning buildings
			if r.Kind=="Unit"then
    local at=r.Model:GetAttribute("RTS_ActionImpactAt")or 0;local now=workspace:GetServerTimeNow()
    if at>0 and at~=r.LastSoundImpact81 and now>=at then
     r.LastSoundImpact81=at
     if now-at<.3 then
      local cue=self.Audio:attack(r.Model:GetAttribute("RTS_UnitType"),r.Model:GetPivot().Position)
      if(cue=="Blade"or cue=="Cavalry")and r.Model.PrimaryPart then self.FX.clash(r.Model.PrimaryPart.Position+r.Model.PrimaryPart.CFrame.LookVector*1.5)end
     end
    end
    TacticalPresentation.render(r,quality,camera)
    hoofDust(r,speed,quality,camera)
    if r.Model:GetAttribute("RTS_UnitType")=="Builder" then animateBuilderWork(r,elapsed,camera,quality,speed) end
    UnitMotion.render(r,elapsed,self.Life.Time,quality,camera,speed);if not r.Model:GetAttribute("RTS_ArtistRoster93")then require(self.RTS.RTSExpansionArt).animate(r,self.Life.Time,speed,quality,camera)end end
   end
		end
	end
	self.Metrics.Frames+=1;self.Metrics.RenderMs=(os.clock()-renderAt)*1000;self.Metrics.PeakRenderMs=math.max(self.Metrics.PeakRenderMs,self.Metrics.RenderMs);self.Metrics.Objects=count
 debug.profileend()
end
function Visual:serialize(value)
	if typeof(value)=="Instance" then
		local current=value
		while current and current~=workspace do local id=current:GetAttribute("RTS_NetworkId");if id then return id end;current=current.Parent end
		return value
	elseif typeof(value)=="table" then local result={};for k,v in pairs(value) do result[k]=self:serialize(v) end;return result
	else return value end
end
function Visual:wrap(remote)
	local object={}
	function object:FireServer(...)
		local args=table.pack(...)
		for i=1,args.n do args[i]=Visual.Current:serialize(args[i]) end
		remote:FireServer(table.unpack(args,1,args.n))
	end
	return object
end
return Visual

