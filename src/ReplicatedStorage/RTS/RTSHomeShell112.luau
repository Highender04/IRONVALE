-- Lobby-only composition. Existing Home actions and page renderers retain authority.
local MODE_ART={"rbxassetid://76983936690768","rbxassetid://122480923702993","rbxassetid://78368484154325","rbxassetid://97033201284513","rbxassetid://71977772459288"} -- Multiplayer, Singleplayer, Beat This Siege, Army Sandbox, Survival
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
 self.Links=make("ScrollingFrame",self.Header,{Name="Destinations",BackgroundTransparency=1,BackgroundColor3=C.Ink,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.X,ZIndex=16})
 make("UICorner",self.Links,{CornerRadius=UDim.new(0,22)}) -- desktop: the links sit in one dark pill, top centre
 h.NavButtons.Ranks.Visible=false -- pass 192: leaderboards live in the lobby (Hall of Champions)
 h.NavButtons.Sieges.Visible=false -- Beat This Siege lives in the mode bar; one entry, not two
 for _,id in {"Perks","Party","Contracts","People"}do local item=h.NavButtons[id];item.Parent=self.Links;item.ZIndex=18;item.Font=Theme.Strong;item.TextSize=13;item.TextXAlignment=Enum.TextXAlignment.Center end
 self.Hero=make("Frame",root,{Name="CampaignWelcome112",BackgroundTransparency=1,ZIndex=8})
 self.Eyebrow=label(self.Hero,"Eyebrow","",11,{TextColor3=C.Gold,Font=Theme.Strong,Visible=false})
 self.Title=label(self.Hero,"Title","Medieval RTS",58,{Font=Theme.Heading,TextWrapped=false,TextColor3=C.Text,TextStrokeColor3=C.Edge,TextStrokeTransparency=.1})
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
   guided.Text="Tutorial" -- the guided first match (also the Chronicle's prologue)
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
  local card=panel(self.Hero,"SiegeCard");card.BackgroundTransparency=.12
  local open=action(card,"OpenSieges",function()h.O.Navigate("Sieges")end);open.ZIndex=15
  local title=label(card,"Name","Beat This Siege",24,{Font=Theme.Heading,TextColor3=C.Text})
  local Sieges=require(script.Parent.RTSSieges);local week=Sieges.current(workspace:GetServerTimeNow()) -- pass 193: the weekly siege
  local desc=label(card,"Description","This week: "..week.Title.." · 3 minutes · beat your friends",12,{TextColor3=C.Muted})
  local icon=UI.icon(card,"Castle",30);icon.Name="Arrow";icon.ZIndex=card.ZIndex+2
  studs(card,.6,Color3.fromRGB(236,170,130))
  self.Cards[3]={Row=true,Frame=card,Button=open,Index=label(card,"Index","",12,{Visible=false}),Title=title,Description=desc,Arrow=icon}
 end
 -- pass 211: Army Sandbox, ready to play: the preset battle opens at once and either army can be edited there
 do
  local card=panel(self.Hero,"SandboxCard");card.BackgroundTransparency=.12
  local open=action(card,"OpenSandbox",function()h.O.StartSiege("SANDBOX")end);open.ZIndex=15
  local title=label(card,"Name","Army Sandbox",24,{Font=Theme.Heading,TextColor3=C.Text})
  local desc=label(card,"Description","Set up two armies · watch them fight · change one thing",12,{TextColor3=C.Muted})
  local icon=UI.icon(card,"Army",30);icon.Name="Arrow";icon.ZIndex=card.ZIndex+2
  studs(card,.6,Color3.fromRGB(150,214,160))
  self.Cards[4]={Row=true,Frame=card,Button=open,Index=label(card,"Index","",12,{Visible=false}),Title=title,Description=desc,Arrow=icon}
 end
 -- pass 198: Survival, its own mode: endless waves on three maps
 do
  local card=panel(self.Hero,"SurvivalCard");card.BackgroundTransparency=.12
  local open=action(card,"OpenSurvival",function()h.O.Navigate("Survival")end);open.ZIndex=15
  local title=label(card,"Name","Survival",24,{Font=Theme.Heading,TextColor3=C.Text})
  local desc=label(card,"Description","Endless waves on 3 maps · hold as long as you can",12,{TextColor3=C.Muted})
  local icon=UI.icon(card,"Castle",30);icon.Name="Arrow";icon.ZIndex=card.ZIndex+2
  studs(card,.6,Color3.fromRGB(236,140,130))
  self.Cards[5]={Row=true,Frame=card,Button=open,Index=label(card,"Index","",12,{Visible=false}),Title=title,Description=desc,Arrow=icon}
 end
 self.Banner=panel(self.Hero,"SwornPlaystyle");self.Banner.BackgroundTransparency=.16
 studs(self.Banner,.7,Color3.fromRGB(170,186,230))
 self.BannerLabel=label(self.Banner,"Eyebrow","Playstyle",12,{TextColor3=C.Muted})
 self.BannerName=label(self.Banner,"Covenant","",15,{Font=Theme.Strong,TextColor3=C.Gold})
 self.BannerAction=label(self.Banner,"Change","Change",12,{TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right})
 action(self.Banner,"ChoosePlaystyle",function()h.O.Navigate("Perks")end)
 -- lobby GUI pass 4 (desktop): pick a way to play in one bar, then one big PLAY button; the button is the chosen mode's own card
 -- Blender-rendered mode pictures (art/icons/mode_icons_brick.py), in card order; they replace the flat sigils
 for i,c in self.Cards do
  local pic=make("ImageLabel",c.Frame,{Name="Arrow",Image=MODE_ART[i],BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,ZIndex=c.Arrow.ZIndex})
  c.Arrow:Destroy();c.Arrow=pic
 end
 for _,c in self.Cards do
  local st=c.Frame:FindFirstChildOfClass("UIStroke")
  c.Base={Text=c.Title.Text,BG=c.Frame.BackgroundColor3,BT=c.Frame.BackgroundTransparency,SC=st and st.Color,ST=st and st.Transparency,TC=c.Title.TextColor3,DC=c.Description.TextColor3}
 end
 self.Mode=1
 self.ModeBar=make("Frame",self.Hero,{Name="ModeBar",AnchorPoint=Vector2.new(.5,0),BackgroundColor3=C.Ink,BackgroundTransparency=.2,BorderSizePixel=0,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,52),Visible=false,ZIndex=10})
 make("UICorner",self.ModeBar,{CornerRadius=UDim.new(0,16)})
 make("UIPadding",self.ModeBar,{PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6),PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,6)})
 make("UIListLayout",self.ModeBar,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
 self.Chips={}
 for i,name in {"Multiplayer","Singleplayer","Beat This Siege","Army Sandbox","Survival"}do
  local chip=make("TextButton",self.ModeBar,{Name="Mode"..i,LayoutOrder=i,Text=name,Font=Theme.Strong,TextSize=16,TextColor3=C.Text,AutoButtonColor=false,BackgroundColor3=C.Gold,BackgroundTransparency=1,BorderSizePixel=0,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,40),ZIndex=11})
  make("UICorner",chip,{CornerRadius=UDim.new(0,11)})
  make("UIPadding",chip,{PaddingLeft=UDim.new(0,50),PaddingRight=UDim.new(0,16)})
  make("ImageLabel",chip,{Name="ModeArt",Image=MODE_ART[i],BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,Position=UDim2.fromOffset(-42,2),Size=UDim2.fromOffset(36,36),ZIndex=12})
  chip.Activated:Connect(function()self.Mode=i;self:layout()end)
  chip:SetAttribute("RTS_KeepInk",true)
  chip.MouseEnter:Connect(function()if i~=self.Mode then chip.BackgroundTransparency=.82 end end)
  chip.MouseLeave:Connect(function()if i~=self.Mode then chip.BackgroundTransparency=1 end end)
  self.Chips[i]=chip
 end
 self.PlayShadow=make("Frame",self.Hero,{Name="PlayShadow",BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.5,BorderSizePixel=0,Visible=false,ZIndex=8})
 make("UICorner",self.PlayShadow,{CornerRadius=UDim.new(0,16)})
 for _,c in self.Cards do -- PLAY press feel: lighter on hover, darker while held
  local function tint(v)local face=c.Frame:FindFirstChild("PlayFace");if face and face.Enabled then c.Frame.BackgroundColor3=Color3.new(v,v,v)end end
  c.Button.MouseEnter:Connect(function()tint(1)end);c.Button.MouseLeave:Connect(function()tint(.94)end)
  c.Button.MouseButton1Down:Connect(function()tint(.8)end);c.Button.MouseButton1Up:Connect(function()tint(1)end)
 end
 self.Footer=make("Frame",root,{Name="CitadelFooter112",BackgroundTransparency=1,ZIndex=12})
 -- lobby GUI pass 2: the lobby chrome was drawn for ~900 px screens and looked tiny on big ones; one UIScale each
 self.Scales={};for _,f in {self.Header,self.Hero,self.Footer}do self.Scales[#self.Scales+1]=make("UIScale",f,{Name="LobbyFit"})end
 h.Utilities.Visible=false
 for i,id in {"Guide","Settings"}do local old=h.NavButtons[id];old.Parent=self.Footer;old.Position=UDim2.fromOffset((i-1)*108,0);old.Size=UDim2.fromOffset(104,44);old.Font=Theme.Strong;old.TextSize=12;old.TextColor3=C.Muted;old.ZIndex=14 end
 h.Explore.Parent=self.Footer;h.Explore.Text="Walk the courtyard";h.Explore.TextSize=12;h.Explore.TextColor3=C.Text
 h.Version.Parent=self.Footer;h.Version.Text="PRIVATE PLAYTEST";h.Version.TextColor3=C.Muted
 for _,b in {h.NavButtons.Guide,h.NavButtons.Settings,h.Explore}do -- quiet pill buttons, not bare text
  b.BackgroundColor3=C.Ink;b.BackgroundTransparency=.3;b.TextColor3=C.Text;b.TextXAlignment=Enum.TextXAlignment.Center
  local pad=b:FindFirstChildOfClass("UIPadding");if pad then pad.PaddingLeft=UDim.new();pad.PaddingRight=UDim.new()end
  local r=b:FindFirstChildOfClass("UICorner")or make("UICorner",b,{});r.CornerRadius=UDim.new(0,12)
  local st=b:FindFirstChildOfClass("UIStroke")or make("UIStroke",b,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border});st.Color=C.Line;st.Transparency=.35;st.Thickness=1
 end
 local field=h.Backdrop:FindFirstChild("FullBleed")
 if field then local left=field:FindFirstChild("LeftFalloff");if left then left.BackgroundColor3=C.Ink;left.UIGradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(.24,.3),NumberSequenceKeypoint.new(.42,.8),NumberSequenceKeypoint.new(.62,1),NumberSequenceKeypoint.new(1,1)})end end
 return self
end
function Shell:layout()
 local h=self.H;local w,ht=h.Root.AbsoluteSize.X,h.Root.AbsoluteSize.Y;if w<1 or ht<1 then return end
 -- header, hero and footer are laid out in logical px (screen / s) and drawn s times bigger
 local s=math.clamp(math.min(w/1500,ht/860),1,1.45);local W,H=w,ht;w,ht=w/s,ht/s
 for _,x in self.Scales do x.Scale=s end
 local landing=(h.Page or"Home")=="Home";local narrow=w<1000;local short=ht<490
 local margin=w<600 and 20 or math.clamp(w*.035,28,64);local stacked=narrow and not short;local header=short and 80 or stacked and 124 or 88
 self.Header.Size=UDim2.new(1/s,0,0,header);self.HeaderLine.Position=UDim2.new(0,margin,1,-1);self.HeaderLine.Size=UDim2.new(1,-2*margin,0,1)
 h.Nav.Visible=false;h.Utilities.Visible=false;h.Rule.Visible=false
 h.Wordmark.Visible=not self.Logo;h.Wordmark.Position=UDim2.fromOffset(margin,15);
 if self.Logo then local lw=w<360 and 150 or w<500 and 190 or 250;self.Logo.Position=UDim2.fromOffset(margin,14);self.Logo.Size=UDim2.fromOffset(lw,math.floor(lw/Theme.LogoAspect+.5))end;h:fitWordmark(w<360 and 24 or w<500 and 26 or 32,w<360 and 120 or w<500 and 160 or 208)
 h.Subtitle.Visible=false;h.Subtitle.Position=UDim2.fromOffset(margin+1,self.Logo and(18+math.floor((w<360 and 150 or w<500 and 190 or 250)/Theme.LogoAspect+.5))or 54);h.Subtitle.Size=UDim2.fromOffset(180,16);h.Subtitle.TextSize=11
 self.Brand.Position=UDim2.fromOffset(margin,12);self.Brand.Size=UDim2.fromOffset(w<500 and 160 or 220,62)
 local accountWidth=(w<600 or short)and 154 or 230
 self.Profile.Position=UDim2.new(1,-margin-accountWidth,0,13);self.Profile.Size=UDim2.fromOffset(accountWidth,58)
 h.NavButtons.Profile.Position=UDim2.fromOffset(0,0);h.NavButtons.Profile.Size=UDim2.fromScale(1,1);h.NavButtons.Profile.BackgroundTransparency=1
 h.PlayerName.ZIndex=22;h.PlayerMeta.ZIndex=22;self.Avatar.ZIndex=22;h.PlayerName.TextTransparency=0;h.PlayerMeta.TextTransparency=0
 h.PlayerName.Visible=true;h.PlayerName.Position=UDim2.fromOffset(60,8);h.PlayerName.Size=UDim2.new(1,-68,0,21);h.PlayerName.TextXAlignment=Enum.TextXAlignment.Left;h.PlayerName.TextSize=12;h.PlayerName.TextTruncate=Enum.TextTruncate.AtEnd;h.PlayerName.TextWrapped=false
 h.PlayerMeta.Visible=true;h.PlayerMeta.Position=UDim2.fromOffset(60,31);h.PlayerMeta.Size=UDim2.new(1,-68,0,19);h.PlayerMeta.TextSize=11;h.PlayerMeta.TextWrapped=false;h.PlayerMeta.TextTruncate=Enum.TextTruncate.AtEnd;h.PlayerMeta.TextXAlignment=Enum.TextXAlignment.Left
 -- lobby GUI pass 3 (desktop): wordmark + "Medieval RTS" top left, the links in one pill top centre, no full-width rule
 local desk=not short and not stacked;local centred=desk and w>=1180
 self.HeaderLine.Visible=not desk;self.Links.BackgroundTransparency=centred and .25 or 1
 if desk then h.Subtitle.Visible=true;h.Subtitle.Text="Medieval RTS";h.Subtitle.Font=Theme.Strong;h.Subtitle.TextColor3=C.Muted;h.Subtitle.TextSize=14;h.Subtitle.Position=UDim2.fromOffset(margin+2,56);h.Subtitle.Size=UDim2.fromOffset(200,20)end
 local linkX=stacked and margin or margin+(short and 210 or 284)
 self.Links.Position=UDim2.fromOffset(linkX,stacked and 77 or 24);self.Links.Size=UDim2.fromOffset(stacked and w-2*margin or math.max(100,w-linkX-accountWidth-margin-20),44)
 if centred then self.Links.Position=UDim2.fromOffset(math.floor((w-4*116)/2),22);self.Links.Size=UDim2.fromOffset(4*116,44)end
 -- phones: icon links (the words did not fit beside the profile card)
 local iconLinks=short and require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch()
 local linkWidth=iconLinks and 52 or centred and 116 or stacked and math.max(70,(w-2*margin)/4)or short and 96 or 120
 for i,id in {"Perks","Party","Contracts","People"}do local b=h.NavButtons[id];b.Position=UDim2.fromOffset((i-1)*linkWidth,0);b.Size=UDim2.fromOffset(linkWidth-4,44);b.TextSize=w<500 and 11 or 13;b.BackgroundTransparency=1
  local icon=b:FindFirstChild("PhoneLinkIcon")or UI.icon(b,({Perks="Crown",Sieges="Castle",Ranks="Trophy",Party="Army",Contracts="Book",People="Flag"})[id],28)
  icon.Name="PhoneLinkIcon";icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5);icon.Visible=iconLinks;b.TextTransparency=iconLinks and 1 or 0
  if b:GetAttribute("StrokeT")==nil then b:SetAttribute("StrokeT",b.TextStrokeTransparency)end;b.TextStrokeTransparency=iconLinks and 1 or b:GetAttribute("StrokeT")
  local padding=b:FindFirstChildOfClass("UIPadding");if padding then padding.PaddingLeft=UDim.new(0,4);padding.PaddingRight=UDim.new(0,4)end
  local yes=h.Page==id or id=="Perks"and h.Page=="PerkDetail";b.TextColor3=yes and C.Gold or C.Muted
  local mark=b:FindFirstChild("FocusMark");if mark then mark.Position=UDim2.new(.5,-10,1,-3);mark.Size=UDim2.fromOffset(20,1);mark.BackgroundTransparency=yes and .1 or 1 end
 end
 self.Links.CanvasSize=UDim2.fromOffset(centred and linkWidth*5 or linkWidth*6,0)
 self.Hero.Visible=landing
 local condensed=not short and ht<740
 local tight=not short and ht<720 -- short laptop screens: drop the intro line so the footer never covers the playstyle row
 local cardsTop=short and 106 or tight and 100 or condensed and 146 or 181
 -- New players (no finished match yet) see two ways to play; Siege, Sandbox and Survival unlock after the first match.
 local shown={};for i,c in self.Cards do local on=not(self.Fresh and i>=3);c.Frame.Visible=on;if on then shown[#shown+1]=c end end
 -- lobby GUI pass: the two big ways to play, then Siege / Sandbox / Survival as compact rows, then the playstyle row
 local mainH,rowH=condensed and 74 or 82,tight and 44 or condensed and 48 or 52
 local ys,y={},cardsTop
 for i,c in shown do ys[i]=y;local nextRow=shown[i+1]and shown[i+1].Row;y+=(c.Row and rowH or mainH)+(c.Row and 4 or nextRow and 16 or 8)end
 local bannerY=short and 190 or y+(#shown>0 and shown[#shown].Row and 12 or 4)
 local contentBottom=bannerY+(short and 50 or 52)
 local heroWidth=math.min(440,w-2*margin);local heroTop=header+(short and 10 or math.clamp((ht-header-480)*.3+32,28,104))
 heroTop=math.max(header+10,math.min(heroTop,ht-66-contentBottom))
 self.Hero.Position=UDim2.fromOffset(margin*s,heroTop*s);self.Hero.Size=UDim2.fromOffset(heroWidth,contentBottom)
 self.Eyebrow.Position=UDim2.fromOffset(0,0);self.Eyebrow.Size=UDim2.fromOffset(heroWidth,20)
 self.Title.Position=UDim2.fromOffset(-2,short and 22 or 30);self.Title.Size=UDim2.fromOffset(heroWidth+4,short and 44 or condensed and 60 or 74);self.Title.TextSize=short and 28 or w<500 and 31 or 40
 self.Intro.Position=UDim2.fromOffset(0,short and 68 or condensed and 96 or 112);self.Intro.Size=UDim2.fromOffset(heroWidth,short and 28 or 44);self.Intro.TextSize=short and 11 or 15;self.Intro.Visible=not tight;self.Intro.Text=short and"Claim Farms and take the enemy Castle"or"Claim Farms, hold the passes and\nbring down the enemy Castle"
 for i,card in shown do
  local row=short;local width=row and(heroWidth-10*(#shown-1))/#shown or heroWidth
  card.Frame.Position=UDim2.fromOffset(row and(i-1)*(width+10)or 0,row and cardsTop or ys[i]);card.Frame.Size=UDim2.fromOffset(width,row and 72 or card.Row and rowH or mainH)
  card.Button.Position=UDim2.fromOffset(0,0);card.Button.Size=UDim2.fromScale(1,1)
  card.Index.Visible=false;card.Index.Position=UDim2.fromOffset(18,16);card.Index.Size=UDim2.fromOffset(26,20)
  local x=row and 14 or 20
  card.Title.Position=UDim2.fromOffset(x,10);card.Title.Size=UDim2.new(1,-x-36,0,34);card.Title.TextSize=row and(#shown>3 and 15 or 22)or 29
  card.Description.Position=UDim2.fromOffset(x,row and 43 or 49);card.Description.Size=UDim2.new(1,-x-20,0,20);card.Description.TextSize=row and 10 or 12
  card.Arrow.Position=UDim2.new(1,-58,.5,-24);card.Arrow.Size=UDim2.fromOffset(48,48)
  if card.Row then card.Description.Visible=true end
  if card.Row and not row then -- compact mode row: smaller title, one muted line, small icon
   card.Title.Position=UDim2.fromOffset(16,tight and 10 or condensed and 4 or 6);card.Title.Size=UDim2.new(1,-72,0,24);card.Title.TextSize=19;card.Title.Font=Theme.Heading
   card.Description.Position=UDim2.fromOffset(16,condensed and 26 or 29);card.Description.Size=UDim2.new(1,-72,0,16);card.Description.TextSize=12;card.Description.Visible=not tight
   card.Arrow.Position=UDim2.new(1,-48,.5,-16);card.Arrow.Size=UDim2.fromOffset(32,32)
  end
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
 self.Banner.Position=UDim2.fromOffset(0,bannerY);self.Banner.Size=UDim2.fromOffset(heroWidth,short and 50 or 52)
 self.Banner.Visible=not iconLinks -- phones: the playstyle is one tap away on the crown link
 self.BannerLabel.Position=UDim2.fromOffset(16,short and 5 or 7);self.BannerLabel.Size=UDim2.new(1,-120,0,16)
 self.BannerName.Position=UDim2.fromOffset(16,short and 22 or 24);self.BannerName.Size=UDim2.new(1,-120,0,20);self.BannerName.TextSize=short and 12 or 15
 self.BannerAction.Position=UDim2.new(1,-100,0,short and 15 or 14);self.BannerAction.Size=UDim2.fromOffset(84,24)
 self.Title.Visible=not desk;if not desk then self.Intro.Visible=not tight end
 local deskTop
 if desk then -- lobby GUI pass 4: mode bar + PLAY at the bottom centre, the scene stays open above it
  self.Intro.Visible=false
  local PW,BH=560,104;local PX=math.floor((w-PW)/2)
  if not shown[self.Mode]then self.Mode=1 end
  local total=64+BH
  deskTop=ht-64-total
  self.Hero.Position=UDim2.fromOffset(PX*s,deskTop*s);self.Hero.Size=UDim2.fromOffset(PW,total)
  self.ModeBar.Visible=true;self.ModeBar.Position=UDim2.fromOffset(PW/2,0)
  for i,chip in self.Chips do
   local yes=i==self.Mode;chip.Visible=shown[i]~=nil
   chip.BackgroundTransparency=yes and 0 or 1;chip.TextColor3=yes and C.Ink or C.Text;chip.TextStrokeTransparency=1
  end
  for i,card in shown do
   local yes=i==self.Mode;card.Frame.Visible=yes
   local st=card.Frame:FindFirstChildOfClass("UIStroke")
   if yes then -- the chosen mode's card becomes the PLAY button
    for _,t in {card.Title,card.Description}do t:SetAttribute("RTS_KeepInk",true);t.TextStrokeTransparency=1 end -- ink on gold, no blurry outline
    local face=card.Frame:FindFirstChild("PlayFace")or make("UIGradient",card.Frame,{Name="PlayFace",Rotation=90,Color=ColorSequence.new(Color3.fromRGB(255,214,124),Color3.fromRGB(198,138,50))})
    face.Enabled=true;card.Frame:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(0,14)
    self.PlayShadow.Visible=true;self.PlayShadow.Position=UDim2.fromOffset((PW-420)/2,70);self.PlayShadow.Size=UDim2.fromOffset(420,BH)
    card.Frame.Position=UDim2.fromOffset((PW-420)/2,64);card.Frame.Size=UDim2.fromOffset(420,BH)
    card.Frame.BackgroundColor3=Color3.new(.94,.94,.94);card.Frame.BackgroundTransparency=0;if st then st.Color=C.DarkGold;st.Transparency=0;st.Thickness=3 end
    local room=card.Guided and card.Guided.Visible and card.Guided.Size.X.Offset+12 or 0
    card.Title.Text="PLAY";card.Title.TextXAlignment=Enum.TextXAlignment.Center;card.Title.TextColor3=C.Ink;card.Title.Font=Theme.Heading
    card.Title.Position=UDim2.fromOffset(0,12);card.Title.Size=UDim2.new(1,-room,0,56);card.Title.TextSize=52
    card.Description.Visible=true;card.Description.TextXAlignment=Enum.TextXAlignment.Center;card.Description.TextColor3=Color3.fromRGB(48,52,45)
    card.Description.Position=UDim2.fromOffset(0,70);card.Description.Size=UDim2.new(1,-room,0,20);card.Description.TextSize=13
    card.Arrow.Visible=false
   end
  end
  local bx=margin-PX -- playstyle sits bottom left, just above How to play / Settings
  self.Banner.Position=UDim2.fromOffset(bx,total-92);self.Banner.Size=UDim2.fromOffset(300,52)
  self.BannerLabel.Position=UDim2.fromOffset(16,7);self.BannerName.Position=UDim2.fromOffset(16,24);self.BannerAction.Position=UDim2.new(1,-100,0,14)
 else
  self.ModeBar.Visible=false;self.PlayShadow.Visible=false
  for _,card in self.Cards do local b=card.Base;local st=card.Frame:FindFirstChildOfClass("UIStroke") -- back to the stacked cards
   local face=card.Frame:FindFirstChild("PlayFace");if face then face.Enabled=false end;card.Frame:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(0,Theme.PanelRadius);if st then st.Thickness=1 end
   card.Title.Text=b.Text;card.Title.TextXAlignment=Enum.TextXAlignment.Left;card.Title.TextColor3=b.TC;card.Description.TextXAlignment=Enum.TextXAlignment.Left;card.Description.TextColor3=b.DC
   card.Frame.BackgroundColor3=b.BG;card.Frame.BackgroundTransparency=b.BT;if st then st.Color=b.SC;st.Transparency=b.ST end
   if not(card.Guided and card.Guided.Visible)then card.Arrow.Visible=true end
  end
 end
 self.Footer.Position=UDim2.new(0,margin*s,1,-54*s);self.Footer.Size=UDim2.new(1/s,-2*margin,0,44);self.Footer.Visible=landing
 local tiny=w<500
 for i,id in {"Guide","Settings"}do local b=h.NavButtons[id];b.Position=UDim2.fromOffset((i-1)*(tiny and 76 or 112),0);b.Size=UDim2.fromOffset(tiny and 72 or 104,44);b.TextSize=tiny and 13 or 15 end
 -- beside How to play / Settings: the bottom-right corner is under the Live card
 h.Explore.Visible=landing;h.Explore.AnchorPoint=Vector2.new(0,0);h.Explore.TextSize=tiny and 13 or 15;h.Explore.Position=UDim2.fromOffset(tiny and 152 or 224,0);h.Explore.Size=UDim2.fromOffset(tiny and 128 or 174,44);h.Explore.Text=tiny and"Courtyard"or"Walk the courtyard"
 h.Version.Visible=false;h.Version.Position=UDim2.new(.5,-100,0,12);h.Version.Size=UDim2.fromOffset(200,20);h.Version.TextXAlignment=Enum.TextXAlignment.Center
 local statusY=deskTop and deskTop-32 or heroTop+contentBottom+12
 h.Status.Visible=landing and not short and(deskTop~=nil or statusY+24<=ht-60);h.Status.Position=UDim2.fromOffset(margin*s,statusY*s);h.Status.Size=UDim2.fromOffset(heroWidth*s,24*s);h.Status.TextSize=math.floor(12*s)
 -- the pages below are not scaled: back to screen px, under the scaled header
 w,ht=W,H;header=math.floor(header*s);margin=w<600 and 20 or math.clamp(w*.035,28,64)
 h.PagePanel.Visible=not landing;h.PageField.Visible=not landing
 h.PagePanel.BackgroundColor3=C.Ink;h.PagePanel.BackgroundTransparency=.06;h.PagePanel.TopRule.Visible=false
 -- a rounded sheet with a faint outline that stops short of the screen edge, not a slab running off the bottom
 local border=h.PagePanel:FindFirstChildOfClass("UIStroke");if border then border.Color=C.Line;border.Transparency=.75;border.Thickness=1 end
 local round=h.PagePanel:FindFirstChildOfClass("UICorner")or Instance.new("UICorner",h.PagePanel);round.CornerRadius=UDim.new(0,6)
 local pw=math.min(1200,w-2*margin);local ph=ht-header-(short and 16 or 32);local inset=short and 16 or w<600 and 18 or 30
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
 local fresh=data.Profile~=nil and(p.Matches or 0)<1
 if self.GuidedAvailable~=guided or self.Fresh~=fresh then self.GuidedAvailable=guided;self.Fresh=fresh;self:layout() end
 self.BannerName.Text=perk and perk.Name or"Choose your playstyle"
 self.BannerAction.Text=h:perkLocked()and"Locked"or"Change"
end
return Shell
