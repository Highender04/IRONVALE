-- Home/lobby presentation only. No battlefield HUD, shared theme or gameplay logic is changed.
local UI=require(script.Parent.IronvaleUI)
local Tween=game:GetService("TweenService")
local TextService=game:GetService("TextService")
local Home={};Home.__index=Home
local Modes=require(script.Parent.RTSMatchModes86)
local Progression=require(script.Parent.RTSProgressionRules87)
local Appearance=require(script.Parent.RTSProfileAppearance88)
local Titles=require(script.Parent.RTSEarnedTitles)
local Visual=require(script.Parent.RTSHomeVisuals88)
local T=table.clone(require(script.Parent.RTSInterfaceTheme90).Home)
T.Accent=T.Gold
local function make(class,parent,props)
 local x=Instance.new(class);for k,v in props do x[k]=v end;x.Parent=parent;return x
end
local function text(parent,name,value,size,props)
 local p={Name=name,Text=value or"",Font=Enum.Font.BuilderSansMedium,TextSize=size,TextColor3=T.Text,BackgroundTransparency=1,BorderSizePixel=0,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=parent.ZIndex+1}
 for k,v in props or{}do p[k]=v end
 return make("TextLabel",parent,p)
end
local function edge(parent,color,transparency)
 return make("UIStroke",parent,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=color or T.Line,Transparency=transparency or .5,Thickness=1})
end
local function button(parent,name,value,callback,primary)
 local b=make("TextButton",parent,{Name=name,Text=value,Font=Enum.Font.BuilderSansBold,TextSize=15,TextColor3=T.Text,BackgroundColor3=primary and T.Selected or T.Raised,BorderSizePixel=0,AutoButtonColor=false,TextWrapped=true,ZIndex=parent.ZIndex+1})
 Visual.glass(b,{Color=primary and T.Selected or T.Raised,Transparency=primary and .04 or .13,Accent=primary and T.Accent or nil,Strong=primary,Radius=12})
 Visual.hover(b)
 if callback then b.Activated:Connect(function()if b.Active then callback()end end)end
 return b
end
local function enable(b,on)
 b.Active=on;b.Interactable=on;b.Selectable=on;b.TextTransparency=on and 0 or .4
end
local function clear(parent)
 for _,x in parent:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
end
local function flow(parent,gap)
 make("UIListLayout",parent,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,gap or 10)})
 make("UIPadding",parent,{PaddingRight=UDim.new(0,6),PaddingBottom=UDim.new(0,8)})
end
function Home.new(o)
 local self=setmetatable({O=o,Mode="1v1",SoloFormat="1v1",Difficulty="Normal",NavButtons={},PageScroll={}},Home)
 local root=make("Frame",o.Gui,{Name="IronvaleHome83",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,Active=false,ZIndex=5});self.Root=root
 -- Backgrounds intentionally ignore insets; interactive controls keep their existing safe area.
 local previous=o.Gui.Parent:FindFirstChild("IRONVALEHomeBackdrop85");if previous then previous:Destroy()end
 local backdrop=make("ScreenGui",o.Gui.Parent,{Name="IRONVALEHomeBackdrop85",ResetOnSpawn=false,DisplayOrder=o.Gui.DisplayOrder-1,Enabled=false,ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false});self.Backdrop=backdrop
 local field=make("Frame",backdrop,{Name="FullBleed",Size=UDim2.fromScale(1,1),BorderSizePixel=0,BackgroundTransparency=1})
 local veil=make("Frame",field,{Name="LeftFalloff",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(10,12,14),BorderSizePixel=0})
 make("UIGradient",veil,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.015),NumberSequenceKeypoint.new(.22,.045),NumberSequenceKeypoint.new(.43,.46),NumberSequenceKeypoint.new(.72,.92),NumberSequenceKeypoint.new(1,.97)})})
 local top=make("Frame",field,{Name="TopVignette",Size=UDim2.new(1,0,.28,0),BackgroundColor3=Color3.fromRGB(8,10,13),BorderSizePixel=0})
 make("UIGradient",top,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)})})
 local lower=make("Frame",field,{Name="BottomVignette",AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,.27,0),BackgroundColor3=Color3.fromRGB(8,10,13),BorderSizePixel=0})
 make("UIGradient",lower,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,.45)})})
 self.PageField=make("Frame",field,{Name="FullPageBackground87",Size=UDim2.fromScale(1,1),BackgroundColor3=T.Ink,BackgroundTransparency=.4,BorderSizePixel=0,Visible=false,Active=false,ZIndex=3})
 make("UIGradient",self.PageField,{Rotation=20,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(1,.24)})})
 o.Gui:GetPropertyChangedSignal("Enabled"):Connect(function()if backdrop.Parent then backdrop.Enabled=root.Visible and o.Gui.Enabled end end)
 root.Destroying:Connect(function()if backdrop.Parent then backdrop:Destroy()end end)
 self.Wordmark=make("Frame",root,{Name="Wordmark",BackgroundTransparency=1,ZIndex=8})
 self.Letters={}
 for i,char in {"I","R","O","N","V","A","L","E"}do
  self.Letters[i]=text(self.Wordmark,"Letter_"..i,char,60,{Font=Enum.Font.LuckiestGuy,TextColor3=T.Text,TextWrapped=false,TextYAlignment=Enum.TextYAlignment.Center})
 end
 self.Subtitle=text(root,"Genre","MEDIEVAL STRATEGY",12,{TextColor3=Color3.fromRGB(194,174,134),ZIndex=8})
 self.Rule=make("Frame",root,{Name="SignatureRule",BackgroundColor3=T.Gold,BackgroundTransparency=.1,BorderSizePixel=0,ZIndex=8})
 self.Nav=make("ScrollingFrame",root,{Name="HomeNavigation",BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=2,ScrollBarImageColor3=T.Gold,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=8});self.Nav.AutomaticCanvasSize=Enum.AutomaticSize.None
 self.Utilities=make("Frame",root,{Name="UtilityNavigation",BackgroundTransparency=1,ZIndex=8})
 local choices={{"Play","Multiplayer"},{"Practice","Singleplayer"},{"Party","Play with friends"},{"Perks","Playstyles"},{"People","Commanders"},{"Contracts","Daily orders"},{"Profile","My profile"},{"Guide","How to play"},{"Settings","Settings"}}
 for i,d in choices do
  -- The landing menu uses typography and focus marks, not a stack of dashboard cards.
  local b=make("TextButton",i<=6 and self.Nav or self.Utilities,{Name=d[1],Text=d[2],Font=i<=2 and Enum.Font.LuckiestGuy or Enum.Font.BuilderSansBold,TextSize=i<=2 and 30 or 16,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=i==1 and T.Gold or T.Text,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,BackgroundColor3=T.Raised,BorderSizePixel=0,AutoButtonColor=false,LayoutOrder=i,Size=UDim2.new(1,-6,0,i<=2 and 56 or 46),ZIndex=9})
  make("UIPadding",b,{PaddingLeft=UDim.new(0,16),PaddingRight=UDim.new(0,22)})
  if i<=6 then
   local mark=make("Frame",b,{Name="FocusMark",Position=UDim2.new(0,-10,.5,-8),Size=UDim2.fromOffset(2,16),BackgroundColor3=T.Gold,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=10})
   local function focus(on)
    if not b.Active then return end
    local selected=self.Page==d[1]or(d[1]=="Perks"and self.Page=="PerkDetail")or(d[1]=="Profile"and self.Page=="Customize")
    Tween:Create(b,TweenInfo.new(.16),{TextColor3=(on or selected)and T.Accent or(i==1 and T.Gold or T.Text),BackgroundTransparency=on and .88 or 1}):Play()
    Tween:Create(mark,TweenInfo.new(.16),{BackgroundTransparency=(on or selected)and .1 or 1}):Play()
   end
   b.MouseEnter:Connect(function()focus(true)end);b.MouseLeave:Connect(function()focus(false)end)
   b.SelectionGained:Connect(function()focus(true)end);b.SelectionLost:Connect(function()focus(false)end)
   b.InputBegan:Connect(function(input)if input.UserInputType==Enum.UserInputType.Touch then focus(true)end end)
   b.InputEnded:Connect(function(input)if input.UserInputType==Enum.UserInputType.Touch then focus(false)end end)
  else
   local utility=i-7;b.Position=UDim2.new(utility/3,0,0,0);b.Size=UDim2.new(1/3,-2,0,44);b.TextSize=12;b.TextXAlignment=Enum.TextXAlignment.Left
   local padding=b:FindFirstChildOfClass("UIPadding");padding.PaddingLeft=UDim.new();padding.PaddingRight=UDim.new()
   b.TextColor3=T.Muted
  end
  b.Activated:Connect(function()
   if d[1]=="Practice"then o.Navigate("Practice")
   elseif d[1]=="Play"then o.Navigate("Play")
   elseif d[1]=="Profile"then self.PublicProfile=nil;o.Navigate("Profile")
   else o.Navigate(d[1])end
  end)
  self.NavButtons[d[1]]=b
 end
 self.PlayerName=text(root,"PlayerName",o.Player.DisplayName,14,{Font=Enum.Font.BuilderSansBold,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=8})
 self.PlayerMeta=text(root,"PlayerStanding","",12,{TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=8})
 self.Explore=button(root,"Explore","Explore lobby",o.Explore);self.Explore.BackgroundTransparency=1
 local exploreEdge=self.Explore:FindFirstChildOfClass("UIStroke");if exploreEdge then exploreEdge.Transparency=1 end
 self.Version=text(root,"Version","PRIVATE PLAYTEST",10,{TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=8})
 self.Status=text(root,"ConnectionStatus","",12,{TextColor3=T.Muted,ZIndex=8})
 self.PagePanel=make("Frame",root,{Name="HomePage",BackgroundColor3=T.Panel,BackgroundTransparency=.02,BorderSizePixel=0,ZIndex=10,Visible=false});edge(self.PagePanel,T.Line,.6)
 make("Frame",self.PagePanel,{Name="TopRule",Size=UDim2.new(1,0,0,1),BackgroundColor3=T.Gold,BackgroundTransparency=.35,BorderSizePixel=0,ZIndex=11})
 self.PageTitle=text(self.PagePanel,"Title","",34,{TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(24,18),Size=UDim2.new(1,-112,0,42),ZIndex=11})
 self.PageHint=text(self.PagePanel,"Subtitle","",13,{Position=UDim2.fromOffset(24,63),Size=UDim2.new(1,-48,0,36),TextColor3=T.Muted,ZIndex=11})
 self.Notice=text(self.PagePanel,"InlineNotice","",12,{TextColor3=T.Accent,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=12})
 self.Wallet=text(self.PagePanel,"RoyalGold","",14,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=12})
 make("UIPadding",self.Wallet,{PaddingRight=UDim.new(0,32)});local coin=UI.icon(self.Wallet,"RoyalGold",28);coin.AnchorPoint=Vector2.new(1,.5);coin.Position=UDim2.new(1,32,.5,0);coin.ZIndex=13
 self.Back=button(self.PagePanel,"Back","Home",function()o.Navigate("Home")end);self.Back.Position=UDim2.new(1,-84,0,20);self.Back.Size=UDim2.fromOffset(64,44);self.Back.TextSize=13
 self.Content=make("ScrollingFrame",self.PagePanel,{Name="PageContent",Position=UDim2.fromOffset(24,112),Size=UDim2.new(1,-48,1,-136),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarImageColor3=T.Gold,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=11});flow(self.Content,10)
 self.Footer=make("Frame",self.PagePanel,{Name="PageActions",Position=UDim2.new(0,24,1,-80),Size=UDim2.new(1,-48,0,64),BackgroundTransparency=1,ZIndex=12,Visible=false})
 self.CTA=button(self.Footer,"PrimaryAction","",function()if self.Primary then self.Primary()end end,true);self.CTA.Size=UDim2.new(1,0,0,46)
 self.Footnote=text(self.Footer,"Explanation","",11,{Position=UDim2.fromOffset(0,48),Size=UDim2.new(1,0,0,18),TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Center})
 self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  self:layout();self.ResizeRevision=(self.ResizeRevision or 0)+1;local revision=self.ResizeRevision
  task.delay(.1,function()if self.Root.Parent and self.ResizeRevision==revision and self.Data and self.Page~="Home"then self:render(self.Page,self.Data)end end)
 end)
 local presence={}
 local function refreshPeople()
  if not self.Root.Parent or (self.Page~="People" and self.Page~="Party") or self.PresenceRefreshQueued then return end
  self.PresenceRefreshQueued=true;task.defer(function()self.PresenceRefreshQueued=false;if self.Root.Parent and (self.Page=="People" or self.Page=="Party") then self.O.Refresh()end end)
 end
 local function watch(p)
  local connections={}
  for _,attribute in {"RTS_ProfileStatus","RTS_Level",Titles.Attribute}do connections[#connections+1]=p:GetAttributeChangedSignal(attribute):Connect(refreshPeople)end
  presence[p]=connections
 end
 local function forget(p)for _,connection in presence[p]or{}do connection:Disconnect()end;presence[p]=nil end
 for _,p in game.Players:GetPlayers()do watch(p)end
 local joins=game.Players.PlayerAdded:Connect(function(p)watch(p);refreshPeople()end)
 local leaves=game.Players.PlayerRemoving:Connect(function(p)forget(p);refreshPeople()end)
 root.Destroying:Connect(function()joins:Disconnect();leaves:Disconnect();for p in presence do forget(p)end end)
 self.Shell=require(script.Parent.RTSHomeShell112).new(self)
 return self
end
function Home:setVisible(on)
 local changed=self.Root.Visible~=on
 self.Root.Visible=on;self.Backdrop.Enabled=on and self.O.Gui.Enabled
 self.O.Player:SetAttribute("RTS_HomePage",on and(self.Page or"Home")or"Home")
 if changed and on and self.Page=="Home"then Visual.intro(self.Wordmark,self.Nav,self.O.Player:GetAttribute("RTS_ReducedMotion")==true)end
end
function Home:fitWordmark(size,available)
 local key=tostring(size)..":"..tostring(available)
 if self.WordmarkKey==key then return end;self.WordmarkKey=key
 local function measure(fontSize)
  local sum=0;for _,glyph in self.Letters do sum+=TextService:GetTextSize(glyph.Text,fontSize,Enum.Font.LuckiestGuy,Vector2.new(1000,1000)).X end
  return sum+2*7
 end
 local width=measure(size)
 if width>available then size=math.max(24,math.floor(size*available/width));width=measure(size)end
 local x=0;for _,glyph in self.Letters do
  local gw=TextService:GetTextSize(glyph.Text,size,Enum.Font.LuckiestGuy,Vector2.new(1000,1000)).X
  glyph.TextSize=size;glyph.Position=UDim2.fromOffset(x,0);glyph.Size=UDim2.fromOffset(gw+1,size+12);x+=gw+2
 end
 self.Wordmark.Size=UDim2.fromOffset(width,size+12)
end
function Home:message(value)
 self.Message=tostring(value or"");self.MessageUntil=os.clock()+8
 if self.Message=="Choose a covenant, then find a battle."then self.Message=""end
 self.Status.Text=self.Message;if self.Notice then self.Notice.Text=self.Message end
end
function Home:nextOrder()
 self.Order=(self.Order or 0)+1;return self.Order
end
function Home:row(title,body,callback,options)
 options=options or{}
 local width=math.max(180,self.PagePanel.Size.X.Offset-90)
 local th=math.max(24,TextService:GetTextSize(title,16,Enum.Font.BuilderSansBold,Vector2.new(width,1000)).Y+2)
 local bh=body and body~=""and TextService:GetTextSize(body,14,Enum.Font.BuilderSansMedium,Vector2.new(width,4000)).Y or 0
 local h=math.max(options.Height or 0,th+bh+30)
 local row=callback and button(self.Content,options.Name or"Action","",callback,options.Primary)or make("Frame",self.Content,{Name=options.Name or"Information",BackgroundColor3=T.Raised,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=12})
 row.Size=UDim2.new(1,-6,0,h);row.LayoutOrder=options.Order or self:nextOrder()
 if callback then row.BackgroundTransparency=options.Primary and .12 or .28 end
 text(row,"Title",title,16,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(14,12),Size=UDim2.new(1,-40,0,th),TextColor3=T.Text})
 if bh>0 then text(row,"Description",body,14,{Position=UDim2.fromOffset(14,18+th),Size=UDim2.new(1,-28,0,bh),TextYAlignment=Enum.TextYAlignment.Top,TextColor3=options.Primary and Color3.fromRGB(212,229,232)or T.Muted})end
 if callback then text(row,"Arrow","›",22,{Position=UDim2.new(1,-28,0,10),Size=UDim2.fromOffset(20,28),TextColor3=options.Primary and T.Text or T.Gold})end
 return row
end
function Home:section(value)
 local short=self.Root.AbsoluteSize.Y<480
 local x=make("Frame",self.Content,{Name="Section_"..value,BackgroundTransparency=1,Size=UDim2.new(1,-8,0,short and 24 or 38),LayoutOrder=self:nextOrder(),ZIndex=12})
 text(x,"Label",string.upper(value),11,{TextColor3=self.Page=="Perks"and T.Accent or T.Gold,Position=UDim2.fromOffset(0,short and 2 or 11),Size=UDim2.new(1,0,0,20)})
 make("Frame",x,{Name="Rule",Position=UDim2.new(0,0,1,-1),Size=UDim2.new(1,0,0,1),BorderSizePixel=0,BackgroundColor3=T.Line,BackgroundTransparency=.65,ZIndex=13})
 return x
end
function Home:perkLocked()
 local p=self.O.Player
 return p:GetAttribute("RTS_Queued")==true or(self.Data.Queue and self.Data.Queue.Status~="Idle")or(p:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"
end
-- Story mode: a campaign board. Six chapter tiles (own colour, numeral and icon; locked / open / won)
-- on a progress track, and a detail card for the picked chapter with its story, goal and a Begin button.
local ROMAN={"I","II","III","IV","V","VI","VII","VIII","IX","X"}
local STORY_LOOK={C1={Color3.fromRGB(96,140,62),"Wheat"},C2={Color3.fromRGB(92,132,170),"Tower"},C3={Color3.fromRGB(150,62,50),"Sword"},
 C4={Color3.fromRGB(176,136,56),"Flag"},C5={Color3.fromRGB(196,94,36),"Flame"},C6={Color3.fromRGB(116,78,150),"Crown"}}
local PIPS={Easy=1,Normal=2,Hard=3}
function Home:renderStory()
 local Campaign=require(script.Parent.RTSCampaign)
 local done=self.Data.Profile and self.Data.Profile.Campaign or{}
 local won=0;for _,c in Campaign.Chapters do if done[c.Id]then won+=1 end end
 self:section(string.format("Story · %s",Campaign.Name))
 -- default pick: the next chapter to win, else the last one
 local pick=Campaign.ById[self.StoryPick or""]
 if not pick or not Campaign.unlocked(done,pick.Id)then
  pick=Campaign.Chapters[#Campaign.Chapters]
  for _,c in Campaign.Chapters do if Campaign.unlocked(done,c.Id)and not done[c.Id]then pick=c;break end end
 end
 self.StoryPick=pick.Id
 local width=math.max(300,self.PagePanel.Size.X.Offset-96)
 local cols=width>=620 and #Campaign.Chapters or 3
 local gap=10
 local tileW=math.floor((width-gap*(cols-1))/cols);local tileH=cols>3 and 132 or 112
 local rows=math.ceil(#Campaign.Chapters/cols)
 local board=make("Frame",self.Content,{Name="StoryBoard",BackgroundTransparency=1,Size=UDim2.new(1,-6,0,30+rows*(tileH+gap)),LayoutOrder=self:nextOrder(),ZIndex=12})
 -- progress: "2 of 6 chapters won" with a gold bar
 text(board,"Progress",string.format("%d of %d chapters won%s",won,#Campaign.Chapters,won==#Campaign.Chapters and" · Hero of Ironvale"or""),13,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.new(.5,0,0,18)})
 local track=make("Frame",board,{Name="Track",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,6),Size=UDim2.new(.5,-8,0,6),BackgroundColor3=Color3.fromRGB(40,36,30),BorderSizePixel=0,ZIndex=13})
 make("UICorner",track,{CornerRadius=UDim.new(1,0)})
 local fill=make("Frame",track,{Size=UDim2.fromScale(won/#Campaign.Chapters,1),BackgroundColor3=T.Gold,BorderSizePixel=0,ZIndex=14});make("UICorner",fill,{CornerRadius=UDim.new(1,0)})
 for i,c in Campaign.Chapters do
  local open=Campaign.unlocked(done,c.Id);local beaten=done[c.Id]==true;local chosen=c==pick
  local look=STORY_LOOK[c.Id]or{T.Raised,"Star"}
  local col,row=(i-1)%cols,math.floor((i-1)/cols)
  local tile=button(board,"Chapter_"..c.Id,"",open and function()self.StoryPick=c.Id;self:render(self.Page,self.Data)end or nil,chosen)
  tile.Position=UDim2.fromOffset(col*(tileW+gap),30+row*(tileH+gap));tile.Size=UDim2.fromOffset(tileW,tileH)
  tile.BackgroundColor3=open and look[1]:Lerp(Color3.fromRGB(18,16,14),chosen and .25 or .55)or Color3.fromRGB(26,24,22)
  if not open then enable(tile,false)end
  local stroke=tile:FindFirstChildWhichIsA("UIStroke")or edge(tile)
  stroke.Color=chosen and T.Gold or(open and look[1]or T.Line);stroke.Thickness=chosen and 3 or 1;stroke.Transparency=chosen and 0 or .35
  text(tile,"Numeral",ROMAN[i]or tostring(i),30,{Font=Enum.Font.LuckiestGuy,TextColor3=open and Color3.fromRGB(250,240,214)or Color3.fromRGB(90,84,76),Position=UDim2.fromOffset(12,8),Size=UDim2.fromOffset(60,36)})
  local icon=UI.icon(tile,open and look[2]or"Hourglass",30);icon.Position=UDim2.new(1,-40,0,10);icon.ZIndex=tile.ZIndex+1
  if not open and icon:IsA("ImageLabel")then icon.ImageTransparency=.6 end
  text(tile,"Name",open and c.Title or"Locked",15,{Font=Enum.Font.BuilderSansBold,TextColor3=open and T.Text or T.Muted,Position=UDim2.new(0,12,1,-58),Size=UDim2.new(1,-20,0,36),TextYAlignment=Enum.TextYAlignment.Bottom})
  -- difficulty pips, or the won stamp
  if beaten then
   text(tile,"Won","✓ WON",12,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Position=UDim2.new(0,12,1,-20),Size=UDim2.new(1,-20,0,14)})
  elseif open then
   for p=1,3 do make("Frame",tile,{Name="Pip"..p,Position=UDim2.new(0,12+(p-1)*12,1,-17),Size=UDim2.fromOffset(8,8),BorderSizePixel=0,ZIndex=tile.ZIndex+1,
    BackgroundColor3=p<=(PIPS[c.Difficulty]or 1)and T.Gold or Color3.fromRGB(70,64,56)})end
  end
 end
 -- detail card for the picked chapter
 local beaten=done[pick.Id]==true
 local card=make("Frame",self.Content,{Name="StoryDetail",BackgroundColor3=(STORY_LOOK[pick.Id]or{T.Raised})[1]:Lerp(Color3.fromRGB(14,13,12),.72),BorderSizePixel=0,
  Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UICorner",card,{CornerRadius=UDim.new(0,12)});edge(card,(STORY_LOOK[pick.Id]or{T.Line})[1],.2)
 make("UIPadding",card,{PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18),PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,16)})
 make("UIListLayout",card,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
 text(card,"Kicker","CHAPTER "..(ROMAN[pick.Number]or pick.Number),12,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.new(1,0,0,14),LayoutOrder=1})
 text(card,"Title",pick.Title,30,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,34),LayoutOrder=2})
 text(card,"Story",pick.Story,15,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=Color3.fromRGB(226,218,200),LayoutOrder=3})
 text(card,"Goal","Goal · "..pick.Goal,14,{Font=Enum.Font.BuilderSansBold,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=T.Text,LayoutOrder=4})
 local facts={pick.Difficulty,pick.Mode=="Singleplayer2v2"and"2v2 with an ally"or"1v1",beaten and"Won · replay for fun"or("+"..pick.Reward.." Royal Gold"..(pick.Final and" · Hero title + royal King skin"or""))}
 text(card,"Facts",table.concat(facts,"   ·   "),13,{Size=UDim2.new(1,0,0,16),TextColor3=T.Muted,LayoutOrder=5})
 local go=button(card,"BeginChapter",(beaten and"Replay chapter "or"Begin chapter ")..(ROMAN[pick.Number]or pick.Number),not self.Data.Busy and function()self.O.StartChapter(pick.Id)end or nil,true)
 go.Size=UDim2.new(1,0,0,46);go.TextSize=18;go.LayoutOrder=6
 if self.Data.Busy then enable(go,false)end
 self:section("Skirmish")
end
function Home:renderPlay(solo)
 local d=self.Data;local q=d.Queue or{Status="Idle"}
 self.Footer.Visible=true
 if q.Status~="Idle"then
  self:row(Modes.label(q.Mode),q.Message or(Modes.isSolo(q.Mode)and"Preparing your battle with bots."or"Searching for commanders across servers."))
  local joining=q.Status=="Joining"
  self.QueueTime=self:row(joining and "Sending your request…" or "Preparing…","You can browse your profile and orders while matchmaking runs.")
  self:row("Your playstyle is locked","Leave the queue before choosing a different playstyle.",function()self.O.Navigate("Perks")end)
  local canCancel=q.CanCancel==true
  self.CTA.Text=joining and "Joining queue…" or canCancel and "Leave queue" or "Connecting…"
  enable(self.CTA,canCancel and not d.Busy)
  self.Footnote.Text=canCancel and "Cancels matchmaking for your whole party." or ""
  self.Primary=canCancel and self.O.CancelQueue or nil
  return
 end
 local party = d.Lobby and d.Lobby.MyParty
 local profileStatus = d.Profile and d.Profile.Status or "Loading"
 local partySize=party and (party.MemberCount or #(party.Members or {})) or 1
 local partyLeads=not party or d.Lobby.MyPartyLeader==true
 local canPlaySolo=partySize<=1
 local hasDuel = not d.BattleFormats or d.BattleFormats["1v1"] and d.BattleFormats["1v1"].Available
 local isNew = (d.Profile and d.Profile.Matches or 0) == 0
 if solo and canPlaySolo and partyLeads and (profileStatus=="Ready" or profileStatus=="Guest") then self:renderStory() end
 if hasDuel and canPlaySolo and partyLeads and (solo or isNew) and (profileStatus=="Ready" or profileStatus=="Guest") then
  self:row("1v1 vs AI","Play one Easy opponent. Optional hints guide your first Farm, troops and fight.",not d.Busy and function()
   self.O.Join("Singleplayer",true,"Easy")
  end or nil,{Primary=true,Name="GuidedDuel"})
 end
 if not solo and partyLeads and partySize>Modes.teamSize(self.Mode) then
  self.Mode=partySize==2 and "2v2" or "3v3"
 end
 local swift=not solo and self.Speed=="Swift"
 if swift and partyLeads and partySize>(Modes.teamSize(self.SwiftMode or"Swift1v1")or 1)then
  self.SwiftMode=partySize==2 and"Swift2v2"or self.SwiftMode
 end
 local format=solo and self.SoloFormat or swift and(self.SwiftMode or"Swift1v1")or self.Mode
 if not solo then
  -- Swiftplay: same battlefields, faster economy and training, and a starting army.
  self:section("Match speed")
  local speedRow=make("Frame",self.Content,{Name="MatchSpeed",Size=UDim2.new(1,-6,0,48),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  for i,id in {"Standard","Swift"}do
   local b=button(speedRow,id,id=="Swift"and"Swiftplay"or"Standard",function()self.Speed=id;self.O.Refresh()end,(self.Speed or"Standard")==id)
   b.Position=UDim2.new((i-1)/2,0,0,0);b.Size=UDim2.new(1/2,-6,0,44)
  end
  if swift then
   local rules=self.O.C.Match.Swiftplay
   self:row("Swiftplay rules",string.format("Troops train %dx faster, all income is %dx, and you start with %dx gold plus Builders, Swordsmen, Spearmen and Bowmen beside your King.",math.floor(1/rules.TrainTimeMultiplier+.5),rules.IncomeMultiplier,rules.StartingGoldMultiplier))
  end
 end
 self:section(solo and"Battle size · bot teams"or swift and"Swiftplay · battle size"or"Battle size · human teams")
 local shortCards=self.Root.AbsoluteSize.Y<480
 local compactCards=self.PagePanel.Size.X.Offset<600
 local cardHeight=shortCards and 54 or compactCards and 124 or 110
 local modes=make("Frame",self.Content,{Name=solo and"SingleplayerFormats"or"MultiplayerFormats",Size=UDim2.new(1,-6,0,cardHeight),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",modes,{CellSize=UDim2.new(1/3,-7,0,cardHeight),CellPadding=UDim2.fromOffset(10,0),SortOrder=Enum.SortOrder.LayoutOrder})
 local formats=d.BattleFormats
 for i,id in(swift and Modes.SwiftFormats or Modes.Formats)do
  local size=Modes.teamSize(id);local yes=format==id
  local ffa=Modes.isFreeForAll(id)
  local available=not formats or formats[id]and formats[id].Available
  local b=button(modes,id,"",function()if solo then self.SoloFormat=id elseif swift then self.SwiftMode=id else self.Mode=id end;self.O.Refresh()end);b.LayoutOrder=i
  b.BackgroundColor3=yes and T.Selected or T.Raised
  local st=b:FindFirstChildOfClass("UIStroke");st.Color=yes and T.Accent or T.Line;st.Transparency=yes and .15 or .8
  make("Frame",b,{Name="SelectionBar",Size=UDim2.new(0,2,1,0),BorderSizePixel=0,BackgroundColor3=T.Accent,Visible=yes,ZIndex=14})
  text(b,"Format",Modes.short(id),shortCards and 26 or 32,{Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(12,shortCards and 2 or 7),Size=UDim2.new(1,-24,0,shortCards and 28 or 38),TextColor3=yes and T.Accent or T.Text})
  text(b,"Description",solo and(size==1 and"You vs 1 bot"or string.format("You + %d ally bot%s\nvs %d bots",size-1,size==2 and""or"s",size))or ffa and"6 players · every kingdom for itself"or size==1 and"1 player per team"or string.format("%d players per team",size),12,{Position=UDim2.fromOffset(12,shortCards and 29 or 47),Size=UDim2.new(1,-24,0,shortCards and 20 or 42),TextColor3=T.Muted})
  if not solo and partySize>size then
   enable(b,false)
   b.Description.Text=ffa and"Solo only"or"Party too large"
  elseif not available then
   local desc=b:FindFirstChild("Description");desc.Text="Map needed";desc.TextColor3=T.Muted
  elseif shortCards then
   b.Description.Text=solo and(size==1 and"1 opponent"or(size-1).." allies · "..size.." foes")or ffa and"6 players"or size.." per team"
  end
 end
 if solo then
  self:section("Bot difficulty · both teams")
  local row=make("Frame",self.Content,{Name="Difficulty",Size=UDim2.new(1,-6,0,48),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  for i,id in {"Easy","Normal","Hard"}do
   local b=button(row,id,id,function()self.Difficulty=id;self.O.Refresh()end,id==self.Difficulty)
   b.Position=UDim2.new((i-1)/3,0,0,0);b.Size=UDim2.new(1/3,-6,0,44)
  end
  self:row("Your team",Modes.teamSize(format)==1 and"Command your kingdom against one bot."or("Command your kingdom alongside "..(Modes.teamSize(format)-1).." allied bots. All other seats are bots; no other players are required."))
 end
 local id=self.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums";local perk=self.O.C.King.Perks[id]
 self:section("Your playstyle")
 self:row(perk and perk.Name or"Choose playstyle",(perk and perk.Playstyle or"Choose your strategic identity").."\nChange before starting; it stays locked during the match.",function()self.O.Navigate("Perks")end)
 local profileReady=profileStatus=="Ready"or profileStatus=="Guest"and solo
 local mapReady=not formats or formats[format]and formats[format].Available
 local partyReady=partyLeads and (not solo or canPlaySolo)
 if not mapReady then
  self:row(Modes.label(format).." is unavailable","There is no playable "..Modes.label(format).." battlefield yet. Choose another available format.")
 end
 if not partyLeads then
  self:row("Your party leader starts matchmaking","Stay with your party while the leader chooses a battle.",function()self.O.Navigate("Party")end)
 elseif solo and not canPlaySolo then
  self:row("Singleplayer needs one player","Leave your party to play with bots, or choose Multiplayer to play with friends.",function()self.O.Navigate("Party")end)
 end
 self.CTA.Text=d.Busy and "Contacting the server…" or not partyLeads and "Waiting for party leader"
  or not mapReady and ("No "..Modes.short(format).." map available") or solo and ("Start "..format.." with bots") or swift and("Find a Swiftplay "..Modes.short(format).." match")or ("Find a "..format.." match")
 enable(self.CTA,profileReady and mapReady and partyReady and not d.Busy)
 self.Footnote.Text=not profileReady and("Profile: "..profileStatus..". Please wait.")or solo and"One player · bot-filled teams · normal battlefield rules."or swift and(Modes.isFreeForAll(format)and"Six solo players · last castle standing wins."or"Faster economy and training · everyone starts with a small army.")or"Ready check → map vote → battle. Everyone starts together."
 self.Primary=function()self.O.Join(solo and Modes.soloMode(format)or format,false,self.Difficulty)end
end

-- Each playstyle carries its own heraldic colours so the cards read as distinct banners, not one template.
local Heraldry189={
 WarDrums={Field=Color3.fromRGB(122,38,34),Charge=Color3.fromRGB(214,120,92)},
 MarchingOrders={Field=Color3.fromRGB(46,82,52),Charge=Color3.fromRGB(140,186,118)},
 RoyalEngineers={Field=Color3.fromRGB(110,72,34),Charge=Color3.fromRGB(214,160,88)},
 MusterRolls={Field=Color3.fromRGB(44,68,104),Charge=Color3.fromRGB(128,164,214)},
 HarvestCharter={Field=Color3.fromRGB(128,98,32),Charge=Color3.fromRGB(232,196,104)},
 RoyalGuard={Field=Color3.fromRGB(78,46,96),Charge=Color3.fromRGB(176,138,210)},
 EmberCovenant={Field=Color3.fromRGB(124,52,22),Charge=Color3.fromRGB(240,140,64)},
 AdmiraltyCharter76={Field=Color3.fromRGB(24,70,86),Charge=Color3.fromRGB(104,184,196)},
}
Home.Heraldry189=Heraldry189
function Home:renderPerks()
 local C=self.O.C;local p=self.Data.Profile or{};local progress=p.Progression or{Gold=0,Playstyles={}}
 local chosen=self.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums"
 local order={};for _,id in C.King.PerkOrder do if progress.Playstyles[id]and progress.Playstyles[id].Owned then order[#order+1]=id end end
 for _,id in C.King.PerkOrder do if not(progress.Playstyles[id]and progress.Playstyles[id].Owned)then order[#order+1]=id end end
 local width=self.PagePanel.Size.X.Offset
 local columns=width>=950 and 3 or width>=610 and 2 or 1
 local grid=make("Frame",self.Content,{Name="PlaystyleGrid88",Size=UDim2.new(1,-6,0,math.ceil(#order/columns)*256),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",grid,{CellSize=UDim2.new(1/columns,-9,0,244),CellPadding=UDim2.fromOffset(12,12),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,id in order do
  local def=C.King.Perks[id];local access=progress.Playstyles[id]or{};local selected=id==chosen
  local card=button(grid,id,"",function()self.PreviewPerk=id;self.PageScroll.PerkDetail=Vector2.zero;self.O.Navigate("PerkDetail")end,selected)
  card.LayoutOrder=i;card.ClipsDescendants=true
  local portraitMat=make("Frame",card,{Name="PortraitMat",Position=UDim2.fromOffset(8,7),Size=UDim2.new(1,-16,0,127),BackgroundColor3=T.Ink,BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=card.ZIndex+1})
  make("UICorner",portraitMat,{CornerRadius=UDim.new(0,9)})
  local arms=Heraldry189[id]
  if arms then
   portraitMat.BackgroundColor3=arms.Field;portraitMat.BackgroundTransparency=0
   make("UIGradient",portraitMat,{Rotation=90,Color=ColorSequence.new(arms.Charge,arms.Field),Transparency=NumberSequence.new(.35,0)})
   local band=make("Frame",card,{Name="HeraldryBand189",Position=UDim2.new(0,8,0,134),Size=UDim2.new(1,-16,0,3),BackgroundColor3=arms.Charge,BorderSizePixel=0,ZIndex=card.ZIndex+2})
   make("UICorner",band,{CornerRadius=UDim.new(0,2)})
  else
   make("UIGradient",portraitMat,{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(235,230,209),Color3.fromRGB(143,168,168)),Transparency=NumberSequence.new(.12,.82)})
  end
  Visual.playstylePortrait(card,id)
  text(card,"Name",def.Name,22,{Font=T.Heading or Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(16,138),Size=UDim2.new(1,-32,0,28),TextColor3=selected and T.Ink or T.Text})
  -- the selected card is gold: all its text goes dark
  text(card,"Playstyle",def.Playstyle or"",13,{Position=UDim2.fromOffset(16,164),Size=UDim2.new(1,-32,0,34),TextColor3=selected and T.Ink or T.Muted})
  local label=access.Pending and"Saving unlock…"or selected and"Selected"or access.Starter and"Starter · Owned"or access.Owned and"Owned"or((access.Cost or Progression.Prices[id]or 0).." Royal Gold")
  text(card,"Access",label,12,{Position=UDim2.new(0,16,1,-32),Size=UDim2.new(.7,-16,0,22),TextColor3=selected and T.Ink or access.Owned and T.Accent or T.Muted})
  text(card,"Details","Details",12,{Position=UDim2.new(.7,0,1,-32),Size=UDim2.new(.3,-16,0,22),TextXAlignment=Enum.TextXAlignment.Right,TextColor3=selected and T.Ink or T.Text})
 end
end
function Home:renderPerkDetail()
 local C=self.O.C;local profile=self.Data.Profile or{};local progress=profile.Progression or{Gold=0,Playstyles={}}
 local chosen=self.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums"
 local current=self.PreviewPerk or chosen;local perk=C.King.Perks[current];if not perk then self.O.Navigate("Perks");return end
 self.PageTitle.Text=perk.Name;self.PageHint.Text=perk.Playstyle or"Your strategy for the next battle."
 self.Footer.Visible=true
 local back=button(self.Content,"AllPlaystyles","← All playstyles",function()self.O.Navigate("Perks")end)
 back.Size=UDim2.new(1,-6,0,46);back.LayoutOrder=self:nextOrder()
 local hero=make("Frame",self.Content,{Name="PlaystyleHero",Size=UDim2.new(1,-6,0,178),LayoutOrder=self:nextOrder(),ZIndex=12,ClipsDescendants=true})
 Visual.glass(hero,{Color=T.Selected,Transparency=.22,Radius=18})
 local portrait=Visual.playstylePortrait(hero,current);portrait.Position=UDim2.fromScale(.52,0);portrait.Size=UDim2.fromScale(.48,1)
 text(hero,"Identity",perk.Playstyle or"",23,{Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(20,23),Size=UDim2.new(.52,-32,0,64)})
 text(hero,"Summary","Choose before matchmaking. Your playstyle stays locked for the battle.",13,{Position=UDim2.fromOffset(20,103),Size=UDim2.new(.52,-32,0,52),TextColor3=T.Muted})
 local access=progress.Playstyles[current]or{}
 self:section(perk.Name)
 if not access.Owned then self:row("Unlock this playstyle",string.format("Costs %d Royal Gold. You have %d. Royal Gold is earned by finishing active matches and is separate from battlefield gold.",access.Cost or Progression.Prices[current]or 0,progress.Gold or 0))end
 self:row("Benefits",perk.Description)
 local unit=perk.UnlockUnit and C.Units[perk.UnlockUnit];local building=perk.UnlockBuilding and C.Buildings[perk.UnlockBuilding]
 if unit or building then self:row("Exclusive unlock",unit and(unit.DisplayName.."\n"..(unit.CounterHint or unit.Tooltip or""))or(building.DisplayName.."\n"..(building.Description or"")))end
 self:row("Tradeoff",perk.Tradeoff or"");self:row("Counterplay",perk.Counterplay or"")
 self:row("Your King's role",(perk.KingRule or"").."\nYour match-long doctrine and unlocks remain after your King's death.")
 local locked=self:perkLocked();local busy=self.Data.Busy
 if not access.Owned then
  local cost=access.Cost or Progression.Prices[current]or 0
  self.CTA.Text=access.Pending and"Saving unlock…"or locked and"Leave the queue to unlock"or("Unlock for "..cost.." Royal Gold")
  enable(self.CTA,not busy and not locked and not access.Pending and(progress.Gold or 0)>=cost and profile.Status=="Ready")
  self.Footnote.Text=profile.Status~="Ready"and"A saved profile is required to unlock playstyles."or"One purchase. Permanently owned. Select it after the save completes."
  self.Primary=function()self.O.ProfileAction("UnlockPlaystyle",current)end
 else
  self.CTA.Text=self.PendingPerk and"Awaiting server confirmation…"or locked and"Locked while queued"or current==chosen and("Selected: "..perk.Name)or("Choose "..perk.Name.."")
  enable(self.CTA,not busy and not locked and current~=chosen and not self.PendingPerk)
  self.Footnote.Text=locked and"Leave the queue to change your choice."or"Choose one playstyle. Starting a match locks it for that match."
  self.Primary=function()if self:perkLocked()then return end;self.PendingPerk=current;self.PendingAt=os.clock();self.O.ChoosePerk(current);self.O.Refresh()end
 end
end
function Home:renderParty()
 local lobby=self.Data.Lobby
 if not lobby then self:row("Connecting to the courtyard","Your party and other open banners will appear here shortly.");return end
 local party=lobby.MyParty;local locked=self.Data.Busy or self.Data.Queue and self.Data.Queue.Status~="Idle"
 local hero=make("Frame",self.Content,{Name="PartyOverview88",Size=UDim2.new(1,-6,0,168),LayoutOrder=self:nextOrder(),ZIndex=12})
 Visual.glass(hero,{Color=T.Selected,Transparency=.2,Radius=18})
 local leaderId=party and party.LeaderUserId or self.O.Player.UserId
 local portrait=Visual.avatar(hero,leaderId,78);portrait.Position=UDim2.fromOffset(22,24)
 -- gold glass header: dark text
 text(hero,"Title",party and(party.LeaderDisplayName.."'s banner")or"Bring your allies",25,{TextColor3=T.Ink,Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(120,20),Size=UDim2.new(1,-142,0,40)})
 text(hero,"Subtitle",party and((party.MemberCount or 1).."/"..(party.MaxMembers or 3).." commanders · "..(lobby.MyPartyLeader and"You lead this party"or"The leader chooses the queue"))or"Invite friends, then choose a team battle together.",13,{TextColor3=T.Ink,Position=UDim2.fromOffset(120,66),Size=UDim2.new(1,-142,0,57),TextColor3=T.Muted})
 if not party then
  local create=button(self.Content,"CreateParty","Create your party",function()self.O.Party("Create")end,true);create.Size=UDim2.new(1,-6,0,48);create.LayoutOrder=self:nextOrder();enable(create,not locked)
 else
  self:section("Your commanders")
  local maximum=party.MaxMembers or 3;local width=self.PagePanel.Size.X.Offset;local columns=width>=650 and maximum or 1
  local roster=make("Frame",self.Content,{Name="PartyRoster88",Size=UDim2.new(1,-6,0,math.ceil(maximum/columns)*178),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  make("UIGridLayout",roster,{CellSize=UDim2.new(1/columns,-8,0,166),CellPadding=UDim2.fromOffset(10,12),SortOrder=Enum.SortOrder.LayoutOrder})
  for i=1,maximum do local member=party.Members[i]
   local card
   if member then card=button(roster,"Member_"..member.UserId,"",function()self.O.ViewProfile(member.UserId)end)
   else card=make("Frame",roster,{Name="OpenSlot_"..i,BackgroundColor3=T.Raised,ZIndex=13});Visual.glass(card,{Transparency=.5})end
   card.LayoutOrder=i
   if member then
    local avatar=Visual.avatar(card,member.UserId,54);avatar.Position=UDim2.new(.5,-27,0,14)
    local player=game.Players:GetPlayerByUserId(member.UserId)
    text(card,"Name",Titles.name(player and player:GetAttribute(Titles.Attribute),member.DisplayName or member.Name),14,{RichText=true,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(12,81),Size=UDim2.new(1,-24,0,30),TextXAlignment=Enum.TextXAlignment.Center})
    text(card,"Role",member.UserId==party.LeaderUserId and"PARTY LEADER"or"PARTY MEMBER",10,{Position=UDim2.fromOffset(12,116),Size=UDim2.new(1,-24,0,20),TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Center})
    text(card,"Profile","View profile",11,{Position=UDim2.fromOffset(12,140),Size=UDim2.new(1,-24,0,18),TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Center})
   else text(card,"Open","Waiting for an ally",14,{Size=UDim2.fromScale(1,1),TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Center})end
  end
  local actions=make("Frame",self.Content,{Name="PartyActions",Size=UDim2.new(1,-6,0,48),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  local play=button(actions,"FindTeamMatch",lobby.MyPartyLeader and"Choose a team battle"or"Waiting for the party leader",function()self.Mode=(party.MemberCount or 1)>2 and"3v3"or"2v2";self.O.Navigate("Play")end,true)
  play.Size=UDim2.new(.67,-6,1,0);enable(play,lobby.MyPartyLeader and not locked)
  local leave=button(actions,"LeaveParty","Leave party",function()self.O.Party("Leave")end);leave.Position=UDim2.fromScale(.67,0);leave.Size=UDim2.new(.33,0,1,0);enable(leave,not locked)
 end

 self:section("Invitations")
 if #(lobby.Invites or{})==0 then self:row("No invitations waiting","New invitations appear here.")end
 for _,invite in lobby.Invites or{}do
  local card=make("Frame",self.Content,{Name="Invite_"..invite.Id,Size=UDim2.new(1,-6,0,148),LayoutOrder=self:nextOrder(),ZIndex=12});Visual.glass(card)
  local avatar=Visual.avatar(card,invite.From,48);avatar.Position=UDim2.fromOffset(14,14)
  text(card,"From",invite.Name.." invited you",16,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(76,14),Size=UDim2.new(1,-92,0,28)})
  text(card,"Expiry","Party invitation · expires after 60 seconds",12,{Position=UDim2.fromOffset(76,47),Size=UDim2.new(1,-92,0,28),TextColor3=T.Muted})
  local accept=button(card,"Accept","Accept",function()self.O.Party("AcceptInvite",invite.Id)end,true);accept.Position=UDim2.new(0,14,1,-58);accept.Size=UDim2.new(.5,-20,0,44);enable(accept,not locked and not party)
  local decline=button(card,"Decline","Decline",function()self.O.Party("DeclineInvite",invite.Id)end);decline.Position=UDim2.new(.5,6,1,-58);decline.Size=UDim2.new(.5,-20,0,44);enable(decline,not locked)
 end
 if self.O.InviteFriends then
  local friends=button(self.Content,"InviteRobloxFriends","Invite Roblox friends to the experience",self.O.InviteFriends);friends.Size=UDim2.new(1,-6,0,48);friends.LayoutOrder=self:nextOrder();enable(friends,not locked)
  self:row("Friends outside this server","Invite a friend to join this server, then invite them to your party.")
 end
 if not party or lobby.MyPartyLeader then
  self:section("Invite a commander in this server")
  local sent={};for _,invite in lobby.SentInvites or{}do sent[invite.To]=invite end
  local n=0
  for _,p in lobby.Players or{}do if p.UserId~=self.O.Player.UserId then
   n+=1;local waiting=sent[p.UserId]
   local row=self:row(p.DisplayName,waiting and"Invitation waiting · click to withdraw"or"Send an invitation to join your party.",function()self.O.Party(waiting and"RevokeInvite"or"Invite",waiting and waiting.Id or p.UserId)end,{Height=80,Name="InviteCommander_"..p.UserId})
   enable(row,not locked and(waiting~=nil or not party or(party.MemberCount or 0)<(party.MaxMembers or 3)))
  end end
  if n==0 then self:row("Your friends are not in this server yet","Invite them using the button above.")end
 else self:row("The party leader sends invitations","Ask "..party.LeaderDisplayName.." to invite your next ally.")end
 if locked then self:row("Party reservation active","Leave the matchmaking queue before changing your party.")end
 self:section("Open parties in this server")
 local others={}
 for _,p in lobby.Parties or{}do if p.Id~=lobby.MyPartyId then others[#others+1]=p end end
 if #others==0 then self:row("No open parties","You can also queue alone to find teammates.");return end
 for _,p in others do
  local card=make("Frame",self.Content,{Name="Party_"..p.Id,Size=UDim2.new(1,-6,0,104),LayoutOrder=self:nextOrder(),ZIndex=12});Visual.glass(card)
  local avatar=Visual.avatar(card,p.LeaderUserId,54);avatar.Position=UDim2.fromOffset(16,20)
  text(card,"Name",p.LeaderDisplayName.."'s banner",17,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(86,18),Size=UDim2.new(1,-230,0,30)})
  text(card,"Slots",(p.MemberCount or 0).."/"..(p.MaxMembers or 3).." commanders",12,{Position=UDim2.fromOffset(86,53),Size=UDim2.new(1,-230,0,28),TextColor3=T.Muted})
  local join=button(card,"Join","Join",function()self.O.Party("Join",p.Id)end,true);join.Position=UDim2.new(1,-118,0,29);join.Size=UDim2.fromOffset(100,44);enable(join,not locked and(p.MemberCount or 0)<(p.MaxMembers or 3))
 end
end
function Home:renderOrders()
 local p=self.Data.Profile;local s=p and p.Challenges
 if not s then self:row("Loading orders","Your saved objectives will appear here.");return end
 self:section("Daily · "..s.PaidCount.." / 3")
 local function objective(def)
  local row=self:row(def.Name,def.Description,nil,{Height=116,Name="Order_"..def.Id})
  local reward=def.XP.." XP  ·  "..def.Renown.." Renown"..((def.Gold or 0)>0 and("  ·  "..def.Gold.." Royal Gold")or"")
  text(row,"Reward",reward,12,{Position=UDim2.new(0,14,1,-38),Size=UDim2.new(.74,-16,0,23),TextColor3=T.Gold})
  text(row,"Progress",def.Earned and "Complete" or math.floor(def.Progress).." / "..def.Goal,12,{Position=UDim2.new(.72,0,1,-38),Size=UDim2.new(.28,-14,0,23),TextXAlignment=Enum.TextXAlignment.Right,TextColor3=def.Earned and T.Green or T.Text})
  local track=make("Frame",row,{Position=UDim2.new(0,14,1,-10),Size=UDim2.new(1,-28,0,4),BackgroundColor3=T.Line,BorderSizePixel=0,ZIndex=13})
  make("Frame",track,{Size=UDim2.fromScale(math.clamp(def.Progress/math.max(1,def.Goal),0,1),1),BackgroundColor3=def.Earned and T.Green or T.Gold,BorderSizePixel=0,ZIndex=14})
 end
 for _,def in s.Daily do objective(def)end
 self:row("Daily completion bonus",s.Bonus and"Earned: +40 XP, +20 Renown and +5 Royal Gold."or"Complete all three for +40 XP, +20 Renown and +5 Royal Gold. Rewards are granted automatically.")
 self:row("Daily reset","New daily orders arrive at 00:00 UTC. Rewards are granted automatically.")
 self:section("Weekly campaign");objective(s.Weekly)
 self:row("Commander titles · "..s.Renown.." Renown","Earn titles through orders and medals, then choose one to display.",function()self.O.Navigate("Titles")end,{Name="OpenTitlesFromOrders"})
end

local rarityShapes={Common="•",Uncommon="▰",Rare="◆",Epic="✦",Legendary="✦◆✦"}
function Home:renderTitles()
 local p=self.Data.Profile;local orders=p and p.Challenges
 self:row("← Your profile",nil,function()self.O.ViewProfile(self.O.Player.UserId)end,{Name="BackToProfile"})
 if not orders then self:row("Loading titles","Your earned titles will appear when your profile loads.");return end
 self:profileHero(p,p.Appearance,false)
 local owned=0
 for _,title in orders.Titles do if title.Id~=Titles.Default and title.Unlocked then owned+=1 end end
 self:section(owned.." / "..(#orders.Titles-1).." titles earned")
 local columns=self.PagePanel.Size.X.Offset>=610 and 2 or 1
 local grid=make("Frame",self.Content,{Name="EarnedTitles",Size=UDim2.new(1,-6,0,math.ceil(#orders.Titles/columns)*154),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",grid,{CellSize=UDim2.new(1/columns,-8,0,144),CellPadding=UDim2.fromOffset(10,10),SortOrder=Enum.SortOrder.LayoutOrder})
 for index,title in orders.Titles do
  local def=Titles.get(title.Id)
  if not def then continue end
  local color=Titles.color(def)
  local card=make("Frame",grid,{Name="Title_"..title.Id,LayoutOrder=index,BackgroundColor3=T.Raised,BackgroundTransparency=title.Unlocked and .25 or .52,BorderSizePixel=0,ZIndex=13})
  make("UICorner",card,{CornerRadius=UDim.new(0,10)})
  edge(card,color,title.Equipped and .15 or title.Unlocked and .5 or .78)
  local label=title.Id==Titles.Default and "No title" or title.Name
  text(card,"Rarity",(rarityShapes[title.Rarity]or"").."  "..title.Rarity:upper(),11,{Position=UDim2.fromOffset(12,7),Size=UDim2.new(1,-24,0,18),TextColor3=color})
  text(card,"Name",label,18,{Font=Enum.Font.LuckiestGuy,TextColor3=color,Position=UDim2.fromOffset(12,25),Size=UDim2.new(1,-24,0,25),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
  text(card,"Requirement",title.Id==Titles.Default and "Show your name on its own." or title.Requirement,12,{Position=UDim2.fromOffset(12,51),Size=UDim2.new(1,-24,0,39),TextColor3=T.Muted,TextYAlignment=Enum.TextYAlignment.Top})
  if title.Unlocked and not title.Equipped then
   local equip=button(card,"Equip",title.Id==Titles.Default and "Clear title" or "Equip title",function()self.O.ProfileAction("Title",title.Id)end)
   equip.Position=UDim2.fromOffset(12,93);equip.Size=UDim2.new(1,-24,0,44);equip.TextSize=12
   enable(equip,not self.Data.Busy and p.Status~="Loading" and p.Status~="Locked")
  else
   text(card,"Status",title.Equipped and "EQUIPPED" or "LOCKED  ·  "..title.Progress.." / "..title.Goal,11,{Position=UDim2.fromOffset(12,98),Size=UDim2.new(1,-24,0,32),TextColor3=title.Equipped and color or T.Muted})
  end
 end
end

-- Small drawn emblems: no external art loads, readable at profile-card size.
local function medalIcon(parent,def,size,earned)
 local f=make("Frame",parent,{Name="Medal_"..def.Id,Size=UDim2.fromOffset(size,size),BackgroundColor3=T.Selected,BackgroundTransparency=earned and .15 or .7,BorderSizePixel=0,ZIndex=13})
 local color=earned and Progression.rarity(def.Rarity).Color or T.Muted
 local roundness=({Common=.5,Uncommon=.26,Rare=.16,Epic=.12,Legendary=.22})[def.Rarity] or .5
 make("UICorner",f,{CornerRadius=UDim.new(roundness,0)})
 edge(f,earned and color or T.Line,earned and .25 or .7)
 if def.Rarity=="Rare" or def.Rarity=="Epic" or def.Rarity=="Legendary" then
  local inlay=make("Frame",f,{Name="MedalInlay",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
   Size=UDim2.fromScale(.88,.88),BackgroundTransparency=1,ZIndex=13})
  make("UICorner",inlay,{CornerRadius=UDim.new(roundness,0)})
  edge(inlay,color,earned and .66 or .86)
 end
 local function bar(x,y,w,h,rot)return make("Frame",f,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),Rotation=rot or 0,BackgroundColor3=color,BackgroundTransparency=earned and 0 or .5,BorderSizePixel=0,ZIndex=14})end
 if def.Icon=="Flag"then bar(.3,.2,.06,.6);bar(.36,.22,.36,.26);bar(.23,.77,.48,.04)
 elseif def.Icon=="Book"then bar(.23,.28,.25,.4);bar(.52,.28,.25,.4);bar(.48,.26,.04,.47)
 elseif def.Icon=="Castle"then bar(.25,.35,.5,.4);bar(.22,.23,.12,.2);bar(.44,.23,.12,.2);bar(.66,.23,.12,.2);local door=bar(.44,.54,.12,.22);door.BackgroundColor3=T.Selected
 else
  local icon=UI.icon(f,def.Icon,size*.62);icon.Position=UDim2.fromScale(.19,.16)
  for _,x in icon:GetDescendants()do if x:IsA("Frame")and x.BackgroundColor3==UI.C.Gold then x.BackgroundColor3=color;x.BackgroundTransparency=earned and 0 or .5;x.ZIndex=14 end end
 end
 text(f,"Tier",def.Tier,9,{TextScaled=true,Font=Enum.Font.BuilderSansBold,Position=UDim2.fromScale(.2,.76),Size=UDim2.fromScale(.6,.2),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=color,ZIndex=15})
 return f
end

function Home:profileHero(p,appearance,preview)
 local style=Appearance.normalize(appearance or p.Appearance);local hero=Visual.banner(self.Content,style,178);hero.LayoutOrder=self:nextOrder()
 local avatar=Visual.avatar(hero,p.UserId or self.O.Player.UserId,88,style);avatar.Position=UDim2.fromOffset(24,27)
 local name=p.DisplayName or self.O.Player.DisplayName
 text(hero,"Name",Titles.name(p.TitleId,name),self.PagePanel.Size.X.Offset<520 and 19 or 26,{RichText=true,Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(134,25),Size=UDim2.new(1,-158,0,42),TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
 text(hero,"Identity","Level "..(p.Level or 1),14,{Position=UDim2.fromOffset(134,75),Size=UDim2.new(1,-158,0,30),TextColor3=T.Text})
 text(hero,"Banner",preview and"APPEARANCE PREVIEW"or((p.Banner or"Royal Blue").." · "..(p.XP or 0).." XP"),11,{Position=UDim2.fromOffset(134,116),Size=UDim2.new(1,-158,0,26),TextColor3=Appearance.color(style.Accent)})
 return hero
end
function Home:renderPeople()
 local players=game.Players:GetPlayers()
 table.sort(players,function(a,b)return a.DisplayName:lower()<b.DisplayName:lower()end)
 self:section(#players.." commander"..(#players==1 and""or"s").." in this server")
 local columns=self.PagePanel.Size.X.Offset>=940 and 3 or self.PagePanel.Size.X.Offset>=600 and 2 or 1
 local grid=make("Frame",self.Content,{Name="CommanderDirectory88",Size=UDim2.new(1,-6,0,math.ceil(#players/columns)*206),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",grid,{CellSize=UDim2.new(1/columns,-8,0,194),CellPadding=UDim2.fromOffset(10,12),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,commander in players do
  local card=button(grid,"Commander_"..commander.UserId,"",function()self.O.ViewProfile(commander.UserId)end)
  card.LayoutOrder=i
  local avatar=Visual.avatar(card,commander.UserId,62);avatar.Position=UDim2.new(.5,-31,0,17)
  text(card,"Name",Titles.name(commander:GetAttribute(Titles.Attribute),commander.DisplayName)..(commander==self.O.Player and" · You"or""),15,{RichText=true,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(12,94),Size=UDim2.new(1,-24,0,30),TextXAlignment=Enum.TextXAlignment.Center})
  text(card,"Record","Level "..(commander:GetAttribute("RTS_Level")or 1),12,{Position=UDim2.fromOffset(12,128),Size=UDim2.new(1,-24,0,24),TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Center})
  local status=commander:GetAttribute("RTS_ProfileStatus")
  text(card,"Action",status=="Loading"and"Loading profile…"or"View profile",12,{Position=UDim2.fromOffset(12,162),Size=UDim2.new(1,-24,0,22),TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Center})
  enable(card,status~="Loading"and not self.Data.Busy)
 end
end
function Home:renderCustomize()
 local p=self.Data.Profile or{}
 self.AppearanceDraft=Appearance.normalize(self.AppearanceDraft or p.Appearance)
 local draft=self.AppearanceDraft
 self:profileHero(p,draft,true)
 self:section("Colour palette")
 local columns=self.PagePanel.Size.X.Offset>=720 and 4 or 2
 local palettes=make("Frame",self.Content,{Name="ProfilePalettes",Size=UDim2.new(1,-6,0,math.ceil(#Appearance.Palettes/columns)*76),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",palettes,{CellSize=UDim2.new(1/columns,-8,0,66),CellPadding=UDim2.fromOffset(10,10),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,def in Appearance.Palettes do
  local b=button(palettes,def.Id,"",function()self.AppearanceDraft.Palette=def.Id;self.AppearanceDraft.Accent=def.Accent;self.O.Refresh()end,draft.Palette==def.Id);b.LayoutOrder=i
  local swatch=make("Frame",b,{Name="Swatch",Position=UDim2.fromOffset(14,20),Size=UDim2.fromOffset(24,24),BackgroundColor3=Appearance.color(def.Accent),BorderSizePixel=0,ZIndex=b.ZIndex+2});make("UICorner",swatch,{CornerRadius=UDim.new(1,0)})
  text(b,"Name",def.Name,13,{Position=UDim2.fromOffset(48,12),Size=UDim2.new(1,-58,0,42)})
 end
 self:section("Custom accent")
 local custom=make("Frame",self.Content,{Name="CustomAccent",Size=UDim2.new(1,-6,0,58),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 local hex=make("TextBox",custom,{Name="Hex",Text=draft.Accent,PlaceholderText="#97BBBF",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansBold,TextSize=16,TextColor3=T.Text,TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.fromOffset(0,4),Size=UDim2.new(.6,-6,0,46),ZIndex=13})
 Visual.glass(hex);make("UIPadding",hex,{PaddingLeft=UDim.new(0,14)})
 local function apply()
  local value=Appearance.hex(hex.Text)
  if not value then self:message("Use a bright six-digit hex colour, for example #97BBBF.");return end
  self.AppearanceDraft.Accent=value;self.O.Refresh()
 end
 hex.FocusLost:Connect(function(enter)if enter then apply()end end)
 local preview=button(custom,"Preview","Preview colour",apply);preview.Position=UDim2.new(.6,4,0,4);preview.Size=UDim2.new(.4,-4,0,46)
 local function choices(title,values,field)
  self:section(title)
  local frame=make("Frame",self.Content,{Name=field,Size=UDim2.new(1,-6,0,52),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  for i,value in values do local b=button(frame,value,value,function()self.AppearanceDraft[field]=value;self.O.Refresh()end,draft[field]==value);b.Position=UDim2.new((i-1)/#values,0,0,0);b.Size=UDim2.new(1/#values,-6,0,46);b.TextSize=13 end
 end
 choices("Banner pattern",Appearance.Patterns,"Pattern")
 choices("Portrait frame",Appearance.Frames,"Frame")
 local reset=button(self.Content,"ResetLook","Restore saved appearance",function()self.AppearanceDraft=Appearance.normalize(p.Appearance);self.O.Refresh()end);reset.Size=UDim2.new(1,-6,0,46);reset.LayoutOrder=self:nextOrder()
 self.Footer.Visible=true;self.CTA.Text=self.Data.Busy and"Applying your profile…"or"Save profile look"
 enable(self.CTA,not self.Data.Busy and p.Status~="Loading"and p.Status~="Locked")
 self.Footnote.Text=p.Status=="Guest"and"Temporary session: appearance will not be saved."or"Colours, pattern and frame are cosmetic. Your medals remain earned."
 self.Primary=function()self.O.ProfileAction("Appearance",table.clone(self.AppearanceDraft))end
end

function Home:renderProfile()
 local own=not self.PublicProfile
 local p=self.PublicProfile or self.Data.Profile or{}
 local progress=p.Progression or{Gold=0,Badges={},Featured={}}
 local name=p.DisplayName or self.O.Player.DisplayName
 if not own then self.PageTitle.Text=name.."'s profile";self.PageHint.Text="Record, banner and earned medals.";self:row("← Commanders","Browse other profiles in this server.",function()self.O.Navigate("People")end)end
 self:profileHero(p,p.Appearance,false)
 if own then
  local actions=make("Frame",self.Content,{Name="ProfileActions88",Size=UDim2.new(1,-6,0,50),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  local edit=button(actions,"Edit","Customize profile",function()self.AppearanceDraft=nil;self.O.Navigate("Customize")end,true);edit.Size=UDim2.new(.5,-6,0,46)
  local browse=button(actions,"Browse","Browse commanders",function()self.O.Navigate("People")end);browse.Position=UDim2.fromScale(.5,0);browse.Size=UDim2.new(.5,-2,0,46)
  self:row("Earned titles","Choose the coloured prefix shown before your name.",function()self.O.Navigate("Titles")end,{Name="OpenEarnedTitles"})
 end
 local stats=make("Frame",self.Content,{Name="MatchRecord",Size=UDim2.new(1,-6,0,90),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 for i,v in {{"WINS",p.Wins or 0},{"LOSSES",p.Losses or 0},{"MATCHES",p.Matches or 0}}do
  text(stats,"Stat_"..i,tostring(v[2]),34,{Font=Enum.Font.LuckiestGuy,TextColor3=T.Accent,Position=UDim2.new((i-1)/3,0,0,2),Size=UDim2.new(1/3,-6,0,48),TextXAlignment=Enum.TextXAlignment.Center})
  text(stats,"Caption_"..i,v[1],10,{TextColor3=T.Muted,Position=UDim2.new((i-1)/3,0,0,58),Size=UDim2.new(1/3,-6,0,22),TextXAlignment=Enum.TextXAlignment.Center})
 end
 if own then
  self:row((progress.Gold or 0).." Royal Gold","Multiplayer: 45 for a win, 25 for a loss. Singleplayer: 25 for a win, 15 for a loss. Daily orders: 5 each plus a 5-gold sweep; weekly campaign: 15. Finish an active match lasting at least three minutes; leaving or surrendering grants none.")
  local reward=p.ProgressionReward
  if reward and(reward.Gold or 0)>0 then self:row("Last match · +"..reward.Gold.." Royal Gold",#(reward.Medals or{})>0 and(#reward.Medals.." medal(s) earned.")or"Added to your Royal Gold balance.")end
 end
 self:section("Featured medals")
 local featured=make("Frame",self.Content,{Name="MedalShowcase",Size=UDim2.new(1,-6,0,110),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 for i=1,3 do
  local id=progress.Featured and progress.Featured[i];local def=id and Progression.badge(id)
  local slot=make("Frame",featured,{Name="Slot_"..i,Position=UDim2.new((i-1)/3,0,0,0),Size=UDim2.new(1/3,-8,1,0),BackgroundColor3=T.Raised,BackgroundTransparency=.4,BorderSizePixel=0,ZIndex=13})
  if def then local icon=medalIcon(slot,def,44,true);icon.Position=UDim2.new(.5,-22,0,8);edge(slot,Progression.rarity(def.Rarity).Color,.48);text(slot,"Name",def.Name,12,{Position=UDim2.fromOffset(8,61),Size=UDim2.new(1,-16,0,40),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=Progression.rarity(def.Rarity).Color})
  else text(slot,"Empty","Empty medal slot",12,{Size=UDim2.fromScale(1,1),TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Center})end
 end
 self:section(own and"Medal collection · choose up to three"or"Earned medals")
 local filtered={}
 for _,def in progress.Badges or{}do if not self.MedalFilter or self.MedalFilter=="All"or self.MedalFilter=="Earned"and def.Earned or self.MedalFilter==def.Rarity then filtered[#filtered+1]=def end end
 local filters=make("Frame",self.Content,{Name="MedalFilters89",Size=UDim2.new(1,-6,0,104),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",filters,{CellSize=UDim2.new(.25,-6,0,42),CellPadding=UDim2.fromOffset(6,8),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,id in {"All","Earned","Common","Uncommon","Rare","Epic","Legendary"}do local b=button(filters,id,id,function()self.MedalFilter=id;self.O.Refresh()end,(self.MedalFilter or"All")==id);b.LayoutOrder=i;b.TextSize=12;if Progression.Rarities[id]then b.TextColor3=Progression.rarity(id).Color end end
 local badges=filtered;local columns=self.PagePanel.Size.X.Offset>=920 and 3 or self.PagePanel.Size.X.Offset>=530 and 2 or 1
 local grid=make("Frame",self.Content,{Name="MedalCollection",Size=UDim2.new(1,-6,0,math.ceil(#badges/columns)*244),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",grid,{CellSize=UDim2.new(1/columns,-8,0,234),CellPadding=UDim2.fromOffset(10,10),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,def in badges do
  local card=make("Frame",grid,{Name=def.Id,LayoutOrder=i,BackgroundColor3=T.Raised,BackgroundTransparency=.45,BorderSizePixel=0,ZIndex=13})
  edge(card,Progression.rarity(def.Rarity).Color,def.Earned and .35 or .72)
  text(card,"Rarity",(rarityShapes[def.Rarity]or"").."  "..string.upper(def.Rarity or"Common"),11,{Position=UDim2.fromOffset(64,56),Size=UDim2.new(1,-76,0,18),TextColor3=Progression.rarity(def.Rarity).Color})
  local icon=medalIcon(card,def,42,def.Earned);icon.Position=UDim2.fromOffset(12,12)
  text(card,"Name",def.Name,15,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(64,12),Size=UDim2.new(1,-76,0,40)})
  text(card,"Description",def.Description,12,{Position=UDim2.fromOffset(12,82),Size=UDim2.new(1,-24,0,62),TextColor3=T.Muted,TextYAlignment=Enum.TextYAlignment.Top})
  text(card,"Progress",def.Earned and"EARNED"or(def.Progress or 0).." / "..def.Goal,11,{Position=UDim2.fromOffset(12,148),Size=UDim2.new(1,-24,0,22),TextColor3=def.Earned and T.Accent or T.Muted})
  if own and def.Earned then local action=button(card,"Feature",def.Featured and"Remove from showcase"or"Show on profile",function()self.O.ProfileAction("FeatureMedal",def.Id)end,def.Featured);action.Position=UDim2.new(0,12,1,-54);action.Size=UDim2.new(1,-24,0,44);action.TextSize=12;enable(action,not self.Data.Busy)end
 end
 if #badges==0 then self:row("No medals in this view","Try another rarity or finish matches and daily orders to build your collection.")end
 self:section("Banners")
 if own then for _,v in p.Banners or{}do
  self:row((p.Banner==v.Name and"Equipped · "or"")..v.Name,v.Unlocked and"Equip this cosmetic banner."or"Unlock at "..v.RequiredXP.." XP.",v.Unlocked and p.Banner~=v.Name and function()self.O.ProfileAction("Banner",v.Name)end or nil)
 end else self:row(p.Banner or"Royal Blue","Equipped banner.",nil)end
 if own then
  self:row("Playstyle collection","Royal Gold unlocks strategic choices. It never buys battlefield gold or permanent stat upgrades. Medals and banners are cosmetic.",function()self.O.Navigate("Perks")end)
  self:section("Other commanders in this server")
  local count=0
  for _,commander in game.Players:GetPlayers()do if commander~=self.O.Player then count+=1;self:row(commander.DisplayName,"View record and featured medals.",function()self.O.ViewProfile(commander.UserId)end)end end
  if count==0 then self:row("Your showcase is ready","Other players in your server can view your featured medals from their Profile page.")end
 end
end
function Home:renderSettings()
 local s=self.Data.Profile and self.Data.Profile.Settings or{}
 self:section("Sound")
 for _,v in {{"MusicVolume","Music",.35},{"SfxVolume","Sound effects",.65}}do
  local row=UI.slider(self.Content,v[1],v[2],s[v[1]]or v[3],function(value)self.O.Setting(v[1],value)end)
  row.LayoutOrder=self:nextOrder();row.ZIndex=12
 end
 self:section("Motion")
 self:row("Reduce motion: "..(s.ReducedMotion and"On"or"Off"),"Use calmer page transitions and button feedback.",function()self.O.Setting("ReducedMotion",not s.ReducedMotion)end)
 self:section("Performance")
 self:row("Visual quality","Low reduces animation detail during large battles.")
 local quality=make("Frame",self.Content,{Name="Quality",Size=UDim2.new(1,-6,0,48),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 for i,id in {"Low","Balanced","High"}do local b=button(quality,id,id,function()self.O.Setting("Quality",id)end,(s.Quality or"Balanced")==id);b.Position=UDim2.new((i-1)/3,0,0,0);b.Size=UDim2.new(1/3,-6,0,44)end
 self:section("Preferences")
 self:row("Opening guide: "..(s.ShowTutorial~=false and"On"or"Off"),"Contextual help while you learn to establish your kingdom.",function()self.O.Setting("ShowTutorial",s.ShowTutorial==false)end)
 local a=self.O.C.Avatar;local lo,hi=a.MinWalkSpeed,a.MaxWalkSpeed
 local speed=s.AvatarSpeed or 18
 local avatarSlider=UI.slider(self.Content,"AvatarSpeed","Character movement",math.clamp((speed-lo)/math.max(1,hi-lo),0,1),function(v)self.O.Setting("AvatarSpeed",math.floor(lo+(hi-lo)*v+.5))end,{Format=function(v)return math.floor(lo+(hi-lo)*v+.5).." studs/s"end});avatarSlider.LayoutOrder=self:nextOrder()
 self:row("Character speed","Changes your avatar only. Army movement and combat rules are unchanged.")
 self:section("About")
 self:row("Artwork credits","Artists and asset sources used in IRONVALE.",function()self:render("Credits",self.Data)end)
end
function Home:renderGuide()
 self:row("Picture guide", "Three quick pages with pictures from IRONVALE.", function()require(script.Parent.RTSFirstJoinGuide132).open({Replay=true})end,{Primary=true})
 self:row("The objective","Build your economy, assemble an army and destroy every enemy Castle. Protect your own Castle.")
 self:section("Your first five actions")
 for i,v in {{"Train a Builder","Select your Castle and recruit a Builder."},{"Build a Farm","Move a Builder near an empty Farm plot. Open Construction → Economy → Farm."},{"Add housing","Build a House before reaching your troop limit."},{"Raise an army","Build a Barracks, recruit troops and mix units that cover each other's weaknesses."},{"Take the field","Select your troops, move to defend or expand, and attack the enemy economy before their Castle."}}do self:row(i..". "..v[1],v[2])end
 self:row("1v1 vs AI","Play one Easy opponent with optional opening hints.",function()self.O.Join("Singleplayer",true,"Easy")end,{Primary=true})
 self:section("Controls")
 self:row("Desktop","Drag to select troops. Right-click to move or interact. Q: attack-move. Shift: queue an order. Z: formations. Backspace: stop. Home: Castle. End: army. Period: idle Builder.")
 self:row("Touch","Tap to select. Choose Move or Attack, then tap a destination. Drag to look and pinch to zoom.")
end
function Home:renderCredits()
 for _,credit in require(script.Parent.RTSArtCredits93)do self:row(credit.Artist,credit.Work)end
end
function Home:render(page,data)
 local previousPage=self.Page
 if self.Page then self.PageScroll[self.Page]=self.Content.CanvasPosition end
 self.Page=page;self.Data=data or{};self.Primary=nil;self.Footer.Visible=false;self.QueueTime=nil
 self.O.Player:SetAttribute("RTS_HomePage",self.Root.Visible and page or"Home")
 clear(self.Content);self.Order=0
 local names={Credits="Artwork credits",Play="Multiplayer",Practice="Singleplayer",Party="Your party",Perks="Playstyles",PerkDetail="Playstyle details",People="Commanders",Customize="Make it yours",Contracts="Daily orders",Titles="Earned titles",Profile="Your profile",Settings="Settings",Guide="How to play"}
 local hints={Credits="Artist-made models adapted for IRONVALE. Thank you to their creators.",Play="Play against other commanders. Choose your team size.",Practice="The same battlefields and rules, with bots filling both teams.",Party="Gather your allies, then let the leader choose a team battle.",Perks="Choose a card to explore its strengths, tradeoffs and unlocks.",PerkDetail="Your strategic identity for the coming battle.",People="Browse the profiles and medals of commanders in this server.",Customize="Preview your colours, banner and portrait frame before saving.",Contracts="Complete daily orders for Royal Gold, XP and Renown.",Titles="Earn titles through orders and medals. Equip one to show before your name.",Profile="Your record, medal collection and featured achievements.",Settings="Your saved preferences.",Guide="Learn the opening, then put it into practice."}
 self.PageTitle.Text=names[page]or"";self.PageHint.Text=hints[page]or""
 self:layout()
 if page=="Play"then self:renderPlay(false)
 elseif page=="Practice"then self:renderPlay(true)
 elseif page=="Perks"then self:renderPerks()
 elseif page=="PerkDetail"then self:renderPerkDetail()
 elseif page=="People"then self:renderPeople()
 elseif page=="Customize"then self:renderCustomize()
 elseif page=="Party"then self:renderParty()
 elseif page=="Contracts"then self:renderOrders()
 elseif page=="Titles"then self:renderTitles()
 elseif page=="Profile"then self:renderProfile()
 elseif page=="Credits"then self:renderCredits()
 elseif page=="Settings"then self:renderSettings()
 elseif page=="Guide"then self:renderGuide()end
 self.Content.CanvasPosition=self.PageScroll[page]or Vector2.zero
 self:layout();self:update(true)
 if previousPage~=page then
  local reduced=self.O.Player:GetAttribute("RTS_ReducedMotion")==true
  if page=="Home"then Visual.intro(self.Wordmark,self.Nav,reduced)else Visual.enter(self.Content,self.PageTitle,self.PageHint,reduced)end
 end
end

function Home:layout()
 if self.Shell then self.Shell:layout();return end
 local size=self.Root.AbsoluteSize;local w,h=size.X,size.Y;if w<1 or h<1 then return end
 local page=self.Page or"Home";local landing=page=="Home";local compact=h<610;local short=h<480;local narrow=w<1100
 local margin=w<600 and 28 or math.clamp(w*.055,48,92)
 -- One fixed rail layout for every page: title, type sizes and navigation never jump.
 local titleY=short and 4 or compact and 24 or math.clamp(h*.105,56,112)
 self.Wordmark.Position=UDim2.fromOffset(margin,titleY);self:fitWordmark(short and 42 or compact and 48 or 64,math.min(420,w-2*margin))
 self.Subtitle.Position=UDim2.fromOffset(margin+2,titleY+(short and 52 or compact and 62 or 82));self.Subtitle.Size=UDim2.fromOffset(math.min(340,w-2*margin),22)
 self.Rule.Position=UDim2.fromOffset(margin,titleY-12);self.Rule.Size=UDim2.fromOffset(34,2)
 local showRail=landing or not narrow
 self.Nav.Visible=showRail;self.Utilities.Visible=showRail;self.Wordmark.Visible=showRail;self.Subtitle.Visible=showRail;self.Rule.Visible=showRail and not short
 local navY=short and 80 or titleY+(compact and 110 or 142)
 local columns=short and w>=620
 local navWidth=columns and w-2*margin+16 or math.min(320,w-margin-12)
 self.Nav.Position=UDim2.fromOffset(margin-16,navY);self.Nav.Size=UDim2.fromOffset(navWidth,math.max(86,h-navY-(short and 64 or 122)))
 local menuY=0
 for i,id in {"Play","Practice","Party","Perks","People","Contracts"}do local b=self.NavButtons[id];local bh=i<=2 and(short and 50 or 56)or 46
  if columns then local left=i<=2;local row=left and i-1 or i-3;b.Position=UDim2.new(left and 0 or .46,0,0,row*(left and 54 or 44));b.Size=UDim2.new(left and .44 or .54,-6,0,left and 50 or 44)
  else b.Position=UDim2.fromOffset(0,menuY);b.Size=UDim2.new(1,-6,0,bh);menuY+=bh+3 end
 end
 self.Nav.CanvasSize=UDim2.fromOffset(0,columns and 176 or menuY)
 self.Utilities.Position=UDim2.new(0,margin,1,short and -64 or -86);self.Utilities.Size=UDim2.fromOffset(math.min(320,w-2*margin),44)
 for id,b in self.NavButtons do
  local yes=id==page or id=="Perks"and page=="PerkDetail"or id=="Profile"and page=="Customize"
  local mark=b:FindFirstChild("FocusMark");if mark then mark.BackgroundTransparency=yes and .1 or 1 end
  b.TextColor3=yes and T.Accent or(id=="Play"and T.Gold or(id=="Profile"or id=="Guide"or id=="Settings")and T.Muted or T.Text)
  if id=="Play"or id=="Practice"then b.TextSize=compact and 28 or 32 end
 end
 self.PagePanel.Visible=not landing;self.PageField.Visible=not landing
 self.PagePanel.BackgroundTransparency=.32;self.PagePanel.TopRule.Visible=false
 local border=self.PagePanel:FindFirstChildOfClass("UIStroke");if border then border.Transparency=1 end
 local px=narrow and 0 or margin+320+32
 local panelWidth=w-px
 self.PagePanel.Position=UDim2.fromOffset(px,0);self.PagePanel.Size=UDim2.fromOffset(panelWidth,h)
 local inset=short and 16 or narrow and 28 or 36;local contentTop=short and 82 or 124
 self.PageTitle.Position=UDim2.fromOffset(inset,short and 8 or 30);self.PageTitle.TextSize=short and 26 or 40;self.PageTitle.Size=UDim2.new(1,-inset-290,0,short and 34 or 50)
 self.PageHint.Position=UDim2.fromOffset(inset,short and 46 or 88);self.PageHint.Size=UDim2.new(1,-2*inset,0,short and 28 or 28)
 self.Content.Position=UDim2.fromOffset(inset,contentTop);self.Content.Size=UDim2.new(1,-2*inset,1,-contentTop-(self.Footer.Visible and(short and 72 or 94)or 26))
 self.Content.ScrollBarImageColor3=T.Accent
 self.Back.Position=UDim2.new(1,-inset-64,0,short and 10 or 32)
 self.Wallet.Position=UDim2.new(1,-inset-264,0,short and 10 or 36);self.Wallet.Size=UDim2.fromOffset(186,36);self.Wallet.TextSize=short and 12 or 14
 self.Notice.Position=UDim2.new(0,inset,1,-24);self.Notice.Size=UDim2.new(1,-2*inset,0,20)
 self.Footer.Position=UDim2.new(0,inset,1,short and -64 or -84);self.Footer.Size=UDim2.new(1,-2*inset,0,short and 56 or 64);self.Footnote.Visible=not short
 self.PlayerName.Visible=landing and not short and w>600;self.PlayerMeta.Visible=self.PlayerName.Visible
 self.PlayerName.Position=UDim2.new(1,-margin-280,0,24);self.PlayerName.Size=UDim2.fromOffset(280,24)
 self.PlayerMeta.Position=UDim2.new(1,-margin-280,0,52);self.PlayerMeta.Size=UDim2.fromOffset(280,44)
 self.Explore.Visible=landing and w>=1100;self.Explore.Position=UDim2.new(1,-margin-172,0,106);self.Explore.Size=UDim2.fromOffset(172,44)
 self.Version.Position=UDim2.new(1,-margin-180,1,-28);self.Version.Size=UDim2.fromOffset(180,20);self.Version.Visible=landing and w>=600
 self.Status.Position=UDim2.new(0,margin,1,-34);self.Status.Size=UDim2.new(1,-2*margin,0,28);self.Status.Visible=landing
end
function Home:update(force)
 if not force and os.clock()-(self.LastTick or 0)<.2 then return end;self.LastTick=os.clock()
 local data=self.Data or{};local p=data.Profile or{};local q=data.Queue or{Status="Idle"}
 self.Notice.Text=os.clock()<(self.MessageUntil or 0)and(self.Message or"")or""
 local display=self.O.Player.DisplayName
 local titleId=self.O.Player:GetAttribute(Titles.Attribute) or p.TitleId
 self.PlayerName.RichText=true
 local caption=Titles.name(self.Root.AbsoluteSize.X>=600 and titleId or nil,display)
 if self.PlayerName.Text~=caption then self.PlayerName.Text=caption end
 self.PlayerMeta.Text=data.Profile and("LEVEL "..(p.Level or 1).."   ·   "..(p.Wins or 0).." WINS\n"..(p.Progression and p.Progression.Gold or 0).." ROYAL GOLD")or"Loading profile…"
 self.Wallet.Text=(p.Progression and p.Progression.Gold or 0).." Royal Gold"
 local id=self.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums";local perk=self.O.C.King.Perks[id]
 self.NavButtons.Perks.Text="Playstyles"
 local invites=data.Lobby and #(data.Lobby.Invites or{})or 0
 self.NavButtons.Party.Text=invites>0 and("Party · "..invites.." invite"..(invites==1 and""or"s"))or"Party"
 if self.Page=="Contracts"and p.Challenges and self.O.RefreshProfile then
  local now=workspace:GetServerTimeNow()
  if(now>=p.Challenges.DailyResetAt or now>=p.Challenges.WeeklyResetAt)and os.clock()>(self.RefreshOrdersAt or 0)then
   self.RefreshOrdersAt=os.clock()+8;self.O.RefreshProfile()
  end
 end
 local paid=p.Challenges and p.Challenges.PaidCount
 self.NavButtons.Contracts.Text="Daily orders"
 if q.Status=="Waiting"or q.Status=="Claimed"then
  local elapsed=math.max(0,os.time()-(q.Since or os.time()))
  self.Status.Text=string.format("%s · %02d:%02d",Modes.label(q.Mode),math.floor(elapsed/60),elapsed%60)
  if self.QueueTime then local label=self.QueueTime:FindFirstChild("Title");if label then label.Text=string.format("Searching · %02d:%02d",math.floor(elapsed/60),elapsed%60)end end
 else self.Status.Text=self.Message or""end
 if self.Shell then self.Shell:update(data)end
 if self.PendingPerk and os.clock()-(self.PendingAt or 0)>6 then self.PendingPerk=nil;self:message("No confirmation received. Review your selected playstyle before retrying.");self.O.Refresh()end
end
return Home
