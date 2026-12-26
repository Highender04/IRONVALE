-- Pass 189 (client): Daily Rewards calendar + Skin Shop on the Home screen. Server owns gold, rewards and ownership.
local Players=game:GetService("Players")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local Assets=require(RTS:WaitForChild("RTSAssets213")) -- pass 213: skin models arrive on demand; redraw when they land
local UI=require(RTS:WaitForChild("IronvaleUI"))
local Theme=require(RTS:WaitForChild("RTSInterfaceTheme90"))
local Cos=require(RTS:WaitForChild("RTSCosmetics189"))
local View=require(RTS:WaitForChild("RTSSkinView189"))
local Season=require(RTS:WaitForChild("RTSSeason189"))
local Events=RTS:WaitForChild("Events")
local GetProfile=Events:WaitForChild("GetProfile")
local Action=Events:WaitForChild("ProfileAction")
local Changed=Events:WaitForChild("ProfileChanged")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local C=UI.C
local old=pg:FindFirstChild("RTSRewardsShop189");if old then old:Destroy()end
local gui=UI.make("ScreenGui",pg,{Name="RTSRewardsShop189",ResetOnSpawn=false,DisplayOrder=46,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
UI.textFloor(gui,14) -- visual audit fix 9: the 11-12 px reward and shop captions
local profile
local redraw
local function cos()return profile and profile.Cosmetics end
local function rgb(t)return Color3.fromRGB(t[1],t[2],t[3])end
local function corner(x,r)UI.make("UICorner",x,{CornerRadius=UDim.new(0,r or 8)})end
local function txt(parent,t,size,props)
 local p={Text=t,TextSize=size,Font=Theme.Body,TextColor3=C.Text,BackgroundTransparency=1,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left}
 for k,v in pairs(props or{})do p[k]=v end
 return UI.make("TextLabel",parent,p)
end
local function btn(parent,t,primary,fn)
 local b=UI.make("TextButton",parent,{Text=t,TextSize=15,Font=Theme.Strong,AutoButtonColor=false})
 UI.button(b,primary)
 if primary then b.BackgroundColor3=C.Gold;b.TextColor3=C.Ink end
 if fn then b.Activated:Connect(fn)end
 return b
end
local toast
local function say(message,good)
 if toast then toast:Destroy()end
 toast=UI.make("TextLabel",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,24),Size=UDim2.fromOffset(520,46),Text=message,TextSize=15,Font=Theme.Strong,TextWrapped=true,
  TextColor3=good and C.Ink or C.Text,BackgroundColor3=good and C.Gold or C.Panel,ZIndex=60})
 corner(toast,8);UI.stroke(toast,C.Edge,.1)
 local t=toast;task.delay(3.5,function()if t.Parent then t:Destroy()end end)
end
local busy=false
local function act(action,value,after)
 if busy then return end;busy=true
 task.spawn(function()
  local ok,r=pcall(function()return Action:InvokeServer(action,value)end)
  busy=false
  if ok and typeof(r)=="table"then
   if r.Profile then profile=r.Profile;task.defer(redraw)end
   say(r.Message or(r.Ok and"Done."or"Something went wrong."),r.Ok==true)
   local claim=action:find("^Claim")
   if r.Ok and(claim or action:find("^Buy")or action:find("^Unlock"))then require(game:GetService("ReplicatedStorage").RTS.RTSAudio).new():play(claim and"Claim"or"Buy")end
   if after then after(r)end
  else say("Connection interrupted. Please try again.")end
 end)
end
local side=UI.make("Frame",gui,{Name="HomeRewards",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-28,.5,10),Size=UDim2.fromOffset(240,506),BackgroundTransparency=1})
local sideScale=UI.make("UIScale",side,{})
local function phoneHome()local vs=gui.AbsoluteSize;return require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch() and vs.Y<440 end
local function fitSide()local vs=gui.AbsoluteSize;if vs.X<1 then return end;sideScale.Scale=phoneHome()and 1 or math.clamp(math.min(vs.X/1500,vs.Y/860),.62,1.45)end -- grows on big screens like the Home menu
fitSide();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSide)
local dailyBtn=btn(side,"",true);dailyBtn.Size=UDim2.new(1,0,0,62)
local dailyTitle=txt(dailyBtn,"Daily Reward",18,{Font=Theme.Heading,TextColor3=C.Ink,Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-50,0,24)})
local dailySub=txt(dailyBtn,"",12,{Font=Theme.Strong,TextColor3=Color3.fromRGB(70,52,20),Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-50,0,18)})
local dot=UI.make("Frame",dailyBtn,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-22,.5,0),Size=UDim2.fromOffset(16,16),BackgroundColor3=Color3.fromRGB(230,60,50)});corner(dot,8);UI.stroke(dot,C.Edge,.1)
local shopBtn=btn(side,"");shopBtn.Position=UDim2.fromOffset(0,74);shopBtn.Size=UDim2.new(1,0,0,62)
txt(shopBtn,"Skin Shop",18,{Font=Theme.Heading,Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-20,0,24)})
local seasonBtn=btn(side,"");seasonBtn.Position=UDim2.fromOffset(0,148);seasonBtn.Size=UDim2.new(1,0,0,62)
txt(seasonBtn,"Season Pass",18,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-50,0,24)})
local seasonSub=txt(seasonBtn,"",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-50,0,18)})
local seasonDot=UI.make("Frame",seasonBtn,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-22,.5,0),Size=UDim2.fromOffset(16,16),BackgroundColor3=Color3.fromRGB(230,60,50),Visible=false});corner(seasonDot,8);UI.stroke(seasonDot,C.Edge,.1)
local shopSub=txt(shopBtn,"Troop & building skins",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-20,0,18)})
local function modal(name,w,h,title)
 local shade=UI.make("TextButton",gui,{Name=name,Text="",AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=.35,Visible=false,ZIndex=20})
 local panel=UI.make("Frame",shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(w,h),ZIndex=21})
 UI.panel(panel)
 UI.studs(panel,14,0,Color3.fromRGB(150,170,220))
 txt(panel,title,30,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(26,24),Size=UDim2.new(1,-120,0,38),ZIndex=22})
 local close=btn(panel,"×");close.Size=UDim2.fromOffset(44,44);close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-18,0,22);close.ZIndex=23
 close.Activated:Connect(function()shade.Visible=false end)
 UI.modal(shade,panel)
 local scale=UI.make("UIScale",panel,{})
 local function fit()local vs=gui.AbsoluteSize;if vs.X<1 then return end;scale.Scale=UI.popupScale(vs,w,h)end
 fit();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
 return shade,panel
end
local dShade,dPanel=modal("DailyRewards",760,420,"Daily Rewards")
local dInfo=txt(dPanel,"",14,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,64),Size=UDim2.new(1,-52,0,22),ZIndex=22})
local row=UI.make("Frame",dPanel,{BackgroundTransparency=1,Position=UDim2.fromOffset(26,100),Size=UDim2.new(1,-52,0,200),ZIndex=22})
UI.make("UIListLayout",row,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,10),HorizontalAlignment=Enum.HorizontalAlignment.Center})
local tiles={}
for i,r in ipairs(Cos.Daily)do
 local t=UI.make("Frame",row,{Size=UDim2.new(1/7,-9,1,0),BackgroundColor3=C.Raised,ZIndex=22,LayoutOrder=i});UI.panel(t,true)
 txt(t,"Day "..i,15,{Font=Theme.Heading,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,10),Size=UDim2.new(1,0,0,22),ZIndex=23})
 local coin=UI.icon(t,i==7 and"Economy"or"Gold",54);coin.AnchorPoint=Vector2.new(.5,0);coin.Position=UDim2.new(.5,0,0,40);coin.ZIndex=23
 txt(t,"+"..r.Gold,18,{Font=Theme.Heading,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,102),Size=UDim2.new(1,0,0,24),ZIndex=23})
 txt(t,r.Skin and(Cos.ById[r.Skin].Name.." skin")or r.PetChest and"Gold + Pet Chest"or"Royal Gold",11,{TextColor3=r.Skin and rgb(Cos.RarityColor.Rare)or C.Muted,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,128),Size=UDim2.new(1,-8,0,30),ZIndex=23})
 local mark=txt(t,"✓",30,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Green,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.new(0,0,1,-40),Size=UDim2.new(1,0,0,34),ZIndex=23,Visible=false})
 tiles[i]={Frame=t,Mark=mark}
end
local claim=btn(dPanel,"Claim",true,function()act("ClaimDaily",nil,function(r)if r.Ok then task.delay(.8,function()dShade.Visible=false end)end end)end)
claim.AnchorPoint=Vector2.new(.5,1);claim.Position=UDim2.new(.5,0,1,-26);claim.Size=UDim2.fromOffset(260,54);claim.ZIndex=23;claim.TextSize=18
local function resetIn()return 86400-(workspace:GetServerTimeNow()%86400)end
local function fmt(s)s=math.max(0,math.floor(s));return string.format("%dh %02dm",s//3600,(s%3600)//60)end
local function drawDaily()
 local c=cos();if not c then return end
 local d=c.Daily
 for i,t in ipairs(tiles)do
  local done=(d.Available and i<d.Slot)or(not d.Available and i<=d.Slot)
  if d.Broken and d.Available then done=false end
  local current=d.Available and i==d.Slot
  t.Mark.Visible=done
  t.Frame.BackgroundColor3=current and C.Selected or C.Raised
  UI.stroke(t.Frame,current and C.Gold or C.Edge,current and 0 or .12).Thickness=current and 3 or 2
  -- today's tile is gold: dark text on it (gold-on-gold was unreadable)
  for _,l in t.Frame:GetChildren()do if l:IsA("TextLabel")and l~=t.Mark then
   if l:GetAttribute("BaseColor")==nil then l:SetAttribute("BaseColor",l.TextColor3)end
   l.TextColor3=current and C.Ink or l:GetAttribute("BaseColor")
  end end
 end
 dInfo.Text=d.Available and((d.Broken and"Your streak reset: log in every day to reach the Day 7 bonus. "or("Streak: "..d.Streak.." day"..(d.Streak==1 and""or"s")..". "))..("Today's reward is ready!"))
  or("Claimed today. Next reward in "..fmt(resetIn())..". Streak: "..d.Streak.." days.")
 claim.Text=d.Available and("Claim Day "..d.Slot)or("Come back in "..fmt(resetIn()))
 UI.enabled(claim,d.Available and profile.Status=="Ready")
 if d.Available and profile.Status~="Ready"then claim.Text="Waiting for your profile…"end
end
local sShade,sPanel=modal("SkinShop",920,580,"Skin Shop")
local goldLabel=txt(sPanel,"",18,{Font=Theme.Heading,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-112,0,32),Size=UDim2.fromOffset(260,26),ZIndex=22})
do local coin=UI.icon(sPanel,"Gold",34);coin.AnchorPoint=Vector2.new(1,0);coin.Position=UDim2.new(1,-74,0,28);coin.ZIndex=22 end
local tab="Units"
local tabs={}
local tabList={{"Locker","My Locker"},{"Units","Troop Skins"},{"Buildings","Building Skins"},{"Bundles","Bundles"},{"Crest","Crests"},{"Customize","Customize"}}
do local live=false;for _,b in require(RTS:WaitForChild("RTSStore190")).Bundles do live=live or b.Id>0 end;if not live then table.remove(tabList,4)end end -- no bundle on sale: no Bundles tab
for i,t in ipairs(tabList)do
 local b=btn(sPanel,t[2]);b.Position=UDim2.fromOffset(26+(i-1)*118,72);b.Size=UDim2.fromOffset(112,40);b.ZIndex=22
 tabs[t[1]]=b
end
txt(sPanel,"Skins are cosmetic: your team colour always stays. Equip a set, then mix models per troop and building in Customize.",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(740,74),Size=UDim2.new(1,-766,0,36),ZIndex=22})
local grid=UI.make("ScrollingFrame",sPanel,{Position=UDim2.fromOffset(26,124),Size=UDim2.new(1,-52,1,-150),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=22})
UI.make("UIGridLayout",grid,{CellSize=UDim2.fromOffset(276,300),CellPadding=UDim2.fromOffset(14,14),SortOrder=Enum.SortOrder.LayoutOrder})
local sTitle;for _,x in sPanel:GetChildren()do if x:IsA("TextLabel")and x.Text=="Skin Shop"then sTitle=x end end
local lockerCount=txt(sPanel,"",13,{Font=Theme.Strong,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-26,1,-6),Size=UDim2.fromOffset(300,18),ZIndex=22,Visible=false})
local previewKinds={Units={"Unit_Knight_1","Unit_Swordsman_1"},Buildings={"Building_Barracks_1","Building_House_1","Building_Watchtower_1"}}
local function previewSource(target)
 if target=="Buildings"then
  -- building templates only receive their art on the battlefield; the lobby shows real stud buildings
  local lobby=workspace:FindFirstChild("RTSLobby")
  if lobby then for _,n in ipairs({"Stud_Market","Stud_Cottage","Stud_Chapel","Stud_Armory"})do local m=lobby:FindFirstChild(n,true);if m then return m end end end
 end
 local v=RTS:FindFirstChild("Visuals");if not v then return end
 for _,k in ipairs(previewKinds[target]or previewKinds.Units)do local m=v:FindFirstChild(k);if m then return m end end
end
-- pass 190: portrait crests
local Titles=require(RTS:WaitForChild("RTSEarnedTitles"))
local headshot=""
task.spawn(function()local ok,url=pcall(function()return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)end);if ok then headshot=url end end)
local function crestArt(parent,crest,size)
 local z=parent.ZIndex+1
 local f=UI.make("Frame",parent,{Name="Crest190",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(size,size),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=z})
 corner(f,math.floor(size*.24))
 UI.make("UIGradient",f,{Rotation=45,Color=ColorSequence.new(rgb(crest.Rim),rgb(crest.Rim2))})
 UI.make("UIStroke",f,{Color=Color3.fromRGB(12,10,8),Thickness=2,Transparency=.2})
 local inner=UI.make("ImageLabel",f,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.76,.76),BackgroundColor3=Color3.fromRGB(34,30,26),BorderSizePixel=0,Image=headshot,ZIndex=z+1})
 corner(inner,math.floor(size*.18))
 local gem=UI.make("Frame",f,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,1,-math.floor(size*.04)),Size=UDim2.fromOffset(math.floor(size*.2),math.floor(size*.2)),Rotation=45,BackgroundColor3=rgb(crest.Gem),BorderSizePixel=0,ZIndex=z+2})
 UI.make("UIStroke",gem,{Color=rgb(crest.Rim2),Thickness=2})
 UI.make("UIGradient",gem,{Rotation=90,Transparency=NumberSequence.new(0),Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(170,170,170))})
 return f
end
-- units face -Z (their LookVector); the preview camera sits at -Z, so a small turn shows the front three-quarter view
local UNIT_YAW=20
local function preview(card,skin)
 if skin.Target=="Crest"then
  local bg=UI.make("Frame",card,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,0,140),BackgroundColor3=rgb(skin.Accent or{60,52,42}),BorderSizePixel=0,ZIndex=23});corner(bg,6)
  crestArt(bg,skin.Crest,104)
  return
 end
 local vp=UI.make("ViewportFrame",card,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,0,140),BackgroundColor3=Color3.fromRGB(70,90,140),BackgroundTransparency=.2,Ambient=Color3.fromRGB(170,170,185),LightColor=Color3.fromRGB(255,240,220),LightDirection=Vector3.new(-1,-1,-.6),ZIndex=23})
 corner(vp,6)
 if skin.Accent then vp.BackgroundColor3=rgb(skin.Accent);vp.BackgroundTransparency=0 end
 local preset=skin.Particle and View.Presets[skin.Particle]
 if preset or skin.ClothMaterial=="Neon"then
  local col=preset and preset.Color.Keypoints[1].Value or Color3.fromRGB(150,200,255)
  local rng=Random.new(#skin.Id*7)
  for i=1,9 do
   local sz=rng:NextInteger(10,22)
   UI.make("ImageLabel",vp,{Image="rbxasset://textures/particles/sparkles_main.dds",ImageColor3=col,BackgroundTransparency=1,
    Size=UDim2.fromOffset(sz,sz),Position=UDim2.new(rng:NextNumber(.05,.9),0,rng:NextNumber(.05,.85),0),ImageTransparency=.15,ZIndex=25})
  end
 end
 local wm=UI.make("WorldModel",vp,{})
 local m
 if skin.Models and skin.Target=="Buildings"then -- pass 190: building sets preview straight from the skin library
  m=Instance.new("Model");m.Parent=wm
  local x=0
  for _,kind in ipairs({"House","Barracks","Castle","Watchtower","Farm"})do
   local s=skin.Models[kind]and Assets.find("StudSkins190","StudVoxel_"..skin.Models[kind])
   if s then
    local c=s:Clone();local _,sz=c:GetBoundingBox()
    local k=kind=="Castle"and 1 or(kind=="Watchtower"and .55 or .7)
    c:ScaleTo(c:GetScale()*k);_,sz=c:GetBoundingBox()
    c:PivotTo(CFrame.new(x+sz.X/2,sz.Y/2,kind=="Castle"and 8 or 0)*CFrame.Angles(0,math.rad(200),0))
    for _,p in c:GetDescendants()do if p:IsA("BasePart")and p.Name:find("TeamCloth",1,true)then p.Color=Color3.fromRGB(56,88,123)end end
    c.Parent=m;x+=sz.X+4
   end
  end
 elseif skin.Models then -- pass 190: model skins preview the whole warband side by side
  m=Instance.new("Model");m.Parent=wm
  local v=RTS:FindFirstChild("Visuals")
  for i,kind in ipairs({"Builder","Bowman","Swordsman","Spearman"})do
   local t=v and v:FindFirstChild("Unit_"..kind.."_1")
   if t and skin.Models[kind]then
    local u=t:Clone()
    for _,d in u:GetDescendants()do if d:IsA("LuaSourceContainer")or d:IsA("Humanoid")or d:IsA("BillboardGui")or d:IsA("ParticleEmitter")then d:Destroy()end end
    u:SetAttribute("RTS_UnitType",kind);u.Parent=m
    u:PivotTo(CFrame.new((i-2.5)*3.4,0,(i%2)*1.2)*CFrame.Angles(0,math.rad(UNIT_YAW),0))
    View.apply(u,skin.Id,false)
   end
  end
 else
  local src=previewSource(skin.Target);if not src then return end
  m=src:Clone()
  for _,d in m:GetDescendants()do if d:IsA("LuaSourceContainer")or d:IsA("Humanoid")or d:IsA("BillboardGui")or d:IsA("ParticleEmitter")then d:Destroy()end end
  m.Parent=wm
  m:PivotTo(CFrame.Angles(0,math.rad(skin.Target=="Buildings"and 200 or UNIT_YAW),0))
  View.apply(m,skin.Id,false)
 end
 local cf,size=m:GetBoundingBox()
 local cam=UI.make("Camera",vp,{FieldOfView=30});vp.CurrentCamera=cam
 local dist=math.max(size.X,size.Y,size.Z)*1.45
 cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(dist*.55,dist*.35,-dist*.8),cf.Position)
end
local drawCustomize
local locker
local function drawShop()
 local c=cos();if not c then return end
 goldLabel.Text=tostring(profile.Progression and profile.Progression.Gold or player:GetAttribute("RTS_RoyalGold")or 0).." Royal Gold"
 for id,b in pairs(tabs)do UI.selected(b,id==tab)end
 local customizing=tab=="Customize"
 grid.Visible=not customizing;locker.Visible=customizing
 if customizing then lockerCount.Visible=false;if sTitle then sTitle.Text="Skin Shop"end;for _,x in grid:GetChildren()do if x:IsA("Frame")then x:Destroy()end end;drawCustomize();return end
 for _,x in grid:GetChildren()do if x:IsA("Frame")or x:IsA("TextLabel")then x:Destroy()end end
 -- My Locker: every owned skin across all categories, grouped, with Equip on each card
 if tab=="Bundles"then -- Robux skin bundles (developer products, granted by RTSMonetization190)
  lockerCount.Visible=false;if sTitle then sTitle.Text="Skin Bundles"end
  for i,bundle in ipairs(require(RTS.RTSStore190).Bundles)do
   local card=UI.make("Frame",grid,{LayoutOrder=i,BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
   UI.stroke(card,C.Edge,.12).Thickness=2
   local first=Cos.ById[bundle.Skins[1]];if first then preview(card,first)end
   txt(card,bundle.Name,19,{Font=Theme.Heading,Position=UDim2.fromOffset(12,154),Size=UDim2.new(1,-24,0,24),ZIndex=23})
   local names={};local all=true
   for _,id in bundle.Skins do local s=Cos.ById[id];names[#names+1]=s and s.Name or id;all=all and c.Owned[id]==true end
   txt(card,"BUNDLE  ·  "..string.upper(table.concat(names," + ")),11,{Font=Theme.Strong,TextColor3=rgb(Cos.RarityColor.Legendary),Position=UDim2.fromOffset(12,178),Size=UDim2.new(1,-24,0,16),ZIndex=23})
   txt(card,bundle.Blurb,12,{TextColor3=C.Muted,Position=UDim2.fromOffset(12,196),Size=UDim2.new(1,-24,0,40),TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true,ZIndex=23})
   local b
   if all then b=btn(card,"✓ Owned · equip in Troop / Building Skins");UI.enabled(b,false)
   elseif bundle.Id<=0 then b=btn(card,"Coming soon");UI.enabled(b,false)
   else b=btn(card,"R$ "..bundle.Price,true,function()pcall(function()game:GetService("MarketplaceService"):PromptProductPurchase(player,bundle.Id)end)end)end
   b.Position=UDim2.new(0,12,1,-54);b.Size=UDim2.new(1,-24,0,42);b.ZIndex=24
  end
  return
 end
 local inLocker=tab=="Locker" -- ("locker" is the Customize list)
 local groupOrder={Units=1,Buildings=2,Crest=3,Effect=4}
 local groupName={Units="Troops",Buildings="Buildings",Crest="Crests",Effect="Effects"}
 local function own(skin)return c.Owned[skin.Id]or skin.Default end
 if inLocker then
  local total,mine=0,0
  for _,skin in ipairs(Cos.Skins)do total+=1;if own(skin)then mine+=1 end end
  lockerCount.Text=string.format("You own %d of %d skins",mine,total)
 end
 lockerCount.Visible=inLocker
 if sTitle then sTitle.Text=inLocker and"Skin Locker"or"Skin Shop"end
 local order=0
 for _,skin in ipairs(Cos.Skins)do if(inLocker and own(skin))or(skin.Target==tab and(not skin.Retired or own(skin)))then
  order+=1
  local owned=c.Owned[skin.Id]or(inLocker and skin.Default);local equipped=c.Equipped[skin.Target]==skin.Id
  local card=UI.make("Frame",grid,{LayoutOrder=inLocker and(groupOrder[skin.Target]or 9)*1000+order or order,BackgroundColor3=C.Raised,ZIndex=22});UI.panel(card,true)
  UI.stroke(card,equipped and C.Gold or C.Edge,equipped and 0 or .12).Thickness=equipped and 3 or 2
  preview(card,skin)
  txt(card,skin.Name,19,{Font=Theme.Heading,Position=UDim2.fromOffset(12,154),Size=UDim2.new(1,-24,0,24),ZIndex=23})
  txt(card,string.upper(skin.Rarity)..(inLocker and("  ·  "..string.upper(groupName[skin.Target]or skin.Target))or""),11,{Font=Theme.Strong,TextColor3=rgb(Cos.RarityColor[skin.Rarity]),Position=UDim2.fromOffset(12,178),Size=UDim2.new(1,-24,0,16),ZIndex=23})
  txt(card,skin.Blurb,12,{TextColor3=C.Muted,Position=UDim2.fromOffset(12,196),Size=UDim2.new(1,-24,0,40),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
  local label,primary,fn
  if equipped then label="Equipped"
  elseif owned then label="Equip";fn=function()act("EquipSkin",skin.Id,function()drawShop()end)end
  elseif skin.Story then label="Story reward  ·  win every chapter"
  elseif skin.Chest then label="War Chest prize"
  elseif skin.Season then label="Season Pass  ·  Tier "..(skin.SeasonTier or"?")
  elseif skin.Event then label="Event reward  ·  Siege Night"
  elseif skin.Robux then -- pass 213: sold as a game pass (RTSStore190)
   local pass=require(RTS:WaitForChild("RTSStore190")).PassByKey[skin.Robux]
   label=pass and pass.Id>0 and("R$ "..pass.Price.."  ·  "..pass.Name)or skin.RobuxLabel or"Coming soon";primary=true
   if pass and pass.Id>0 then fn=function()pcall(function()game:GetService("MarketplaceService"):PromptGamePassPurchase(player,pass.Id)end)end end
  else
   label=skin.Daily and(skin.Price.." G  ·  or Day 7 reward")or(skin.Price.." Royal Gold");primary=true
   fn=function()act("BuySkin",skin.Id,function()drawShop()end)end
  end
  local b=btn(card,label,primary,fn);b.Position=UDim2.new(0,12,1,-54);b.Size=UDim2.new(1,-24,0,42);b.ZIndex=24
  if equipped then UI.enabled(b,false,"Equipped")
  elseif not owned and(skin.Season or skin.Story or skin.Event)then UI.enabled(b,false)
  elseif not owned and skin.Robux then UI.enabled(b,fn~=nil)
  elseif not owned then UI.enabled(b,(profile.Progression and profile.Progression.Gold or 0)>=skin.Price and profile.Status=="Ready")end
 end end
end
-- Skin selector (Customize tab): one row per unit/building type, one card per skin that re-models it.
locker=UI.make("ScrollingFrame",sPanel,{Name="Customize",Position=UDim2.fromOffset(26,124),Size=UDim2.new(1,-52,1,-150),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=22,Visible=false})
UI.make("UIListLayout",locker,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
-- one model of one type wearing one skin, for a small viewport card
local function typePreview(vp,target,kind,skin)
 local wm=UI.make("WorldModel",vp,{})
 local m
 if target=="Buildings"then
  local name=skin.Models and skin.Models[kind]
  local src=name and Assets.find("StudSkins190","StudVoxel_"..name)
  if not src then -- standard look: the battlefield's building blueprint
   local v=RTS:FindFirstChild("Visuals");src=v and v:FindFirstChild("Building_"..kind.."_1")
  end
  if not src then return false end
  m=src:Clone();m.Parent=wm
  for _,d in m:GetDescendants()do
   if d:IsA("LuaSourceContainer")or d:IsA("BillboardGui")or d:IsA("ParticleEmitter")then d:Destroy()
   elseif d:IsA("BasePart")and d.Name:find("TeamCloth",1,true)then d.Color=Color3.fromRGB(56,88,123)end
  end
  m:PivotTo(CFrame.Angles(0,math.rad(200),0))
 else
  local v=RTS:FindFirstChild("Visuals");local t=v and v:FindFirstChild("Unit_"..kind.."_1")
  if not t then return false end
  m=t:Clone()
  for _,d in m:GetDescendants()do if d:IsA("LuaSourceContainer")or d:IsA("Humanoid")or d:IsA("BillboardGui")or d:IsA("ParticleEmitter")then d:Destroy()end end
  m:SetAttribute("RTS_UnitType",kind);m.Parent=wm
  m:PivotTo(CFrame.Angles(0,math.rad(UNIT_YAW),0))
  if not skin.Default then View.apply(m,skin.Id,false)end
 end
 local cf,size=m:GetBoundingBox()
 local cam=UI.make("Camera",vp,{FieldOfView=30});vp.CurrentCamera=cam
 local dist=math.max(size.X,size.Y,size.Z)*1.5
 cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(dist*.55,dist*.3,-dist*.8),cf.Position)
 return true
end
drawCustomize=function()
 local c=cos();if not c then return end
 for _,x in locker:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
 local order=0
 local function add(x)order+=1;x.LayoutOrder=order;return x end
 add(txt(locker,"Pick a look for each troop and building. Equipping a set from the other tabs resets these picks to that set.",12,{TextColor3=C.Muted,Size=UDim2.new(1,-10,0,18),ZIndex=23}))
 for _,target in ipairs({"Units","Buildings"})do
  add(txt(locker,target=="Units"and"TROOPS"or"BUILDINGS",13,{Font=Theme.Strong,TextColor3=C.Gold,Size=UDim2.new(1,-10,0,20),ZIndex=23}))
  for _,kind in ipairs(Cos.Kinds[target])do
   -- the skin this type wears now: its own pick, else the equipped set when that set covers it
   local current=c.PerType and c.PerType[target..":"..kind]
   if not current then local set=c.Equipped[target];current=Cos.covers(Cos.ById[set],kind)and set or Cos.Defaults[target]end
   local rowF=add(UI.make("Frame",locker,{Size=UDim2.new(1,-10,0,168),BackgroundColor3=C.Raised,ZIndex=23}));UI.panel(rowF,true)
   txt(rowF,kind,20,{Font=Theme.Heading,Position=UDim2.fromOffset(14,10),Size=UDim2.fromOffset(150,26),ZIndex=24})
   txt(rowF,"Wearing: "..(Cos.ById[current]and(Cos.ById[current].Default and"Standard"or Cos.ById[current].Name)or"Standard"),12,{TextColor3=C.Muted,Position=UDim2.fromOffset(14,38),Size=UDim2.fromOffset(150,40),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=24})
   local strip=UI.make("ScrollingFrame",rowF,{Position=UDim2.fromOffset(170,8),Size=UDim2.new(1,-180,1,-16),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.X,AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.new(),ZIndex=24})
   UI.make("UIListLayout",strip,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
   local n=0
   for _,skin in ipairs(Cos.Skins)do if skin.Target==target and Cos.covers(skin,kind)and(not skin.Retired or c.Owned[skin.Id])then
    n+=1
    local owned=c.Owned[skin.Id];local on=current==skin.Id
    local card=UI.make("TextButton",strip,{LayoutOrder=n,Text="",AutoButtonColor=false,Size=UDim2.fromOffset(132,148),BackgroundColor3=on and C.Selected or C.Panel,ZIndex=25});corner(card,8)
    UI.stroke(card,on and C.Gold or C.Edge,on and 0 or .12).Thickness=on and 3 or 2
    local vp=UI.make("ViewportFrame",card,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,96),BackgroundColor3=rgb(skin.Accent or{70,90,140}),Ambient=Color3.fromRGB(170,170,185),LightColor=Color3.fromRGB(255,240,220),LightDirection=Vector3.new(-1,-1,-.6),ZIndex=26});corner(vp,6)
    pcall(typePreview,vp,target,kind,skin)
    if not owned then vp.ImageTransparency=.5 end
    txt(card,skin.Default and"Standard"or skin.Name,12,{Font=Theme.Strong,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,104),Size=UDim2.new(1,-8,0,18),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=26})
    local status=on and"Selected"or owned and"Select"or skin.Story and"Story reward"or skin.Chest and"War Chest prize"or skin.Season and("Season tier "..(skin.SeasonTier or"?"))or skin.Event and"Event reward"or skin.Robux and"Robux pack"or(skin.Price.." G · in shop")
    txt(card,status,11,{TextColor3=on and C.Gold or owned and C.Text or C.Muted,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,124),Size=UDim2.new(1,-8,0,18),ZIndex=26})
    card.Activated:Connect(function()
     if on then return end
     if owned then act("EquipSkinType",{Target=target,Kind=kind,Id=skin.Id})
     elseif skin.Story then say(skin.Name.." is the story reward. Win every chapter of The Ironvale Chronicle to unlock it.")
     elseif not skin.Season then tab=target;drawShop() -- jump to the shop tab that sells it
     elseif skin.Chest then say(skin.Name.." is a War Chest prize. Open War Chests in the Season Pass for a chance at it.")
     else say(skin.Name.." is a Season Pass reward (tier "..(skin.SeasonTier or"?")..").")end
    end)
   end end
  end
 end
end
for id,b in pairs(tabs)do b.Activated:Connect(function()tab=id;drawShop()end)end
local pShade,pPanel=modal("SeasonPass",1000,500,"Season Pass")
local pName=txt(pPanel,Season.Current.Name,16,{Font=Theme.Strong,TextColor3=C.Text,Position=UDim2.fromOffset(26,66),Size=UDim2.new(1,-300,0,22),ZIndex=22})
local pEnds=txt(pPanel,"",13,{TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-80,0,34),Size=UDim2.fromOffset(300,20),ZIndex=22})
local pBoost=txt(pPanel,"",13,{Font=Theme.Strong,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-80,0,56),Size=UDim2.fromOffset(300,18),ZIndex=22})
local pTier=txt(pPanel,"",26,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(26,96),Size=UDim2.fromOffset(200,30),ZIndex=22})
local barBack=UI.make("Frame",pPanel,{Position=UDim2.fromOffset(200,104),Size=UDim2.new(1,-470,0,18),BackgroundColor3=C.Ink,ZIndex=22});corner(barBack,9);UI.stroke(barBack,C.Edge,.1)
local barFill=UI.make("Frame",barBack,{Size=UDim2.fromScale(0,1),BackgroundColor3=C.Gold,ZIndex=23});corner(barFill,9)
local barText=txt(barBack,"",12,{Font=Theme.Strong,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=24,TextStrokeTransparency=.4})
local claimAll=btn(pPanel,"Claim all",true,function()act("ClaimSeason",nil)end)
claimAll.AnchorPoint=Vector2.new(1,0);claimAll.Position=UDim2.new(1,-26,0,94);claimAll.Size=UDim2.fromOffset(230,42);claimAll.ZIndex=23
txt(pPanel,"Earn Season XP by finishing matches (3+ minutes): win "..Season.XP.SoloWin.." / lose "..Season.XP.SoloLoss.." vs AI, win "..Season.XP.MultiWin.." / lose "..Season.XP.MultiLoss.." online, +"..Season.XP.Daily.." for your daily reward. Free for everyone.",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,140),Size=UDim2.new(1,-52,0,20),ZIndex=22})
local track=UI.make("ScrollingFrame",pPanel,{Position=UDim2.fromOffset(26,172),Size=UDim2.new(1,-52,1,-196),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=8,ScrollingDirection=Enum.ScrollingDirection.X,AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.new(),ZIndex=22})
UI.make("UIListLayout",track,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
local function drawSeason()
 local st=profile and profile.Season;if not st then return end
 pTier.Text="Tier "..st.Tier.." / "..st.Tiers
 pBoost.Text=(st.Boost or 0)>0 and("2× Season XP: next "..st.Boost.." match"..(st.Boost==1 and""or"es"))or""
 local into=st.Tier>=st.Tiers and st.XPPerTier or(st.XP-st.Tier*st.XPPerTier)
 barFill.Size=UDim2.fromScale(math.clamp(into/st.XPPerTier,0,1),1)
 barText.Text=st.Tier>=st.Tiers and"Season complete!"or(into.." / "..st.XPPerTier.." XP to tier "..(st.Tier+1))
 local days=math.floor(st.EndsIn/86400)
 pEnds.Text=st.Active and("Season ends in "..days.." day"..(days==1 and""or"s"))or"Season has ended"
 claimAll.Text=st.Claimable>0 and("Claim all ("..st.Claimable..")")or"Nothing to claim"
 UI.enabled(claimAll,st.Claimable>0 and profile.Status=="Ready")
 for _,x in track:GetChildren()do if x:IsA("Frame")then x:Destroy()end end
 for i=1,st.Tiers do
  local r=Season.Rewards[i];local claimed=st.Claimed["t"..i];local unlocked=i<=st.Tier
  local skin=r.Skin and Cos.ById[r.Skin]
  local crest=r.Crest and Cos.ById[r.Crest]
  local title=r.Title and Titles.get(r.Title)
  local feature=skin or crest or(title and{Rarity=title.Rarity})
  local rarity=skin and skin.Rarity or crest and crest.Rarity or title and title.Rarity
  local wide=skin~=nil
  local card=UI.make("Frame",track,{LayoutOrder=i,Size=UDim2.fromOffset(wide and 176 or 128,300),BackgroundColor3=unlocked and C.Raised or C.Panel,ZIndex=22});UI.panel(card,true)
  local rc=rarity and Cos.RarityColor[rarity]and rgb(Cos.RarityColor[rarity])
  UI.stroke(card,C.Edge,.12).Thickness=2
  txt(card,"Tier "..i,15,{Font=Theme.Heading,TextColor3=unlocked and C.Gold or C.Muted,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,10),Size=UDim2.new(1,0,0,20),ZIndex=23})
  local function kindLabel(t,col)txt(card,t,10,{Font=Theme.Strong,TextColor3=col or C.Muted,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,206),Size=UDim2.new(1,0,0,14),ZIndex=23})end
  local function big(t,col,y)txt(card,t,y and 15 or 22,{Font=Theme.Heading,TextColor3=col or C.Gold,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(4,y or 150),Size=UDim2.new(1,-8,0,y and 40 or 28),ZIndex=23})end
  if skin then
   local holder=UI.make("Frame",card,{Position=UDim2.fromOffset(8,38),Size=UDim2.new(1,-16,0,120),BackgroundTransparency=1,ZIndex=23})
   preview(holder,skin)
   local vp=holder:FindFirstChildWhichIsA("ViewportFrame");if vp then vp.Position=UDim2.new();vp.Size=UDim2.fromScale(1,1)end
   big(skin.Name,C.Text,164)
   kindLabel((skin.Target=="Units"and"TROOP SKIN"or"BUILDING SKIN")..(r.Title and" + TITLE"or"")..(r.Crest and" + CREST"or""),rc)
  elseif crest then
   local holder=UI.make("Frame",card,{Position=UDim2.fromOffset(8,40),Size=UDim2.new(1,-16,0,110),BackgroundColor3=rgb(crest.Accent or{60,52,42}),BorderSizePixel=0,ZIndex=23});corner(holder,6)
   crestArt(holder,crest.Crest,84)
   big(crest.Name,C.Text,160)
   kindLabel("PORTRAIT CREST",rc)
  elseif title then
   local scroll=UI.make("Frame",card,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,64),Size=UDim2.new(1,-20,0,64),BackgroundColor3=Color3.fromRGB(226,206,160),BorderSizePixel=0,ZIndex=23});corner(scroll,4)
   UI.stroke(scroll,rc or C.Gold,0).Thickness=2
   txt(scroll,"["..title.Name.."]",15,{Font=Theme.Heading,TextColor3=Color3.fromRGB(60,36,18),TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=24})
   big(title.Name,C.Text,150)
   kindLabel("TITLE",rc)
  elseif r.Boost then
   local disc=UI.make("Frame",card,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,58),Size=UDim2.fromOffset(72,72),BackgroundColor3=Color3.fromRGB(70,110,170),ZIndex=23});corner(disc,36);UI.stroke(disc,C.Edge,.1)
   txt(disc,"2×",30,{Font=Theme.Heading,TextColor3=Color3.new(1,1,1),TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=24})
   big(r.Boost.." matches",C.Text,150)
   kindLabel("DOUBLE SEASON XP",Color3.fromRGB(120,170,240))
  elseif r.Chest then
   local box=UI.make("Frame",card,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,70),Size=UDim2.fromOffset(78,54),BackgroundColor3=Color3.fromRGB(130,86,44),ZIndex=23});corner(box,6);UI.stroke(box,C.Edge,.1)
   UI.make("Frame",box,{Position=UDim2.new(0,0,0,16),Size=UDim2.new(1,0,0,6),BackgroundColor3=Color3.fromRGB(70,64,58),BorderSizePixel=0,ZIndex=24})
   local lock=UI.make("Frame",box,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(14,16),BackgroundColor3=C.Gold,BorderSizePixel=0,ZIndex=25});corner(lock,3)
   txt(box,"?",22,{Font=Theme.Heading,TextColor3=C.Bright,TextStrokeTransparency=.2,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,24),Size=UDim2.new(1,0,0,28),ZIndex=25})
   big(({"Mystery prize","Better odds","Rare odds","Jackpot odds"})[r.Chest.Luck or 1]or"Mystery prize",C.Gold,150)
   kindLabel("WAR CHEST · RANDOM PRIZE",C.Gold)
  else
   local coin=UI.make("Frame",card,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,70),Size=UDim2.fromOffset(56,56),BackgroundColor3=C.Gold,ZIndex=23});corner(coin,28);UI.stroke(coin,C.Edge,.1)
   txt(coin,"G",24,{Font=Theme.Heading,TextColor3=C.Ink,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=24})
   txt(card,"+"..(r.Gold or 0),22,{Font=Theme.Heading,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(0,140),Size=UDim2.new(1,0,0,26),ZIndex=23})
   kindLabel("ROYAL GOLD")
  end
  local b
  if claimed then b=btn(card,"✓ Claimed");UI.enabled(b,false,"✓ Claimed")
  elseif unlocked then b=btn(card,"Claim",true,function()act("ClaimSeason",i)end)
  else b=btn(card,"Locked");UI.enabled(b,false,"Locked")end
  b.Position=UDim2.new(0,8,1,-50);b.Size=UDim2.new(1,-16,0,40);b.ZIndex=24;b.TextSize=13
 end
 -- scroll to the first unclaimed / current tier
 local focus=math.max(1,math.min(st.Tiers,st.Tier))
 track.CanvasPosition=Vector2.new(math.max(0,(focus-3)*138),0)
end
-- pass 190: Robux store (no pay-to-win: lobby vote weight, cosmetic effects, Season Pass tiers)
local Store=require(RTS:WaitForChild("RTSStore190"))
local MPS=game:GetService("MarketplaceService")
local storeBtn=btn(side,"");storeBtn.Position=UDim2.fromOffset(0,222);storeBtn.Size=UDim2.new(1,0,0,62)
txt(storeBtn,"Royal Store",18,{Font=Theme.Heading,TextColor3=Color3.fromRGB(120,200,120),Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-20,0,24)})
txt(storeBtn,"Effects & tiers",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-20,0,18)})
for b,kind in {[dailyBtn]="Gold",[shopBtn]="Ward",[seasonBtn]="Star",[storeBtn]="Gem"}do
 local ic=UI.icon(b,kind,44);ic.Position=UDim2.fromOffset(8,9);ic.ZIndex=b.ZIndex+1
 for _,c in b:GetChildren()do if c:IsA("TextLabel")then c.Position+=UDim2.fromOffset(44,0);c.Size-=UDim2.fromOffset(44,0)end end
end
local rShade,rPanel=modal("RoyalStore",940,640,"Royal Store")
txt(rPanel,"Support IRONVALE with Robux. Nothing here wins battles: only cosmetic effects, a stronger lobby vote and Season Pass tiers.",12,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,66),Size=UDim2.new(1,-120,0,32),ZIndex=22})
local rGrid=UI.make("ScrollingFrame",rPanel,{Position=UDim2.fromOffset(26,104),Size=UDim2.new(1,-52,1,-128),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ZIndex=22})
UI.make("UIGridLayout",rGrid,{CellSize=UDim2.fromOffset(208,250),CellPadding=UDim2.fromOffset(12,12),SortOrder=Enum.SortOrder.LayoutOrder})
local function swatch(card,accent,label,sparkCol)
 local bg=UI.make("Frame",card,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,0,96),BackgroundColor3=rgb(accent):Lerp(Color3.fromRGB(22,19,16),.74),BorderSizePixel=0,ZIndex=23});corner(bg,6)
 local rng=Random.new(#label*13)
 for i=1,10 do local sz=rng:NextInteger(8,18)
  UI.make("ImageLabel",bg,{Image="rbxasset://textures/particles/sparkles_main.dds",ImageColor3=sparkCol or Color3.fromRGB(255,230,160),BackgroundTransparency=1,Size=UDim2.fromOffset(sz,sz),Position=UDim2.new(rng:NextNumber(.05,.9),0,rng:NextNumber(.05,.8),0),ZIndex=24})end
 txt(bg,label,30,{Font=Theme.Heading,TextColor3=Color3.fromRGB(255,246,224),TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=25,TextStrokeTransparency=.4})
end
local function drawStore()
 for _,x in rGrid:GetChildren()do if x:IsA("Frame")then x:Destroy()end end
 local c=cos();local order=0
 local st=profile and profile.Season
 local function card(name,blurb)
  order+=1
  local cd=UI.make("Frame",rGrid,{LayoutOrder=order,BackgroundColor3=C.Raised,ZIndex=22});UI.panel(cd,true)
  txt(cd,name,18,{Font=Theme.Heading,Position=UDim2.fromOffset(12,110),Size=UDim2.new(1,-24,0,24),ZIndex=23})
  txt(cd,blurb,12,{TextColor3=C.Muted,Position=UDim2.fromOffset(12,136),Size=UDim2.new(1,-24,0,52),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=23})
  return cd
 end
 local function place(b,cd)b.Parent=cd;b.Position=UDim2.new(0,12,1,-50);b.Size=UDim2.new(1,-24,0,38);b.ZIndex=24 end
 for _,pass in ipairs(Store.Passes)do
  local cd=card(pass.Name,pass.Blurb)
  local sparkle=pass.Effect and({EmberTrail=Color3.fromRGB(255,150,60),FrostAura=Color3.fromRGB(210,235,255),RoyalSparkle=Color3.fromRGB(255,220,120),ShadowWisps=Color3.fromRGB(170,120,240)})[pass.Effect]
  swatch(cd,pass.Accent,pass.Key=="DoubleVote"and"2× VOTE"or pass.Skins and"BRAINROT"or"",sparkle)
  local has=player:GetAttribute("RTS_Pass_"..pass.Key)==true or(pass.Effect and c and c.Owned[pass.Effect])or(pass.Skins and c and c.Owned[pass.Skins[1]])
  local b
  if has and pass.Skins then -- skin pack: equip every set in it
   b=btn(cd,"Equip pack",true,function()act("EquipSkin",pass.Skins[1],function()task.wait(.4);act("EquipSkin",pass.Skins[2],function()drawStore()end)end)end) -- one action at a time; the server allows one per 0.35 s
  elseif has and pass.Effect then
   local on=c and c.Equipped.Effect==pass.Effect
   b=btn(cd,on and"Unequip"or"Equip",not on,function()act("EquipSkin",on and"NoEffect"or pass.Effect,function()drawStore()end)end)
  elseif has then b=btn(cd,"✓ Owned");UI.enabled(b,false,"✓ Owned")
  elseif pass.Id<=0 then b=btn(cd,"Coming soon");UI.enabled(b,false,"Coming soon")
  else b=btn(cd,"R$ "..pass.Price,true,function()pcall(function()MPS:PromptGamePassPurchase(player,pass.Id)end)end)end
  place(b,cd)
 end
 for _,prod in ipairs(Store.Products)do
  local cd=card(prod.Name,prod.Blurb)
  swatch(cd,{40,60,96},"+"..prod.Tiers,Color3.fromRGB(240,200,90))
  local room=st and(st.Tiers-st.Tier)or 0
  local b
  if prod.Id<=0 then b=btn(cd,"Coming soon");UI.enabled(b,false,"Coming soon")
  elseif not st or not st.Active then b=btn(cd,"Season ended");UI.enabled(b,false,"Season ended")
  elseif room<prod.Tiers then b=btn(cd,room==0 and"Max tier reached"or"Only "..room.." tier"..(room==1 and""or"s").." left");UI.enabled(b,false)
  else b=btn(cd,"R$ "..prod.Price,true,function()pcall(function()MPS:PromptProductPurchase(player,prod.Id)end)end)end
  place(b,cd)
 end
end
local fShade,fPanel -- invite modal, created below; declared here so the store handler closes it
storeBtn.Activated:Connect(function()fShade.Visible=false;rShade.Visible=true;dShade.Visible=false;sShade.Visible=false;pShade.Visible=false;drawStore()end)
player.AttributeChanged:Connect(function(a)
 if a:match("^RTS_Pass_")and rShade.Visible then drawStore()end
 if a=="RTS_LastStorePurchase190"then local msg=player:GetAttribute(a);if msg then say("Thank you! "..msg,true)end end
end)
MPS.PromptGamePassPurchaseFinished:Connect(function(p,id,bought)if p==player and bought then say("Purchase complete. Thank you for supporting IRONVALE!",true)end end)
-- Friend referrals: invite prompt + progress. Rewards are granted only by the server (RTSReferralService).
local Referral=require(RTS:WaitForChild("RTSReferral190"))
local SocialService=game:GetService("SocialService")
local inviteBtn=btn(side,"");inviteBtn.Position=UDim2.fromOffset(0,296);inviteBtn.Size=UDim2.new(1,0,0,62)
txt(inviteBtn,"Invite Friends",18,{Font=Theme.Heading,TextColor3=Color3.fromRGB(150,200,255),Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-20,0,24)})
local inviteSub=txt(inviteBtn,"+"..Referral.RecruitGold.." gold per friend",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-20,0,18)})
-- Skin Locker: one tap to everything you own (opens the shop on its My Locker tab)
local lockerBtn=btn(side,"");lockerBtn.Position=UDim2.fromOffset(0,370);lockerBtn.Size=UDim2.new(1,0,0,62)
txt(lockerBtn,"Skin Locker",18,{Font=Theme.Heading,TextColor3=Color3.fromRGB(240,200,120),Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-20,0,24)})
local lockerSub=txt(lockerBtn,"Everything you own",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-20,0,18)})
-- pass 211: redeem codes (TikTok, Discord). The server checks and pays (RTSRedeemCodes211).
local codeBtn=btn(side,"");codeBtn.Position=UDim2.fromOffset(0,444);codeBtn.Size=UDim2.new(1,0,0,62)
txt(codeBtn,"Codes",18,{Font=Theme.Heading,TextColor3=Color3.fromRGB(190,240,170),Position=UDim2.fromOffset(16,8),Size=UDim2.new(1,-20,0,24)})
txt(codeBtn,"Redeem free rewards",12,{Font=Theme.Strong,TextColor3=C.Muted,Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-20,0,18)})
local kShade,kPanel=modal("RedeemCode",520,196,"Redeem a Code")
txt(kPanel,"Codes come from our TikTok (@ironvale_roblox) and Discord. Each code works once.",13,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,68),Size=UDim2.new(1,-52,0,36),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=22})
local codeBox=UI.make("TextBox",kPanel,{PlaceholderText="Enter code",Text="",ClearTextOnFocus=false,TextSize=20,Font=Theme.Strong,TextColor3=C.Text,PlaceholderColor3=C.Muted,Position=UDim2.fromOffset(26,116),Size=UDim2.new(1,-212,0,50),ZIndex=23})
UI.input(codeBox)
local function redeem()local code=codeBox.Text;if code:gsub("%s","")==""then return end;act("RedeemCode",code,function(r)if r.Ok then codeBox.Text=""end end)end
local redeemBtn=btn(kPanel,"Redeem",true,redeem);redeemBtn.AnchorPoint=Vector2.new(1,0);redeemBtn.Position=UDim2.new(1,-26,0,116);redeemBtn.Size=UDim2.fromOffset(160,50);redeemBtn.ZIndex=23
codeBox.FocusLost:Connect(function(enter)if enter then redeem()end end)
codeBtn.Activated:Connect(function()kShade.Visible=true;fShade.Visible=false;dShade.Visible=false;sShade.Visible=false;pShade.Visible=false;rShade.Visible=false end)
for b,kind in {[lockerBtn]="Crown",[codeBtn]="Magic"}do
 local ic=UI.icon(b,kind,44);ic.Position=UDim2.fromOffset(8,9);ic.ZIndex=b.ZIndex+1
 for _,c in b:GetChildren()do if c:IsA("TextLabel")then c.Position+=UDim2.fromOffset(44,0);c.Size-=UDim2.fromOffset(44,0)end end
end
do -- same icon treatment as the other home cards
 local ic=UI.icon(inviteBtn,"Flag",44);ic.Position=UDim2.fromOffset(8,9);ic.ZIndex=inviteBtn.ZIndex+1
 for _,c in inviteBtn:GetChildren()do if c:IsA("TextLabel")then c.Position+=UDim2.fromOffset(44,0);c.Size-=UDim2.fromOffset(44,0)end end
end
-- Home redo (2026-12): the side cards are one quiet column of rows (desktop) or a row of icons (phones).
-- Any child of `side` with the HomeTile attribute joins the column in that order (RTSPetsClient adds Pets as 8).
-- Lobby GUI pass (2026-12-13): one slim column instead of a 2x4 tile grid, so the lobby scene stays visible;
-- every row is the same dark surface with parchment text (the gold accent is kept for the Multiplayer card).
do
 for i,b in {dailyBtn,shopBtn,seasonBtn,storeBtn,inviteBtn,lockerBtn,codeBtn}do b:SetAttribute("HomeTile",i)end
 local T,GAP,COLS=88,8,2 -- lobby GUI pass 3: square icon tiles, two columns
 -- Menu identity pass (2026-12-14): on desktop the eight tiles fold into three groups; a group opens its
 -- members as a short list to the left. Phones keep the single row of eight icons.
 local GROUPS={{"Rewards","Trophy",{1,3,7,5}},{"Store","Gem",{4,2}},{"Collection","Crown",{6,8}}}
 local ROWW,ROWH=200,48
 local heads,openGroup={},nil
 local layoutSide
 for g,def in GROUPS do
  local h=btn(side,"");h.Name="Group_"..def[1]
  local ic=UI.icon(h,def[2],40);ic.Name="Sigil";ic.ZIndex=h.ZIndex+1
  txt(h,def[1],16,{Font=Theme.Heading,ZIndex=h.ZIndex+1})
  local d=UI.make("Frame",h,{Name="GroupDot",BackgroundColor3=Color3.fromRGB(220,70,50),BorderSizePixel=0,Visible=false,ZIndex=h.ZIndex+2})
  UI.make("UICorner",d,{CornerRadius=UDim.new(1,0)});d:SetAttribute("HomeDot",true)
  h.Activated:Connect(function()openGroup=openGroup~=g and g or nil;layoutSide()end)
  heads[g]=h
 end
 local function tiles()
  local t={};for _,c in side:GetChildren()do if c:GetAttribute("HomeTile")then t[#t+1]=c end end
  table.sort(t,function(a,b)return a:GetAttribute("HomeTile")<b:GetAttribute("HomeTile")end);return t
 end
 function layoutSide()
  if gui.AbsoluteSize.X<1 then return end
  local phone=phoneHome();local list=tiles()
  if not phone then
   side.AnchorPoint=Vector2.new(1,.5);side.Position=UDim2.new(1,-28,.5,0)
   side.Size=UDim2.fromOffset(T,#GROUPS*(T+GAP)-GAP);fitSide()
   local byIndex={};for _,b in list do byIndex[b:GetAttribute("HomeTile")]=b end
   for g,def in GROUPS do
    local h=heads[g];h.Visible=true;h.Position=UDim2.fromOffset(0,(g-1)*(T+GAP));h.Size=UDim2.fromOffset(T,T)
    local st=h:FindFirstChild("IronEdge");if st then st.Color=openGroup==g and C.Gold or C.Line;st.Transparency=openGroup==g and 0 or .3 end
    local icon=h.Sigil;icon.AnchorPoint=Vector2.new(.5,0);icon.Position=UDim2.new(.5,0,0,12);icon.Size=UDim2.fromOffset(40,40)
    for _,t in h:GetChildren()do if t:IsA("TextLabel")then
     t.TextXAlignment=Enum.TextXAlignment.Center;t.TextYAlignment=Enum.TextYAlignment.Center;t.TextWrapped=false
     t.Position=UDim2.fromOffset(2,58);t.Size=UDim2.new(1,-4,0,20);t.TextColor3=openGroup==g and C.Gold or C.Text
    end end
    for k,idx in def[3]do local b=byIndex[idx];if b then
     b.Visible=openGroup==g
     b.Position=UDim2.fromOffset(-ROWW-GAP,(g-1)*(T+GAP)+(k-1)*(ROWH+6));b.Size=UDim2.fromOffset(ROWW,ROWH)
     if b:GetAttribute("IronPrimary")then UI.button(b,false)end
     local labels={};for _,t in b:GetChildren()do if t:IsA("TextLabel")and t.Name~="Badge"then labels[#labels+1]=t end end
     table.sort(labels,function(a,c)return a.TextSize>c.TextSize end)
     for n,t in labels do
      t.Visible=n==1;t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Center;t.TextTruncate=Enum.TextTruncate.AtEnd;t.TextWrapped=false
      t.Position=UDim2.fromOffset(50,0);t.Size=UDim2.new(1,-58,1,0);t.TextSize=14;t.Font=Theme.Strong;t.TextColor3=C.Text;t.TextStrokeTransparency=1
     end
     local icon=b:FindFirstChild("Sigil")
     if icon then icon.AnchorPoint=Vector2.new(0,.5);icon.Position=UDim2.new(0,10,.5,0);icon.Size=UDim2.fromOffset(30,30)end
    end end
   end
   for _,d in side:GetDescendants()do if d:GetAttribute("HomeDot")then
    d.AnchorPoint=Vector2.new(.5,.5);d.Position=UDim2.new(1,-12,0,12);d.Size=UDim2.fromOffset(10,10)
   end end
   return
  end
  for _,h in heads do h.Visible=false end
  side.AnchorPoint=phone and Vector2.new(1,0)or Vector2.new(1,.5);side.Position=phone and UDim2.new(1,-20,0,80)or UDim2.new(1,-28,.5,0)
  local rows=math.ceil(#list/COLS)
  side.Size=phone and UDim2.fromOffset(#list*52-4,48)or UDim2.fromOffset(COLS*T+(COLS-1)*GAP,rows*(T+GAP)-GAP);fitSide()
  for i,b in list do
   b.Visible=true
   b.Position=phone and UDim2.fromOffset((i-1)*52,0)or UDim2.fromOffset(((i-1)%COLS)*(T+GAP),((i-1)//COLS)*(T+GAP))
   b.Size=phone and UDim2.fromOffset(48,48)or UDim2.fromOffset(T,T)
   if b:GetAttribute("IronPrimary")then UI.button(b,false)end -- one accent on the screen: the rows stay neutral
   local labels={};for _,t in b:GetChildren()do if t:IsA("TextLabel")and t.Name~="Badge"then labels[#labels+1]=t end end
   table.sort(labels,function(a,c)return a.TextSize>c.TextSize end) -- title is the larger text
   for k,t in labels do
    t.Visible=not phone and k==1 -- the tile shows its name; the detail line is in the panel it opens
    t.TextXAlignment=Enum.TextXAlignment.Center;t.TextYAlignment=Enum.TextYAlignment.Center;t.TextTruncate=Enum.TextTruncate.AtEnd;t.TextWrapped=false
    t.Position=UDim2.fromOffset(2,58);t.Size=UDim2.new(1,-4,0,20)
    t.TextSize=12;t.Font=Theme.Strong
    t.TextColor3=k==1 and C.Text or C.Muted;t.TextStrokeTransparency=1
   end
   local icon=b:FindFirstChild("Sigil")
   if icon then
    local n=phone and 30 or 40;icon.Size=UDim2.fromOffset(n,n)
    icon.AnchorPoint=Vector2.new(.5,0)
    icon.Position=phone and UDim2.new(.5,0,0,9)or UDim2.new(.5,0,0,12)
   end
  end
  for _,d in side:GetDescendants()do if d:GetAttribute("HomeDot")then
   d.AnchorPoint=Vector2.new(.5,.5);d.Position=phone and UDim2.new(1,-7,0,7)or UDim2.new(1,-12,0,12);d.Size=UDim2.fromOffset(phone and 12 or 10,phone and 12 or 10)
  end end
 end
 dot:SetAttribute("HomeDot",true);seasonDot:SetAttribute("HomeDot",true)
 -- a group shows a dot while any of its members has one (daily reward ready, season pass to claim)
 task.spawn(function()while true do
  for g,def in GROUPS do local any=false
   for _,b in tiles()do if table.find(def[3],b:GetAttribute("HomeTile"))then
    for _,d in b:GetDescendants()do if d:GetAttribute("HomeDot")and d.Visible then any=true end end
   end end
   heads[g].GroupDot.Visible=any
  end
  task.wait(.5)
 end end)
 -- opening a member's panel folds the list away again
 for _,b in tiles()do b.Activated:Connect(function()if openGroup then openGroup=nil;layoutSide()end end)end
 side.ChildAdded:Connect(function(c)task.defer(function() -- Pets sets its HomeTile attribute after parenting
  if c:GetAttribute("HomeTile")and c:IsA("GuiButton")then c.Activated:Connect(function()if openGroup then openGroup=nil;layoutSide()end end)end
 end)end)
 layoutSide();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutSide)
 side.ChildAdded:Connect(function()task.defer(layoutSide)end)
 side:GetAttributeChangedSignal("Relayout"):Connect(layoutSide)
end
fShade,fPanel=modal("InviteFriends",640,500,"Invite Friends")
local fIntro=txt(fPanel,"",13,{TextColor3=C.Muted,Position=UDim2.fromOffset(26,68),Size=UDim2.new(1,-52,0,54),TextYAlignment=Enum.TextYAlignment.Top,ZIndex=22})
local fCount=txt(fPanel,"",24,{Font=Theme.Heading,TextColor3=C.Gold,Position=UDim2.fromOffset(26,124),Size=UDim2.new(1,-52,0,30),ZIndex=22})
local fList=UI.make("Frame",fPanel,{Position=UDim2.fromOffset(26,164),Size=UDim2.new(1,-52,0,236),BackgroundTransparency=1,ZIndex=22})
UI.make("UIListLayout",fList,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local fInvite=btn(fPanel,"Invite friends",true,function()
 local ok,can=pcall(function()return SocialService:CanSendGameInviteAsync(player)end)
 if ok and can then pcall(function()SocialService:PromptGameInvite(player)end)
 else say("Invites aren't available on this device or account. Share the game link instead.")end
end)
fInvite.AnchorPoint=Vector2.new(.5,1);fInvite.Position=UDim2.new(.5,0,1,-22);fInvite.Size=UDim2.fromOffset(260,46);fInvite.ZIndex=23
local function drawInvite()
 for _,x in fList:GetChildren()do if x:IsA("Frame")then x:Destroy()end end
 local r=profile and profile.Referral
 local recruits=r and r.Recruits or 0
 fIntro.Text="Invite friends with the button below. When a friend joins from your invite they get "..Referral.InviteeGold.." Royal Gold, and when they finish their first match (3+ minutes) you get "..Referral.RecruitGold.." Royal Gold."
  ..(r and r.ReferredBy and"\nYou joined from a friend's invite."or"")
 fCount.Text="Friends recruited: "..recruits..(recruits>=Referral.MaxRewardedRecruits and"  (reward cap reached)"or"")
 local rows={{Text="Every friend (up to "..Referral.MaxRewardedRecruits..")",Reward="+"..Referral.RecruitGold.." Royal Gold",Done=recruits>0}}
 for _,m in ipairs(Referral.Milestones)do
  local reward=m.Crest and"Recruiter's Laurel crest"or m.Title and"Title: Banner Recruiter"or("+"..(m.Gold or 0).." Royal Gold bonus")
  rows[#rows+1]={Text=m.Count.." friends",Reward=reward,Done=recruits>=m.Count,Crest=m.Crest}
 end
 for i,row in ipairs(rows)do
  local f=UI.make("Frame",fList,{LayoutOrder=i,Size=UDim2.new(1,0,0,50),BackgroundColor3=row.Done and C.Selected or C.Raised,ZIndex=22});UI.panel(f,true)
  if row.Crest and Cos.ById[row.Crest]then local holder=UI.make("Frame",f,{Position=UDim2.fromOffset(6,3),Size=UDim2.fromOffset(44,44),BackgroundTransparency=1,ZIndex=23});crestArt(holder,Cos.ById[row.Crest].Crest,40)end
  local indent=row.Crest and 58 or 16 -- only the crest row has art on the left
  txt(f,row.Text,15,{Font=Theme.Strong,Position=UDim2.fromOffset(indent,6),Size=UDim2.new(.5,-indent,1,-12),ZIndex=23})
  txt(f,(row.Done and"✓ "or"")..row.Reward,14,{TextColor3=row.Done and C.Gold or C.Text,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(.5,0,0,6),Size=UDim2.new(.5,-14,1,-12),ZIndex=23})
 end
end
inviteBtn.Activated:Connect(function()fShade.Visible=true;dShade.Visible=false;sShade.Visible=false;pShade.Visible=false;rShade.Visible=false;drawInvite()end)
player.AttributeChanged:Connect(function(a)
 if a=="RTS_ReferralNotice190"then local msg=player:GetAttribute(a);if msg then say((msg:gsub("|[^|]*$","")),true)end end
end)
local function applyPortraitCrest()
 local c=cos();if not c then return end
 local def=Cos.ById[c.Equipped.Crest or"PlainCrest"];if not def or not def.Crest then return end
 local portrait;for _,g in pg:GetChildren()do local p=g:FindFirstChild("Portrait",true);if p and p:IsA("ImageLabel")then portrait=p;break end end
 if not portrait then return end
 local st=portrait:FindFirstChild("Crest190Stroke")or UI.make("UIStroke",portrait,{Name="Crest190Stroke",Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 st.Color=Color3.new(1,1,1);st.Transparency=0
 local gr=st:FindFirstChild("G")or UI.make("UIGradient",st,{Name="G",Rotation=45})
 gr.Color=ColorSequence.new(rgb(def.Crest.Rim),rgb(def.Crest.Rim2))
 local gem=portrait:FindFirstChild("Crest190Gem")or UI.make("Frame",portrait,{Name="Crest190Gem",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,1,0),Size=UDim2.fromOffset(10,10),Rotation=45,BorderSizePixel=0,ZIndex=portrait.ZIndex+2})
 gem.BackgroundColor3=rgb(def.Crest.Gem);gem.Visible=c.Equipped.Crest~="PlainCrest"
end
redraw=function()
 local c=cos()
 pcall(applyPortraitCrest)
 if c then
  local d=c.Daily
  dot.Visible=d.Available
  dailySub.Text=d.Available and("Day "..d.Slot.." ready to claim")or("Next in "..fmt(resetIn()))
 else dailySub.Text="Loading…";dot.Visible=false end
 if dShade.Visible then drawDaily()end
 if sShade.Visible then drawShop()end
 local st=profile and profile.Season
 if st then seasonDot.Visible=st.Claimable>0;seasonSub.Text=st.Claimable>0 and(st.Claimable.." reward"..(st.Claimable==1 and""or"s").." to claim!")or("Tier "..st.Tier.." / "..st.Tiers)end
 if pShade.Visible then drawSeason()end
 if rShade.Visible then drawStore()end
 local ref=profile and profile.Referral
 if ref then inviteSub.Text=ref.Recruits>0 and(ref.Recruits.." friend"..(ref.Recruits==1 and""or"s").." recruited")or("+"..Referral.RecruitGold.." gold per friend")end
 if fShade.Visible then drawInvite()end
 local owned=cos()
 if owned then local n=0;for _,sk in ipairs(Cos.Skins)do if owned.Owned[sk.Id]or sk.Default then n+=1 end end;lockerSub.Text=n.." skins owned"end
end
local function openDaily()if cos()then fShade.Visible=false;dShade.Visible=true;sShade.Visible=false;drawDaily()end end
local function openShop()if cos()then if tab=="Locker"then tab="Units"end;fShade.Visible=false;sShade.Visible=true;dShade.Visible=false;pShade.Visible=false;drawShop()end end
dailyBtn.Activated:Connect(openDaily)
shopBtn.Activated:Connect(openShop)
local openEvent=Instance.new("BindableEvent");openEvent.Name="RTSOpenShop213";openEvent.Parent=player.PlayerScripts -- lobby Shop / Daily stalls
openEvent.Event:Connect(function(which)if which=="Daily"then openDaily()else openShop()end end)
Assets.onArrive("StudSkins190",function()if sShade.Visible then drawShop()end end) -- skin models landed: show them
lockerBtn.Activated:Connect(function()if cos()then tab="Locker";fShade.Visible=false;sShade.Visible=true;dShade.Visible=false;pShade.Visible=false;drawShop()end end)
seasonBtn.Activated:Connect(function()if profile and profile.Season then fShade.Visible=false;pShade.Visible=true;dShade.Visible=false;sShade.Visible=false;drawSeason()end end)
Changed.OnClientEvent:Connect(function(p)if typeof(p)=="table"and p.Cosmetics then profile=p;redraw()end end)
task.spawn(function()
 for _=1,20 do
  local ok,p=pcall(function()return GetProfile:InvokeServer()end)
  if ok and typeof(p)=="table"and p.Cosmetics and p.Status~="Loading"then profile=p;redraw();break end
  task.wait(2)
 end
end)
local autoShown=false
-- One modal at a time on first join (visual audit fix 8): the picture guide goes first, then the daily reward.
local Guide=require(RTS:WaitForChild("RTSFirstJoinGuide132"))
local guideWasShown=false
local function guideBusy()
 if pg:FindFirstChild("RTSFirstJoinGuide132")then guideWasShown=true;return true end
 return not guideWasShown and Guide.eligible(player:GetAttribute("RTS_ProfileStatus"),player:GetAttribute("RTS_Matches"),player:GetAttribute("RTS_VisualGuideSeen132"),player:GetAttribute("RTS_ShowTutorial"),player:GetAttribute("RTS_MatchPhase"))
end
task.spawn(function()
 while gui.Parent do
  local menu=pg:FindFirstChild("MainMenuGui")
  local home=(player:GetAttribute("RTS_MatchPhase")or"Lobby")=="Lobby"and menu and menu.Enabled and(player:GetAttribute("RTS_HomePage")or"Home")=="Home"
  side.Visible=home==true
  if not home then dShade.Visible=false;sShade.Visible=false;pShade.Visible=false;kShade.Visible=false end
  if home and not autoShown and cos()and cos().Daily.Available and profile.Status=="Ready"and not guideBusy()then autoShown=true;dShade.Visible=true;drawDaily()end
  if dShade.Visible and cos()then local d=cos().Daily;if not d.Available then claim.Text="Come back in "..fmt(resetIn())end end
  task.wait(.5)
 end
end)
