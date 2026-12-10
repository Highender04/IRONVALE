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
  -- stand a little behind and to the side of the owner, on whatever ground is there
  local goal=(a.CFrame*CFrame.new(1.8,0,2.4)).Position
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

-- Pets menu -------------------------------------------------------------------------------------------------
local shop=pg:WaitForChild("RTSRewardsShop189",30);if not shop then return end
local side=shop:WaitForChild("HomeRewards",30);if not side then return end
side.Size=UDim2.fromOffset(240,580)
local gui=UI.make("ScreenGui",pg,{Name="RTSPets",ResetOnSpawn=false,DisplayOrder=47,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
UI.textFloor(gui,14)
local profile
local function rgb(t)return Color3.fromRGB(t[1],t[2],t[3])end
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
local petBtn=btn(side,"");petBtn.Position=UDim2.fromOffset(0,518);petBtn.Size=UDim2.new(1,0,0,62)
txt(petBtn,"Pets",18,{Font=Theme.Heading,Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-50,0,24)})
local petSub=txt(petBtn,"A pet with a small perk",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-50,0,18)})
local petDot=UI.make("Frame",petBtn,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-22,.5,0),Size=UDim2.fromOffset(16,16),BackgroundColor3=Color3.fromRGB(230,60,50),Visible=false})
UI.make("UICorner",petDot,{CornerRadius=UDim.new(0,8)})
local shade=UI.make("TextButton",gui,{Name="Pets",Text="",AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=.35,Visible=false,ZIndex=20})
local panel=UI.make("Frame",shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(940,600),ZIndex=21})
UI.panel(panel);UI.studs(panel,14,0,Color3.fromRGB(150,170,220))
txt(panel,"Pets",30,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(26,24),Size=UDim2.new(1,-120,0,38),ZIndex=22})
local close=btn(panel,"×");close.Size=UDim2.fromOffset(44,44);close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-18,0,22);close.ZIndex=23
close.Activated:Connect(function()shade.Visible=false end)
do local scale=UI.make("UIScale",panel,{});local function fit()local vs=gui.AbsoluteSize;if vs.X<1 then return end;scale.Scale=math.min(1,(vs.X-24)/940,(vs.Y-24)/600)end;fit();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)end
local goldLabel=txt(panel,"",18,{Font=Theme.Heading,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-80,0,32),Size=UDim2.fromOffset(260,26),ZIndex=22})
txt(panel,"One pet follows you. Each kind gives one small match perk; all perks are equally strong, and rarity only changes the look.",13,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,64),Size=UDim2.new(1,-52,0,20),ZIndex=22})
-- left column: chests, odds, settings
local left=UI.make("Frame",panel,{Position=UDim2.fromOffset(26,96),Size=UDim2.fromOffset(290,480),BackgroundColor3=C.Raised,ZIndex=22});UI.panel(left,true)
local chestLabel=txt(left,"",20,{Font=Theme.Heading,Position=UDim2.fromOffset(14,12),Size=UDim2.new(1,-28,0,26),ZIndex=23})
local busy=false
local toast
local function say(message,good)
 if toast then toast:Destroy()end
 toast=UI.make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,24),Size=UDim2.fromOffset(520,46),Text=message,TextSize=15,Font=Theme.Strong,TextWrapped=true,
  TextColor3=good and C.Ink or C.Text,BackgroundColor3=good and C.Gold or C.Panel,ZIndex=60})
 UI.make("UICorner",toast,{CornerRadius=UDim.new(0,8)})
 local t=toast;task.delay(3.5,function()if t.Parent then t:Destroy()end end)
end
local redraw
local function act(action,value)
 if busy then return end;busy=true
 task.spawn(function()
  local ok,r=pcall(function()return Action:InvokeServer(action,value)end)
  busy=false
  if ok and typeof(r)=="table"then
   if r.Profile then profile=r.Profile;task.defer(redraw)end
   if r.Message then say(r.Message,r.Ok==true)end
  else say("Connection interrupted. Please try again.")end
 end)
end
local openBtn=btn(left,"Open a chest",true,function()act("OpenPetChest")end);openBtn.Position=UDim2.fromOffset(14,46);openBtn.Size=UDim2.new(1,-28,0,44);openBtn.ZIndex=23
local buyBtn=btn(left,"Buy 1 for "..Pets.ChestGoldPrice.." Royal Gold",false,function()act("BuyPetChest")end);buyBtn.Position=UDim2.fromOffset(14,98);buyBtn.Size=UDim2.new(1,-28,0,40);buyBtn.ZIndex=23
for i,product in ipairs(Store.PetChests)do
 local b=btn(left,product.Id>0 and("R$ "..product.Price.."  ·  "..product.Name)or(product.Name.."  ·  coming soon"),false,function()
  if product.Id>0 then pcall(function()MPS:PromptProductPurchase(player,product.Id)end)end
 end)
 b.Position=UDim2.fromOffset(14,98+i*48);b.Size=UDim2.new(1,-28,0,40);b.ZIndex=23;UI.enabled(b,product.Id>0)
end
local oddsY=98+(#Store.PetChests+1)*48
txt(left,"Drop odds",15,{Font=Theme.Strong,TextColor3=C.Gold,Position=UDim2.fromOffset(14,oddsY),Size=UDim2.new(1,-28,0,20),ZIndex=23})
local lines={}
for _,r in ipairs(Pets.Rarities)do lines[#lines+1]=string.format("%s  %d%%",r,Pets.Odds[r])end
txt(left,table.concat(lines,"\n"),14,{Position=UDim2.fromOffset(14,oddsY+22),Size=UDim2.new(1,-28,0,80),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
txt(left,string.format("Every kind is equally likely (%d kinds). A pet you already own becomes Royal Gold: %d / %d / %d / %d.",#Pets.Species,Pets.DuplicateGold.Common,Pets.DuplicateGold.Rare,Pets.DuplicateGold.Epic,Pets.DuplicateGold.Legendary),
 12,{TextColor3=C.Muted,Position=UDim2.fromOffset(14,oddsY+102),Size=UDim2.new(1,-28,0,48),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
txt(left,"Free chests: every win, sometimes after a loss, and daily reward days 4 and 7.",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(14,oddsY+150),Size=UDim2.new(1,-28,0,34),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
local hideBtn=btn(left,"",false,function()act("Settings",{HideOtherPets=player:GetAttribute("RTS_HideOtherPets")~=true})end)
hideBtn.AnchorPoint=Vector2.new(0,1);hideBtn.Position=UDim2.new(0,14,1,-14);hideBtn.Size=UDim2.new(1,-28,0,38);hideBtn.ZIndex=23
-- right: every pet, grouped by kind
local grid=UI.make("ScrollingFrame",panel,{Position=UDim2.fromOffset(330,96),Size=UDim2.new(1,-356,0,480),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=22})
UI.make("UIGridLayout",grid,{CellSize=UDim2.fromOffset(140,206),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})
local function preview(card,pet,owned)
 local vp=UI.make("ViewportFrame",card,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,92),BackgroundColor3=Color3.fromRGB(70,90,140),BackgroundTransparency=.2,
  Ambient=Color3.fromRGB(170,170,185),LightColor=Color3.fromRGB(255,240,220),LightDirection=V3(-1,-1,-.6),ZIndex=23})
 UI.make("UICorner",vp,{CornerRadius=UDim.new(0,6)})
 local m=Art.build(pet);if not m then return end
 if not owned then for _,p in m:GetDescendants()do if p:IsA("BasePart")then p.Color=Color3.fromRGB(30,32,40)end;if p:IsA("ParticleEmitter")or p:IsA("Light")then p:Destroy()end end end
 local wm=UI.make("WorldModel",vp,{});m.Parent=wm
 local cf,size=m:GetBoundingBox()
 local cam=UI.make("Camera",vp,{FieldOfView=30});vp.CurrentCamera=cam
 local d=math.max(size.X,size.Y,size.Z)*2.3
 cam.CFrame=CFrame.lookAt(cf.Position+V3(d*.55,d*.35,-d*.8),cf.Position)
end
function redraw()
 local st=profile and profile.Pets;if not st then return end
 local equipped=st.Equipped and Pets.ById[st.Equipped]
 petSub.Text=st.Chests>0 and(st.Chests.." chest"..(st.Chests==1 and""or"s").." to open!")or(equipped and(equipped.Name.." · "..equipped.Perk)or"A pet with a small perk")
 petDot.Visible=st.Chests>0
 if not shade.Visible then return end
 goldLabel.Text=tostring(profile.Progression and profile.Progression.Gold or 0).." Royal Gold"
 chestLabel.Text="Pet Chests: "..st.Chests
 local ready=profile.Status=="Ready"
 UI.enabled(openBtn,ready and st.Chests>0)
 UI.enabled(buyBtn,ready and(profile.Progression and profile.Progression.Gold or 0)>=Pets.ChestGoldPrice)
 hideBtn.Text=player:GetAttribute("RTS_HideOtherPets")==true and"Other players' pets: hidden"or"Other players' pets: shown"
 for _,x in grid:GetChildren()do if x:IsA("Frame")then x:Destroy()end end
 for i,pet in ipairs(Pets.Pets)do
  local owned=st.Owned[pet.Id]==true;local on=st.Equipped==pet.Id
  local color=rgb(Cos.RarityColor[pet.Rarity]or{177,189,201})
  local card=UI.make("Frame",grid,{LayoutOrder=i,BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
  UI.stroke(card,color,on and 0 or .4).Thickness=on and 3 or 2
  preview(card,pet,owned)
  txt(card,owned and pet.Name or"???",14,{Font=Theme.Heading,Position=UDim2.fromOffset(8,102),Size=UDim2.new(1,-16,0,18),ZIndex=23})
  txt(card,string.upper(pet.Rarity),10,{Font=Theme.Strong,TextColor3=color,Position=UDim2.fromOffset(8,120),Size=UDim2.new(1,-16,0,14),ZIndex=23})
  txt(card,pet.Perk,11,{TextColor3=C.Muted,Position=UDim2.fromOffset(8,134),Size=UDim2.new(1,-16,0,28),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
  local b
  if on then b=btn(card,"Put away",false,function()act("EquipPet","")end)
  elseif owned then b=btn(card,"Equip",true,function()act("EquipPet",pet.Id)end)
  else b=btn(card,"Not found yet");UI.enabled(b,false)end
  b.Position=UDim2.new(0,8,1,-38);b.Size=UDim2.new(1,-16,0,32);b.ZIndex=24;b.TextSize=13
 end
end
petBtn.Activated:Connect(function()if profile and profile.Pets then shade.Visible=true;redraw()end end)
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
  if shade.Visible and(player:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"then shade.Visible=false end
  task.wait(.5)
 end
end)
