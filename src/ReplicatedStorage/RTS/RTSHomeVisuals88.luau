-- Client-only Home presentation. Uses public blueprints and Roblox avatar thumbnails.
local Tween=game:GetService("TweenService")
local Players=game:GetService("Players")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local UI=require(RTS.IronvaleUI)
local Appearance=require(RTS.RTSProfileAppearance88)
local Theme=require(RTS.RTSInterfaceTheme90)
local V={}
local thumbs,pending={},{}
local function make(class,parent,props)local x=Instance.new(class);for k,v in props do x[k]=v end;x.Parent=parent;return x end
function V.glass(object,options)
 options=options or{}
 object.BackgroundColor3=options.Color or Theme.Glass
 object.BackgroundTransparency=options.Transparency or Theme.CardTransparency
 object.BorderSizePixel=0
 local corner=object:FindFirstChildOfClass("UICorner")or make("UICorner",object,{})
 corner.CornerRadius=UDim.new(0,math.min(options.Radius or Theme.PanelRadius,Theme.PanelRadius))
 local stroke=object:FindFirstChildOfClass("UIStroke")or make("UIStroke",object,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 stroke.Color=options.Accent or Theme.C.Edge;stroke.Transparency=options.Strong and .28 or .45;stroke.Thickness=1
 if not object:FindFirstChild("GlassSheen88")then
  local sheen=make("Frame",object,{Name="GlassSheen88",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Active=false,ZIndex=object.ZIndex+1})
  make("UICorner",sheen,{CornerRadius=corner.CornerRadius})
  make("UIGradient",sheen,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.98),NumberSequenceKeypoint.new(.33,.995),NumberSequenceKeypoint.new(.65,1),NumberSequenceKeypoint.new(1,.995)})})
 end
 return object
end
function V.hover(button,options)
 options=options or{}
 local scale=button:FindFirstChildOfClass("UIScale")or make("UIScale",button,{Scale=1})
 local base=button.BackgroundTransparency
 local stroke=button:FindFirstChildOfClass("UIStroke")
 local baseEdge=stroke and stroke.Transparency or .88
 local function reduced()return Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true end
 local function focus(on)
  if not button.Active then return end
  if not reduced()then Tween:Create(scale,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=on and 1.012 or 1}):Play()end
  Tween:Create(button,TweenInfo.new(.16),{BackgroundTransparency=on and math.max(.1,base-.1)or base}):Play()
  if stroke then Tween:Create(stroke,TweenInfo.new(.16),{Transparency=on and .45 or baseEdge}):Play()end
 end
 button.MouseEnter:Connect(function()focus(true)end);button.MouseLeave:Connect(function()focus(false)end)
 button.SelectionGained:Connect(function()focus(true)end);button.SelectionLost:Connect(function()focus(false)end)
 button.MouseButton1Down:Connect(function()if button.Active and not reduced()then Tween:Create(scale,TweenInfo.new(.07),{Scale=.985}):Play()end end)
 button.MouseButton1Up:Connect(function()if not reduced()then Tween:Create(scale,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1}):Play()end end)
end
function V.intro(wordmark,nav,reduced)
 if reduced then return end
 for _,glyph in wordmark:GetChildren()do if glyph:IsA("TextLabel")then glyph.TextTransparency=.85;Tween:Create(glyph,TweenInfo.new(.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{TextTransparency=0}):Play()end end
 for _,b in nav:GetChildren()do if b:IsA("TextButton")then b.TextTransparency=.6;Tween:Create(b,TweenInfo.new(.34),{TextTransparency=0}):Play()end end
end
function V.enter(content,title,hint,reduced)
 if reduced then return end
 local target=content.Position
 content.Position=target+UDim2.fromOffset(0,9)
 Tween:Create(content,TweenInfo.new(.24,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=target}):Play()
 title.TextTransparency=.55;hint.TextTransparency=.65
 Tween:Create(title,TweenInfo.new(.22),{TextTransparency=0}):Play()
 Tween:Create(hint,TweenInfo.new(.28),{TextTransparency=0}):Play()
end
function V.avatar(parent,userId,size,style)
 style=Appearance.normalize(style)
 local frame=make("Frame",parent,{Name="AvatarPortrait",Size=UDim2.fromOffset(size,size),BackgroundColor3=Appearance.color(style.Accent),BorderSizePixel=0,ZIndex=parent.ZIndex+2})
 local radius=style.Frame=="Circle"and UDim.new(1,0)or UDim.new(0,style.Frame=="Rounded"and 18 or 5)
 make("UICorner",frame,{CornerRadius=radius})
 local img=make("ImageLabel",frame,{Name="AvatarImage",Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),BackgroundColor3=Appearance.color(Appearance.palette(style.Palette).Base),BackgroundTransparency=.15,BorderSizePixel=0,Image="",ScaleType=Enum.ScaleType.Crop,Active=false,ZIndex=frame.ZIndex+1})
 make("UICorner",img,{CornerRadius=radius})
 local fallback=UI.icon(img,"Crown",size*.4);fallback.Position=UDim2.fromScale(.3,.28);fallback.ZIndex=img.ZIndex+1
 local function apply(url)
  if not img.Parent then return end;img.Image=url;fallback.Visible=false
 end
 if typeof(userId)~="number"or userId<=0 then return frame end
 if thumbs[userId]then apply(thumbs[userId]);return frame end
 pending[userId]=pending[userId]or{}
 table.insert(pending[userId],apply)
 if #pending[userId]>1 then return frame end
 task.spawn(function()
  local url
  for attempt=1,2 do
   local ok,content,ready=pcall(function()return Players:GetUserThumbnailAsync(userId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size420x420)end)
   if ok and ready and content~=""then url=content;break end
   if attempt==1 then task.wait(.8)end
  end
  if url then thumbs[userId]=url end
  local listeners=pending[userId]or{};pending[userId]=nil
  for _,listener in listeners do if url then listener(url)end end
 end)
 return frame
end
local portraits={WarDrums="King",MusterRolls="Spearman",RoyalGuard="Knight",MarchingOrders="Thief",RoyalEngineers="Catapult",HarvestCharter="Builder",EmberCovenant="Wizard",AdmiraltyCharter76="AdmiralShip"}
function V.playstylePortrait(parent,id)
 local viewport=make("ViewportFrame",parent,{Name="PlaystylePortrait",Size=UDim2.new(1,0,0,134),BackgroundTransparency=1,Ambient=Color3.fromRGB(154,169,180),LightColor=Color3.fromRGB(255,221,177),LightDirection=Vector3.new(-1,-.7,-1.1),BorderSizePixel=0,Active=false,ZIndex=parent.ZIndex+2})
 local fallback=UI.icon(viewport,(id=="RoyalGuard"or id=="MusterRolls")and"Army"or"Crown",42);fallback.Position=UDim2.new(.5,-21,.5,-21);fallback.ZIndex=viewport.ZIndex+1
 local camera=make("Camera",viewport,{FieldOfView=34});viewport.CurrentCamera=camera
 local world=make("WorldModel",viewport,{Name="PortraitScene"})
 local connection;local done=false
 local function cleanup()if connection then connection:Disconnect();connection=nil end end
 viewport.Destroying:Connect(cleanup)
 local function mount(source)
  if done or not viewport.Parent then return end;done=true;cleanup()
  local model=source:Clone()
  for _,x in model:GetDescendants()do
   if x:IsA("LuaSourceContainer")or x:IsA("Humanoid")or x:IsA("AnimationController")or x:IsA("Animator")or x:IsA("Sound")or x:IsA("BillboardGui")or x:IsA("ParticleEmitter")or x:IsA("Trail")then x:Destroy()
   elseif x:IsA("BasePart")then
    -- Hidden roots and rig anchors are required by the animation solver.
    x.Anchored=true;x.CanCollide=false;x.CanTouch=false;x.CanQuery=false
   end
  end
  if not model.PrimaryPart then model.PrimaryPart=model:FindFirstChildWhichIsA("BasePart",true)end
  if not model.PrimaryPart then model:Destroy();return end
  local kind=portraits[id]or"King"
  require(RTS.RTSUnitMotion).pose(model,kind,.2,0)
  local wide=kind=="AdmiralShip"or kind=="Catapult"
  model:PivotTo(CFrame.Angles(0,math.rad(wide and -48 or -18),0));model.Parent=world;fallback.Visible=false
  local localCF,size=require(RTS.RTSModelFit99).visible(model)
  local cf=model.PrimaryPart.CFrame*(localCF or CFrame.identity)
  local function fit()
   if not viewport.Parent then return end
   local aspect=viewport.AbsoluteSize.Y>0 and viewport.AbsoluteSize.X/math.max(1,viewport.AbsoluteSize.Y)or 2
   local distance=math.max(size.Y,(size.X+size.Z*.45)/math.max(1,aspect),size.Z*(wide and .65 or .62))*.57/math.tan(math.rad(camera.FieldOfView*.5))
   local focus=cf.Position+Vector3.new(0,size.Y*.025,0)
   camera.CFrame=CFrame.lookAt(focus+Vector3.new(-distance*.20,distance*(wide and .26 or .14),-distance),focus)
  end
  fit();viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
 end
 task.spawn(function()
  local folder=RTS:FindFirstChild("Visuals")or RTS:WaitForChild("Visuals",20)
  if not folder or not viewport.Parent then return end
  local key="Unit_"..(portraits[id]or"King").."_1"
  local source=folder:FindFirstChild(key)
  if source then mount(source)else
   connection=folder.ChildAdded:Connect(function(x)if x.Name==key then mount(x)end end)
   task.delay(30,cleanup)
  end
 end)
 return viewport
end
function V.banner(parent,style,height)
 style=Appearance.normalize(style)
 local palette=Appearance.palette(style.Palette);local accent=Appearance.color(style.Accent)
 local frame=make("Frame",parent,{Name="ProfileBanner88",Size=UDim2.new(1,-6,0,height or 188),BorderSizePixel=0,ClipsDescendants=true,ZIndex=parent.ZIndex+1})
 V.glass(frame,{Color=Appearance.color(palette.Base),Transparency=.1,Accent=accent,Strong=true,Radius=18})
 local wash=make("Frame",frame,{Name="BannerColour",Size=UDim2.fromScale(1,1),BackgroundColor3=accent,BackgroundTransparency=.88,BorderSizePixel=0,ZIndex=frame.ZIndex+1})
 make("UIGradient",wash,{Rotation=0,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,1)})})
 if style.Pattern=="Split"then
  make("Frame",frame,{Position=UDim2.fromScale(.62,0),Size=UDim2.fromScale(.38,1),BackgroundColor3=accent,BackgroundTransparency=.88,BorderSizePixel=0,ZIndex=frame.ZIndex+1})
 elseif style.Pattern=="Chevron"then
  for i=1,2 do make("Frame",frame,{Position=UDim2.new(.72,(i-1)*55,0,-60),Size=UDim2.new(0,95,2,0),Rotation=32,BackgroundColor3=accent,BackgroundTransparency=.94,BorderSizePixel=0,ZIndex=frame.ZIndex+1})end
 elseif style.Pattern=="Stripes"then
  for i=1,4 do make("Frame",frame,{Position=UDim2.new(.58,(i-1)*64,0,-80),Size=UDim2.new(0,28,2,0),Rotation=24,BackgroundColor3=accent,BackgroundTransparency=.93,BorderSizePixel=0,ZIndex=frame.ZIndex+1})end
 end
 return frame,accent
end
return V
