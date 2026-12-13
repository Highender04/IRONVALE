-- Shared IRONVALE interface vocabulary. No gameplay state lives here.
local UI={}
local Tween=game:GetService("TweenService")
local Theme=require(script.Parent.RTSInterfaceTheme90)
UI.C=Theme.C
UI.Body=Theme.Body;UI.Strong=Theme.Strong;UI.Heading=Theme.Heading
function UI.reducedMotion()
 local p=game:GetService("Players").LocalPlayer
 return p and p:GetAttribute("RTS_ReducedMotion")==true
end
function UI.make(class,parent,props)
 local x=Instance.new(class);if x:IsA("GuiObject")and parent and parent:IsA("GuiObject")then x.ZIndex=parent.ZIndex end;for k,v in pairs(props or{})do x[k]=v end;x.Parent=parent;return x
end
function UI.text(parent,name,value,size,props)
 local p={Name=name,Text=value,TextSize=size or 14,Font=UI.Body,TextColor3=UI.C.Text,BackgroundTransparency=1,BorderSizePixel=0,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true}
 for k,v in pairs(props or{})do p[k]=v end
 return UI.make("TextLabel",parent,p)
end
function UI.stroke(x,color,alpha)
 local st=x:FindFirstChild("IronEdge")or UI.make("UIStroke",x,{Name="IronEdge",ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 st.Color=color or UI.C.Edge;st.Transparency=alpha or .3;st.Thickness=2;return st
end
-- Material children are decorators, never layout-participating Frames or input blockers.
function UI.surface(x,raised,transparency,radius)
 x.BorderSizePixel=0
 x.BackgroundColor3=raised and UI.C.Raised or UI.C.Panel
 x.BackgroundTransparency=transparency or(raised and Theme.CardTransparency or Theme.PanelTransparency)
 local corner=x:FindFirstChildOfClass("UICorner")or UI.make("UICorner",x,{Name="IronCorner"})
 corner.CornerRadius=UDim.new(0,radius or Theme.PanelRadius)
 for _,c in x:GetChildren()do if c:IsA("UIStroke")then c.Color=UI.C.Edge;c.Transparency=.45;c.Thickness=2 end end
 UI.stroke(x,UI.C.Edge,.12)
 local finish=x:FindFirstChild("IronFinish")or UI.make("UIGradient",x,{Name="IronFinish"})
 finish.Rotation=90
 if Theme.Stud then
  -- moulded brick: bright top lip, flat face, shaded lower edge
  finish.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(.06,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(.1,Color3.fromRGB(228,230,236)),ColorSequenceKeypoint.new(.86,Color3.fromRGB(214,216,224)),ColorSequenceKeypoint.new(1,Color3.fromRGB(160,164,178))})
  finish.Transparency=NumberSequence.new(0)
 else
  -- bevel: lit top lip, flat face, shaded foot (reads as a carved plate, not a flat web card)
  finish.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(.05,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(.09,Color3.fromRGB(214,210,200)),ColorSequenceKeypoint.new(.82,Color3.fromRGB(196,192,182)),ColorSequenceKeypoint.new(1,Color3.fromRGB(130,124,116))})
  finish.Transparency=NumberSequence.new(0)
 end
 return x
end
function UI.studs(parent,height,alpha,color)
 local strip=parent:FindFirstChild("StudStrip189")or UI.make("ImageLabel",parent,{Name="StudStrip189"})
 strip.Image=Theme.StudTile;strip.ScaleType=Enum.ScaleType.Tile;strip.TileSize=UDim2.fromOffset((height or 14)*8,(height or 14)*8)
 strip.Size=UDim2.new(1,-8,0,height or 14);strip.Position=UDim2.fromOffset(4,3);strip.BackgroundTransparency=1;strip.BorderSizePixel=0
 strip.ImageTransparency=alpha or 0;strip.ImageColor3=color or Color3.new(1,1,1);strip.Active=false;strip.ZIndex=parent.ZIndex+1
 local c=strip:FindFirstChildOfClass("UICorner")or UI.make("UICorner",strip,{CornerRadius=UDim.new(0,4)})
 return strip
end
function UI.panel(x,raised)
 x:SetAttribute("IronPanel",true)
 return UI.surface(x,raised)
end
function UI.rule(parent,y,width)
 local line=UI.make("Frame",parent,{Name="Ornament",Position=UDim2.new(0,0,0,y),Size=UDim2.new(width or 1,0,0,1),BackgroundColor3=UI.C.Gold,BackgroundTransparency=.6,BorderSizePixel=0})
 UI.make("Frame",line,{Name="Seal",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(5,5),Rotation=45,BackgroundColor3=UI.C.Gold,BorderSizePixel=0})
 return line
end
-- the display fonts have no glyphs for these symbols
local glyphs={["×"]=true,["‹"]=true,["›"]=true,["✓"]=true,["★"]=true,["☆"]=true}
local dangerNames={Sell=true,Disband=true,Demolish=true,SurrenderButton=true}
function UI.button(x,primary)
 if not x:IsA("GuiButton")then return x end
 if primary~=nil then x:SetAttribute("IronPrimary",primary==true)end
 local main=x:GetAttribute("IronPrimary")==true
 local hit=x.Name=="Slider"or x:GetAttribute("IronHitOnly")==true
 local danger=dangerNames[x.Name]==true
 x.AutoButtonColor=false;x.BorderSizePixel=0
 if not hit then
  UI.surface(x,true,main and Theme.PrimaryTransparency or Theme.CardTransparency,Theme.ButtonRadius)
  x.BackgroundColor3=danger and UI.C.DangerSurface or(main or x:GetAttribute("IronSelected"))and UI.C.Selected or UI.C.Raised
  UI.stroke(x,(main or x:GetAttribute("IronSelected"))and UI.C.Accent or UI.C.Edge,(main or x:GetAttribute("IronSelected"))and .1 or .12)
  if not x.Active then x.BackgroundTransparency=.48 end
 end
 if x:IsA("TextButton")then x.Font=glyphs[x.Text]and Enum.Font.BuilderSansBold or UI.Strong;x.TextColor3=danger and UI.C.Red or UI.C.Text;x.TextStrokeColor3=UI.C.Edge;x.TextStrokeTransparency=hit and 1 or .55;x.TextSize=(x.Text=="×"or x.Text=="‹"or x.Text=="›")and math.clamp(x.TextSize,16,24)or math.max(12,math.min(x.TextSize,16))end
 if x:GetAttribute("IronButton")then return x end
 x:SetAttribute("IronButton",true)
 local hovered,pressed=false,false
 local tweens={}
 local function animate(on,down)
  if not x.Parent or hit then return end
  if not x.Active then on=false;down=false end
  local st=x:FindFirstChild("IronEdge")
  local selected=x:GetAttribute("IronSelected")==true
  local mainNow=x:GetAttribute("IronPrimary")==true
  local base=not x.Active and .48 or(mainNow or selected)and Theme.PrimaryTransparency or Theme.CardTransparency
  local duration=UI.reducedMotion()and 0 or(down and .06 or .14)
  for _,t in tweens do t:Cancel()end;tweens={}
  local t=Tween:Create(x,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency=down and .03 or on and .10 or base})
  tweens[#tweens+1]=t;t:Play()
  if st then
   local et=Tween:Create(st,TweenInfo.new(duration),{Color=(on or down or selected or mainNow)and UI.C.Accent or UI.C.Edge,Transparency=not x.Active and .6 or(down and .05 or on and .1 or .12)})
   tweens[#tweens+1]=et;et:Play()
  end
 end
 x.MouseEnter:Connect(function()hovered=true;animate(true,pressed)end)
 x.MouseLeave:Connect(function()hovered=false;pressed=false;animate(false,false)end)
 x.SelectionGained:Connect(function()hovered=true;animate(true,false)end)
 x.SelectionLost:Connect(function()hovered=false;pressed=false;animate(false,false)end)
 x.InputBegan:Connect(function(i)if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then pressed=true;animate(hovered,true)end end)
 x.InputEnded:Connect(function(i)if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then pressed=false;animate(hovered,false)end end)
 x:GetPropertyChangedSignal("Active"):Connect(function()if not x.Active then pressed=false;hovered=false;animate(false,false)end end)
 x.Destroying:Connect(function()for _,t in tweens do t:Cancel()end end)
 return x
end
function UI.selected(x,selected)
 x:SetAttribute("IronSelected",selected==true)
 x.BackgroundColor3=selected and UI.C.Selected or UI.C.Raised
 x.BackgroundTransparency=selected and Theme.PrimaryTransparency or Theme.CardTransparency
 -- selected tabs are gold: dark text on them (gold-on-gold failed contrast)
 if x:IsA("TextButton")then x.TextColor3=selected and UI.C.Ink or UI.C.Muted end
 UI.stroke(x,selected and UI.C.Accent or UI.C.Edge,.12)
end
function UI.input(x)
 UI.surface(x,false,.18,Theme.InputRadius);x.BackgroundColor3=UI.C.Ink
 x.Font=UI.Body;x.TextColor3=UI.C.Text;x.PlaceholderColor3=UI.C.Muted
 if x:GetAttribute("IronInput90")then return end;x:SetAttribute("IronInput90",true)
 x.Focused:Connect(function()UI.stroke(x,UI.C.Accent,.35)end)
 x.FocusLost:Connect(function()UI.stroke(x,UI.C.Highlight,.88)end)
end
function UI.action(parent,name,text,fn,primary)
 local b=UI.make("TextButton",parent,{Name=name,Text=text,Size=UDim2.new(1,0,0,44),TextSize=14,TextWrapped=true})
 UI.button(b,primary);if fn then b.Activated:Connect(fn)end;return b
end
local iconIndex={};for i,k in Theme.IconOrder or{}do iconIndex[k]=i end
-- Minimum text size for a menu root (visual audit fix 9). Layout code often sets TextSize after parenting,
-- so the floor also follows later changes. Call it on menus only: the match HUD keeps its own sizes.
function UI.textFloor(root,min)
 local function floor(x)if not x.TextScaled and x.TextSize<min then x.TextSize=min end end
 local function watch(x)if x:IsA("TextLabel")or x:IsA("TextButton")then floor(x);x:GetPropertyChangedSignal("TextSize"):Connect(function()floor(x)end)end end
 for _,x in root:GetDescendants()do watch(x)end
 root.DescendantAdded:Connect(watch)
end
function UI.icon(parent,kind,size)
 local cell=iconIndex[(Theme.IconAlias or{})[kind]or kind]or iconIndex.Star
 if Theme.IconSheet and Theme.IconSheet~=""and cell then
  local n=Theme.IconCell
  return UI.make("ImageLabel",parent,{Name="Sigil",Size=UDim2.fromOffset(size or 24,size or 24),BackgroundTransparency=1,Image=Theme.IconSheet,ImageRectSize=Vector2.new(n,n),ImageRectOffset=Vector2.new((cell-1)%8*n,(cell-1)//8*n),ScaleType=Enum.ScaleType.Fit})
 end
 local f=UI.make("Frame",parent,{Name="Sigil",Size=UDim2.fromOffset(size or 24,size or 24),BackgroundTransparency=1})
 local function bar(x,y,w,h,rot)
  return UI.make("Frame",f,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),Rotation=rot or 0,BackgroundColor3=UI.C.Gold,BorderSizePixel=0})
 end
 if kind=="Gold"then bar(.2,.2,.56,.56,45);bar(.34,.34,.28,.28,45).BackgroundColor3=UI.C.Panel
 elseif kind=="House"then bar(.23,.45,.54,.4);bar(.24,.18,.52,.1,-35);bar(.47,.18,.52,.1,35);bar(.43,.6,.15,.25).BackgroundColor3=UI.C.Panel
 elseif kind=="Crown"then bar(.15,.62,.7,.15);bar(.16,.3,.15,.4,-14);bar(.43,.18,.14,.48);bar(.68,.3,.15,.4,14)
 elseif kind=="Army"then bar(.44,.08,.12,.76,35);bar(.22,.64,.48,.1,35);bar(.4,.08,.12,.76,-35);bar(.34,.64,.48,.1,-35)
 else bar(.22,.22,.56,.56,45);bar(.34,.34,.32,.32,45).BackgroundColor3=UI.C.Panel end
 return f
end
function UI.skin(root)
 local function apply(x)
  if x:IsA("TextButton")or x:IsA("ImageButton")then UI.button(x)
  elseif x:IsA("TextBox")then UI.input(x)
  elseif x:IsA("TextLabel")then
   if x.Font~=UI.Heading then x.Font=x.TextSize>=22 and UI.Heading or UI.Body end;if x.TextColor3.R>.65 and x.TextColor3.G>.65 and x.TextColor3.B>.65 then x.TextColor3=UI.C.Text end
   if x.Font==UI.Heading then x.TextStrokeColor3=UI.C.Edge;x.TextStrokeTransparency=.35 end
  elseif x:IsA("ScrollingFrame")then x.ScrollBarImageColor3=UI.C.Accent;x.ScrollBarThickness=4 end
 end
 for _,x in root:GetDescendants()do apply(x)end
 return root.DescendantAdded:Connect(apply)
end

-- Sliders commit once on release; listeners are scoped to their row's lifetime.
function UI.slider(parent,name,title,value,commit,options)
 options=options or{}
 local function caption(v)return options.Format and options.Format(v)or(math.floor(v*100+.5).."%")end
 local row=UI.make("Frame",parent,{Name=name,Size=UDim2.new(1,-5,0,88),BackgroundColor3=UI.C.Raised,BorderSizePixel=0});UI.panel(row,true)
 UI.text(row,"Caption",title,14,{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-100,0,25)})
 local number=UI.text(row,"Value",caption(value),20,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.new(1,-90,0,7),Size=UDim2.fromOffset(74,26),TextXAlignment=Enum.TextXAlignment.Right})
 local hit=UI.make("TextButton",row,{Name="Slider",Text="",Position=UDim2.fromOffset(14,37),Size=UDim2.new(1,-28,0,44),BackgroundTransparency=1,AutoButtonColor=false})
 local track=UI.make("Frame",hit,{Name="Track",Position=UDim2.new(0,0,.5,-2),Size=UDim2.new(1,0,0,4),BackgroundColor3=UI.C.Ink,BorderSizePixel=0})
 local fill=UI.make("Frame",track,{Name="Fill",Size=UDim2.fromScale(value,1),BackgroundColor3=UI.C.Gold,BorderSizePixel=0})
 local thumb=UI.make("Frame",track,{Name="Handle",Position=UDim2.fromScale(value,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(12,16),BackgroundColor3=UI.C.Bright,BorderSizePixel=0})
 UI.make("UICorner",thumb,{CornerRadius=UDim.new(0,3)})
 local UIS=game:GetService("UserInputService");local drag;local links={};local current=value
 local function update(x)
  current=math.clamp((x-hit.AbsolutePosition.X)/math.max(1,hit.AbsoluteSize.X),0,1)
  current=math.floor(current*100+.5)/100;fill.Size=UDim2.fromScale(current,1);thumb.Position=UDim2.fromScale(current,.5);number.Text=caption(current);if options.Preview then options.Preview(current)end
 end
 links[#links+1]=hit.InputBegan:Connect(function(i)
  if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=i;update(i.Position.X)end
 end)
 links[#links+1]=UIS.InputChanged:Connect(function(i)
  if drag and(i==drag or i.UserInputType==Enum.UserInputType.MouseMovement)then update(i.Position.X)end
 end)
 links[#links+1]=UIS.InputEnded:Connect(function(i)
  if drag and(i==drag or i.UserInputType==Enum.UserInputType.MouseButton1)then drag=nil;commit(current)end
 end)
 -- pages raise the row's ZIndex after it is built; keep the label, value and track above the row
 local function lift()for _,d in row:GetDescendants()do if d:IsA("GuiObject")then d.ZIndex=row.ZIndex+1 end end end
 lift();links[#links+1]=row:GetPropertyChangedSignal("ZIndex"):Connect(lift)
 row.Destroying:Connect(function()for _,c in links do c:Disconnect()end end)
 return row
end

local modalSet=setmetatable({},{__mode="k"})
local function overlay()
 local player=game.Players.LocalPlayer;if not player then return end
 local any=false;for s in pairs(modalSet)do if s.Parent and s.Visible and s:GetAttribute("NonExclusive")~=true then local root=s:FindFirstAncestorOfClass("ScreenGui");if root and root.Enabled then any=true;break end end end
 player:SetAttribute("RTS_OverlayOpen",any)
 -- a popup's backdrop cannot reach under Roblox's top bar, so a separate full-screen gui dims that strip
 local pg=player:FindFirstChildOfClass("PlayerGui");if not pg then return end
 local top=pg:FindFirstChild("ModalTopDim")
 if not top then top=UI.make("ScreenGui",pg,{Name="ModalTopDim",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=45,Enabled=false})
  UI.make("Frame",top,{Name="Strip",BackgroundColor3=UI.C.Ink,BackgroundTransparency=Theme.OverlayTransparency,BorderSizePixel=0})end
 top.Strip.Size=UDim2.new(1,0,0,game:GetService("GuiService"):GetGuiInset().Y);top.Enabled=any
end
-- popup scale: shrink to fit small screens, grow a little on big ones
function UI.popupScale(vs,w,h)return math.min(math.clamp(vs.Y/900,1,1.3),(vs.X-24)/w,(vs.Y-24)/h)end
function UI.modal(shade,panel)
 modalSet[shade]=true;UI.panel(panel);shade.BackgroundColor3=UI.C.Ink;shade.BackgroundTransparency=Theme.OverlayTransparency
 panel.Active=true -- clicks on the panel never reach the shade
 if shade:IsA("GuiButton")and shade:GetAttribute("NonExclusive")~=true then shade.Activated:Connect(function()shade.Visible=false end)end
 shade:GetPropertyChangedSignal("Visible"):Connect(function()
  if shade.Visible then
   for s in pairs(modalSet)do if s~=shade and s.Parent and s:GetAttribute("NonExclusive")~=true then s.Visible=false end end
   local scale=panel:FindFirstChild("RevealScale")or UI.make("UIScale",panel,{Name="RevealScale"})
   scale.Scale=UI.reducedMotion()and 1 or .985
   Tween:Create(scale,TweenInfo.new(UI.reducedMotion()and 0 or .2,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Scale=1}):Play()
  end
  overlay()
 end)
 local root=shade:FindFirstAncestorOfClass("ScreenGui")
 if root then root:GetPropertyChangedSignal("Enabled"):Connect(function()
  if not root.Enabled and shade.Parent then shade.Visible=false end;overlay()
 end)end
 shade.Destroying:Connect(function()modalSet[shade]=nil;overlay()end)
end
-- Explicit action state, shared by menus instead of silently ignoring a tap.
function UI.enabled(button,enabled,label)
 button.Active=enabled;button.Selectable=enabled
 if label and button:IsA("TextButton")then button.Text=label end
 if button:IsA("TextButton")then
  local caption=button:FindFirstChild("PortraitCaption")
  if caption then caption.TextTransparency=enabled and 0 or .38;button.TextTransparency=1;button.TextStrokeTransparency=1
  else button.TextTransparency=enabled and 0 or .38 end
 end
 local edge=button:FindFirstChild("IronEdge");if edge then edge.Transparency=enabled and .12 or .6 end
 if button:GetAttribute("IronButton")and button.Name~="Slider"then button.BackgroundTransparency=not enabled and .48 or(button:GetAttribute("IronPrimary")or button:GetAttribute("IronSelected"))and Theme.PrimaryTransparency or Theme.CardTransparency end
end
-- RemoteFunction waits are bounded on the client; late responses cannot redraw an old page.
function UI.request(remote,timeout,...)
 if not remote or not remote:IsA("RemoteFunction")then return nil,"Still connecting. Please wait."end
 local args=table.pack(...);local done,ok,result=false,false,nil
 task.spawn(function()ok,result=pcall(function()return remote:InvokeServer(table.unpack(args,1,args.n))end);done=true end)
 local deadline=os.clock()+(timeout or 15)
 repeat task.wait()until done or os.clock()>=deadline
 if not done then return nil,"The server is taking longer than expected. Check your status before trying again."end
 if not ok then return nil,"Connection interrupted. Please try again."end
 return result
end
-- Readability: the display fonts are for headings. Luckiest Guy is all-caps and blurs below 16px,
-- so smaller text uses Fredoka One; anything under 12px uses the plain bold body font (RTSStudSkin189 applies it).
local display={[Enum.Font.LuckiestGuy]=true,[Enum.Font.FredokaOne]=true}
function UI.readableFont(font,size)
 if font==Enum.Font.LuckiestGuy and size<16 then font=Enum.Font.FredokaOne end
 if display[font]and size<12 then font=Enum.Font.BuilderSansBold end
 return font
end
-- self-check
assert(UI.readableFont(Enum.Font.LuckiestGuy,12)==Enum.Font.FredokaOne and UI.readableFont(Enum.Font.LuckiestGuy,10)==Enum.Font.BuilderSansBold and UI.readableFont(Enum.Font.LuckiestGuy,20)==Enum.Font.LuckiestGuy)

return UI
