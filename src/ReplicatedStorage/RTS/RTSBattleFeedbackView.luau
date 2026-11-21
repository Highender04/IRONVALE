local UI=require(script.Parent.IronvaleUI)
-- Team-only information. Indicators are bounded and cleaned on every round transition.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local View={};View.__index=View
local colors={Attack=Color3.fromRGB(231,111,95),Defend=Color3.fromRGB(99,166,214),Help=Color3.fromRGB(233,191,101),Expand=Color3.fromRGB(129,188,117)}
local function make(class,parent,props)local o=Instance.new(class);for k,v in props do o[k]=v end;o.Parent=parent;return o end
local function button(parent,name,text,fn)
 local b=make("TextButton",parent,{Name=name,Text=text,Size=UDim2.new(1,-12,0,40),BackgroundColor3=UI.C.Raised,BorderSizePixel=0,Font=Enum.Font.BuilderSansBold,TextSize=12,TextColor3=UI.C.Text,ZIndex=145})
 make("UICorner",b,{CornerRadius=UDim.new(0,4)});UI.button(b);b.Activated:Connect(fn);return b
end
function View.new(options)
 local self=setmetatable({Options=options,Markers={},Allies={},AllyOpen=false,Alerts={}},View)
 self.Ping=options.Events:WaitForChild("TeamPing")
 local menu=options.Hud.Menu
 local pingButton=button(menu,"TeamPing","Team ping [G]",function()menu.Visible=false;self:toggle()end);pingButton.LayoutOrder=20
 local allyButton=button(menu,"Allies","Allied kingdoms",function()menu.Visible=false;self.AllyOpen=not self.AllyOpen;self:renderAllies()end);allyButton.LayoutOrder=21
 local frame=make("Frame",options.Gui,{Name="TeamPingOptions",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,150),Size=UDim2.fromOffset(206,205),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,Visible=false,ZIndex=144});UI.panel(frame);self.Menu=frame
 make("UIPadding",frame,{PaddingTop=UDim.new(0,6),PaddingLeft=UDim.new(0,6)});make("UIListLayout",frame,{Padding=UDim.new(0,3)})
 for _,kind in {"Attack","Defend","Help","Expand"}do
  local k=kind;local b=button(frame,k,k,function()self.Mode=k;frame.Visible=false;options.Message("Tap ground to ping "..k..". G or Escape cancels.")end);b.TextColor3=colors[k]
 end
 button(frame,"Cancel","Cancel",function()self.Mode=nil;frame.Visible=false end)
 self.AllyFrame=make("Frame",options.Gui,{Name="AlliedKingdoms",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,150),Size=UDim2.fromOffset(226,128),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,Visible=false,ZIndex=144})
 UI.panel(self.AllyFrame)
 local close=button(self.AllyFrame,"Close","ALLIES  ×",function()self.AllyOpen=false;self:renderAllies()end);close.Size=UDim2.new(1,0,0,34)
 self.AllyText=make("TextLabel",self.AllyFrame,{Name="Roster",Position=UDim2.fromOffset(8,38),Size=UDim2.new(1,-16,1,-42),Text="",TextColor3=UI.C.Text,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.BuilderSansMedium,BackgroundTransparency=1,ZIndex=145})
 self.Raid=button(options.Gui,"RaidWarning","",function()
  if self.RaidPosition then options.Camera:peek(self.RaidPosition)end
 end);self.Raid.AnchorPoint=Vector2.new(.5,0);self.Raid.Position=UDim2.new(.5,0,0,150);self.Raid.Size=UDim2.new(.8,0,0,40);make("UISizeConstraint",self.Raid,{MaxSize=Vector2.new(430,40)});self.Raid.Visible=false;self.Raid.TextColor3=colors.Attack
 options.Events:WaitForChild("BattleFeedback").OnClientEvent:Connect(function(data)
  if data.Kind=="Reset"then self:clear()
  elseif data.Kind=="Ping"then self:marker(data)
  elseif data.Kind=="Raid"then
   if typeof(data.Position)=="Vector3"then self.Alerts[data.Id or data.Building]={Position=data.Position,Kind=data.Building,At=os.clock(),Expires=os.clock()+8}end
   self:refreshAlerts()
  elseif data.Kind=="Allies"then self.Allies=data.Players or{};self:renderAllies()end
 end)
 player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()if not options.Playing()then self:clear()end end)
 task.spawn(function()
  while options.Gui.Parent do task.wait(.25)
   self:refreshAlerts()
   if not options.Playing()then continue end
   local size=options.Gui.AbsoluteSize;local y=size.X<620 and 146 or 100
   self.Menu.Position=UDim2.new(1,-12,0,y);self.AllyFrame.Position=UDim2.new(1,-12,0,y)
   for i=#self.Markers,1,-1 do
    local m=self.Markers[i]
    if not m.World.Parent then table.remove(self.Markers,i)end
   end
  end
 end)
 return self
end
function View:refreshAlerts()
 local best,priority,count=nil,-1,0
 for key,item in self.Alerts do
  if os.clock()>item.Expires then self.Alerts[key]=nil
  else count+=1;local rank=item.Kind=="Castle"and 3 or item.Kind=="Farm"and 2 or 1
   if rank>priority or rank==priority and(not best or item.At>best.At)then best=item;priority=rank end
  end
 end
 local message=self.Options.Hud.Refs.Message
 self.Raid.Visible=best~=nil and self.Options.Playing()and player:GetAttribute("RTS_OverlayOpen")~=true and not message.Visible
 if not best then return end
 self.RaidPosition=best.Position
 self.Raid.Text=best.Kind.." under attack"..(count>1 and(" · +"..(count-1).." areas")or"").." · locate"
 self.Raid.AnchorPoint=message.AnchorPoint;self.Raid.Size=message.Size
 self.Raid.Position=message.Position
end
function View:renderAllies()
 self.AllyFrame.Visible=self.AllyOpen and self.Options.Playing()
 local lines={}
 for _,p in self.Allies do lines[#lines+1]=string.format("%s\nCastle %d%% · Troops %d/%d",p.Name,math.floor(100*(p.CastleHealth or 0)/math.max(1,p.CastleMax or 1)),p.Troops or 0,p.Housing or 0)end
 self.AllyText.Text=#lines>0 and table.concat(lines,"\n\n")or"No allied commanders in this mode."
 self.AllyFrame.Size=UDim2.fromOffset(226,math.max(90,42+#lines*50))
end
function View:toggle()self.Mode=nil;self.Menu.Visible=not self.Menu.Visible;self.AllyFrame.Visible=false end
function View:send(pos)
 if not self.Mode then return end
 local kind=self.Mode;self.Mode=nil
 if typeof(pos)=="Vector3"then self.Ping:FireServer(kind,pos)end
end
function View:tap(position,processed)
 if not self.Mode then return false end
 if not processed then
  local ray=workspace.CurrentCamera:ViewportPointToRay(position.X,position.Y)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=player.Character and{player.Character}or{}
  local hit=workspace:Raycast(ray.Origin,ray.Direction*3000,params)
  if hit then self:send(hit.Position)end
 end
 return true
end
function View:consume(input,processed)
 if not self.Options.Playing()or UIS:GetFocusedTextBox()then return false end
 if input.UserInputType==Enum.UserInputType.MouseButton3 and not processed then
  self.Mode="Help";return self:tap(UIS:GetMouseLocation(),false)
 end
 if input.KeyCode==Enum.KeyCode.G and not processed then self:toggle();return true end
 if self.Mode and input.KeyCode==Enum.KeyCode.Escape then self.Mode=nil;self.Menu.Visible=false;return true end
 if not self.Mode then return false end
 if input.UserInputType==Enum.UserInputType.MouseButton1 then return self:tap(UIS:GetMouseLocation(),processed)end
 return input.UserInputType==Enum.UserInputType.Touch
end
function View:marker(data)
 if not self.Options.Playing()or typeof(data.Position)~="Vector3"then return end
 while #self.Markers>=12 do local m=table.remove(self.Markers,1);m.World:Destroy()end
 local color=colors[data.Type]or colors.Help
 local marker=make("Part",workspace,{Name="RTSTeamPing",Size=Vector3.new(.16,7,7),Shape=Enum.PartType.Cylinder,CFrame=CFrame.new(data.Position+Vector3.new(0,.4,0))*CFrame.Angles(0,0,math.pi/2),Color=color,Material=Enum.Material.Neon,Transparency=.35,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
 local billboard=make("BillboardGui",marker,{Size=UDim2.fromOffset(180,44),StudsOffsetWorldSpace=Vector3.new(0,6,0),AlwaysOnTop=true,MaxDistance=800})
 make("TextLabel",billboard,{Size=UDim2.fromScale(1,1),BackgroundColor3=UI.C.Panel,BackgroundTransparency=.12,Text=data.Name.." · "..data.Type,TextColor3=color,TextSize=13,Font=Enum.Font.FredokaOne,TextWrapped=true})
 game:GetService("TweenService"):Create(marker,TweenInfo.new(.5,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,2,true),{Size=Vector3.new(.16,10,10),Transparency=.65}):Play()
 require(script.Parent.RTSAudio).new():play("Result",data.Position)
 table.insert(self.Markers,{World=marker,Position=data.Position});Debris:AddItem(marker,8)
end
function View:clear()
 for _,m in self.Markers do m.World:Destroy()end
 self.Alerts={};self.Markers={};self.Mode=nil;self.Menu.Visible=false;self.AllyOpen=false;self.AllyFrame.Visible=false;self.Raid.Visible=false
end
return View
