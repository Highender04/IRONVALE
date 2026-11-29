-- Lobby-only composition. Existing Home actions and page renderers retain authority.
local Shell={};Shell.__index=Shell
local Tween=game:GetService("TweenService")
local Theme=require(script.Parent.RTSInterfaceTheme90)
local C=Theme.C
local UI=require(script.Parent.IronvaleUI)
local function make(class,parent,p)local x=Instance.new(class);for k,v in p do x[k]=v end;x.Parent=parent;return x end
local function label(parent,name,value,size,p)
 local t={Name=name,Text=value,TextSize=size,Font=Theme.Body,TextColor3=C.Text,BackgroundTransparency=1,BorderSizePixel=0,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=parent.ZIndex+1}
 for k,v in p or{}do t[k]=v end;return make("TextLabel",parent,t)
end
local function panel(parent,name)
 local f=make("Frame",parent,{Name=name,BackgroundColor3=C.Panel,BackgroundTransparency=Theme.PanelTransparency,BorderSizePixel=0,ZIndex=9})
 make("UICorner",f,{CornerRadius=UDim.new(0,Theme.PanelRadius)})
 make("UIStroke",f,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Theme.Stud and C.Edge or C.Line,Transparency=Theme.Stud and .1 or .45,Thickness=Theme.Stud and 2 or 1})
 if Theme.Stud then
  make("UIGradient",f,{Name="BrickBevel189",Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),ColorSequenceKeypoint.new(.08,Color3.new(1,1,1)),ColorSequenceKeypoint.new(.12,Color3.fromRGB(226,228,236)),ColorSequenceKeypoint.new(.85,Color3.fromRGB(212,214,224)),ColorSequenceKeypoint.new(1,Color3.fromRGB(156,160,176))})})
 end
 return f
end
local function studs(parent,alpha,color)
 if not Theme.Stud then return end
 local strip=make("ImageLabel",parent,{Name="StudStrip189",Image=Theme.StudTile,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(112,112),Size=UDim2.new(1,-10,0,14),Position=UDim2.fromOffset(5,4),BackgroundTransparency=1,BorderSizePixel=0,ImageTransparency=0,ImageColor3=color or Color3.new(1,1,1),Active=false,ZIndex=parent.ZIndex+1})
 make("UICorner",strip,{CornerRadius=UDim.new(0,4)})
 return strip
end
local function action(parent,name,callback)
 local b=make("TextButton",parent,{Name=name,Text="",BackgroundTransparency=1,BorderSizePixel=0,AutoButtonColor=false,Size=UDim2.fromScale(1,1),ZIndex=12})
 b.Activated:Connect(callback);return b
end
function Shell.new(h)
 local self=setmetatable({H=h,Cards={}},Shell)
 local root=h.Root
 self.Header=make("Frame",root,{Name="CitadelNavigation112",Size=UDim2.new(1,0,0,88),BackgroundTransparency=1,ZIndex=15})
 self.HeaderLine=make("Frame",self.Header,{Name="FineRule",Position=UDim2.new(0,28,1,-1),Size=UDim2.new(1,-56,0,1),BackgroundColor3=C.Line,BackgroundTransparency=.78,BorderSizePixel=0,ZIndex=16})
 h.Wordmark.Parent=self.Header;h.Subtitle.Parent=self.Header;h.Subtitle.Text="THE CITADEL";h.Subtitle.TextColor3=C.Gold
 self.Brand=action(self.Header,"Home",function()h.O.Navigate("Home")end)
 if Theme.Stud then self.Logo=make("ImageLabel",self.Header,{Name="StudLogo189",Image=Theme.Logo,BackgroundTransparency=1,BorderSizePixel=0,ScaleType=Enum.ScaleType.Fit,Active=false,ZIndex=17})end
 self.Profile=panel(self.Header,"CommanderAccount");self.Profile.ZIndex=16
 local b=h.NavButtons.Profile;b.Parent=self.Profile;b.Text="";b.ZIndex=20
 local pad=b:FindFirstChildOfClass("UIPadding");if pad then pad.PaddingLeft=UDim.new();pad.PaddingRight=UDim.new()end
 h.PlayerName.Parent=self.Profile;h.PlayerMeta.Parent=self.Profile
 self.Avatar=make("ImageLabel",self.Profile,{Name="Portrait",Size=UDim2.fromOffset(40,40),Position=UDim2.fromOffset(9,8),BackgroundColor3=C.Ink,BackgroundTransparency=.2,BorderSizePixel=0,ZIndex=18})
 make("UICorner",self.Avatar,{CornerRadius=UDim.new(0,9)})
 task.spawn(function()
  local ok,url=pcall(function()return game.Players:GetUserThumbnailAsync(h.O.Player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)end)
  if ok and self.Avatar.Parent then self.Avatar.Image=url end
 end)
 self.Links=make("ScrollingFrame",self.Header,{Name="Destinations",BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.X,ZIndex=16})
 for _,id in {"Perks","Sieges","Ranks","Party","Contracts","People"}do local item=h.NavButtons[id];item.Parent=self.Links;item.ZIndex=18;item.Font=Theme.Strong;item.TextSize=13;item.TextXAlignment=Enum.TextXAlignment.Center end
 self.Hero=make("Frame",root,{Name="CampaignWelcome112",BackgroundTransparency=1,ZIndex=8})
 self.Eyebrow=label(self.Hero,"Eyebrow","",11,{TextColor3=C.Gold,Font=Theme.Strong,Visible=false})
 self.Title=label(self.Hero,"Title","Castles & Conquest",58,{Font=Theme.Heading,TextWrapped=false,TextColor3=C.Gold,TextStrokeColor3=C.Edge,TextStrokeTransparency=.1})
 self.Intro=label(self.Hero,"Introduction","Build your economy. Lead your army.\nBring down the enemy Castle.",15,{TextColor3=C.Muted})
 for i,id in {"Play","Practice"}do
  local card=panel(self.Hero,id.."Card");local primary=i==1
  if primary then card.BackgroundColor3=C.Gold;card.BackgroundTransparency=.04;card:FindFirstChildOfClass("UIStroke").Color=C.Gold;card:FindFirstChildOfClass("UIStroke").Transparency=.12 end
  local old=h.NavButtons[id];old.Parent=card;old.Text="";old.ZIndex=15
  local padding=old:FindFirstChildOfClass("UIPadding");if padding then padding.PaddingLeft=UDim.new();padding.PaddingRight=UDim.new()end
  local focus=old:FindFirstChild("FocusMark");if focus then focus.Visible=false end
  local glyph=label(card,"Index","",12,{TextColor3=primary and C.Gold or C.Muted,Font=Theme.Strong})
  local title=label(card,"Name",primary and"Multiplayer"or"Singleplayer",24,{Font=Theme.Heading,TextColor3=primary and C.Ink or C.Text})
  local desc=label(card,"Description",primary and"Face other commanders"or"Practice against bots",12,{TextColor3=primary and Color3.fromRGB(48,52,45)or C.Muted})
  local arrow=UI.icon(card,primary and"Army"or"Castle",30);arrow.Name="Arrow";arrow.ZIndex=card.ZIndex+2
  local guided
  if id=="Practice" then
   guided=action(card,"StartGuidedDuel",function()
    if self.GuidedAvailable then h.O.Join("Singleplayer",true,"Easy") end
   end)
   guided.Text="Prologue" -- pass 212: the guided first match is the Chronicle's prologue
   guided.Font=Theme.Strong
   guided.TextSize=13
   guided.TextColor3=C.Gold
   guided.BackgroundColor3=C.Ink
   guided.BackgroundTransparency=.12
   guided.ZIndex=17
   guided.Visible=false
   make("UICorner",guided,{CornerRadius=UDim.new(0,8)})
   make("UIStroke",guided,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=C.Gold,Transparency=.5})
  end
  studs(card,primary and .35 or .6,primary and Color3.fromRGB(255,236,170) or Color3.fromRGB(170,186,230))
  self.Cards[i]={Frame=card,Button=old,Index=glyph,Title=title,Description=desc,Arrow=arrow,Guided=guided}
 end
 -- pass 210: the lobby's third way to play, Beat This Siege
 do
  local card=panel(self.Hero,"SiegeCard");card.BackgroundColor3=Color3.fromRGB(70,40,30);card.BackgroundTransparency=.08
  local open=action(card,"OpenSieges",function()h.O.Navigate("Sieges")end);open.ZIndex=15
  local title=label(card,"Name","Beat This Siege",24,{Font=Theme.Heading,TextColor3=C.Text})
  local desc=label(card,"Description","Hold the Last Bridge · 3 minutes · beat your friends",12,{TextColor3=C.Muted})
  local icon=UI.icon(card,"Castle",30);icon.Name="Arrow";icon.ZIndex=card.ZIndex+2
  studs(card,.6,Color3.fromRGB(236,170,130))
  self.Cards[3]={Frame=card,Button=open,Index=label(card,"Index","",12,{Visible=false}),Title=title,Description=desc,Arrow=icon}
 end
 -- pass 211: Army Sandbox, ready to play: the preset battle opens at once and either army can be edited there
 do
  local card=panel(self.Hero,"SandboxCard");card.BackgroundColor3=Color3.fromRGB(38,56,44);card.BackgroundTransparency=.08
  local open=action(card,"OpenSandbox",function()h.O.StartSiege("SANDBOX")end);open.ZIndex=15
  local title=label(card,"Name","Army Sandbox",24,{Font=Theme.Heading,TextColor3=C.Text})
  local desc=label(card,"Description","Set up two armies · watch them fight · change one thing",12,{TextColor3=C.Muted})
  local icon=UI.icon(card,"Army",30);icon.Name="Arrow";icon.ZIndex=card.ZIndex+2
  studs(card,.6,Color3.fromRGB(150,214,160))
  self.Cards[4]={Frame=card,Button=open,Index=label(card,"Index","",12,{Visible=false}),Title=title,Description=desc,Arrow=icon}
 end
 -- pass 210: live leaderboards beside the ways to play
 self.Ranks=panel(root,"LobbyLeaderboards");self.Ranks.ZIndex=9;self.Ranks.BackgroundTransparency=.12
 studs(self.Ranks,.7,Color3.fromRGB(236,210,150))
 self.RanksTitle=label(self.Ranks,"Title","LEADERBOARDS",12,{Font=Theme.Strong,TextColor3=C.Gold})
 self.RanksBody=make("Frame",self.Ranks,{Name="Boards",BackgroundTransparency=1,ZIndex=10})
 make("UIListLayout",self.RanksBody,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,4)})
 self.RanksMore=label(self.Ranks,"More","See all leaderboards ›",12,{Font=Theme.Strong,TextColor3=C.Gold,TextXAlignment=Enum.TextXAlignment.Right})
 action(self.Ranks,"OpenRanks",function()h.O.Navigate("Ranks")end).ZIndex=14
 task.spawn(function()
  local remote=game.ReplicatedStorage.RTS:WaitForChild("Events"):WaitForChild("GetLeaderboards",30)
  while self.Ranks.Parent and remote do
   local ok,data=pcall(function()return remote:InvokeServer()end)
   if ok and typeof(data)=="table"then self:fillRanks(data.Boards or{})end
   task.wait(60)
  end
 end)
 self.Banner=panel(self.Hero,"SwornPlaystyle");self.Banner.BackgroundTransparency=.16
 studs(self.Banner,.7,Color3.fromRGB(170,186,230))
 self.BannerLabel=label(self.Banner,"Eyebrow","YOUR PLAYSTYLE",11,{TextColor3=C.Muted,Font=Theme.Strong})
 self.BannerName=label(self.Banner,"Covenant","",15,{Font=Theme.Strong,TextColor3=C.Gold})
 self.BannerAction=label(self.Banner,"Change","Change",12,{TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right})
 action(self.Banner,"ChoosePlaystyle",function()h.O.Navigate("Perks")end)
 self.Footer=make("Frame",root,{Name="CitadelFooter112",BackgroundTransparency=1,ZIndex=12})
 h.Utilities.Visible=false
 for i,id in {"Guide","Settings"}do local old=h.NavButtons[id];old.Parent=self.Footer;old.Position=UDim2.fromOffset((i-1)*108,0);old.Size=UDim2.fromOffset(104,44);old.Font=Theme.Strong;old.TextSize=12;old.TextColor3=C.Muted;old.ZIndex=14 end
 h.Explore.Parent=self.Footer;h.Explore.Text="Walk the courtyard";h.Explore.TextSize=12;h.Explore.TextColor3=C.Text
 h.Version.Parent=self.Footer;h.Version.Text="PRIVATE PLAYTEST";h.Version.TextColor3=C.Muted
 local field=h.Backdrop:FindFirstChild("FullBleed")
 if field then local left=field:FindFirstChild("LeftFalloff");if left then left.BackgroundColor3=C.Ink;left.UIGradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(.24,.3),NumberSequenceKeypoint.new(.42,.8),NumberSequenceKeypoint.new(.62,1),NumberSequenceKeypoint.new(1,1)})end end
 return self
end
function Shell:fillRanks(boards)
 for _,c in self.RanksBody:GetChildren()do if c:IsA("GuiObject")then c:Destroy()end end
 local me=self.H.O.Player.UserId;local order=0
 for _,b in boards do
  order+=1;label(self.RanksBody,"Board_"..b.Id,string.upper(b.Title),11,{Font=Theme.Strong,TextColor3=C.Muted,Size=UDim2.new(1,0,0,16),LayoutOrder=order,TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
  if #(b.Rows or{})==0 then order+=1;label(self.RanksBody,"Empty_"..b.Id,"No scores yet. Be the first!",12,{TextColor3=C.Muted,Size=UDim2.new(1,0,0,18),LayoutOrder=order})end
  for i=1,math.min(3,#(b.Rows or{}))do local r=b.Rows[i];order+=1
   local row=label(self.RanksBody,"Row",string.format("%s  %s",({"🥇","🥈","🥉"})[i],r.Name or"?"),13,{Font=Theme.Strong,TextColor3=r.UserId==me and C.Gold or C.Text,Size=UDim2.new(1,0,0,20),LayoutOrder=order,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
   label(row,"Score",tostring(r.Score),13,{Font=Theme.Strong,TextColor3=C.Gold,Size=UDim2.new(1,0,1,0),TextXAlignment=Enum.TextXAlignment.Right})
  end
 end
end
function Shell:layout()
 local h=self.H;local w,ht=h.Root.AbsoluteSize.X,h.Root.AbsoluteSize.Y;if w<1 or ht<1 then return end
 local landing=(h.Page or"Home")=="Home";local narrow=w<1000;local short=ht<490
 local margin=w<600 and 20 or math.clamp(w*.035,28,64);local stacked=narrow and not short;local header=short and 80 or stacked and 124 or 88
 self.Header.Size=UDim2.new(1,0,0,header);self.HeaderLine.Position=UDim2.new(0,margin,1,-1);self.HeaderLine.Size=UDim2.new(1,-2*margin,0,1)
 h.Nav.Visible=false;h.Utilities.Visible=false;h.Rule.Visible=false
 h.Wordmark.Visible=not self.Logo;h.Wordmark.Position=UDim2.fromOffset(margin,15);
 if self.Logo then local lw=w<360 and 150 or w<500 and 190 or 250;self.Logo.Position=UDim2.fromOffset(margin,14);self.Logo.Size=UDim2.fromOffset(lw,math.floor(lw/Theme.LogoAspect+.5))end;h:fitWordmark(w<360 and 24 or w<500 and 26 or 32,w<360 and 120 or w<500 and 160 or 208)
 h.Subtitle.Visible=true;h.Subtitle.Position=UDim2.fromOffset(margin+1,self.Logo and(18+math.floor((w<360 and 150 or w<500 and 190 or 250)/Theme.LogoAspect+.5))or 54);h.Subtitle.Size=UDim2.fromOffset(180,16);h.Subtitle.TextSize=11
 self.Brand.Position=UDim2.fromOffset(margin,12);self.Brand.Size=UDim2.fromOffset(w<500 and 160 or 220,62)
 local accountWidth=(w<600 or short)and 154 or 230
 self.Profile.Position=UDim2.new(1,-margin-accountWidth,0,13);self.Profile.Size=UDim2.fromOffset(accountWidth,58)
 h.NavButtons.Profile.Position=UDim2.fromOffset(0,0);h.NavButtons.Profile.Size=UDim2.fromScale(1,1);h.NavButtons.Profile.BackgroundTransparency=1
 h.PlayerName.ZIndex=22;h.PlayerMeta.ZIndex=22;self.Avatar.ZIndex=22;h.PlayerName.TextTransparency=0;h.PlayerMeta.TextTransparency=0
 h.PlayerName.Visible=true;h.PlayerName.Position=UDim2.fromOffset(60,8);h.PlayerName.Size=UDim2.new(1,-68,0,21);h.PlayerName.TextXAlignment=Enum.TextXAlignment.Left;h.PlayerName.TextSize=12;h.PlayerName.TextTruncate=Enum.TextTruncate.AtEnd;h.PlayerName.TextWrapped=false
 h.PlayerMeta.Visible=true;h.PlayerMeta.Position=UDim2.fromOffset(60,31);h.PlayerMeta.Size=UDim2.new(1,-68,0,19);h.PlayerMeta.TextSize=11;h.PlayerMeta.TextWrapped=false;h.PlayerMeta.TextTruncate=Enum.TextTruncate.AtEnd;h.PlayerMeta.TextXAlignment=Enum.TextXAlignment.Left
 local linkX=stacked and margin or margin+(short and 210 or 284)
 self.Links.Position=UDim2.fromOffset(linkX,stacked and 77 or 24);self.Links.Size=UDim2.fromOffset(stacked and w-2*margin or math.max(100,w-linkX-accountWidth-margin-20),44)
 -- phones: icon links (the words did not fit beside the profile card)
 local iconLinks=short and game:GetService("UserInputService").TouchEnabled
 local linkWidth=iconLinks and 52 or stacked and math.max(70,(w-2*margin)/6)or short and 96 or 120
 for i,id in {"Perks","Sieges","Ranks","Party","Contracts","People"}do local b=h.NavButtons[id];b.Position=UDim2.fromOffset((i-1)*linkWidth,0);b.Size=UDim2.fromOffset(linkWidth-4,44);b.TextSize=w<500 and 11 or 13;b.BackgroundTransparency=1
  local icon=b:FindFirstChild("PhoneLinkIcon")or UI.icon(b,({Perks="Crown",Sieges="Castle",Ranks="Trophy",Party="Army",Contracts="Book",People="Flag"})[id],28)
  icon.Name="PhoneLinkIcon";icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5);icon.Visible=iconLinks;b.TextTransparency=iconLinks and 1 or 0
  if b:GetAttribute("StrokeT")==nil then b:SetAttribute("StrokeT",b.TextStrokeTransparency)end;b.TextStrokeTransparency=iconLinks and 1 or b:GetAttribute("StrokeT")
  local padding=b:FindFirstChildOfClass("UIPadding");if padding then padding.PaddingLeft=UDim.new(0,4);padding.PaddingRight=UDim.new(0,4)end
  local yes=h.Page==id or id=="Perks"and h.Page=="PerkDetail";b.TextColor3=yes and C.Gold or C.Muted
  local mark=b:FindFirstChild("FocusMark");if mark then mark.Position=UDim2.new(.5,-10,1,-3);mark.Size=UDim2.fromOffset(20,1);mark.BackgroundTransparency=yes and .1 or 1 end
 end
 self.Links.CanvasSize=UDim2.fromOffset(linkWidth*6,0)
 self.Hero.Visible=landing
 local condensed=not short and ht<740
 local cardsTop=short and 106 or condensed and 146 or 181
 local step=condensed and 84 or 94
 local bannerY=short and 190 or cardsTop+#self.Cards*step+(condensed and 10 or 17) -- pass 210: below the three ways to play
 local contentBottom=bannerY+(short and 50 or 62)
 local heroWidth=math.min(440,w-2*margin);local heroTop=header+(short and 10 or math.clamp((ht-header-480)*.3+32,28,104))
 heroTop=math.max(header+10,math.min(heroTop,ht-66-contentBottom))
 self.Hero.Position=UDim2.fromOffset(margin,heroTop);self.Hero.Size=UDim2.fromOffset(heroWidth,contentBottom)
 self.Eyebrow.Position=UDim2.fromOffset(0,0);self.Eyebrow.Size=UDim2.fromOffset(heroWidth,20)
 self.Title.Position=UDim2.fromOffset(-2,short and 22 or 30);self.Title.Size=UDim2.fromOffset(heroWidth+4,short and 44 or condensed and 60 or 74);self.Title.TextSize=short and 28 or w<500 and 31 or 44
 self.Intro.Position=UDim2.fromOffset(0,short and 68 or condensed and 96 or 112);self.Intro.Size=UDim2.fromOffset(heroWidth,short and 28 or 44);self.Intro.TextSize=short and 11 or 14;self.Intro.Text=short and"Claim Farms and destroy the enemy Castle."or"Claim Farms. Control the passes.\nWin by destroying the enemy Castle."
 for i,card in self.Cards do
  local row=short;local width=row and(heroWidth-10*(#self.Cards-1))/#self.Cards or heroWidth
  card.Frame.Position=UDim2.fromOffset(row and(i-1)*(width+10)or 0,cardsTop+(row and 0 or(i-1)*step));card.Frame.Size=UDim2.fromOffset(width,row and 72 or condensed and 74 or 82)
  card.Button.Position=UDim2.fromOffset(0,0);card.Button.Size=UDim2.fromScale(1,1)
  card.Index.Visible=false;card.Index.Position=UDim2.fromOffset(18,16);card.Index.Size=UDim2.fromOffset(26,20)
  local x=row and 14 or 20
  card.Title.Position=UDim2.fromOffset(x,10);card.Title.Size=UDim2.new(1,-x-36,0,34);card.Title.TextSize=row and(#self.Cards>3 and 15 or 22)or 29
  card.Description.Position=UDim2.fromOffset(x,row and 43 or 49);card.Description.Size=UDim2.new(1,-x-20,0,20);card.Description.TextSize=row and 10 or 12
  card.Arrow.Position=UDim2.new(1,-58,.5,-24);card.Arrow.Size=UDim2.fromOffset(48,48)
  if card.Guided then
   local show=self.GuidedAvailable==true
   card.Guided.Visible=show
   card.Arrow.Visible=not show
   card.Description.Visible=not show or not row
   if show then
    local guidedWidth=row and math.clamp(math.floor(width*.43),66,90) or width<335 and 104 or 122
    local inset=row and 8 or 12
    card.Button.Size=UDim2.new(1,-guidedWidth-inset,1,0)
    card.Title.Position=UDim2.fromOffset(row and 8 or x,row and 19 or 10)
    card.Title.Size=UDim2.new(1,-guidedWidth-(row and 18 or x+18),0,34)
    card.Title.TextSize=row and math.min(17,math.floor((width-guidedWidth-18)/7.5))or guidedWidth==104 and 24 or 29 -- "Singleplayer" must fit one line
    card.Description.Size=UDim2.new(1,-guidedWidth-x-18,0,20)
    card.Guided.Position=UDim2.new(1,-guidedWidth-inset,.5,-22)
    card.Guided.Size=UDim2.fromOffset(guidedWidth,44)
   end
  end
 end
 self.Banner.Position=UDim2.fromOffset(0,bannerY);self.Banner.Size=UDim2.fromOffset(heroWidth,short and 50 or 62)
 self.Banner.Visible=not iconLinks -- phones: the playstyle is one tap away on the crown link
 self.BannerLabel.Position=UDim2.fromOffset(16,short and 5 or 10);self.BannerLabel.Size=UDim2.new(1,-120,0,16)
 self.BannerName.Position=UDim2.fromOffset(16,short and 22 or 29);self.BannerName.Size=UDim2.new(1,-120,0,23);self.BannerName.TextSize=short and 12 or 15
 self.BannerAction.Position=UDim2.new(1,-100,0,short and 15 or 21);self.BannerAction.Size=UDim2.fromOffset(84,24)
 self.Footer.Position=UDim2.new(0,margin,1,-54);self.Footer.Size=UDim2.new(1,-2*margin,0,44);self.Footer.Visible=landing
 local tiny=w<500
 for i,id in {"Guide","Settings"}do local b=h.NavButtons[id];b.Position=UDim2.fromOffset((i-1)*(tiny and 76 or 108),0);b.Size=UDim2.fromOffset(tiny and 72 or 104,44);b.TextSize=tiny and 11 or 12 end
 h.Explore.Visible=landing;h.Explore.AnchorPoint=Vector2.new(1,0);h.Explore.Position=UDim2.new(1,0,0,0);h.Explore.Size=UDim2.fromOffset(tiny and 128 or 174,44);h.Explore.Text=tiny and"Courtyard"or"Walk the courtyard"
 h.Version.Visible=false;h.Version.Position=UDim2.new(.5,-100,0,12);h.Version.Size=UDim2.fromOffset(200,20);h.Version.TextXAlignment=Enum.TextXAlignment.Center
 -- pass 210: the leaderboard panel sits right of the hero column, clear of the shop buttons on the far right
 local rx=margin+heroWidth+28;local rw=math.min(340,w-rx-margin-230)
 self.Ranks.Visible=landing and not short and rw>=240
 self.Ranks.Position=UDim2.fromOffset(rx,heroTop+(condensed and 146 or 181));self.Ranks.Size=UDim2.fromOffset(math.max(rw,240),300)
 self.RanksTitle.Position=UDim2.fromOffset(16,18);self.RanksTitle.Size=UDim2.new(1,-32,0,16)
 self.RanksBody.Position=UDim2.fromOffset(16,40);self.RanksBody.Size=UDim2.new(1,-32,1,-74)
 self.RanksMore.Position=UDim2.new(0,16,1,-28);self.RanksMore.Size=UDim2.new(1,-32,0,18)
 local statusY=heroTop+contentBottom+12
 h.Status.Visible=landing and not short and statusY+24<=ht-60;h.Status.Position=UDim2.fromOffset(margin,statusY);h.Status.Size=UDim2.fromOffset(heroWidth,24);h.Status.TextSize=12
 h.PagePanel.Visible=not landing;h.PageField.Visible=not landing
 h.PagePanel.BackgroundColor3=C.Ink;h.PagePanel.BackgroundTransparency=.06;h.PagePanel.TopRule.Visible=false
 local border=h.PagePanel:FindFirstChildOfClass("UIStroke");if border then border.Transparency=1 end
 local pw=math.min(1200,w-2*margin);local ph=ht-header-16;local inset=short and 16 or w<600 and 18 or 30
 h.PagePanel.Position=UDim2.fromOffset(math.floor((w-pw)/2),header+8);h.PagePanel.Size=UDim2.fromOffset(pw,ph)
 h.PageTitle.Position=UDim2.fromOffset(inset,short and 6 or 18);h.PageTitle.Size=UDim2.new(1,-2*inset-76,0,short and 34 or 48);h.PageTitle.TextSize=short and 26 or w<600 and 32 or 40
 h.PageHint.Position=UDim2.fromOffset(inset,short and 45 or 74);h.PageHint.Size=UDim2.new(1,-2*inset,0,short and 28 or 42);h.PageHint.TextSize=short and 11 or 13
 local contentTop=short and 82 or 128;local footer=h.Footer.Visible and(short and 68 or 86)or 24
 h.Content.Position=UDim2.fromOffset(inset,contentTop);h.Content.Size=UDim2.new(1,-2*inset,1,-contentTop-footer)
 h.Back.Position=UDim2.new(1,-inset-64,0,short and 8 or 22);h.Back.Text="Home";h.Back.Size=UDim2.fromOffset(64,44)
 h.Wallet.Visible=false
 h.Footer.Position=UDim2.new(0,inset,1,short and -64 or -84);h.Footer.Size=UDim2.new(1,-2*inset,0,short and 56 or 64);h.Footnote.Visible=not short
 h.Notice.Position=UDim2.new(0,inset,1,-23);h.Notice.Size=UDim2.new(1,-2*inset,0,20)
end
function Shell:update(data)
 local h=self.H;data=data or{};local p=data.Profile or{};local progression=p.Progression or{}
 h.PlayerMeta.Text=data.Profile and("LV "..(p.Level or 1).."  ·  "..(progression.Gold or 0).." GOLD")or"Loading profile…"
 local id=h.O.Player:GetAttribute("RTS_LobbyPerk")or"WarDrums";local perk=h.O.C.King.Perks[id]
 local queue=data.Queue
 local party=data.Lobby and data.Lobby.MyParty
 local canPlaySolo=not party or (party.MemberCount or #(party.Members or {}))<=1
 local duel=data.BattleFormats and data.BattleFormats["1v1"]
 local guided=canPlaySolo and duel and duel.Available==true and not data.Busy
  and (not queue or queue.Status=="Idle") and (p.Status=="Ready" or p.Status=="Guest")
 guided=guided==true
 if self.GuidedAvailable~=guided then self.GuidedAvailable=guided;self:layout() end
 self.BannerName.Text=perk and perk.Name or"Choose your playstyle"
 self.BannerAction.Text=h:perkLocked()and"Locked"or"Change"
end
return Shell
