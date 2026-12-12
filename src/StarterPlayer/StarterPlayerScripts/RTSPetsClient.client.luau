-- Pets (client): the Pets menu on the Home screen and pets that follow their owner's avatar (lobby) or King (match).
-- Pets are local models: no server parts or physics. The server owns chests, ownership and the equipped pet (RTS_Pet).
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local MPS=game:GetService("MarketplaceService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local UI=require(RTS:WaitForChild("IronvaleUI"))
local Theme=require(RTS:WaitForChild("RTSInterfaceTheme90"))
local Pets=require(RTS:WaitForChild("RTSPets"))
local Art=require(RTS:WaitForChild("RTSPetArt"))
local Store=require(RTS:WaitForChild("RTSStore190"))
local Cos=require(RTS:WaitForChild("RTSCosmetics189"))
local Events=RTS:WaitForChild("Events")
local GetProfile=Events:WaitForChild("GetProfile")
local Action=Events:WaitForChild("ProfileAction")
local Changed=Events:WaitForChild("ProfileChanged")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local C=UI.C
local V3=Vector3.new

-- Following -------------------------------------------------------------------------------------------------
local CULL=180 -- studs from the camera; farther pets are hidden
local folder=Instance.new("Folder");folder.Name="RTSPets";folder.Parent=workspace
local live={} -- [Player]={Id,Model,Pos,Yaw}
local function king(userId)
 local f=workspace:FindFirstChild("RTSUnits");if not f then return end
 for _,m in f:GetChildren()do if m:GetAttribute("RTS_UnitType")=="King"and m:GetAttribute("RTS_OwnerUserId")==userId then return m end end
end
local function anchor(p)
 local phase=p:GetAttribute("RTS_MatchPhase")or"Lobby"
 if phase=="Playing"or phase=="Results"then
  local k=king(p.UserId);local root=k and(k.PrimaryPart or k:FindFirstChildWhichIsA("BasePart"))
  if root then return root end
 end
 local char=p.Character
 return char and char:FindFirstChild("HumanoidRootPart")
end
local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.RespectCanCollide=true -- skip see-through markers
local function drop(p)local r=live[p];if r then r.Model:Destroy();live[p]=nil end end
Players.PlayerRemoving:Connect(drop)
local clock=0
Run.Heartbeat:Connect(function(dt)
 clock+=dt
 local cam=workspace.CurrentCamera;if not cam then return end
 local hideOthers=player:GetAttribute("RTS_HideOtherPets")==true
 local reduced=player:GetAttribute("RTS_ReducedMotion")==true
 local exclude={folder}
 for _,p in Players:GetPlayers()do if p.Character then exclude[#exclude+1]=p.Character end end
 local units=workspace:FindFirstChild("RTSUnits");if units then exclude[#exclude+1]=units end
 ray.FilterDescendantsInstances=exclude
 for _,p in Players:GetPlayers()do
  local id=p:GetAttribute("RTS_Pet")
  if id==""or(p~=player and hideOthers)then id=nil end
  local pet=id and Pets.ById[id]
  local a=pet and anchor(p)
  local r=live[p]
  if not a then if r then drop(p)end;continue end
  if not r or r.Id~=id then
   drop(p)
   local m=Art.build(pet);if not m then continue end
   r={Id=id,Model=m,Pos=a.Position,Yaw=0};live[p]=r
  end
  -- stand a little behind and to the side of the owner (or where it was told to sit), on whatever ground is there
  local sit=p:GetAttribute("RTS_PetSit");local phase=p:GetAttribute("RTS_MatchPhase")
  if typeof(sit)~="Vector3"or(phase~="Playing"and phase~="Results")then sit=nil end
  local goal=sit or(a.CFrame*CFrame.new(1.8,0,2.4)).Position
  local hit=workspace:Raycast(goal+V3(0,4,0),V3(0,-14,0),ray)
  goal=V3(goal.X,hit and hit.Position.Y or a.Position.Y-3,goal.Z)
  local visible=(goal-cam.CFrame.Position).Magnitude<CULL
  r.Model.Parent=visible and folder or nil
  if not visible then r.Pos=goal;continue end
  local before=r.Pos
  if(goal-before).Magnitude>40 then r.Pos=goal else r.Pos=before:Lerp(goal,1-math.exp(-dt*6))end
  local step=(r.Pos-before)*V3(1,0,1)
  local moving=step.Magnitude>dt*1.2
  if moving then r.Yaw=math.atan2(-step.X,-step.Z)
  else local look=a.CFrame.LookVector;r.Yaw=r.Yaw+((math.atan2(-look.X,-look.Z)-r.Yaw+math.pi)%(2*math.pi)-math.pi)*math.min(1,dt*3)end
  local hop=reduced and 0 or moving and math.abs(math.sin(clock*11+p.UserId))*.45 or math.sin(clock*2.4+p.UserId)*.04
  r.Model:PivotTo(CFrame.new(r.Pos+V3(0,hop,0))*CFrame.Angles(0,r.Yaw,0))
 end
end)

-- Sit / Follow (matches): the pet's perk only reaches your troops and buildings near it, so park it where it helps.
do
 local PetCommand=Events:WaitForChild("PetCommand",30)
 local hud=UI.make("ScreenGui",pg,{Name="RTSPetCommand",ResetOnSpawn=false,DisplayOrder=12,Enabled=false})
 local button=UI.make("TextButton",hud,{Name="SitFollow",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,108),Size=UDim2.fromOffset(150,40), -- under the King / Menu buttons
  BackgroundColor3=Color3.fromRGB(38,32,26),TextColor3=Color3.fromRGB(255,214,110),Font=Enum.Font.GothamBold,TextSize=15,AutoButtonColor=true})
 UI.make("UICorner",button,{CornerRadius=UDim.new(0,8)})
 local function refresh()
  local phase=player:GetAttribute("RTS_MatchPhase")
  local id=player:GetAttribute("RTS_Pet")
  hud.Enabled=PetCommand~=nil and phase=="Playing"and typeof(id)=="string"and id~=""
  button.Text=typeof(player:GetAttribute("RTS_PetSit"))=="Vector3"and"Pet: Follow King"or"Pet: Sit here"
 end
 button.Activated:Connect(function()
  PetCommand:FireServer(typeof(player:GetAttribute("RTS_PetSit"))=="Vector3"and"Follow"or"Sit")
 end)
 for _,k in{"RTS_MatchPhase","RTS_Pet","RTS_PetSit"}do player:GetAttributeChangedSignal(k):Connect(refresh)end
 refresh()
end

-- Pets menu -------------------------------------------------------------------------------------------------
-- Layout: left = equipped-pet showcase + the two chests; right = collection (found X/40) with kind filters.
-- Opening a chest plays a reveal: the chest shakes, bursts in the pet's rarity colour and the pet spins in.
local shop=pg:WaitForChild("RTSRewardsShop189",30);if not shop then return end
local side=shop:WaitForChild("HomeRewards",30);if not side then return end
local Tween=game:GetService("TweenService")
local gui=UI.make("ScreenGui",pg,{Name="RTSPets",ResetOnSpawn=false,DisplayOrder=47,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
UI.textFloor(gui,14)
local profile
local W,Hh=1000,620
local function rgb(t)return Color3.fromRGB(t[1],t[2],t[3])end
local function rarityColor(r)return rgb(Cos.RarityColor[r]or{177,189,201})end
local function txt(parent,t,size,props)
 local p={Text=t,TextSize=size,Font=Theme.Body,TextColor3=C.Text,BackgroundTransparency=1,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left}
 for k,v in pairs(props or{})do p[k]=v end
 return UI.make("TextLabel",parent,p)
end
local function btn(parent,t,primary,fn)
 local b=UI.make("TextButton",parent,{Text=t,TextSize=15,Font=Theme.Strong,AutoButtonColor=false})
 UI.button(b,primary);if primary then b.BackgroundColor3=C.Gold;b.TextColor3=C.Ink end
 if fn then b.Activated:Connect(fn)end
 return b
end
-- a 3D stage: ViewportFrame + WorldModel + camera framing whatever model is put in it
local spinners={} -- [stage]=model that turns slowly
local function stage(parent,props)
 local vp=UI.make("ViewportFrame",parent,props)
 vp.Ambient=Color3.fromRGB(170,170,185);vp.LightColor=Color3.fromRGB(255,240,220);vp.LightDirection=V3(-1,-1,-.6)
 UI.make("UICorner",vp,{CornerRadius=UDim.new(0,8)})
 local wm=UI.make("WorldModel",vp,{});local cam=UI.make("Camera",vp,{FieldOfView=30});vp.CurrentCamera=cam
 return vp,wm,cam
end
local function frame(model,wm,cam,zoom,spin)
 for _,x in wm:GetChildren()do x:Destroy()end
 if not model then return end
 model.Parent=wm
 local cf,size=model:GetBoundingBox()
 local d=math.max(size.X,size.Y,size.Z)*(zoom or 2.3)
 cam.CFrame=CFrame.lookAt(cf.Position+V3(d*.55,d*.35,-d*.8),cf.Position)
 if spin then spinners[wm]=model else spinners[wm]=nil end
end
Run.RenderStepped:Connect(function(dt)
 for wm,m in pairs(spinners)do if m.Parent==wm then m:PivotTo(m:GetPivot()*CFrame.Angles(0,dt*.8,0))else spinners[wm]=nil end end
end)
-- chest models (blocks): Pet Chest = oak + gold, Royal = royal purple + gold
local function chestModel(kind)
 local m=Instance.new("Model");m.Name="Chest_"..kind
 local wood=kind=="Royal"and Color3.fromRGB(96,52,140)or Color3.fromRGB(132,86,48)
 local trim=Color3.fromRGB(240,196,80)
 local function b(name,size,pos,color)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=CFrame.new(pos);p.Color=color;p.Anchored=true;p.CanCollide=false;p.Material=Enum.Material.SmoothPlastic;p.Parent=m;return p
 end
 local root=b("Root",V3(2.4,1.3,1.6),V3(0,.65,0),wood);m.PrimaryPart=root
 b("Lid",V3(2.5,.6,1.7),V3(0,1.6,0),wood)
 b("BandL",V3(.2,1.95,1.75),V3(-.8,.98,0),trim);b("BandR",V3(.2,1.95,1.75),V3(.8,.98,0),trim)
 b("Lock",V3(.4,.45,.15),V3(0,1.2,-.88),trim)
 if kind=="Royal"then b("Gem",V3(.25,.25,.1),V3(0,1.62,-.88),Color3.fromRGB(220,60,90))end
 return m
end
local petBtn=btn(side,"")
txt(petBtn,"Pets",18,{Font=Theme.Heading,Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-50,0,24)})
local petSub=txt(petBtn,"A pet with a small perk",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-50,0,18)})
local petDot=UI.make("Frame",petBtn,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-22,.5,0),Size=UDim2.fromOffset(16,16),BackgroundColor3=Color3.fromRGB(230,60,50),Visible=false})
UI.make("UICorner",petDot,{CornerRadius=UDim.new(0,8)});petDot:SetAttribute("HomeDot",true)
-- Pets icon: the equipped pet (a Fox when none) turning in a small 3D view, in the same "Sigil" slot as the other tiles
local petIcon=UI.make("ViewportFrame",petBtn,{Name="Sigil",Size=UDim2.fromOffset(44,44),BackgroundTransparency=1,Ambient=Color3.fromRGB(170,170,185),LightColor=Color3.fromRGB(255,240,220),LightDirection=V3(-1,-1,-.6)})
local petIconWm=UI.make("WorldModel",petIcon,{});local petIconCam=UI.make("Camera",petIcon,{FieldOfView=30});petIcon.CurrentCamera=petIconCam
local function setPetIcon(id)
 if petIcon:GetAttribute("Showing")==id then return end;petIcon:SetAttribute("Showing",id)
 for _,x in petIconWm:GetChildren()do x:Destroy()end
 local m=Art.build(Pets.ById[id]or Pets.ById.Fox_Common);if not m then return end;m.Parent=petIconWm
 local cf,size=m:GetBoundingBox();local d=math.max(size.X,size.Y,size.Z)*1.35
 petIconCam.CFrame=CFrame.lookAt(cf.Position+V3(d*.45,d*.25,-d*.85),cf.Position)
end
setPetIcon("Fox_Common")
petBtn:SetAttribute("HomeTile",8)
side:SetAttribute("Relayout",os.clock()) -- ask RTSRewardsShop189 to place the tile now that it has its labels and icon
local shade=UI.make("TextButton",gui,{Name="Pets",Text="",AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=.35,Visible=false,ZIndex=20})
local panel=UI.make("Frame",shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(W,Hh),ZIndex=21})
UI.panel(panel);UI.studs(panel,14,0,Color3.fromRGB(150,170,220))
txt(panel,"Pets",30,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(26,22),Size=UDim2.fromOffset(120,38),ZIndex=22})
local foundLabel=txt(panel,"",15,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(120,32),Size=UDim2.fromOffset(240,22),ZIndex=22})
local close=btn(panel,"×");close.Size=UDim2.fromOffset(44,44);close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-18,0,20);close.ZIndex=23
close.Activated:Connect(function()shade.Visible=false end)
do local scale=UI.make("UIScale",panel,{});local function fit()local vs=gui.AbsoluteSize;if vs.X<1 then return end;scale.Scale=math.min(1,(vs.X-24)/W,(vs.Y-24)/Hh)end;fit();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)end
local goldLabel=txt(panel,"",18,{Font=Theme.Heading,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-76,0,30),Size=UDim2.fromOffset(260,26),ZIndex=22})
txt(panel,"One pet follows you and gives one small match perk. All perks are equally strong; rarity only changes the look.",13,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,62),Size=UDim2.new(1,-52,0,20),ZIndex=22})
local busy=false
local toast
local function say(message,good)
 if toast then toast:Destroy()end
 toast=UI.make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,24),Size=UDim2.fromOffset(520,46),Text=message,TextSize=15,Font=Theme.Strong,TextWrapped=true,
  TextColor3=good and C.Ink or C.Text,BackgroundColor3=good and C.Gold or C.Panel,ZIndex=80})
 UI.make("UICorner",toast,{CornerRadius=UDim.new(0,8)})
 local t=toast;task.delay(3.5,function()if t.Parent then t:Destroy()end end)
end
local redraw,reveal
local function act(action,value,quiet,onReward)
 if busy then return end;busy=true
 task.spawn(function()
  local ok,r=pcall(function()return Action:InvokeServer(action,value)end)
  busy=false
  if ok and typeof(r)=="table"then
   if r.Profile then profile=r.Profile;task.defer(redraw)end
   if r.Ok and onReward and r.Reward then onReward(r.Reward)
   elseif r.Message and not(quiet and r.Ok)then say(r.Message,r.Ok==true)end
  else say("Connection interrupted. Please try again.")end
 end)
end
-- left column -------------------------------------------------------------------------------------------------
local left=UI.make("Frame",panel,{Position=UDim2.fromOffset(26,92),Size=UDim2.fromOffset(310,506),BackgroundTransparency=1,ZIndex=22})
local show=UI.make("Frame",left,{Size=UDim2.fromOffset(310,170),BackgroundColor3=C.Raised,ZIndex=22});UI.panel(show,true)
local showVp,showWm,showCam=stage(show,{Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(150,154),BackgroundColor3=Color3.fromRGB(60,74,120),BackgroundTransparency=.15,ZIndex=23})
local showName=txt(show,"",18,{Font=Theme.Heading,Position=UDim2.fromOffset(166,14),Size=UDim2.fromOffset(136,44),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
local showRarity=txt(show,"",11,{Font=Theme.Strong,Position=UDim2.fromOffset(166,60),Size=UDim2.fromOffset(136,14),ZIndex=23})
local showPerk=txt(show,"",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(166,78),Size=UDim2.fromOffset(136,48),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
local showAway=btn(show,"Put away",false,function()act("EquipPet","")end);showAway.Position=UDim2.fromOffset(166,128);showAway.Size=UDim2.fromOffset(136,32);showAway.ZIndex=24;showAway.TextSize=13
local chestUi={}
for i,kind in ipairs(Pets.ChestKinds)do
 local def=Pets.Chests[kind]
 local card=UI.make("Frame",left,{Position=UDim2.fromOffset(0,180+(i-1)*126),Size=UDim2.fromOffset(310,118),BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
 if kind=="Royal"then UI.stroke(card,Color3.fromRGB(170,110,230),.2).Thickness=2 end
 local vp,wm,cam=stage(card,{Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(84,84),BackgroundColor3=kind=="Royal"and Color3.fromRGB(70,40,100)or Color3.fromRGB(80,60,40),BackgroundTransparency=.2,ZIndex=23})
 frame(chestModel(kind),wm,cam,3.2,true)
 local count=txt(card,"",11,{Font=Theme.Heading,TextColor3=C.Ink,TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0,BackgroundColor3=C.Gold,AnchorPoint=Vector2.new(1,0),Position=UDim2.fromOffset(92,6),Size=UDim2.fromOffset(30,18),ZIndex=25})
 UI.make("UICorner",count,{CornerRadius=UDim.new(0,9)})
 txt(card,def.Name,16,{Font=Theme.Heading,TextColor3=kind=="Royal"and Color3.fromRGB(200,160,255)or C.Gold,Position=UDim2.fromOffset(100,8),Size=UDim2.fromOffset(200,20),ZIndex=23})
 local odds={};for _,r in ipairs(Pets.Rarities)do if def.Odds[r]>0 then odds[#odds+1]=string.format("%s %d%%",r,def.Odds[r])end end
 txt(card,table.concat(odds,"  ·  "),11,{TextColor3=C.Muted,Position=UDim2.fromOffset(100,30),Size=UDim2.fromOffset(204,30),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
 local open=btn(card,"Open",true,function()act("OpenPetChest",kind,true,function(reward)reveal(reward)end)end)
 open.Position=UDim2.fromOffset(100,66);open.Size=UDim2.fromOffset(92,40);open.ZIndex=24
 local buy=btn(card,def.Gold.." Gold",false,function()act("BuyPetChest",kind)end)
 buy.Position=UDim2.fromOffset(200,66);buy.Size=UDim2.fromOffset(102,40);buy.ZIndex=24;buy.TextSize=13
 chestUi[kind]={Count=count,Open=open,Buy=buy}
end
local robuxRow=UI.make("Frame",left,{Position=UDim2.fromOffset(0,434),Size=UDim2.fromOffset(310,32),BackgroundTransparency=1,ZIndex=22})
UI.make("UIListLayout",robuxRow,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,8)})
-- Paid random items: hidden until the server has checked this player's policy, and for good if it is restricted.
local function robuxChestsAllowed()return player:GetAttribute("RTS_PaidRandomRestricted")==false end
local robuxButtons={}
local function refreshRobuxChests()
 local allowed=robuxChestsAllowed()
 for product,b in robuxButtons do
  b.Text=not allowed and(product.Name.." · unavailable")or product.Id>0 and("R$ "..product.Price.." · "..product.Name)or(product.Name.." · soon")
  UI.enabled(b,allowed and product.Id>0)
 end
end
for _,product in ipairs(Store.PetChests)do
 local b=btn(robuxRow,"",false,function()
  if product.Id>0 and robuxChestsAllowed()then pcall(function()MPS:PromptProductPurchase(player,product.Id)end)end
 end)
 b.Size=UDim2.fromOffset(151,32);b.TextSize=12;b.ZIndex=23;robuxButtons[product]=b
end
refreshRobuxChests()
player:GetAttributeChangedSignal("RTS_PaidRandomRestricted"):Connect(refreshRobuxChests)
txt(left,string.format("Duplicates turn into Royal Gold (%d / %d / %d / %d). Rarer pets have stronger perks. Free Pet Chests: most wins, some losses, daily days 4 and 7.",
 Pets.DuplicateGold.Common,Pets.DuplicateGold.Rare,Pets.DuplicateGold.Epic,Pets.DuplicateGold.Legendary),11,{TextColor3=C.Muted,Position=UDim2.fromOffset(0,470),Size=UDim2.fromOffset(310,40),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=22})
-- right: filters + collection -------------------------------------------------------------------------------
local filter="All"
local chips=UI.make("ScrollingFrame",panel,{Position=UDim2.fromOffset(352,92),Size=UDim2.new(1,-378,0,34),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,
 AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.new(),ScrollingDirection=Enum.ScrollingDirection.X,ZIndex=22})
UI.make("UIListLayout",chips,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
local chipButtons={}
local kinds={"All"};for _,s in ipairs(Pets.Species)do kinds[#kinds+1]=s.Id end
for i,k in ipairs(kinds)do
 local b=btn(chips,k=="All"and"All"or Pets.SpeciesById[k].Name,false,function()filter=k;redraw()end)
 b.LayoutOrder=i;b.Size=UDim2.fromOffset(k=="All"and 52 or 92,30);b.TextSize=13;b.ZIndex=23;chipButtons[k]=b
end
local hideBtn=btn(panel,"",false,function()act("Settings",{HideOtherPets=player:GetAttribute("RTS_HideOtherPets")~=true})end)
hideBtn.AnchorPoint=Vector2.new(1,1);hideBtn.Position=UDim2.new(1,-26,1,-18);hideBtn.Size=UDim2.fromOffset(240,32);hideBtn.TextSize=12;hideBtn.ZIndex=23
local grid=UI.make("ScrollingFrame",panel,{Position=UDim2.fromOffset(352,134),Size=UDim2.new(1,-378,0,422),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=22})
UI.make("UIGridLayout",grid,{CellSize=UDim2.fromOffset(148,196),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})
local function petModel(pet,owned)
 local m=Art.build(pet);if not m then return end
 if not owned then for _,p in m:GetDescendants()do if p:IsA("BasePart")then p.Color=Color3.fromRGB(30,32,40)end;if p:IsA("ParticleEmitter")or p:IsA("Light")then p:Destroy()end end end
 return m
end
function redraw()
 local st=profile and profile.Pets;if not st then return end
 local equipped=st.Equipped and Pets.ById[st.Equipped]
 local total=(st.Chests or 0)+(st.RoyalChests or 0)
 petSub.Text=total>0 and(total.." chest"..(total==1 and""or"s").." to open!")or(equipped and(equipped.Name.." · "..equipped.Perk)or"A pet with a small perk")
 petDot.Visible=total>0
 setPetIcon(st.Equipped or"Fox_Common")
 if not shade.Visible then return end
 local gold=profile.Progression and profile.Progression.Gold or 0
 goldLabel.Text=tostring(gold).." Royal Gold"
 foundLabel.Text="Found "..Pets.ownedCount(st).." / "..#Pets.Pets
 local ready=profile.Status=="Ready"
 for kind,ui in pairs(chestUi)do
  local n=st[Pets.Chests[kind].Field]or 0
  ui.Count.Text=tostring(n);ui.Count.Visible=n>0
  UI.enabled(ui.Open,ready and n>0);UI.enabled(ui.Buy,ready and gold>=Pets.Chests[kind].Gold)
 end
 if equipped then
  showName.Text=equipped.Name;showRarity.Text=string.upper(equipped.Rarity);showRarity.TextColor3=rarityColor(equipped.Rarity);showPerk.Text=equipped.Perk
  if showVp:GetAttribute("Showing")~=equipped.Id then showVp:SetAttribute("Showing",equipped.Id);frame(Art.build(equipped),showWm,showCam,2.2,true)end
  showAway.Visible=true
 else
  showName.Text="No pet yet";showRarity.Text="";showPerk.Text="Open a chest to find your first pet. It follows you and your King."
  showVp:SetAttribute("Showing","");frame(nil,showWm,showCam);showAway.Visible=false
 end
 for k,b in pairs(chipButtons)do UI.selected(b,k==filter)end
 hideBtn.Text=player:GetAttribute("RTS_HideOtherPets")==true and"Other players' pets: hidden"or"Other players' pets: shown"
 for _,x in grid:GetChildren()do if x:IsA("Frame")then x:Destroy()end end
 for i,pet in ipairs(Pets.Pets)do
  if filter~="All"and pet.Species~=filter then continue end
  local owned=st.Owned[pet.Id]==true;local on=st.Equipped==pet.Id
  local color=rarityColor(pet.Rarity)
  local card=UI.make("Frame",grid,{LayoutOrder=i,BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
  UI.stroke(card,color,on and 0 or .4).Thickness=on and 3 or 2
  local _,wm,cam=stage(card,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,88),BackgroundColor3=Color3.fromRGB(70,90,140),BackgroundTransparency=.2,ZIndex=23})
  frame(petModel(pet,owned),wm,cam,2.3,false)
  if on then txt(card,"EQUIPPED",10,{Font=Theme.Heading,TextColor3=C.Ink,TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0,BackgroundColor3=C.Gold,Position=UDim2.fromOffset(10,10),Size=UDim2.fromOffset(70,16),ZIndex=25})end
  txt(card,owned and pet.Name or"???",14,{Font=Theme.Heading,Position=UDim2.fromOffset(8,98),Size=UDim2.new(1,-16,0,18),ZIndex=23})
  txt(card,string.upper(pet.Rarity),10,{Font=Theme.Strong,TextColor3=color,Position=UDim2.fromOffset(8,116),Size=UDim2.new(1,-16,0,14),ZIndex=23})
  txt(card,pet.Perk,11,{TextColor3=C.Muted,Position=UDim2.fromOffset(8,130),Size=UDim2.new(1,-16,0,28),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
  local b
  if on then b=btn(card,"Put away",false,function()act("EquipPet","")end)
  elseif owned then b=btn(card,"Equip",true,function()act("EquipPet",pet.Id)end)
  else b=btn(card,"Not found yet");UI.enabled(b,false)end
  b.Position=UDim2.new(0,8,1,-36);b.Size=UDim2.new(1,-16,0,30);b.ZIndex=24;b.TextSize=13
 end
end
-- chest reveal -----------------------------------------------------------------------------------------------
local veil=UI.make("TextButton",gui,{Name="PetReveal",Text="",AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.25,Visible=false,ZIndex=60})
local revealVp,revealWm,revealCam=stage(veil,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.42),Size=UDim2.fromOffset(360,360),BackgroundTransparency=1,ZIndex=61})
local burst=UI.make("Frame",veil,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.42),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,ZIndex=60})
UI.make("UICorner",burst,{CornerRadius=UDim.new(1,0)})
local revealTitle=txt(veil,"",34,{Font=Theme.Heading,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,.42,190),Size=UDim2.fromOffset(600,42),ZIndex=62})
local revealSub=txt(veil,"",16,{Font=Theme.Strong,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,.42,234),Size=UDim2.fromOffset(600,44),ZIndex=62})
local revealEquip=btn(veil,"Equip",true);revealEquip.AnchorPoint=Vector2.new(1,0);revealEquip.Position=UDim2.new(.5,-6,.42,284);revealEquip.Size=UDim2.fromOffset(150,44);revealEquip.ZIndex=63
local revealDone=btn(veil,"Continue",false);revealDone.AnchorPoint=Vector2.new(0,0);revealDone.Position=UDim2.new(.5,6,.42,284);revealDone.Size=UDim2.fromOffset(150,44);revealDone.ZIndex=63
local revealing=nil
revealDone.Activated:Connect(function()veil.Visible=false;revealing=nil;frame(nil,revealWm,revealCam)end)
revealEquip.Activated:Connect(function()if revealing then act("EquipPet",revealing);veil.Visible=false;revealing=nil;frame(nil,revealWm,revealCam)end end)
function reveal(reward)
 local pet=Pets.ById[reward.Id];if not pet then return end
 local color=rarityColor(pet.Rarity)
 revealing=nil;veil.Visible=true;revealTitle.Text="";revealSub.Text="";revealEquip.Visible=false;revealDone.Visible=false
 local chest=chestModel(reward.Kind or"Pet");frame(chest,revealWm,revealCam,3.2,false)
 local reduced=UI.reducedMotion()
 task.spawn(function()
  if not reduced then -- shake harder and harder
   local base=chest:GetPivot()
   for i=1,18 do local a=i/18*.14;chest:PivotTo(base*CFrame.Angles(0,0,(i%2==0 and 1 or -1)*a));task.wait(.05)end
   chest:PivotTo(base)
  end
  burst.BackgroundColor3=color;burst.BackgroundTransparency=0;burst.Size=UDim2.fromOffset(40,40)
  Tween:Create(burst,TweenInfo.new(reduced and 0 or .45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(520,520),BackgroundTransparency=1}):Play()
  frame(Art.build(pet),revealWm,revealCam,2.2,true)
  revealTitle.TextColor3=color
  revealTitle.Text=(reward.New and"NEW!  "or"")..pet.Name
  revealSub.Text=string.upper(pet.Rarity).."  ·  "..pet.Perk..((reward.Gold or 0)>0 and("\nYou already had it: +"..reward.Gold.." Royal Gold")or"")
  local st=profile and profile.Pets
  revealEquip.Visible=reward.New==true and not(st and st.Equipped==pet.Id)
  revealing=pet.Id;revealDone.Visible=true
 end)
end
local function openPets()if profile and profile.Pets then shade.Visible=true;redraw()end end
petBtn.Activated:Connect(openPets)
local openEvent=Instance.new("BindableEvent");openEvent.Name="RTSOpenPets213";openEvent.Parent=player.PlayerScripts -- lobby Pet stall
openEvent.Event:Connect(openPets)
player:GetAttributeChangedSignal("RTS_HideOtherPets"):Connect(function()redraw()end)
Changed.OnClientEvent:Connect(function(p)if typeof(p)=="table"and p.Pets then profile=p;redraw()end end)
task.spawn(function()
 for _=1,20 do
  local ok,p=pcall(function()return GetProfile:InvokeServer()end)
  if ok and typeof(p)=="table"and p.Pets and p.Status~="Loading"then profile=p;redraw();break end
  task.wait(2)
 end
end)
task.spawn(function()
 while gui.Parent do
  if(shade.Visible or veil.Visible)and(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then shade.Visible=false;veil.Visible=false end
  task.wait(.5)
 end
end)
