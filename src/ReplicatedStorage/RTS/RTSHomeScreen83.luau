-- Home/lobby presentation only. No battlefield HUD, shared theme or gameplay logic is changed.
local UI=require(script.Parent.IronvaleUI)
local Tween=game:GetService("TweenService")
local TextService=game:GetService("TextService")
local Home={};Home.__index=Home
Home.AIOfferSeconds=20 -- any human search offers a bot match after this wait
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
-- a picked option: gold outline and label on the neutral card (the page keeps one gold fill: the start button)
local function picked(b,yes)
 local st=b:FindFirstChildOfClass("UIStroke")or edge(b)
 st.Color=yes and T.Gold or T.Line;st.Transparency=yes and 0 or .7;st.Thickness=yes and 2 or 1;b.TextColor3=yes and T.Gold or T.Text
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
 local self=setmetatable({O=o,Mode="1v1",SoloFormat="1v1",Difficulty="Normal",Speed="Swift",NavButtons={},PageScroll={}},Home)
 local root=make("Frame",o.Gui,{Name="IronvaleHome83",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,Active=false,ZIndex=5});self.Root=root
 -- 14 px text floor for the whole menu (visual audit fix 9): 11-12 px labels were unreadable at phone size
 -- and fit their 18-20 px rows at 14. Menus only, so the match HUD keeps its layout.
 UI.textFloor(root,14)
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
 self.Subtitle=text(root,"Genre","MEDIEVAL RTS",12,{TextColor3=Color3.fromRGB(194,174,134),ZIndex=8})
 self.Rule=make("Frame",root,{Name="SignatureRule",BackgroundColor3=T.Gold,BackgroundTransparency=.1,BorderSizePixel=0,ZIndex=8})
 self.Nav=make("ScrollingFrame",root,{Name="HomeNavigation",BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=2,ScrollBarImageColor3=T.Gold,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=8});self.Nav.AutomaticCanvasSize=Enum.AutomaticSize.None
 self.Utilities=make("Frame",root,{Name="UtilityNavigation",BackgroundTransparency=1,ZIndex=8})
 local choices={{"Play","Multiplayer"},{"Practice","Singleplayer"},{"Party","Play with friends"},{"Perks","Playstyles"},{"People","Commanders"},{"Contracts","Daily orders"},{"Sieges","Beat This Siege"},{"Ranks","Leaderboards"},{"Profile","My profile"},{"Guide","How to play"},{"Settings","Settings"}}
 for i,d in choices do
  -- The landing menu uses typography and focus marks, not a stack of dashboard cards.
  local b=make("TextButton",i<=8 and self.Nav or self.Utilities,{Name=d[1],Text=d[2],Font=i<=2 and Enum.Font.LuckiestGuy or Enum.Font.BuilderSansBold,TextSize=i<=2 and 30 or 16,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=i==1 and T.Gold or T.Text,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,BackgroundColor3=T.Raised,BorderSizePixel=0,AutoButtonColor=false,LayoutOrder=i,Size=UDim2.new(1,-6,0,i<=2 and 56 or 46),ZIndex=9})
  make("UIPadding",b,{PaddingLeft=UDim.new(0,16),PaddingRight=UDim.new(0,22)})
  if i<=8 then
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
 text(x,"Label",value,13,{Font=Enum.Font.BuilderSansBold,TextColor3=self.Page=="Perks"and T.Accent or T.Gold,Position=UDim2.fromOffset(0,short and 2 or 11),Size=UDim2.new(1,0,0,20)})
 make("Frame",x,{Name="Rule",Position=UDim2.new(0,0,1,-1),Size=UDim2.new(1,0,0,1),BorderSizePixel=0,BackgroundColor3=T.Line,BackgroundTransparency=.65,ZIndex=13})
 return x
end
function Home:perkLocked()
 local p=self.O.Player
 return p:GetAttribute("RTS_Queued")==true or(self.Data.Queue and self.Data.Queue.Status~="Idle")or(p:GetAttribute("RTS_MatchPhase")or"Lobby")~="Lobby"
end
-- Story mode: a campaign board. Six chapter tiles (own colour, numeral and icon; locked / open / won)
-- on a progress track, and a detail card for the picked chapter with its story, goal and a Begin button.
local ROMAN={"I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV"}
local STORY_LOOK={C1={Color3.fromRGB(96,140,62),"Wheat"},C2={Color3.fromRGB(92,132,170),"Tower"},C3={Color3.fromRGB(150,62,50),"Sword"},
 C4={Color3.fromRGB(176,136,56),"Flag"},C5={Color3.fromRGB(196,94,36),"Flame"},C6={Color3.fromRGB(116,78,150),"Crown"},
 C7={Color3.fromRGB(70,74,90),"Tower"},C8={Color3.fromRGB(70,128,150),"Wheat"},C9={Color3.fromRGB(120,150,176),"Flag"},
 C10={Color3.fromRGB(60,54,96),"Crown"},C11={Color3.fromRGB(110,140,70),"Castle"},C12={Color3.fromRGB(60,110,140),"Anchor"},
 C13={Color3.fromRGB(150,90,50),"Flame"},C14={Color3.fromRGB(170,170,190),"Tower"},C15={Color3.fromRGB(150,40,36),"Crown"},S1={Color3.fromRGB(52,120,140),"Anchor"}}
local PIPS={Easy=1,Normal=2,Hard=3,Boss=3}
function Home:renderStory(height)
 local Campaign=require(script.Parent.RTSCampaign)
 local done=self.Data.Profile and self.Data.Profile.Campaign or{}
 local main=#Campaign.main() -- side stories are extra; progress counts the main story
 local won=0;for _,c in Campaign.main()do if done[c.Id]then won+=1 end end
 -- default pick: the next chapter to win, else the last one
 local pick=Campaign.ById[self.StoryPick or""]
 if not pick or not Campaign.unlocked(done,pick.Id)then
  pick=Campaign.main()[#Campaign.main()] -- everything won: the final chapter, not a side story
  for _,c in Campaign.Chapters do if Campaign.unlocked(done,c.Id)and not done[c.Id]then pick=c;break end end
 end
 self.StoryPick=pick.Id
 self.PageHint.Text=require(script.Parent.RTSStoryCast).Premise -- pass 213: what the whole story is for
 -- one screen: chapter board on the left, the picked chapter on the right, Begin in the page's start button
 local width=math.max(300,self.PagePanel.Size.X.Offset-96)
 local wide=width>=720
 local gap=8;local cols=wide and 4 or 3
 local leftW=wide and math.floor(width*.55)or width
 local rows=math.ceil(#Campaign.Chapters/cols)
 local tileW=math.floor((leftW-gap*(cols-1))/cols)
 local tileH=wide and math.clamp(math.floor((height-28-gap*(rows-1))/rows),52,150)or 72
 local wrap=make("Frame",self.Content,{Name="StoryBoard",BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12,
  Size=UDim2.new(1,-6,0,wide and math.max(height,20+rows*(tileH+gap))or 20+rows*(tileH+gap))})
 local board=make("Frame",wrap,{Name="Chapters",BackgroundTransparency=1,Size=UDim2.new(0,leftW,1,0),ZIndex=12})
 text(board,"Progress",string.format("%d of %d banners pledged to your claim%s",won,main,won==main and" · crowned"or""),13,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.new(.6,0,0,18)})
 local track=make("Frame",board,{Name="Track",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,6),Size=UDim2.new(.4,-8,0,6),BackgroundColor3=Color3.fromRGB(40,36,30),BorderSizePixel=0,ZIndex=13})
 make("UICorner",track,{CornerRadius=UDim.new(1,0)})
 local fill=make("Frame",track,{Size=UDim2.fromScale(won/main,1),BackgroundColor3=T.Gold,BorderSizePixel=0,ZIndex=14});make("UICorner",fill,{CornerRadius=UDim.new(1,0)})
 for i,c in Campaign.Chapters do
  local open=Campaign.unlocked(done,c.Id);local beaten=done[c.Id]==true;local chosen=c==pick
  local look=STORY_LOOK[c.Id]or{T.Raised,"Star"}
  local col,row=(i-1)%cols,math.floor((i-1)/cols)
  local tile=button(board,"Chapter_"..c.Id,"",open and function()self.StoryPick=c.Id;self:render(self.Page,self.Data)end or nil,false)
  tile.Position=UDim2.fromOffset(col*(tileW+gap),28+row*(tileH+gap));tile.Size=UDim2.fromOffset(tileW,tileH)
  tile.BackgroundColor3=open and T.Raised or Color3.fromRGB(26,24,22)
  if not open then enable(tile,false)end
  local stroke=tile:FindFirstChildWhichIsA("UIStroke")or edge(tile)
  stroke.Color=chosen and T.Gold or T.Line;stroke.Thickness=chosen and 2 or 1;stroke.Transparency=chosen and 0 or .7
  text(tile,"Numeral",c.Side and"+"or ROMAN[i]or tostring(i),22,{Font=Enum.Font.LuckiestGuy,TextColor3=chosen and T.Gold or open and Color3.fromRGB(250,240,214)or Color3.fromRGB(90,84,76),Position=UDim2.fromOffset(10,6),Size=UDim2.fromOffset(60,28)})
  -- the chapter's sigil keeps its own colour; a locked chapter shows it as a dark silhouette
  local art=UI.icon(tile,look[2],math.floor(math.min(tileH,tileW)*.42));art.AnchorPoint=Vector2.new(1,0);art.Position=UDim2.new(1,-8,0,8);art.ZIndex=tile.ZIndex+1
  local shade=not open and Color3.fromRGB(8,7,6)or nil
  if art:IsA("ImageLabel")then art.ImageTransparency=open and .1 or .3;if shade then art.ImageColor3=shade end
  elseif shade then for _,b in art:GetChildren()do if b:IsA("Frame")then b.BackgroundColor3=shade end end end
  -- player research 2026-12: a locked chapter still names itself and its enemy, so there is something to want
  text(tile,"Name",c.Title,13,{Font=Enum.Font.BuilderSansBold,TextColor3=open and T.Text or T.Muted,Position=UDim2.new(0,10,1,-36),Size=UDim2.new(1,-16,0,18),TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
  -- difficulty pips, or the won / boss mark
  if beaten then
   text(tile,"Won","✓ Won",11,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Position=UDim2.new(0,10,1,-17),Size=UDim2.new(1,-16,0,12)})
  elseif open and c.Boss then
   text(tile,"Boss","Boss",11,{Font=Enum.Font.BuilderSansBold,TextColor3=Color3.fromRGB(236,96,80),Position=UDim2.new(0,10,1,-17),Size=UDim2.new(1,-16,0,12)})
  elseif not open then
   local who=c.Foes and require(script.Parent.RTSStoryCast).get(c.Foes[1]);local foe=c.Boss and c.Boss.Name or who and who.Name
   text(tile,"Teaser",foe and("Locked · vs "..foe)or"Locked",11,{Font=Enum.Font.BuilderSansBold,TextColor3=c.Boss and Color3.fromRGB(180,80,68)or T.Muted,Position=UDim2.new(0,10,1,-17),Size=UDim2.new(1,-16,0,12),TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
  elseif open then
   for p=1,3 do make("Frame",tile,{Name="Pip"..p,Position=UDim2.new(0,10+(p-1)*12,1,-14),Size=UDim2.fromOffset(8,8),BorderSizePixel=0,ZIndex=tile.ZIndex+1,
    BackgroundColor3=p<=(PIPS[c.Difficulty]or 1)and T.Gold or Color3.fromRGB(70,64,56)})end
  end
 end
 -- the picked chapter
 local beaten=done[pick.Id]==true
 local card=make("ScrollingFrame",wide and wrap or self.Content,{Name="StoryDetail",BackgroundColor3=T.Raised,BackgroundTransparency=.2,BorderSizePixel=0,ZIndex=12,
  CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=T.Line,ScrollingDirection=Enum.ScrollingDirection.Y,LayoutOrder=self:nextOrder()})
 if wide then card.Position=UDim2.fromOffset(leftW+16,28);card.Size=UDim2.new(1,-leftW-16,1,-28)
 else card.Size=UDim2.new(1,-6,0,240)end
 make("UICorner",card,{CornerRadius=UDim.new(0,12)});edge(card,T.Line,.6)
 make("UIPadding",card,{PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18),PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,16)})
 make("UIListLayout",card,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
 local function line(name,value,size,color,order,bold)
  return text(card,name,value,size,{Font=bold and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=color,LayoutOrder=order})
 end
 line("Kicker",Campaign.label(pick),13,T.Gold,1,true)
 text(card,"Title",pick.Title,28,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,32),LayoutOrder=2})
 line("Story",pick.Story,15,Color3.fromRGB(226,218,200),3)
 line("Goal","Goal · "..pick.Goal,14,T.Text,4,true)
 -- pass 213: what is on the line, and what winning brings to your claim
 line("Stakes","At stake · "..pick.Stakes,14,Color3.fromRGB(236,120,96),5,true)
 line("Pledge",(beaten and"Pledged · "or"Win it for your claim · ")..pick.Pledge,14,T.Gold,6,true)
 if pick.Boss then line("Boss","Boss · "..pick.Boss.Name..", "..pick.Boss.Title.." · "..pick.Boss.Style,14,Color3.fromRGB(236,110,92),7,true)end
 -- pass 212: who fights beside you (the allied bots are these characters)
 local Cast=require(script.Parent.RTSStoryCast);local names={}
 for _,id in pick.Allies or{}do local p=Cast.get(id);if p then names[#names+1]=p.Name end end
 local facts={pick.Boss and"Boss"or pick.Difficulty,#names>0 and("With "..table.concat(names," and "))or pick.Mode=="Singleplayer3v3"and"3v3 with two allies"or pick.Mode=="Singleplayer2v2"and"2v2 with an ally"or"1v1",beaten and"Won · replay for fun"or("+"..pick.Reward.." Royal Gold"..(pick.Final and" · Hero title + royal King skin"or""))}
 self.CTA.Text=self.Data.Busy and"Contacting the server…"or pick.Side and(beaten and"Replay side story"or"Begin side story")or(beaten and"Replay chapter "or"Begin chapter ")..(ROMAN[pick.Number]or pick.Number)
 enable(self.CTA,not self.Data.Busy)
 self.Footnote.Text=table.concat(facts,"   ·   ")
 self.Primary=function()self.O.StartChapter(pick.Id)end
end
-- pass 217: the battle-size pictures, rendered in Blender (art/modecards/modecards.py): stud-voxel knights in team
-- colours on a turf plate, so 1v1 / 2v2 / 3v3 / FFA read at a glance on any screen.
local CARD_ART={["1v1"]="rbxassetid://122005912838790",["2v2"]="rbxassetid://126321997462437",["3v3"]="rbxassetid://139697686821310",FFA="rbxassetid://122369756769382"}
local function battleScene(parent,id,h,dim)
 return make("ImageLabel",parent,{Name="Scene",Image=CARD_ART[Modes.short(id)]or"",ScaleType=Enum.ScaleType.Fit,BackgroundTransparency=1,BorderSizePixel=0,
  ImageColor3=Color3.new(1-dim,1-dim,1-dim),Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,h),ZIndex=parent.ZIndex+1})
end
-- a small gold label over a group, without the rule line and 38 px of air the generic section uses
local function caption(self,value)
 local x=make("Frame",self.Content,{Name="Caption_"..value,BackgroundTransparency=1,Size=UDim2.new(1,-8,0,20),LayoutOrder=self:nextOrder(),ZIndex=12})
 text(x,"Label",value,14,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.fromScale(1,1)})
end
function Home:renderPlay(solo)
 local d=self.Data;local q=d.Queue or{Status="Idle"}
 self.Footer.Visible=true
 if q.Status~="Idle"then
  self:row(Modes.label(q.Mode),q.Message or(Modes.isSolo(q.Mode)and"Preparing your battle with bots."or"Searching for commanders across servers."))
  local joining=q.Status=="Joining"
  self.QueueTime=self:row(joining and "Sending your request…" or "Preparing…","You can browse your profile and orders while matchmaking runs.")
  if q.Waiting and not Modes.hasBots(q.Mode)then
   self:row("Searching now",q.Waiting<=1 and"Only you are searching right now. A match forms as soon as one more commander queues, from any lobby."
    or q.Waiting.." commanders are searching across all lobbies, including you.")
  end
  -- quiet hours: after a short wait, one clear way into a bot match instead
  local waited=os.time()-(q.Since or os.time())
  if q.CanSwitchToAI and waited>=Home.AIOfferSeconds then
   local format=Modes.battlefield(q.Mode)or"1v1"
   local myParty=d.Lobby and d.Lobby.MyParty;local partyOfTwo=myParty~=nil and(myParty.MemberCount or #(myParty.Members or{}))==2
   self:row(partyOfTwo and"Play 2v2 together vs AI instead"or("Play "..(format=="FFA"and"1v1"or format).." vs AI instead"),"Nobody has joined yet. Start now against bots, labelled AI. This leaves the human queue; if a player is found at the same moment, you stay for that match.",
    not d.Busy and self.O.SwitchToAI or nil,{Primary=true,Name="SwitchToAI"})
  end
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
 -- Singleplayer is one screen at a time: the story campaign, or a quick skirmish against bots
 if solo and canPlaySolo and partyLeads and (profileStatus=="Ready" or profileStatus=="Guest") then
  self.SoloTab=self.SoloTab or"Story"
  local tabs=make("Frame",self.Content,{Name="SoloTabs",Size=UDim2.new(1,-6,0,44),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  for i,id in {"Story","Skirmish"}do
   local b=button(tabs,"SoloTab_"..id,id,function()self.SoloTab=id;self.O.Refresh()end,false);picked(b,self.SoloTab==id)
   b.Position=UDim2.new((i-1)/2,0,0,0);b.Size=UDim2.new(1/2,-6,0,44)
  end
  if self.SoloTab=="Story"then
   local short=self.Root.AbsoluteSize.Y<480
   self:renderStory(self.PagePanel.Size.Y.Offset-self.Content.Position.Y.Offset-(short and 68 or 86)-62)
   return
  end
 end
 if hasDuel and canPlaySolo and partyLeads and isNew and (profileStatus=="Ready" or profileStatus=="Guest") then
  self:row("1v1 vs AI","Play one Easy opponent. Optional hints guide your first Farm, troops and fight.",not d.Busy and function()
   self.O.Join("Singleplayer",true,"Easy")
  end or nil,{Name="GuidedDuel"})
 end
 if not solo and partyLeads and partySize>Modes.teamSize(self.Mode) then
  self.Mode=partySize==2 and "2v2" or "3v3"
 end
 -- player research 2026-12: two friends in a party get one obvious way to play together right now
 if not solo and partySize==2 and partyLeads then
  self:row("Play together vs AI","You and your friend on one team against two bots. Starts right away, no waiting for other players.",
   not d.Busy and function()self.O.Join("Coop2v2",false,"Normal")end or nil,{Primary=true,Name="PlayTogether"})
 end
 -- quiet hours: one recommended human queue for a solo player. 1v1 Swiftplay needs only one other
 -- commander and starts everyone with a small army, so the wait and the opening are both short.
 if not solo and partySize<=1 and partyLeads and(profileStatus=="Ready"or profileStatus=="Guest")then
 end
 if partySize>2 then self.Speed="Standard"end -- no Swiftplay format seats a party of three
 local swift=not solo and self.Speed=="Swift"
 if swift and partyLeads and partySize>(Modes.teamSize(self.SwiftMode or"Swift1v1")or 1)then
  self.SwiftMode=partySize==2 and"Swift2v2"or self.SwiftMode
 end
 local format=solo and self.SoloFormat or swift and(self.SwiftMode or"Swift1v1")or self.Mode
 local shortCards=self.Root.AbsoluteSize.Y<480
 local cw=math.max(90,math.floor((self.Content.AbsoluteSize.X-6-20)/3)) -- one battle-size card
 local speedH=shortCards and 44 or 80
 if not solo then
  -- Swiftplay: same battlefields, faster economy and training, and a starting army.
  -- pass 217: two big tiles; the rules live on the Swiftplay tile instead of a row of their own
  if not shortCards then caption(self,"Match speed")end -- phones: the tiles name themselves
  local speedRow=make("Frame",self.Content,{Name="MatchSpeed",Size=UDim2.new(1,-6,0,speedH),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
  local rules=self.O.C.Match.Swiftplay
  local roomy=(cw*3+20)/2>=300 and not shortCards
  -- pass 216: Swiftplay is the default quick match; the classic economy is "Full war"
  for i,id in {"Swift","Standard"}do
   local yes=(self.Speed or"Swift")==id
   local b=button(speedRow,id,"",function()self.Speed=id;self.O.Refresh()end,false);picked(b,yes)
   b.BackgroundColor3=yes and T.Selected:Lerp(T.Raised,.62)or T.Raised
   b.Position=UDim2.new((i-1)/2,i==2 and 6 or 0,0,0);b.Size=UDim2.new(1/2,-6,0,speedH)
   local icon=UI.icon(b,id=="Swift"and"Hourglass"or"Siege",shortCards and 28 or 40);icon.AnchorPoint=Vector2.new(0,.5);icon.Position=UDim2.new(0,12,.5,0);icon.ZIndex=b.ZIndex+1
   local left=shortCards and 48 or 64
   text(b,"Name",id=="Swift"and"Swiftplay"or"Full war",shortCards and 20 or 24,{Font=Enum.Font.LuckiestGuy,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=yes and T.Gold or T.Text,
    Position=UDim2.fromOffset(left,roomy and 12 or 0),Size=UDim2.new(1,-left-88,roomy and 0 or 1,roomy and 28 or 0),TextYAlignment=roomy and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center})
   text(b,"Length",id=="Swift"and((rules.TimeLimitMinutes or 15).." min")or"Up to 40 min",shortCards and 16 or 18,{Font=Enum.Font.BuilderSansBold,TextWrapped=false,TextXAlignment=Enum.TextXAlignment.Right,TextColor3=yes and T.Gold or T.Muted,
    AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,roomy and 14 or 0),Size=UDim2.new(0,80,roomy and 0 or 1,roomy and 22 or 0)})
   if roomy then
    text(b,"Rules",id=="Swift"and string.format("Troops train %dx faster, %dx income, %dx starting gold and a small army",math.floor(1/rules.TrainTimeMultiplier+.5),rules.IncomeMultiplier,rules.StartingGoldMultiplier)
     or"Normal economy and training · the long campaign",14,{TextColor3=yes and Color3.fromRGB(226,212,184)or T.Muted,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(left,42),Size=UDim2.new(1,-left-14,0,32),TextYAlignment=Enum.TextYAlignment.Top})
   end
  end
 end
 if not shortCards then caption(self,solo and"Battle size · bot teams"or"Battle size")end
 -- the cards take the height that is left, so a tall screen shows bigger pictures and a phone keeps them all in view
 local cap=shortCards and 0 or 30
 local used=(solo and cap+58 or cap+speedH+10)+cap+(self.Content:FindFirstChild("GuidedDuel")and 90 or 0)+(self.Content:FindFirstChild("PlayTogether")and 90 or 0)+(self.Content:FindFirstChild("SoloTabs")and 54 or 0)
 local textH=shortCards and 26 or 60
 local room=self.PagePanel.AbsoluteSize.Y-self.Content.Position.Y.Offset-(shortCards and 68 or 86) -- content height once the footer shows
 local cardHeight=math.clamp(room-used-8,shortCards and 84 or 132,math.max(textH+60,textH+12+math.floor((cw-12)/1.6)))
 local modes=make("Frame",self.Content,{Name=solo and"SingleplayerFormats"or"MultiplayerFormats",Size=UDim2.new(1,-6,0,cardHeight),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 make("UIGridLayout",modes,{CellSize=UDim2.new(1/3,-7,0,cardHeight),CellPadding=UDim2.fromOffset(10,0),SortOrder=Enum.SortOrder.LayoutOrder})
 local formats=d.BattleFormats
 for i,id in(swift and Modes.SwiftFormats or Modes.Formats)do
  local size=Modes.teamSize(id);local yes=format==id
  local ffa=Modes.isFreeForAll(id)
  local available=not formats or formats[id]and formats[id].Available
  local blocked=not solo and partySize>size
  local b=button(modes,id,"",function()if solo then self.SoloFormat=id elseif swift then self.SwiftMode=id else self.Mode=id end;self.O.Refresh()end);b.LayoutOrder=i
  b.BackgroundColor3=yes and T.Selected:Lerp(T.Raised,.62)or T.Raised;picked(b,yes)
  battleScene(b,id,cardHeight-textH-6,yes and 0 or(blocked or not available)and .6 or .3)
  text(b,"Format",Modes.short(id),shortCards and 20 or 26,{Font=Enum.Font.LuckiestGuy,TextWrapped=false,Position=UDim2.new(0,12,1,-textH+(shortCards and 0 or 4)),Size=UDim2.new(1,-24,0,shortCards and 22 or 30),TextColor3=yes and T.Gold or T.Text})
  text(b,"Description",solo and(size==1 and"You vs 1 bot"or string.format("You + %d ally bot%s vs %d bots",size-1,size==2 and""or"s",size))or ffa and"6 players · every kingdom for itself"or size==1 and"1 player per team"or string.format("%d players per team",size),14,
   {TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Visible=not shortCards,Position=UDim2.new(0,12,1,-26),Size=UDim2.new(1,-24,0,18),TextColor3=yes and Color3.fromRGB(226,212,184)or T.Muted})
  if blocked then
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
   local b=button(row,id,id,function()self.Difficulty=id;self.O.Refresh()end,false);picked(b,id==self.Difficulty)
   b.Position=UDim2.new((i-1)/3,0,0,0);b.Size=UDim2.new(1/3,-6,0,44)
  end
 end
 local id=self.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums";local perk=self.O.C.King.Perks[id]
 -- pass 217: your playstyle rides beside the start button, like a commander card next to Ready
 local chipW=math.clamp(math.floor(self.Footer.AbsoluteSize.X*.34),150,340)
 local chip=button(self.Footer,"Playstyle","",function()self.O.Navigate("Perks")end,false);self.FooterChip=chip
 chip.Size=UDim2.fromOffset(chipW,46);chip.BackgroundColor3=T.Raised
 local arms=Home.Heraldry189[id]or{Field=T.Raised,Charge=T.Gold}
 local crest=make("Frame",chip,{Name="Crest",Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(38,38),BackgroundColor3=arms.Field,BorderSizePixel=0,ClipsDescendants=true,ZIndex=chip.ZIndex+1})
 make("UICorner",crest,{CornerRadius=UDim.new(0,8)})
 local portrait=Visual.playstylePortrait(crest,id);portrait.Size=UDim2.fromScale(1,1)
 text(chip,"Name",perk and perk.Name or"Choose playstyle",16,{Font=Enum.Font.BuilderSansBold,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(50,4),Size=UDim2.new(1,-74,0,20)})
 text(chip,"Hint",chipW>=220 and"Playstyle · locks when the match starts"or"Playstyle",14,{TextColor3=T.Muted,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(50,24),Size=UDim2.new(1,-74,0,18)})
 text(chip,"Arrow","›",22,{Position=UDim2.new(1,-22,0,8),Size=UDim2.fromOffset(16,28),TextColor3=T.Gold})
 self.CTA.Position=UDim2.fromOffset(chipW+10,0);self.CTA.Size=UDim2.new(1,-chipW-10,0,46)
 self.Footnote.Position=UDim2.fromOffset(chipW+10,48);self.Footnote.Size=UDim2.new(1,-chipW-10,0,18)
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
-- pass 203: shared pieces for the card pages
local function pageWidth(self)return math.max(300,self.PagePanel.Size.X.Offset-96)end
local function pill(parent,label,fill,ink,x,y,size)
 size=size or 12
 local w=TextService:GetTextSize(label,size,Enum.Font.BuilderSansBold,Vector2.new(400,40)).X+18
 -- deep fill + light text: dark text on colour gets outlined by the readability pass and reads busy
 local f=make("Frame",parent,{Name="Pill",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,size+10),BackgroundColor3=fill:Lerp(Color3.fromRGB(20,16,12),.45),BorderSizePixel=0,ZIndex=parent.ZIndex+2})
 make("UICorner",f,{CornerRadius=UDim.new(1,0)});make("UIStroke",f,{Color=fill,Thickness=1,Transparency=.2})
 text(f,"Label",label,size,{Font=Enum.Font.BuilderSansBold,Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=fill:Lerp(Color3.new(1,1,1),.55)})
 return f,w
end
-- column i (1-based) of n with a fixed gap, sized by scale so it always reaches the right edge
local function column(i,n,gap)return UDim2.new((i-1)/n,(i-1)*gap/n,0,0),UDim2.new(1/n,-gap*(n-1)/n,0,0)end
assert(column(1,3,12).X.Offset==0 and math.abs(column(3,3,12).X.Scale-2/3)<1e-5)
local function panel(self,name,height,color)
 local f=make("Frame",self.Content,{Name=name,Size=UDim2.new(1,-6,0,height or 0),LayoutOrder=self:nextOrder(),BackgroundColor3=color or T.Raised,BorderSizePixel=0,ZIndex=12})
 if not height then f.AutomaticSize=Enum.AutomaticSize.Y end
 make("UICorner",f,{CornerRadius=UDim.new(0,14)});edge(f,T.Line,.35)
 return f
end

-- Playstyles: a feature card for the picked playstyle (what it does, tradeoff, unlock, one action button)
-- above a grid of compact banner tiles. No separate detail page needed.
function Home:renderPerks()
 local C=self.O.C;local p=self.Data.Profile or{};local progress=p.Progression or{Gold=0,Playstyles={}}
 local chosen=self.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums"
 local current=C.King.Perks[self.PreviewPerk or""]and self.PreviewPerk or chosen
 self.PreviewPerk=current
 local perk=C.King.Perks[current];local access=progress.Playstyles[current]or{}
 local arms=Heraldry189[current]or{Field=T.Raised,Charge=T.Gold}
 local width=pageWidth(self);local wide=width>=700
 -- feature card
 local card=panel(self,"PlaystyleFeature",nil,arms.Field:Lerp(Color3.fromRGB(14,12,10),.62))
 edge(card,arms.Charge,.1)
 make("UIPadding",card,{PaddingBottom=UDim.new(0,18)})
 local art=make("Frame",card,{Name="Art",Position=UDim2.fromOffset(14,14),Size=wide and UDim2.fromOffset(250,228)or UDim2.new(1,-28,0,170),BackgroundColor3=arms.Field,BorderSizePixel=0,ZIndex=13})
 make("UICorner",art,{CornerRadius=UDim.new(0,10)})
 make("UIGradient",art,{Rotation=90,Color=ColorSequence.new(arms.Charge,arms.Field),Transparency=NumberSequence.new(.3,0)})
 local portrait=Visual.playstylePortrait(art,current);portrait.Size=UDim2.fromScale(1,1)
 local info=make("Frame",card,{Name="Info",BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.Y,ZIndex=13,
  Position=wide and UDim2.fromOffset(284,16)or UDim2.fromOffset(18,196),Size=wide and UDim2.new(1,-302,0,0)or UDim2.new(1,-36,0,0)})
 make("UIListLayout",info,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
 local status=access.Pending and"Saving unlock…"or current==chosen and"IN USE"or access.Starter and"STARTER · OWNED"or access.Owned and"OWNED"or((access.Cost or Progression.Prices[current]or 0).." ROYAL GOLD")
 local head=make("Frame",info,{Name="Head",BackgroundTransparency=1,Size=UDim2.new(1,0,0,40),LayoutOrder=1,ZIndex=13})
 text(head,"Name",perk.Name,34,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,-170,1,0),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 local tag=pill(head,status,current==chosen and T.Green or access.Owned and arms.Charge or T.Gold,T.Ink,0,8,13)
 tag.AnchorPoint=Vector2.new(1,0);tag.Position=UDim2.new(1,0,0,8)
 text(info,"Tagline",perk.Playstyle or"",16,{Font=Enum.Font.BuilderSansBold,TextColor3=arms.Charge:Lerp(Color3.new(1,1,1),.35),Size=UDim2.new(1,0,0,20),LayoutOrder=2})
 local function line(order,label,body,color)
  if not body or body==""then return end
  local row=make("Frame",info,{Name=label,BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.Y,Size=UDim2.new(1,0,0,0),LayoutOrder=order,ZIndex=13})
  text(row,"Label",string.upper(label),11,{Font=Enum.Font.BuilderSansBold,TextColor3=color,Size=UDim2.fromOffset(110,18)})
  text(row,"Body",body,14,{Position=UDim2.fromOffset(112,0),Size=UDim2.new(1,-112,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=Color3.fromRGB(226,218,200)})
 end
 line(3,"Strength",perk.Description,T.Green)
 line(4,"Tradeoff",perk.Tradeoff,Color3.fromRGB(226,120,96))
 local unit=perk.UnlockUnit and C.Units[perk.UnlockUnit];local building=perk.UnlockBuilding and C.Buildings[perk.UnlockBuilding]
 line(5,"Unlocks",unit and unit.DisplayName or building and building.DisplayName,T.Gold)
 line(6,"Your King",perk.KingRule,arms.Charge)
 -- the one action
 local locked=self:perkLocked();local busy=self.Data.Busy
 local label,can,fn
 if not access.Owned then
  local cost=access.Cost or Progression.Prices[current]or 0
  label=access.Pending and"Saving unlock…"or locked and"Leave the queue to unlock"or(progress.Gold or 0)<cost and string.format("Need %d Royal Gold (you have %d)",cost,progress.Gold or 0)or("Unlock for "..cost.." Royal Gold")
  can=not busy and not locked and not access.Pending and(progress.Gold or 0)>=cost and p.Status=="Ready"
  fn=function()self.O.ProfileAction("UnlockPlaystyle",current)end
 else
  label=self.PendingPerk and"Confirming…"or current==chosen and"✓ This is your playstyle"or locked and"Locked while queued"or("Use "..perk.Name)
  can=not busy and not locked and current~=chosen and not self.PendingPerk
  fn=function()if self:perkLocked()then return end;self.PendingPerk=current;self.PendingAt=os.clock();self.O.ChoosePerk(current);self.O.Refresh()end
 end
 local go=button(info,"PlaystyleAction",label,fn,true);go.Size=UDim2.new(1,0,0,46);go.TextSize=17;go.LayoutOrder=7;enable(go,can)
 -- tile grid
 self:section("All playstyles")
 local cols=width>=900 and 4 or width>=560 and 3 or 2
 local gap=10;local tileW=math.floor((width-gap*(cols-1))/cols);local tileH=150
 local ids=C.King.PerkOrder
 local grid=make("Frame",self.Content,{Name="PlaystyleTiles",BackgroundTransparency=1,Size=UDim2.new(1,-6,0,math.ceil(#ids/cols)*(tileH+gap)),LayoutOrder=self:nextOrder(),ZIndex=12})
 for i,id in ids do
  local def=C.King.Perks[id];local a=progress.Playstyles[id]or{};local h=Heraldry189[id]or{Field=T.Raised,Charge=T.Gold}
  local tile=button(grid,"Tile_"..id,"",function()self.PreviewPerk=id;self:render(self.Page,self.Data)end,false)
  local cp,cs=column((i-1)%cols+1,cols,gap);tile.Position=cp+UDim2.fromOffset(0,math.floor((i-1)/cols)*(tileH+gap));tile.Size=cs+UDim2.fromOffset(0,tileH)
  -- the portrait band carries the heraldic colour; the tile itself stays the neutral card
  tile.BackgroundColor3=T.Raised
  local s=tile:FindFirstChildWhichIsA("UIStroke")or edge(tile);s.Color=id==current and T.Gold or T.Edge;s.Thickness=id==current and 3 or 1;s.Transparency=id==current and 0 or .3
  local band=make("Frame",tile,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,0,88),BackgroundColor3=h.Field,BorderSizePixel=0,ZIndex=tile.ZIndex+1})
  make("UICorner",band,{CornerRadius=UDim.new(0,8)})
  make("UIGradient",band,{Rotation=90,Color=ColorSequence.new(h.Charge,h.Field),Transparency=NumberSequence.new(.35,0)})
  local pv=Visual.playstylePortrait(band,id);pv.Size=UDim2.fromScale(1,1)
  if not a.Owned then pv.ImageTransparency=.35 end
  text(tile,"Name",def.Name,15,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(10,98),Size=UDim2.new(1,-20,0,20),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
  text(tile,"State",id==chosen and"✓ In use"or a.Owned and"Owned"or((a.Cost or Progression.Prices[id]or 0).." Royal Gold"),12,
   {Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(10,121),Size=UDim2.new(1,-20,0,18),TextColor3=id==chosen and T.Green or a.Owned and T.Muted or T.Gold})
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
-- Party: one war-band card with three seats (you, then allies or open seats) and the actions that fit your role;
-- invitations, commanders in this server and other open war bands follow only when there is something to show.
function Home:renderParty()
 local lobby=self.Data.Lobby
 if not lobby then self:row("Connecting to the courtyard","Your party and other open banners will appear here shortly.");return end
 local party=lobby.MyParty;local locked=self.Data.Busy or self.Data.Queue and self.Data.Queue.Status~="Idle"
 local leader=not party or lobby.MyPartyLeader
 local width=pageWidth(self)
 local maximum=party and party.MaxMembers or 3
 local band=panel(self,"WarBand",nil,Color3.fromRGB(40,34,26))
 make("UIPadding",band,{PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18),PaddingTop=UDim.new(0,16),PaddingBottom=UDim.new(0,18)})
 make("UIListLayout",band,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,12)})
 text(band,"Title",party and(party.LeaderDisplayName.."'s war band")or"Your war band",30,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,34),LayoutOrder=1})
 text(band,"Subtitle",party and(string.format("%d of %d seats filled · ",party.MemberCount or 1,maximum)..(lobby.MyPartyLeader and"you lead: pick the battle"or"the leader picks the battle"))
  or"Bring one friend for 2v2 vs AI, or fill your seats for 2v2 and 3v3 against players.",14,{TextColor3=T.Muted,Size=UDim2.new(1,0,0,18),LayoutOrder=2})
 -- seats
 local seats=make("Frame",band,{Name="Seats",BackgroundTransparency=1,Size=UDim2.new(1,0,0,150),LayoutOrder=3,ZIndex=13})
 local gap=12;local seatW=math.floor((width-36-gap*(maximum-1))/maximum)
 local members=party and party.Members or{{UserId=self.O.Player.UserId,DisplayName=self.O.Player.DisplayName}}
 for i=1,maximum do
  local m=members[i]
  local seat
  if m then
   seat=button(seats,"Seat_"..i,"",function()self.O.ViewProfile(m.UserId)end,false)
   local av=Visual.avatar(seat,m.UserId,64);av.Position=UDim2.new(.5,-32,0,14)
   local player=game.Players:GetPlayerByUserId(m.UserId)
   text(seat,"Name",Titles.name(player and player:GetAttribute(Titles.Attribute),m.DisplayName or m.Name or""),15,{RichText=true,Font=Enum.Font.BuilderSansBold,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,Position=UDim2.fromOffset(8,86),Size=UDim2.new(1,-16,0,22),TextXAlignment=Enum.TextXAlignment.Center})
   local isLead=party and m.UserId==party.LeaderUserId or not party
   text(seat,"Role",isLead and"👑 LEADER"or"ALLY",12,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(8,112),Size=UDim2.new(1,-16,0,18),TextColor3=isLead and T.Gold or T.Muted,TextXAlignment=Enum.TextXAlignment.Center})
  else
   local canInvite=leader and not locked and self.O.InviteFriends~=nil
   seat=button(seats,"OpenSeat_"..i,"",canInvite and self.O.InviteFriends or nil,false)
   seat.BackgroundTransparency=.6
   local s=seat:FindFirstChildWhichIsA("UIStroke")or edge(seat);s.Transparency=.2;s.Color=T.Line
   text(seat,"Plus","+",44,{Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(0,22),Size=UDim2.new(1,0,0,50),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=T.Gold})
   text(seat,"Hint",canInvite and"Invite a friend"or"Open seat",14,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(8,90),Size=UDim2.new(1,-16,0,20),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=T.Muted})
   if not canInvite then enable(seat,false)end
  end
  local cp,cs=column(i,maximum,gap);seat.Position=cp;seat.Size=cs+UDim2.fromOffset(0,150)
 end
 -- actions
 local actions=make("Frame",band,{Name="Actions",BackgroundTransparency=1,Size=UDim2.new(1,0,0,48),LayoutOrder=4,ZIndex=13})
 local function act(name,label,fn,primary,x,w,on)
  local b=button(actions,name,label,fn,primary);b.Position=UDim2.new(x,x>0 and 6 or 0,0,0);b.Size=UDim2.new(w,x>0 and -6 or -6,1,0);b.TextSize=16;enable(b,on);return b
 end
 if not party then
  act("CreateParty","Create war band",function()self.O.Party("Create")end,true,0,.5,not locked)
  if self.O.InviteFriends then act("InviteRobloxFriends","Invite Roblox friends",self.O.InviteFriends,false,.5,.5,not locked)end
 else
  act("FindTeamMatch",lobby.MyPartyLeader and"Pick a team battle"or"Waiting for "..party.LeaderDisplayName,function()self.Mode=(party.MemberCount or 1)>2 and"3v3"or"2v2";self.O.Navigate("Play")end,true,0,.67,lobby.MyPartyLeader and not locked)
  act("LeaveParty","Leave",function()self.O.Party("Leave")end,false,.67,.33,not locked)
 end
 -- two friends are enough for a team battle: both on one side against two bots
 if party and(party.MemberCount or 1)==2 then
  local leads=lobby.MyPartyLeader and not locked
  local diff=self.CoopDifficulty or"Normal"
  local coop=make("Frame",band,{Name="CoopVsAI",BackgroundTransparency=1,Size=UDim2.new(1,0,0,48),LayoutOrder=5,ZIndex=13})
  local start=button(coop,"StartCoopVsAI",lobby.MyPartyLeader and("Start 2v2 vs AI · "..diff)or("2v2 vs AI: "..party.LeaderDisplayName.." starts"),function()self.O.Join("Coop2v2",false,self.CoopDifficulty or"Normal")end,true)
  start.Size=UDim2.new(.55,-6,1,0);start.TextSize=16;enable(start,leads and not(self.Data.BattleFormats and not(self.Data.BattleFormats["2v2"]and self.Data.BattleFormats["2v2"].Available)))
  for i,id in{"Easy","Normal","Hard"}do
   local b=button(coop,"Coop"..id,id,function()self.CoopDifficulty=id;self.O.Refresh()end,id==diff)
   b.Position=UDim2.new(.55+(i-1)*.15,0,0,0);b.Size=UDim2.new(.15,-6,1,0);b.TextSize=14;enable(b,leads)
  end
  text(band,"CoopHint","2v2 vs AI: you two on one team against two bots named Bot. The leader picks the difficulty. Rewards match Singleplayer.",12,{TextColor3=T.Muted,Size=UDim2.new(1,0,0,32),LayoutOrder=6})
 end
 if locked then text(band,"Locked","You're in the matchmaking queue: leave it to change your war band.",13,{TextColor3=T.Gold,Size=UDim2.new(1,0,0,18),LayoutOrder=7})end
 -- invitations (only when there are some)
 if #(lobby.Invites or{})>0 then
  self:section("Invitations")
  for _,invite in lobby.Invites do
   local c=panel(self,"Invite_"..invite.Id,84,Color3.fromRGB(54,44,26));edge(c,T.Gold,.2)
   local av=Visual.avatar(c,invite.From,52);av.Position=UDim2.fromOffset(16,16)
   text(c,"From",invite.Name.." wants you in their war band",16,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(82,18),Size=UDim2.new(1,-330,0,22)})
   text(c,"Expiry","Expires in 60 seconds",12,{Position=UDim2.fromOffset(82,44),Size=UDim2.new(1,-330,0,18),TextColor3=T.Muted})
   local acc=button(c,"Accept","Join",function()self.O.Party("AcceptInvite",invite.Id)end,true);acc.Position=UDim2.new(1,-236,0,20);acc.Size=UDim2.fromOffset(110,44);enable(acc,not locked and not party)
   local dec=button(c,"Decline","No thanks",function()self.O.Party("DeclineInvite",invite.Id)end);dec.Position=UDim2.new(1,-118,0,20);dec.Size=UDim2.fromOffset(102,44);enable(dec,not locked)
  end
 end
 -- commanders in this server
 local others={};for _,pl in lobby.Players or{}do if pl.UserId~=self.O.Player.UserId then others[#others+1]=pl end end
 self:section("Commanders in this server")
 if #others==0 then
  self:row("Nobody else is here yet","Tap an open seat above to invite Roblox friends. When they join this server, they show up here.")
 elseif not leader then
  self:row("Only the leader can invite","Ask "..party.LeaderDisplayName.." to invite your next ally.")
 else
  local sent={};for _,inv in lobby.SentInvites or{}do sent[inv.To]=inv end
  local cols=width>=700 and 3 or 2;local cw=math.floor((width-10*(cols-1))/cols)
  local grid=make("Frame",self.Content,{Name="Commanders",BackgroundTransparency=1,Size=UDim2.new(1,-6,0,math.ceil(#others/cols)*78),LayoutOrder=self:nextOrder(),ZIndex=12})
  local full=party and(party.MemberCount or 0)>=(party.MaxMembers or 3)
  for i,pl in others do
   local cp,cs=column((i-1)%cols+1,cols,10)
   local c=make("Frame",grid,{Name="Commander_"..pl.UserId,Position=cp+UDim2.fromOffset(0,math.floor((i-1)/cols)*78),Size=cs+UDim2.fromOffset(0,68),BackgroundColor3=T.Raised,BorderSizePixel=0,ZIndex=13})
   make("UICorner",c,{CornerRadius=UDim.new(0,12)});edge(c,T.Line,.4)
   local av=Visual.avatar(c,pl.UserId,44);av.Position=UDim2.fromOffset(12,12)
   text(c,"Name",pl.DisplayName,15,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(64,22),Size=UDim2.new(1,-170,0,22),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
   local waiting=sent[pl.UserId]
   local b=button(c,"Invite",waiting and"Withdraw"or"Invite",function()self.O.Party(waiting and"RevokeInvite"or"Invite",waiting and waiting.Id or pl.UserId)end,not waiting)
   b.Position=UDim2.new(1,-100,0,14);b.Size=UDim2.fromOffset(88,40);enable(b,not locked and(waiting~=nil or not full))
  end
 end
 -- other war bands
 local open={};for _,pp in lobby.Parties or{}do if pp.Id~=lobby.MyPartyId then open[#open+1]=pp end end
 if #open>0 then
  self:section("Open war bands")
  for _,pp in open do
   local c=panel(self,"Party_"..pp.Id,76)
   local av=Visual.avatar(c,pp.LeaderUserId,48);av.Position=UDim2.fromOffset(14,14)
   text(c,"Name",pp.LeaderDisplayName.."'s war band",16,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(76,14),Size=UDim2.new(1,-210,0,22)})
   text(c,"Slots",string.format("%d of %d seats filled",pp.MemberCount or 0,pp.MaxMembers or 3),12,{Position=UDim2.fromOffset(76,40),Size=UDim2.new(1,-210,0,18),TextColor3=T.Muted})
   local j=button(c,"Join","Join",function()self.O.Party("Join",pp.Id)end,true);j.Position=UDim2.new(1,-116,0,16);j.Size=UDim2.fromOffset(100,44)
   enable(j,not locked and not party and(pp.MemberCount or 0)<(pp.MaxMembers or 3))
  end
 end
end
-- Daily orders: a header with today's progress pips, the completion bonus and a live reset countdown;
-- three order cards with an icon, a big progress bar and reward pills; the weekly campaign as a wide card.
local orderIcons={{"research","Book"},{"build","House"},{"destroy","Castle"},{"building","Castle"},{"farm","Wheat"},{"train","Army"},{"recruit","Army"},
 {"win","Trophy"},{"defeat","Sword"},{"kill","Sword"},{"spell","Magic"},{"ship","Anchor"},{"match","Flag"},{"finish","Flag"}}
local function orderIcon(def)
 local s=string.lower((def.Name or"").." "..(def.Description or""))
 for _,k in orderIcons do if s:find(k[1],1,true)then return k[2]end end
 return"Star"
end
function Home.untilReset(now)
 local left=86400-(now%86400)
 return string.format("%dh %02dm",left//3600,(left%3600)//60)
end
assert(Home.untilReset(0)=="24h 00m"and Home.untilReset(86400-61)=="0h 01m")
local function rewards(parent,def,x,y)
 for _,r in{{def.XP,"XP",T.Muted},{def.Renown,"Renown",T.Muted},{def.Gold,"Royal Gold",T.Gold}}do
  if(r[1]or 0)>0 then local _,w=pill(parent,"+"..r[1].." "..r[2],r[3],T.Ink,x,y,12);x+=w+6 end
 end
end
function Home:renderOrders()
 local p=self.Data.Profile;local s=p and p.Challenges
 if not s then self:row("Loading orders","Your saved objectives will appear here.");return end
 local width=pageWidth(self)
 -- header
 local head=panel(self,"OrdersHeader",92,Color3.fromRGB(44,36,24))
 text(head,"Title","Today's orders",26,{Font=Enum.Font.LuckiestGuy,Position=UDim2.fromOffset(18,14),Size=UDim2.new(.5,0,0,30)})
 for i=1,3 do
  local on=i<=(s.PaidCount or 0)
  local pip=make("Frame",head,{Position=UDim2.fromOffset(18+(i-1)*30,56),Size=UDim2.fromOffset(22,22),BackgroundColor3=on and T.Green or Color3.fromRGB(70,62,52),BorderSizePixel=0,ZIndex=14})
  make("UICorner",pip,{CornerRadius=UDim.new(1,0)})
  if on then text(pip,"Tick","✓",14,{Font=Enum.Font.BuilderSansBold,Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=T.Ink})end
 end
 text(head,"Bonus",s.Bonus and"Daily bonus earned!"or"Finish all 3 for a bonus: +40 XP, +20 Renown, +5 Royal Gold",13,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(112,58),Size=UDim2.new(1,-330,0,18),TextColor3=s.Bonus and T.Green or T.Gold})
 local clock=text(head,"Reset","New orders in "..Home.untilReset(os.time()),14,{Font=Enum.Font.BuilderSansBold,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-18,0,20),Size=UDim2.fromOffset(220,20),TextXAlignment=Enum.TextXAlignment.Right,TextColor3=T.Muted})
 task.spawn(function()while clock.Parent do clock.Text="New orders in "..Home.untilReset(os.time());task.wait(30)end end)
 -- order cards
 local function orderCard(parent,def,x,w,h,weekly) -- x: position, w: width (UDim2), h: height
  local done=def.Earned
  local c=make("Frame",parent,{Name="Order_"..def.Id,Position=x,Size=w+UDim2.fromOffset(0,h),BackgroundColor3=done and Color3.fromRGB(34,48,30)or T.Raised,BorderSizePixel=0,ZIndex=13})
  make("UICorner",c,{CornerRadius=UDim.new(0,14)});edge(c,done and T.Green or weekly and T.Gold or T.Line,done and .1 or .35)
  local ic=UI.icon(c,weekly and"Trophy"or orderIcon(def),36);ic.Position=UDim2.fromOffset(16,16);ic.ZIndex=c.ZIndex+1
  text(c,"Name",def.Name,18,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(62,14),Size=UDim2.new(1,-78,0,24)})
  text(c,"Description",def.Description,13,{Position=UDim2.fromOffset(62,40),Size=UDim2.new(1,-78,0,h-112),TextYAlignment=Enum.TextYAlignment.Top,TextColor3=T.Muted})
  local frac=math.clamp((def.Progress or 0)/math.max(1,def.Goal or 1),0,1)
  local track=make("Frame",c,{Name="Track",Position=UDim2.new(0,16,1,-66),Size=UDim2.new(1,-32,0,14),BackgroundColor3=Color3.fromRGB(28,24,20),BorderSizePixel=0,ZIndex=14})
  make("UICorner",track,{CornerRadius=UDim.new(1,0)})
  local fill=make("Frame",track,{Size=UDim2.fromScale(frac,1),BackgroundColor3=done and T.Green or T.Gold,BorderSizePixel=0,ZIndex=15})
  make("UICorner",fill,{CornerRadius=UDim.new(1,0)})
  text(c,"Progress",done and"✓ Complete"or(math.floor(def.Progress or 0).." / "..def.Goal),14,{Font=Enum.Font.BuilderSansBold,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,1,-46),Size=UDim2.fromOffset(120,20),TextXAlignment=Enum.TextXAlignment.Right,TextColor3=done and T.Green or T.Text})
  rewards(c,def,16,h-44)
 end
 local cols=width>=760 and 3 or 1
 local gap=12;local ch=cols==3 and 176 or 160
 local grid=make("Frame",self.Content,{Name="DailyOrders",BackgroundTransparency=1,Size=UDim2.new(1,-6,0,math.ceil(#s.Daily/cols)*(ch+gap)),LayoutOrder=self:nextOrder(),ZIndex=12})
 for i,def in s.Daily do local cp,cs=column((i-1)%cols+1,cols,gap);orderCard(grid,def,cp+UDim2.fromOffset(0,math.floor((i-1)/cols)*(ch+gap)),cs,ch)end
 self:section("This week")
 local wk=make("Frame",self.Content,{Name="Weekly",BackgroundTransparency=1,Size=UDim2.new(1,-6,0,140),LayoutOrder=self:nextOrder(),ZIndex=12})
 orderCard(wk,s.Weekly,UDim2.new(),UDim2.fromScale(1,0),140,true)
 self:row("Commander titles · "..s.Renown.." Renown","Renown from orders unlocks titles you can show before your name.",function()self.O.Navigate("Titles")end,{Name="OpenTitlesFromOrders"})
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
  self:row("Send feedback","Tell the developer what felt great, bad or confusing.",function()local e=self.O.Player.PlayerScripts:FindFirstChild("RTSOpenFeedback");if e then e:Fire()end end,{Name="SendFeedback"})
 end
 local stats=make("Frame",self.Content,{Name="MatchRecord",Size=UDim2.new(1,-6,0,90),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 for i,v in {{"WINS",p.Wins or 0},{"LOSSES",p.Losses or 0},{"MATCHES",p.Matches or 0}}do
  text(stats,"Stat_"..i,tostring(v[2]),34,{Font=Enum.Font.LuckiestGuy,TextColor3=T.Accent,Position=UDim2.new((i-1)/3,0,0,2),Size=UDim2.new(1/3,-6,0,48),TextXAlignment=Enum.TextXAlignment.Center})
  text(stats,"Caption_"..i,v[1],10,{TextColor3=T.Muted,Position=UDim2.new((i-1)/3,0,0,58),Size=UDim2.new(1/3,-6,0,22),TextXAlignment=Enum.TextXAlignment.Center})
 end
 -- player research 2026-12: collectors want to see how far along they are
 if own and(p.Pets or p.Cosmetics)then
  local Pets,Cos=require(script.Parent.RTSPets),require(script.Parent.RTSCosmetics189)
  local function have(owned,list)local n=0;for _,x in list do if owned and owned[x.Id]then n+=1 end end;return n end
  self:row(string.format("Collection · Pets %d/%d · Skins %d/%d",have(p.Pets and p.Pets.Owned,Pets.Pets),#Pets.Pets,have(p.Cosmetics and p.Cosmetics.Owned,Cos.Skins),#Cos.Skins),
   "Pets come from chests after matches. Skins come from daily rewards, the story and the shop.",function()local e=self.O.Player.PlayerScripts:FindFirstChild("RTSOpenPets213");if e then e:Fire()end end,{Name="Collection"})
 end
 -- pass 193: ranked tier and rating per format (everyone starts at 1000, Bronze)
 local Ranked=require(script.Parent.RTSRanked193)
 self:section("Ranked")
 local ranks=make("Frame",self.Content,{Name="RankedRecord",Size=UDim2.new(1,-6,0,96),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
 for i,f in Ranked.Formats do
  local e=Ranked.entry(p.Ranked,f);local tier,colour=Ranked.tier(e.R)
  local x=UDim2.new((i-1)/3,0,0,0)
  text(ranks,"Format_"..f,f,12,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Muted,Position=x,Size=UDim2.new(1/3,-6,0,16),TextXAlignment=Enum.TextXAlignment.Center})
  text(ranks,"Tier_"..f,string.upper(tier),24,{Font=Enum.Font.LuckiestGuy,TextColor3=colour,Position=x+UDim2.fromOffset(0,18),Size=UDim2.new(1/3,-6,0,30),TextXAlignment=Enum.TextXAlignment.Center})
  text(ranks,"Rating_"..f,e.R.." rating  ·  "..e.W.."-"..e.L,12,{TextColor3=T.Text,Position=x+UDim2.fromOffset(0,52),Size=UDim2.new(1/3,-6,0,18),TextXAlignment=Enum.TextXAlignment.Center})
 end
 if own then self:row("How ranked works","Every 1v1, 2v2 and 3v3 multiplayer match is ranked. Beat stronger teams to climb faster. Bronze, Silver 1100, Gold 1250, Platinum 1400, Diamond 1550, Champion 1700.")end
 -- pass 197: clans. Found one with a tag and a name, or join one by its tag; multiplayer wins count for the clan.
 if own then
  self:section("Clan")
  local remote=game.ReplicatedStorage.RTS.Events:FindFirstChild("ClanAction")
  local function call(action,a,b)
   if not remote then return end
   task.spawn(function()
    local ok,r=pcall(function()return remote:InvokeServer(action,a,b)end)
    if not ok or typeof(r)~="table"then self:message("Clans are not available right now.");return end
    if r.Message then self:message(r.Message)end
    if r.Ok then self.ClanInfo=r.Clan or false;self.O.Refresh()end
   end)
  end
  if self.ClanInfo==nil and remote and not self.ClanLoading then
   self.ClanLoading=true
   task.spawn(function()
    local ok,r=pcall(function()return remote:InvokeServer("Mine")end)
    self.ClanLoading=false;self.ClanInfo=ok and typeof(r)=="table"and r.Clan or false
    if self.Page=="Profile"then self.O.Refresh()end
   end)
  end
  local c=self.ClanInfo
  if c then
   self:row("["..c.Tag.."] "..c.Name,string.format("%d / %d members  ·  %d multiplayer wins. Your tag shows above your head; friends join with the tag %s.",c.Count,c.Max,c.Wins,c.Tag))
   local bar=make("Frame",self.Content,{Name="ClanLeave",Size=UDim2.new(1,-6,0,50),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
   local leave=button(bar,"LeaveClan","Leave clan",function()call("Leave")end);leave.Size=UDim2.new(.4,0,0,46)
  elseif c==false then
   local function box(parent,name,placeholder,x,w)
    local t=make("TextBox",parent,{Name=name,Text="",PlaceholderText=placeholder,ClearTextOnFocus=false,Font=Enum.Font.BuilderSansBold,TextSize=16,TextColor3=T.Text,TextXAlignment=Enum.TextXAlignment.Left,Position=UDim2.new(x,0,0,4),Size=UDim2.new(w,-6,0,46),ZIndex=13})
    Visual.glass(t);make("UIPadding",t,{PaddingLeft=UDim.new(0,14)});return t
   end
   self:row("Join a clan","Ask a friend for their clan's tag. Clan members' multiplayer wins add up on the Top clans board.")
   local join=make("Frame",self.Content,{Name="ClanJoin",Size=UDim2.new(1,-6,0,58),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
   local jt=box(join,"JoinTag","Clan tag, e.g. WOLF",0,.6)
   local jb=button(join,"JoinClan","Join",function()call("Join",jt.Text)end,true);jb.Position=UDim2.new(.6,0,0,4);jb.Size=UDim2.new(.4,-6,0,46)
   self:row("Found a clan","A tag of 2 to 5 letters or digits, and a name of 3 to 24 characters.")
   local make1=make("Frame",self.Content,{Name="ClanCreate",Size=UDim2.new(1,-6,0,58),BackgroundTransparency=1,LayoutOrder=self:nextOrder(),ZIndex=12})
   local ct=box(make1,"CreateTag","Tag",0,.25)
   local cn=box(make1,"CreateName","Clan name",.25,.45)
   local cb=button(make1,"CreateClan","Found",function()call("Create",ct.Text,cn.Text)end);cb.Position=UDim2.new(.7,0,0,4);cb.Size=UDim2.new(.3,-6,0,46)
  else
   self:row("Loading your clan","One moment.")
  end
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
 self:row("Replay tutorial","Beat the raiders, build an army and burn down their Castle, with help at every step.",function()require(script.Parent.RTSFirstJoinGuide132).open({Replay=true})end,{Name="ReplayTutorial"})
 local a=self.O.C.Avatar;local lo,hi=a.MinWalkSpeed,a.MaxWalkSpeed
 local speed=s.AvatarSpeed or 18
 local avatarSlider=UI.slider(self.Content,"AvatarSpeed","Character movement",math.clamp((speed-lo)/math.max(1,hi-lo),0,1),function(v)self.O.Setting("AvatarSpeed",math.floor(lo+(hi-lo)*v+.5))end,{Format=function(v)return math.floor(lo+(hi-lo)*v+.5).." studs/s"end});avatarSlider.LayoutOrder=self:nextOrder()
 self:row("Character speed","Changes your avatar only. Army movement and combat rules are unchanged.")
 self:section("About")
 self:row("Artwork credits","Artists and asset sources used in IRONVALE.",function()self:render("Credits",self.Data)end)
end
function Home:renderGuide()
 self:row("Tutorial","Replay the 5-minute tutorial battle. You can skip it at any point.", function()require(script.Parent.RTSFirstJoinGuide132).open({Replay=true})end,{Primary=true,Name="GuideTutorial"})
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
-- pass 210: leaderboards and Beat This Siege. Boards come from the server (cached there for a minute); the page
-- shows what it has and redraws once a fresh copy arrives.
function Home:leaderboards()
 if self.Boards and os.clock()-(self.BoardsAt or 0)<30 then return self.Boards end
 if not self.BoardsLoading then
  self.BoardsLoading=true
  task.spawn(function()
   local remote=game.ReplicatedStorage.RTS.Events:FindFirstChild("GetLeaderboards")
   local ok,data=pcall(function()return remote and remote:InvokeServer()end)
   self.BoardsLoading=false
   if ok and typeof(data)=="table"and typeof(data.Boards)=="table"then
    self.Boards,self.BoardsAt=data.Boards,os.clock()
    if self.Page=="Ranks"or self.Page=="Sieges"then self:render(self.Page,self.Data)end
   end
  end)
 end
 return self.Boards
end
function Home:boardRows(parent,board,limit,width)
 local me=self.O.Player.UserId
 local rows=board and board.Rows or{}
 local list=make("Frame",parent,{Name="Board_"..(board and board.Id or"none"),BackgroundTransparency=1,Size=UDim2.new(1,0,0,math.max(1,math.min(limit,#rows))*30+4),ZIndex=13})
 if #rows==0 then text(list,"Empty",board and"No scores yet. Be the first!"or"Loading…",14,{TextColor3=T.Muted,Size=UDim2.new(1,0,0,26),ZIndex=14});return list end
 for i=1,math.min(limit,#rows)do local r=rows[i];local mine=r.UserId==me
  local row=make("Frame",list,{Name="Rank"..i,Position=UDim2.fromOffset(0,(i-1)*30),Size=UDim2.new(1,0,0,28),BackgroundColor3=mine and T.Gold or Color3.fromRGB(34,30,26),BackgroundTransparency=mine and .75 or .2,BorderSizePixel=0,ZIndex=13})
  make("UICorner",row,{CornerRadius=UDim.new(0,6)})
  local medal=({Color3.fromRGB(236,196,80),Color3.fromRGB(200,206,214),Color3.fromRGB(200,140,90)})[i]
  text(row,"Place","#"..r.Rank,14,{Font=Enum.Font.BuilderSansBold,TextColor3=medal or T.Muted,Position=UDim2.fromOffset(10,0),Size=UDim2.fromOffset(44,28),TextYAlignment=Enum.TextYAlignment.Center,ZIndex=14})
  text(row,"Name",r.Name or"?",14,{Font=Enum.Font.BuilderSansBold,Position=UDim2.fromOffset(56,0),Size=UDim2.new(1,-160,0,28),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=14})
  text(row,"Score",tostring(r.Score)..(board.Unit and(" "..board.Unit)or""),14,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,0),Size=UDim2.fromOffset(100,28),TextXAlignment=Enum.TextXAlignment.Right,TextYAlignment=Enum.TextYAlignment.Center,ZIndex=14})
 end
 return list
end
function Home:renderRanks()
 local boards=self:leaderboards()
 if not boards then self:row("Loading the leaderboards","The top commanders appear here in a moment.");return end
 for _,b in boards do
  self:section(b.Title)
  local holder=make("Frame",self.Content,{Name="Holder_"..b.Id,BackgroundTransparency=1,Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=self:nextOrder(),ZIndex=12})
  self:boardRows(holder,b,10)
 end
 self:row("How boards work","Ranked boards show each player's current rating in 1v1, 2v2 and 3v3. Beat This Siege keeps your best score on each challenge; a new siege opens every Monday. Wins count multiplayer victories. Boards refresh every minute.")
end
-- pass 198: Survival, its own mode: three maps, endless waves, score = waves cleared
function Home:renderSurvival()
 local Sieges=require(script.Parent.RTSSieges)
 local best=self.Data.Profile and self.Data.Profile.Sieges or{}
 local boards=self:leaderboards()or{}
 self:row("How Survival works","Waves walk the road to your Castle, each bigger than the last. Build farms, barracks and towers, and train troops with the gold every cleared wave pays. How many waves can you hold?")
 for i,def in Sieges.SurvivalMaps do
  local card=panel(self,"Survival_"..def.Id,nil,Color3.fromRGB(46,26,26))
  make("UIPadding",card,{PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18),PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,16)})
  make("UIListLayout",card,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
  text(card,"Kicker","SURVIVAL  ·  MAP "..i,12,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.new(1,0,0,14),LayoutOrder=1})
  text(card,"Title",def.Title,32,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,36),LayoutOrder=2})
  text(card,"Pitch",def.Pitch,15,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=Color3.fromRGB(226,218,200),LayoutOrder=3})
  text(card,"Best",best[def.Id]and("Your best: "..best[def.Id].." waves")or"Not played yet",14,{Font=Enum.Font.BuilderSansBold,Size=UDim2.new(1,0,0,18),TextColor3=T.Text,LayoutOrder=4})
  local go=button(card,"StartSurvival","Start "..def.Title,not self.Data.Busy and function()self.O.StartSiege(def.Id)end or nil,true)
  go.Size=UDim2.new(1,0,0,46);go.TextSize=18;go.LayoutOrder=5
  if self.Data.Busy then enable(go,false)end
  local board;for _,b in boards do if b.Survival==def.Id then board=b end end
  self:section("Top survivors · "..def.Title)
  local holder=make("Frame",self.Content,{Name="Top_"..def.Id,BackgroundTransparency=1,Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=self:nextOrder(),ZIndex=12})
  self:boardRows(holder,board,5)
 end
end
function Home:renderSieges()
 local Sieges=require(script.Parent.RTSSieges);local C=self.O.C
 local best=self.Data.Profile and self.Data.Profile.Sieges or{}
 local boards=self:leaderboards()or{}
 -- pass 193: one siege is open each week; it comes first, the others show when they return
 local now=workspace:GetServerTimeNow();local open=Sieges.current(now);local order={open}
 for _,def in Sieges.List do if def~=open then order[#order+1]=def end end
 for _,def in order do
  local isOpen=def==open
  local weeksAway=0;if not isOpen then for k=1,#Sieges.List do if Sieges.current(now+k*Sieges.Week)==def then weeksAway=k;break end end end
  local card=panel(self,"Siege_"..def.Id,nil,isOpen and Color3.fromRGB(40,34,26)or Color3.fromRGB(30,30,30))
  make("UIPadding",card,{PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18),PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,16)})
  make("UIListLayout",card,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
  text(card,"Kicker",isOpen and("THIS WEEK'S SIEGE  ·  NEW SIEGE IN "..string.upper(Sieges.timeLeft(now)))or("RETURNS IN "..weeksAway..(weeksAway==1 and" WEEK"or" WEEKS")),12,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.new(1,0,0,14),LayoutOrder=1})
  text(card,"Title",def.Title,32,{Font=Enum.Font.LuckiestGuy,Size=UDim2.new(1,0,0,36),LayoutOrder=2})
  text(card,"Pitch",def.Pitch,15,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=Color3.fromRGB(226,218,200),LayoutOrder=3})
  text(card,"Question",def.Question,18,{Font=Enum.Font.BuilderSansBold,TextColor3=T.Gold,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=4})
  local army={};for _,u in def.Army do local n=(C.Units[u[1]]and C.Units[u[1]].DisplayName or u[1]);if u[2]>1 then n=n:sub(-3)=="man"and n:sub(1,-4).."men"or n.."s"end;army[#army+1]=u[2].." "..n end
  local spell=C.Spells[def.Spell]
  text(card,"Army","You get: "..table.concat(army," · ").." · one ready "..(spell and spell.Name or def.Spell).."   ·   Hold for "..Sieges.clock(def.Seconds).." against "..#def.Waves.." waves",13,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextColor3=T.Muted,LayoutOrder=5})
  text(card,"Best",best[def.Id]and("Your best: "..best[def.Id].." points")or"Not played yet",14,{Font=Enum.Font.BuilderSansBold,Size=UDim2.new(1,0,0,18),TextColor3=T.Text,LayoutOrder=6})
  if isOpen then
   local go=button(card,"StartSiege","Start "..def.Title,not self.Data.Busy and function()self.O.StartSiege(def.Id)end or nil,true)
   go.Size=UDim2.new(1,0,0,46);go.TextSize=18;go.LayoutOrder=7
   if self.Data.Busy then enable(go,false)end
  end
  local board;for _,b in boards do if b.Siege==def.Id then board=b end end
  self:section("Top scores · "..def.Title)
  local holder=make("Frame",self.Content,{Name="Top_"..def.Id,BackgroundTransparency=1,Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=self:nextOrder(),ZIndex=12})
  self:boardRows(holder,board,5)
 end
 self:row("Send it to a friend","Finish a siege and screenshot your result card. Your friends can play the same battle and try to beat your score.")
end
function Home:render(page,data)
 local previousPage=self.Page
 if self.Page then self.PageScroll[self.Page]=self.Content.CanvasPosition end
 self.Page=page;self.Data=data or{};self.Primary=nil;self.Footer.Visible=false;self.QueueTime=nil
 self.O.Player:SetAttribute("RTS_HomePage",self.Root.Visible and page or"Home")
 clear(self.Content);self.Order=0
 -- the play pages put a playstyle chip beside the start button; every other page gets the full-width button back
 if self.FooterChip then self.FooterChip:Destroy();self.FooterChip=nil end
 self.CTA.Position=UDim2.new();self.CTA.Size=UDim2.new(1,0,0,46);self.Footnote.Position=UDim2.fromOffset(0,48);self.Footnote.Size=UDim2.new(1,0,0,18)
 local names={Credits="Artwork credits",Play="Multiplayer",Practice="Singleplayer",Party="Your party",Perks="Playstyles",PerkDetail="Playstyle details",People="Commanders",Customize="Make it yours",Contracts="Daily orders",Titles="Earned titles",Profile="Your profile",Settings="Settings",Guide="How to play",Sieges="Beat This Siege",Ranks="Leaderboards",Survival="Survival"}
 local hints={Sieges="Short tactical challenges: a fixed army, one spell and a clock. Beat your friends' scores.",Ranks="The best commanders in IRONVALE.",Credits="Artist-made models adapted for IRONVALE. Thank you to their creators.",Play="Play against other commanders. Choose your team size.",Practice="The same battlefields and rules, with bots filling both teams.",Party="Gather your allies, then let the leader choose a team battle.",Perks="Choose a card to explore its strengths, tradeoffs and unlocks.",PerkDetail="Your strategic identity for the coming battle.",People="Browse the profiles and medals of commanders in this server.",Customize="Preview your colours, banner and portrait frame before saving.",Contracts="Complete daily orders for Royal Gold, XP and Renown.",Titles="Earn titles through orders and medals. Equip one to show before your name.",Profile="Your record, medal collection and featured achievements.",Settings="Your saved preferences.",Guide="Learn the opening, then put it into practice."}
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
 elseif page=="Survival"then self:renderSurvival() -- pass 198
 elseif page=="Profile"then self:renderProfile()
 elseif page=="Credits"then self:renderCredits()
 elseif page=="Settings"then self:renderSettings()
 elseif page=="Guide"then self:renderGuide()
 elseif page=="Sieges"then self:renderSieges()
 elseif page=="Ranks"then self:renderRanks()end
 self.Content.CanvasPosition=self.PageScroll[page]or Vector2.zero
 self:layout();self:update(true)
 if previousPage~=page then
  local reduced=self.O.Player:GetAttribute("RTS_ReducedMotion")==true
  if page=="Home"then Visual.intro(self.Wordmark,self.Nav,reduced)else Visual.enter(self.Content,self.PageTitle,self.PageHint,reduced)end
 end
end

function Home:layout()
 if self.Shell then
  self.Shell:layout()
  -- pass 217: the match screens use a lighter sheet, clear at the top and dense behind the start button,
  -- so the battlefield stays in view behind the choices
  local play=self.Page=="Play"or self.Page=="Practice"and self.SoloTab=="Skirmish"
  local veil=self.PagePanel:FindFirstChild("PlayVeil")or make("UIGradient",self.PagePanel,{Name="PlayVeil",Rotation=90,
   Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(.55,.3),NumberSequenceKeypoint.new(1,0)})})
  veil.Enabled=play
  if play then self.PagePanel.BackgroundTransparency=.12 end
  self.PageField.BackgroundTransparency=play and .78 or .4
  return
 end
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
  b.TextColor3=yes and T.Accent or(id=="Play"and T.Gold or T.Text) -- no grey nav (visual audit fix 9)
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
  -- redraw once when the bot-match offer becomes available
  if q.CanSwitchToAI and elapsed>=Home.AIOfferSeconds and self.AIOfferShown~=q.Since then self.AIOfferShown=q.Since;self.O.Refresh()end
 else self.Status.Text=self.Message or""end
 if self.Shell then self.Shell:update(data)end
 if self.PendingPerk and os.clock()-(self.PendingAt or 0)>6 then self.PendingPerk=nil;self:message("No confirmation received. Review your selected playstyle before retrying.");self.O.Refresh()end
end
return Home
