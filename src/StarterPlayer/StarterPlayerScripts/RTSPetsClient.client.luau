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
-- Opening a chest plays a reveal (see "chest reveal" below).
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
-- chest models (parts, stud-voxel style): Pet Chest = oak + iron, Royal = royal purple + gold, gems and a crown.
-- Lid parts carry the Lid attribute and swing on the back top edge (model attribute Hinge, in model space).
local function chestModel(kind)
 local royal=kind=="Royal"
 local m=Instance.new("Model");m.Name="Chest_"..kind
 local woodA=royal and Color3.fromRGB(104,56,152)or Color3.fromRGB(156,102,56)
 local woodB=royal and Color3.fromRGB(84,44,126)or Color3.fromRGB(132,84,44)
 local dark=royal and Color3.fromRGB(40,20,60)or Color3.fromRGB(58,36,20)
 local metal=royal and Color3.fromRGB(244,196,82)or Color3.fromRGB(110,114,124)
 local gold=Color3.fromRGB(244,196,82)
 local W,D,H,B=3.0,2.0,1.5,.22 -- body width, depth, height; base height
 local function b(name,size,pos,color,mat,lid)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=CFrame.new(pos);p.Color=color;p.Anchored=true;p.CanCollide=false;p.CastShadow=false
  p.Material=mat or Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  if lid then p:SetAttribute("Lid",true)end
  p.Parent=m;return p
 end
 m.PrimaryPart=b("Root",V3(W+.3,B,D+.3),V3(0,B/2,0),dark)
 b("Core",V3(W-.06,H,D-.06),V3(0,B+H/2,0),dark)
 for i=1,3 do b("Plank",V3(W,H/3-.06,D),V3(0,B+H/3*(i-.5),0),i%2==0 and woodB or woodA)end -- dark seams between planks
 local glow=b("Glow",V3(W-.3,.06,D-.3),V3(0,B+H-.05,0),Color3.new(1,1,1),Enum.Material.Neon);glow.Transparency=1
 for _,sx in{-1,1}do for _,sz in{-1,1}do b("Corner",V3(.26,H+.06,.26),V3(sx*(W/2-.08),B+H/2,sz*(D/2-.08)),metal,Enum.Material.Metal)end end
 for _,sx in{-.62,.62}do b("Strap",V3(.22,H,D+.06),V3(sx*W/2,B+H/2,0),metal,Enum.Material.Metal)end
 for _,sx in{-1,1}do b("Handle",V3(.1,.2,.62),V3(sx*(W/2+.1),B+H*.62,0),metal,Enum.Material.Metal)end
 local y0=B+H;local y=y0
 local steps={{D+.08,.30},{D-.3,.24},{D-.8,.2},{D-1.3,.14}} -- stepped arch: depth, height
 for i,s in steps do
  b("Lid",V3(W+.04,s[2],s[1]),V3(0,y+s[2]/2,0),i%2==0 and woodB or woodA,nil,true)
  for _,sx in{-.62,.62}do b("LidStrap",V3(.24,s[2]+.01,s[1]+.04),V3(sx*W/2,y+s[2]/2,0),metal,Enum.Material.Metal,true)end
  y+=s[2]
 end
 b("LidRim",V3(W+.1,.1,D+.14),V3(0,y0+.05,0),metal,Enum.Material.Metal,true)
 b("LockPlate",V3(.62,.66,.1),V3(0,y0-.14,-D/2-.05),gold,Enum.Material.Metal)
 b("Keyhole",V3(.1,.22,.04),V3(0,y0-.18,-D/2-.11),Color3.fromRGB(20,16,14))
 b("Latch",V3(.36,.32,.08),V3(0,y0+.13,-D/2-.08),gold,Enum.Material.Metal,true)
 if royal then
  local ruby=Color3.fromRGB(230,50,80)
  for _,sx in{-.62,.62}do b("Gem",V3(.18,.18,.08),V3(sx*W/2,B+H*.5,-D/2-.07),ruby,Enum.Material.Neon)end
  b("Gem",V3(.2,.2,.06),V3(0,y0+.13,-D/2-.14),ruby,Enum.Material.Neon,true)
  b("Crown",V3(.9,.12,.5),V3(0,y+.06,0),gold,Enum.Material.Metal,true)
  for _,sx in{-.35,0,.35}do local h=sx==0 and .34 or .22;b("CrownTip",V3(.14,h,.14),V3(sx,y+.12+h/2,0),gold,Enum.Material.Metal,true)end
 end
 m:SetAttribute("Hinge",V3(0,y0,D/2+.07))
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
UI.modal(shade,panel)
do local scale=UI.make("UIScale",panel,{});local function fit()local vs=gui.AbsoluteSize;if vs.X<1 then return end;scale.Scale=UI.popupScale(vs,W,Hh)end;fit();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)end
local goldLabel=txt(panel,"",18,{Font=Theme.Heading,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-76,0,30),Size=UDim2.fromOffset(260,26),ZIndex=22})
txt(panel,"One pet follows you and gives one small match perk. Rarer coats give a stronger version of the same perk.",13,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,62),Size=UDim2.new(1,-52,0,20),ZIndex=22})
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
local showVp,showWm,showCam=stage(show,{Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(150,154),BackgroundColor3=Color3.fromRGB(64,70,82),BackgroundTransparency=.15,ZIndex=23})
local showName=txt(show,"",18,{Font=Theme.Heading,Position=UDim2.fromOffset(166,14),Size=UDim2.fromOffset(136,44),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
local showRarity=txt(show,"",11,{Font=Theme.Strong,Position=UDim2.fromOffset(166,60),Size=UDim2.fromOffset(136,14),ZIndex=23})
local showPerk=txt(show,"",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(166,78),Size=UDim2.fromOffset(136,48),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
local showAway=btn(show,"Put away",false,function()act("EquipPet","")end);showAway.Position=UDim2.fromOffset(166,128);showAway.Size=UDim2.fromOffset(136,32);showAway.ZIndex=24;showAway.TextSize=13
local chestUi={}
for i,kind in ipairs(Pets.ChestKinds)do
 local def=Pets.Chests[kind]
 local card=UI.make("Frame",left,{Position=UDim2.fromOffset(0,180+(i-1)*126),Size=UDim2.fromOffset(310,118),BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
 local vp,wm,cam=stage(card,{Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(84,84),BackgroundColor3=Color3.fromRGB(52,46,40),BackgroundTransparency=.2,ZIndex=23})
 frame(chestModel(kind),wm,cam,3.2,true)
 local count=txt(card,"",11,{Font=Theme.Heading,TextColor3=C.Ink,TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=0,BackgroundColor3=C.Gold,AnchorPoint=Vector2.new(1,0),Position=UDim2.fromOffset(92,6),Size=UDim2.fromOffset(30,18),ZIndex=25})
 UI.make("UICorner",count,{CornerRadius=UDim.new(0,9)})
 txt(card,def.Name,16,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(100,8),Size=UDim2.fromOffset(200,20),ZIndex=23})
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
txt(left,string.format("Duplicates turn into Royal Gold (%d / %d / %d / %d). Free Pet Chests come from most wins, some losses and daily reward days 4 and 7.",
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
  UI.stroke(card,on and C.Gold or C.Edge,on and 0 or .12).Thickness=on and 3 or 2
  local _,wm,cam=stage(card,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,88),BackgroundColor3=Color3.fromRGB(64,70,82),BackgroundTransparency=.2,ZIndex=23})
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
-- Sequence (about 5 s, tap anywhere to skip):
--  drop: the chest slams down; build-up: one beat per rarity tier up to the pet's real rarity (never past it) - the
--  lid cracks open and light leaks out, the chest hops, the camera pushes in, rays and glow change colour;
--  burst: the lock clicks, the lid flies open, a beam and sparks shoot out, flash, ring, confetti;
--  pop: the pet rises out of the light, the chest sinks away, the name stamps in with a fanfare.
-- Reduced motion: no shake, rays, confetti or camera moves; the result fades in.
-- Sounds: one sprite asset (assets/sfx/IronvaleChestSprite.mp3, made with ElevenLabs); each cue is a time slice.
local SPRITE_ID=0 -- set to the uploaded sprite's asset id; 0 = built-in fallback sounds
local CUES={land={0,.8},rattle={1.2,1.2},tier_common={2.8,.68},tier_rare={3.88,.8},tier_epic={5.08,1},tier_legendary={6.48,1.36},
 riser={8.24,2},unlock={10.64,.6},burst={11.64,1.48},sparkle={13.52,1.48},pop={15.4,.6},fanfare_small={16.4,1.48},fanfare_big={18.28,3},
 coin={21.68,.48},whoosh={22.56,.6}}
-- Until the sprite exists: free Creator Store sounds from Roblox's licensed libraries (Roblox, Pro Sound Effects, APM Music)
-- {asset id, pitch}. Cues missing here (riser) stay silent.
local FALLBACK={land={9120915564,1},rattle={9120873624,1.1},unlock={16480551554,1},
 tier_common={16480570986,1},tier_rare={16480570986,1.12},tier_epic={16480570986,1.26},tier_legendary={16480570986,1.41},
 burst={9120718279,1},sparkle={9116395089,1},pop={9116394545,1.2},whoosh={9126283592,1},
 fanfare_small={1844584698,1},fanfare_big={1845411858,1},coin={9125509503,1.5}}
local veil=UI.make("TextButton",gui,{Name="PetReveal",Text="",AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(8,8,14),BackgroundTransparency=.08,Visible=false,ZIndex=60})
local CENTER=UDim2.fromScale(.5,.42)
local glow=UI.make("Frame",veil,{Name="Glow",AnchorPoint=Vector2.new(.5,.5),Position=CENTER,Size=UDim2.fromOffset(260,260),BackgroundTransparency=1,ZIndex=60})
UI.make("UICorner",glow,{CornerRadius=UDim.new(1,0)})
local rays=UI.make("Frame",veil,{Name="Rays",AnchorPoint=Vector2.new(.5,.5),Position=CENTER,Size=UDim2.fromOffset(10,10),BackgroundTransparency=1,ZIndex=60})
local rayBars={}
for i=0,5 do -- 6 bars through the centre = 12 rays
 local bar=UI.make("Frame",rays,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(26,760),Rotation=i*30,BorderSizePixel=0,BackgroundTransparency=1,ZIndex=60})
 UI.make("UIGradient",bar,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.35),NumberSequenceKeypoint.new(1,1)})})
 rayBars[#rayBars+1]=bar
end
local revealVp,revealWm,revealCam=stage(veil,{AnchorPoint=Vector2.new(.5,.5),Position=CENTER,Size=UDim2.fromOffset(400,400),BackgroundTransparency=1,ZIndex=61})
local burst=UI.make("Frame",veil,{AnchorPoint=Vector2.new(.5,.5),Position=CENTER,Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,ZIndex=62})
UI.make("UICorner",burst,{CornerRadius=UDim.new(1,0)})
local burstRing=UI.make("UIStroke",burst,{Thickness=6,Transparency=1})
local flash=UI.make("Frame",veil,{Name="Flash",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,ZIndex=70})
local tierLabel=txt(veil,"",26,{Font=Theme.Heading,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.42,-215),Size=UDim2.fromOffset(400,34),ZIndex=63})
UI.make("UIStroke",tierLabel,{Thickness=2,Color=Color3.new(0,0,0),Transparency=.3,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
local tierScale=UI.make("UIScale",tierLabel,{})
local revealTitle=txt(veil,"",34,{Font=Theme.Heading,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.42,211),Size=UDim2.fromOffset(600,42),ZIndex=64})
UI.make("UIStroke",revealTitle,{Thickness=2,Color=Color3.new(0,0,0),Transparency=.3,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
local titleScale=UI.make("UIScale",revealTitle,{})
local revealSub=txt(veil,"",16,{Font=Theme.Strong,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,.42,234),Size=UDim2.fromOffset(600,44),ZIndex=62})
local skipHint=txt(veil,"Tap to skip",13,{TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-24),Size=UDim2.fromOffset(200,18),ZIndex=62})
local revealEquip=btn(veil,"Equip",true);revealEquip.AnchorPoint=Vector2.new(1,0);revealEquip.Position=UDim2.new(.5,-6,.42,284);revealEquip.Size=UDim2.fromOffset(150,44);revealEquip.ZIndex=63
local revealDone=btn(veil,"Continue",false);revealDone.AnchorPoint=Vector2.new(0,0);revealDone.Position=UDim2.new(.5,6,.42,284);revealDone.Size=UDim2.fromOffset(150,44);revealDone.ZIndex=63
local revealing,skip,run=nil,false,0
local confetti={} -- 2D: {Frame,pos,vel,spin,life}
local sparks={} -- 3D in the viewport: {Part,vel,life,max}
local raySpin,shakeAmp=0,0
local function sfx(name,speed,volume)
 local cue=CUES[name]
 local sprite=SPRITE_ID>0 and cue
 if not sprite and not FALLBACK[name]then return nil end
 local s=Instance.new("Sound");s.PlaybackSpeed=speed or 1
 if sprite then
  s.SoundId="rbxassetid://"..SPRITE_ID;s.PlaybackRegionsEnabled=true;s.PlaybackRegion=NumberRange.new(cue[1],cue[1]+cue[2])
 else local fb=FALLBACK[name];s.SoundId="rbxassetid://"..fb[1];s.PlaybackSpeed*=fb[2]end
 s.Volume=(volume or .6)*(player:GetAttribute("RTS_SfxVolume")or .65);s.Parent=veil;s:Play()
 s.Ended:Once(function()s:Destroy()end);task.delay(5,function()if s.Parent then s:Destroy()end end)
 return s
end
local function clearFx()
 for _,c in confetti do c[1]:Destroy()end;table.clear(confetti)
 for _,s in sparks do s[1]:Destroy()end;table.clear(sparks)
 shakeAmp=0
end
local function closeReveal()
 run+=1;veil.Visible=false;revealing=nil;frame(nil,revealWm,revealCam);clearFx()
 for _,s in veil:GetChildren()do if s:IsA("Sound")then s:Destroy()end end
end
revealDone.Activated:Connect(closeReveal)
revealEquip.Activated:Connect(function()if revealing then local id=revealing;closeReveal();act("EquipPet",id)end end)
veil.Activated:Connect(function()if not skip and not revealDone.Visible then skip=true;sfx("whoosh",1.2,.4)end end)
local function setTier(color,alpha)
 glow.BackgroundColor3=color;glow.BackgroundTransparency=alpha
 for _,b in rayBars do b.BackgroundColor3=color;b.BackgroundTransparency=0 end
end
local function spray(color,n)
 for _=1,n do
  local s=math.random(6,12)
  local f=UI.make("Frame",veil,{AnchorPoint=Vector2.new(.5,.5),Position=CENTER,Size=UDim2.fromOffset(s,s),BorderSizePixel=0,ZIndex=65,
   BackgroundColor3=math.random()<.3 and Color3.fromRGB(255,240,200)or color})
  local a=math.random()*math.pi*2;local v=math.random(260,620)
  confetti[#confetti+1]={f,Vector2.zero,Vector2.new(math.cos(a)*v,math.sin(a)*v-380),math.random(-540,540),1.6}
 end
end
local function sparkle3d(origin,color,n)
 for _=1,n do
  local p=Instance.new("Part");p.Anchored=true;p.CanCollide=false;p.CastShadow=false;p.Material=Enum.Material.Neon
  local s=math.random(8,16)/100;p.Size=V3(s,s,s);p.Color=math.random()<.35 and Color3.fromRGB(255,244,210)or color
  p.CFrame=CFrame.new(origin+V3((math.random()-.5)*2,0,(math.random()-.5)*1.4));p.Parent=revealWm
  local life=.7+math.random()*.6
  sparks[#sparks+1]={p,V3((math.random()-.5)*4,5+math.random()*5,(math.random()-.5)*3),life,life}
 end
end
Run.RenderStepped:Connect(function(dt)
 if not veil.Visible then return end
 raySpin+=dt*18;rays.Rotation=raySpin
 local sx=shakeAmp>0 and(math.random()*2-1)*shakeAmp or 0;local sy=shakeAmp>0 and(math.random()*2-1)*shakeAmp or 0
 revealVp.Position=CENTER+UDim2.fromOffset(sx,sy)
 for i=#confetti,1,-1 do
  local c=confetti[i];c[5]-=dt
  if c[5]<=0 then c[1]:Destroy();table.remove(confetti,i)else
   c[3]+=Vector2.new(0,900*dt);c[2]+=c[3]*dt
   c[1].Position=CENTER+UDim2.fromOffset(c[2].X,c[2].Y);c[1].Rotation+=c[4]*dt;c[1].BackgroundTransparency=math.max(0,1-c[5]/.5)
  end
 end
 for i=#sparks,1,-1 do
  local s=sparks[i];s[3]-=dt
  if s[3]<=0 then s[1]:Destroy();table.remove(sparks,i)else
   s[2]+=V3(0,-9*dt,0);s[1].CFrame=s[1].CFrame*CFrame.Angles(dt*6,dt*4,0)+s[2]*dt;s[1].Transparency=1-s[3]/s[4]
  end
 end
end)
-- lid angle t: 0 closed, 1 open (about 110 degrees); overshoot past 1 is fine
local function setLid(chest,t)
 local hinge=chest:GetPivot()*CFrame.new(chest:GetAttribute("Hinge")or V3())
 for _,p in chest:GetChildren()do
  if p:GetAttribute("Lid")then
   local closed=p:GetAttribute("Closed");if not closed then closed=chest:GetPivot():ToObjectSpace(p.CFrame);p:SetAttribute("Closed",closed)end
   local rel=hinge:ToObjectSpace(chest:GetPivot()*closed)
   p.CFrame=hinge*CFrame.Angles(t*1.9,0,0)*rel
  end
 end
end
local function moveChest(chest,cf,lid)chest:PivotTo(cf);setLid(chest,lid or 0)end
local function aim(pos,size,zoom)local d=size*zoom;return CFrame.lookAt(pos+V3(d*.55,d*.35,-d*.8),pos)end
local function waitOr(sec,id)local t=0;while t<sec do if skip or run~=id then return end;t+=task.wait()end end
function reveal(reward)
 local pet=Pets.ById[reward.Id];if not pet then return end
 run+=1;local id=run;skip=false
 local color=rarityColor(pet.Rarity)
 local tier=table.find(Pets.Rarities,pet.Rarity)or 1
 local reduced=UI.reducedMotion()
 clearFx()
 revealing=nil;veil.Visible=true;revealTitle.Text="";revealSub.Text="";tierLabel.Text="";skipHint.Visible=not reduced
 revealEquip.Visible=false;revealDone.Visible=false;flash.BackgroundTransparency=1;burst.BackgroundTransparency=1;burstRing.Transparency=1
 glow.BackgroundTransparency=1;for _,b in rayBars do b.BackgroundTransparency=1 end
 frame(nil,revealWm,revealCam);spinners[revealWm]=nil
 local chest=chestModel(reward.Kind or"Pet");chest.Parent=revealWm
 local base=chest:GetPivot();local cf,size=chest:GetBoundingBox();local focus=cf.Position;local span=math.max(size.X,size.Y,size.Z)
 local light=chest:FindFirstChild("Glow")
 revealCam.CFrame=aim(focus,span,3.2)
 task.spawn(function()
  local riser
  repeat
   if reduced then break end
   -- 1. drop
   veil.BackgroundTransparency=1;Tween:Create(veil,TweenInfo.new(.2),{BackgroundTransparency=.08}):Play()
   sfx("whoosh",.9,.45)
   for i=0,9 do if skip or run~=id then break end;local t=i/9;moveChest(chest,base*CFrame.new(0,(1-t*t)*5,0));task.wait(.022)end
   if skip or run~=id then break end
   moveChest(chest,base);sfx("land",1,.8);shakeAmp=10
   for i=1,6 do local t=i/6;moveChest(chest,base*CFrame.new(0,math.sin(t*math.pi)*.35,0));task.wait(.02)end
   moveChest(chest,base);shakeAmp=0
   waitOr(.2,id);if skip or run~=id then break end
   riser=sfx("riser",1,.35)
   -- 2. build-up: one beat per tier
   for k=1,tier do
    if skip or run~=id then break end
    local r=Pets.Rarities[k];local c=rarityColor(r)
    setTier(c,.62-.06*k)
    tierLabel.TextColor3=c;tierLabel.Text=string.upper(r)..(k>1 and"!"or"");tierScale.Scale=1.7
    Tween:Create(tierScale,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
    glow.Size=UDim2.fromOffset(200+50*k,200+50*k)
    Tween:Create(glow,TweenInfo.new(.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(240+60*k,240+60*k)}):Play()
    sfx("tier_"..string.lower(r),1,.6);sfx("rattle",.9+.1*k,.5)
    if light then light.Color=c;light.Transparency=.1 end
    shakeAmp=2+2*k
    local n=12+2*k;local crack=.06+.03*k
    local camFrom=revealCam.CFrame;local camTo=aim(focus,span,3.2-.18*k)
    for i=1,n do if skip or run~=id then break end
     local t=i/n;local hop=math.sin(t*math.pi)*.12*k
     moveChest(chest,base*CFrame.new(0,hop,0)*CFrame.Angles(0,0,(i%2==0 and 1 or -1)*(.03+.025*k)),math.sin(t*math.pi)*crack)
     revealCam.CFrame=camFrom:Lerp(camTo,t)
     task.wait(.04-.004*k)
    end
    moveChest(chest,base);if light then light.Transparency=1 end
    if k<tier then shakeAmp=0;waitOr(.14,id)end
   end
   if skip or run~=id then break end
   -- 3. burst
   shakeAmp=0;sfx("unlock",1,.8);waitOr(.16,id);if skip or run~=id then break end
   if riser then riser:Stop()end
   sfx("burst",1,.85);sfx("sparkle",1,.55)
   shakeAmp=16
   if light then light.Color=color;light.Transparency=0 end
   local beam=Instance.new("Part");beam.Anchored=true;beam.CanCollide=false;beam.CastShadow=false;beam.Material=Enum.Material.Neon;beam.Color=color
   beam.Size=V3(2.2,.2,1.4);beam.CFrame=base*CFrame.new(0,1.8,0);beam.Transparency=.2;beam.Parent=revealWm
   for i=1,8 do local t=i/8;setLid(chest,1+.18*math.sin(t*math.pi));beam.Size=V3(2.2-.6*t,.2+7*t,1.4-.4*t);beam.CFrame=base*CFrame.new(0,1.8+3.5*t,0);task.wait(.016)end
   setLid(chest,1)
   Tween:Create(beam,TweenInfo.new(.7,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Transparency=1,Size=V3(.4,8,.3)}):Play()
   task.delay(.8,function()beam:Destroy()end)
   sparkle3d((base*CFrame.new(0,1.8,0)).Position,color,18+8*tier)
   flash.BackgroundTransparency=.1
   Tween:Create(flash,TweenInfo.new(.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency=1}):Play()
   burst.BackgroundColor3=color;burst.BackgroundTransparency=.1;burst.Size=UDim2.fromOffset(40,40);burstRing.Color=color;burstRing.Transparency=0
   Tween:Create(burst,TweenInfo.new(.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(680,680),BackgroundTransparency=1}):Play()
   Tween:Create(burstRing,TweenInfo.new(.5),{Transparency=1}):Play()
   spray(color,14+10*tier)
   if tier>=3 then task.delay(.35,function()if run==id then spray(color,16+10*(tier-2));sparkle3d((base*CFrame.new(0,1.8,0)).Position,color,16);sfx("sparkle",1.15,.45)end end)end
   task.delay(.2,function()shakeAmp=0 end)
   tierLabel.Text=""
   -- 4. the pet rises out of the light, the chest sinks away
   local model=Art.build(pet)
   if model then
    model.Parent=revealWm
    local s=model:GetScale();local _,psize=model:GetBoundingBox()
    local start=base*CFrame.new(0,1.0,0);local up=base*CFrame.new(0,2.3+psize.Y*.2,0)
    sfx("pop",1,.8)
    local camFrom=revealCam.CFrame
    for i=1,14 do if skip or run~=id then break end
     local t=i/14;local e=1-(1-t)^3
     model:ScaleTo(s*(.25+.75*e+.22*math.sin(t*math.pi)))
     model:PivotTo(start:Lerp(up,e)*CFrame.Angles(0,math.pi+e*math.pi*2,0))
     task.wait(.022)
    end
    model:ScaleTo(s)
    if not(skip or run~=id)then
     local pcf,psz=model:GetBoundingBox();local camTo=aim(pcf.Position,math.max(psz.X,psz.Y,psz.Z),2.2)
     for i=1,12 do if skip or run~=id then break end
      local t=i/12;local e=t*t*(3-2*t)
      moveChest(chest,base*CFrame.new(0,-4*e,0),1);revealCam.CFrame=camFrom:Lerp(camTo,e);task.wait(.02)
     end
    end
   end
  until true
  if run~=id then return end
  if riser then riser:Stop()end
  -- final state (also reached by skipping)
  shakeAmp=0;tierLabel.Text="";skipHint.Visible=false
  local m=chest.Parent and nil;chest:Destroy()
  for _,x in revealWm:GetChildren()do if x:IsA("Model")then m=x end end
  if skip or not m then frame(Art.build(pet),revealWm,revealCam,2.2,true)
  else local pcf,psz=m:GetBoundingBox();revealCam.CFrame=aim(pcf.Position,math.max(psz.X,psz.Y,psz.Z),2.2);spinners[revealWm]=m end
  setTier(color,reduced and 1 or .86) -- faint after the burst so the pet reads, even a gold pet on gold
  if reduced then for _,b in rayBars do b.BackgroundTransparency=1 end end
  revealTitle.TextColor3=color
  revealTitle.Text=(reward.New and"NEW!  "or"")..pet.Name
  titleScale.Scale=reduced and 1 or 2.4
  Tween:Create(titleScale,TweenInfo.new(.32,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
  sfx(tier>=3 and"fanfare_big"or"fanfare_small",1,tier>=3 and .7 or .6)
  local gold=reward.Gold or 0
  local line=string.upper(pet.Rarity).."  ·  "..pet.Perk
  revealSub.Text=line
  if gold>0 then -- count the duplicate gold up
   task.spawn(function()
    local steps=reduced and 1 or 20
    for i=1,steps do if run~=id then return end
     revealSub.Text=line.."\nYou already had it: +"..math.floor(gold*i/steps+.5).." Royal Gold"
     if i%3==0 or i==steps then sfx("coin",1+i/steps*.4,.35)end
     task.wait(.04)end
   end)
  end
  local st=profile and profile.Pets
  task.wait(.35) -- so a skip tap doesn't land on Continue
  if run~=id then return end
  revealEquip.Visible=reward.New==true and not(st and st.Equipped==pet.Id)
  revealing=pet.Id;revealDone.Visible=true
 end)
end
if Run:IsStudio()then -- Studio only: preview the reveal without spending a chest, e.g. Fire({Id="Fox_Legendary",Kind="Royal",New=true})
 local preview=Instance.new("BindableEvent");preview.Name="RTSPreviewReveal";preview.Parent=player.PlayerScripts
 preview.Event:Connect(function(reward)reveal(reward)end)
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
