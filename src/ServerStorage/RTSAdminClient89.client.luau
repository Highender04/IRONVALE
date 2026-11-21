-- ServerStorage template: cloned only to an authorized player's private PlayerGui.
local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local player=Players.LocalPlayer
local gui=script.Parent
local remote=gui:WaitForChild("Request")
local C={Back=Color3.fromRGB(16,24,31),Raised=Color3.fromRGB(31,44,53),Text=Color3.fromRGB(236,239,240),Muted=Color3.fromRGB(159,181,192),Accent=Color3.fromRGB(143,191,204)}
local function make(class,parent,p)local i=Instance.new(class);for k,v in p do i[k]=v end;i.Parent=parent;return i end
local function label(parent,name,value,size)
 return make("TextLabel",parent,{Name=name,Text=value,TextSize=size or 14,Font=Enum.Font.BuilderSansMedium,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,BackgroundTransparency=1})
end
local function panel(i)
 make("UICorner",i,{CornerRadius=UDim.new(0,12)})
 make("UIStroke",i,{Color=C.Accent,Transparency=.72})
end
local function button(parent,name,caption,callback)
 local b=make("TextButton",parent,{Name=name,Text=caption,Font=Enum.Font.BuilderSansBold,TextSize=13,TextWrapped=true,TextColor3=C.Text,BackgroundColor3=C.Raised,BackgroundTransparency=.12,BorderSizePixel=0,AutoButtonColor=true,Size=UDim2.new(1,-8,0,44)})
 panel(b);b.Activated:Connect(callback);return b
end
local open=button(gui,"Open","Admin",function()end)
open.AnchorPoint=Vector2.new(1,1);open.Position=UDim2.new(1,-16,1,-34);open.Size=UDim2.fromOffset(76,36)
local function placeLauncher110()
 local dock=tonumber(player:GetAttribute("RTS_SelectedDockHeight110"))or 0
 open.Position=UDim2.new(1,-16,1,-math.max(34,dock+10))
end
local dockSignal110=player:GetAttributeChangedSignal("RTS_SelectedDockHeight110"):Connect(placeLauncher110)
gui.Destroying:Once(function()dockSignal110:Disconnect()end)
placeLauncher110()
local shade=make("Frame",gui,{Name="Shade",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=.4,Visible=false,Active=true})
local frame=make("Frame",shade,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=C.Back,BackgroundTransparency=.05,BorderSizePixel=0,Size=UDim2.new(1,-24,1,-24)})
make("UISizeConstraint",frame,{MaxSize=Vector2.new(860,650),MinSize=Vector2.new(260,200)});panel(frame)
local title=label(frame,"Title","Administration",24);title.Position=UDim2.fromOffset(20,14);title.Size=UDim2.new(1,-120,0,34)
local close=button(frame,"Close","Close",function()shade.Visible=false end);close.Position=UDim2.new(1,-88,0,12);close.Size=UDim2.fromOffset(68,36)
local note=label(frame,"Status","Private server tools · F8 to open or close",11);note.TextColor3=C.Muted;note.Position=UDim2.fromOffset(20,52);note.Size=UDim2.new(1,-40,0,36)
local tabs=make("Frame",frame,{Name="Tabs",Position=UDim2.fromOffset(20,94),Size=UDim2.new(1,-40,0,42),BackgroundTransparency=1})
local content=make("ScrollingFrame",frame,{Name="Content",Position=UDim2.fromOffset(20,148),Size=UDim2.new(1,-40,1,-218),BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=4})
make("UIListLayout",content,{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
make("UIPadding",content,{PaddingBottom=UDim.new(0,10)})
local confirmation=make("TextButton",frame,{Name="Confirm",Position=UDim2.new(0,20,1,-60),Size=UDim2.new(1,-40,0,44),Text="Refresh",Font=Enum.Font.BuilderSansBold,TextSize=13,TextColor3=C.Text,TextWrapped=true,BackgroundColor3=C.Raised,BorderSizePixel=0});panel(confirmation)
local state,selected,busy,pending=nil,nil,false,nil
local tab,reason,announcement,clearId="Players","Disruptive","",""
local goldAmount="500"
local render
local serial=0
local function request(action,value)
 if busy then return end
 busy=true;pending=nil;serial+=1;local current=serial;note.Text="Working…";confirmation.Text="Working…"
 task.delay(12,function()if busy and serial==current then busy=false;serial+=1;note.Text="No confirmation received. Refresh state before retrying.";render()end end)
 task.spawn(function()
  local ok,result=pcall(function()return remote:InvokeServer(action,value)end)
  if current~=serial then return end;busy=false
  if not ok or typeof(result)~="table"then note.Text="The server did not respond. Refresh before retrying."
  elseif result.Ok then state=result;note.Text=state.Role.." · "..(result.Message or"This server only. Match tools do not edit permanent rewards.")
  else note.Text=result.Message or"Request unavailable."end
  render()
 end)
end
local function confirm(action,value,caption)
 if busy then return end
 pending={Action=action,Value=value};confirmation.Text="Confirm: "..caption.." · Click here to apply"
 note.Text="Review the action below. Choosing another tab or closing cancels confirmation."
end
local function row(titleText,detail)
 local r=make("Frame",content,{Name="Row",Size=UDim2.new(1,-8,0,100),BackgroundColor3=C.Raised,BackgroundTransparency=.35,BorderSizePixel=0});panel(r)
 local t=label(r,"Title",titleText,15);t.Position=UDim2.fromOffset(12,8);t.Size=UDim2.new(1,-24,0,28)
 local d=label(r,"Detail",detail,12);d.Position=UDim2.fromOffset(12,39);d.Size=UDim2.new(1,-24,0,54);d.TextColor3=C.Muted
 return r
end
local function textbox(name,placeholder,value,save)
 local x=make("TextBox",content,{Name=name,Size=UDim2.new(1,-8,0,60),Text=value,PlaceholderText=placeholder,Font=Enum.Font.BuilderSansMedium,TextSize=14,TextColor3=C.Text,PlaceholderColor3=C.Muted,BackgroundColor3=C.Raised,BorderSizePixel=0,ClearTextOnFocus=false,TextWrapped=true})
 panel(x);x.FocusLost:Connect(function()save(x.Text)end);return x
end
render=function()
 for _,v in content:GetChildren()do if v:IsA("GuiObject")then v:Destroy()end end
 if not pending then confirmation.Text=busy and"Working…"or"Refresh server state"end
 if not state then return end
 if tab=="Players"then
  row("Connected commanders","Choose a player for moderation. Freeze affects their avatar for at most 60 seconds; military units and the economy stay under normal match rules.")
  for _,p in state.Players do
   local b=button(content,"Player_"..p.Id,(selected==p.Id and"Selected · "or"")..p.DisplayName.."  @"..p.Name.." · "..p.Phase..(p.Frozen and" · FROZEN"or""),function()selected=p.Id;pending=nil;render()end)
   if selected==p.Id then b.TextColor3=C.Accent end
  end
  local target
  for _,p in state.Players do if p.Id==selected then target=p end end
  if target then
   row(target.DisplayName,"User ID "..target.Id.." · Profile "..target.Profile.." · Level "..target.Level)
   if target.Id==player.UserId then button(content,"RecoverSelf","Recover my character",function()confirm("RespawnSelf",{},"respawn your own avatar")end)
   elseif target.Rank<state.Rank then
    row("Moderation reason",({Spam="Repeated spam",Disruptive="Disruptive behavior",Exploiting="Suspected exploiting",Maintenance="Private session maintenance"})[reason])
    for _,v in {"Spam","Disruptive","Exploiting","Maintenance"}do button(content,"Reason_"..v,(reason==v and"✓ "or"")..v,function()reason=v;pending=nil;render()end)end
    button(content,"Freeze",target.Frozen and"Unfreeze avatar"or"Freeze avatar · 60 seconds",function()confirm(target.Frozen and"Unfreeze"or"Freeze",{UserId=target.Id},(target.Frozen and"unfreeze "or"freeze ")..target.DisplayName)end)
    button(content,"Kick","Remove from this server",function()confirm("Kick",{UserId=target.Id,Reason=reason},"remove "..target.DisplayName)end)
    if state.Rank>=2 then button(content,"Ban","Block rejoining this server · 30 minutes",function()confirm("SessionBan",{UserId=target.Id,Reason=reason},"session-ban "..target.DisplayName)end)end
   else row("Protected administrator","You cannot moderate an administrator of equal or higher rank.")end
  end
 elseif tab=="Playtest"then
  if not state.GameTools then row("Admin tools","This role can moderate players. Match tools require Admin or Owner.");return end
  row("Match tools",state.Assisted and"Assisted playtest · match progression is disabled for this round."or"Using a cheat marks this round as a playtest. It never grants Royal Gold or permanent unlocks.")
  local target
  for _,p in state.Players do if p.Id==(selected or player.UserId)then target=p end end
  target=target or state.Players[1]
  for _,p in state.Players do
   button(content,"TestTarget_"..p.Id,(target and target.Id==p.Id and"✓ "or"")..p.DisplayName..(p.Id==player.UserId and" (you)"or"").." · "..p.Phase,function()selected=p.Id;pending=nil;render()end)
  end
  if not target or not target.Match or not target.Match.Active then row("Enter a match first","Choose a connected player who is currently on the battlefield.");return end
  if target.Id~=player.UserId and target.Rank>=state.Rank then row("Protected administrator","Choose yourself or a player with a lower admin rank.");return end
  local who=target.Id;row(target.DisplayName.." · "..math.floor(target.Match.Gold or 0).." match gold","Gold here is temporary battlefield currency. Housing and recruitment limits still apply.")
  for _,amount in {100,500,1000}do
   button(content,"Gold_"..amount,"+"..amount.." match gold",function()confirm("AddMatchGold",{UserId=who,Amount=amount},"give "..target.DisplayName.." "..amount.." match gold")end)
  end
  textbox("MatchGoldAmount","Whole gold amount",goldAmount,function(v)goldAmount=v:sub(1,7)end)
  button(content,"AddCustomGold","Add this amount",function()local n=tonumber(goldAmount);if not n then note.Text="Enter a whole number.";return end;confirm("AddMatchGold",{UserId=who,Amount=n},"add "..goldAmount.." match gold")end)
  button(content,"SetCustomGold","Set match gold to this amount",function()local n=tonumber(goldAmount);if not n then note.Text="Enter a whole number.";return end;confirm("SetMatchGold",{UserId=who,Amount=n},"set match gold to "..goldAmount)end)
  for _,entry in {{"HealArmy","Heal army"},{"HealCastle","Heal Castle"},{"RepairBase","Repair completed buildings"},{"StopArmy","Stop army"}}do
   local action,caption=entry[1],entry[2]
   button(content,action,caption,function()confirm(action,{UserId=who},caption:lower().." · "..target.DisplayName)end)
  end
 elseif tab=="Server"then
  row("Server joins",state.Locked and"Locked. New ordinary players are refused entry; current players remain."or"Open under the experience's existing private audience settings.")
  if state.Rank>=2 then
   button(content,"Lock",state.Locked and"Unlock joins"or"Lock joins for this server",function()confirm("LockServer",{Locked=not state.Locked},state.Locked and"unlock joins"or"lock new joins")end)
   textbox("Announcement","Announcement · 180 characters maximum",announcement,function(v)announcement=v:sub(1,180)end)
   button(content,"Announce","Send a filtered server announcement",function()confirm("Announce",{Text=announcement},"send this announcement")end)
   row("Active session bans",#(state.Bans or{}).." temporary ban(s). These expire or disappear when this server closes.")
   for _,v in state.Bans or{}do
    button(content,"Unban_"..v.UserId,"Clear ban for "..v.UserId.." · "..math.ceil(math.max(0,v.Expires-os.time())/60).."m remaining",function()confirm("ClearSessionBan",{UserId=v.UserId},"clear this session ban")end)
   end
  else row("Limited role","Moderators can manage lower-rank players; server-wide controls require Admin or Owner.")end
  row("Scope","No profile wipes, Royal Gold grants, arbitrary code, audience changes or permanent account bans. This panel never bypasses match authority.")
 elseif tab=="Audit"then
  row("Session audit","Most recent actions first. Stored in server memory only; a server restart clears this log.")
  for _,v in state.Audit do row(os.date("!%H:%M:%S",v.At).." UTC · "..v.Action,v.Actor..(v.Target~=""and" → "..v.Target or"")..(v.Detail~=""and" · "..v.Detail or""))end
 end
end
for i,name in {"Players","Playtest","Server","Audit"}do local b=button(tabs,name,name,function()tab=name;pending=nil;content.CanvasPosition=Vector2.zero;render()end);b.Position=UDim2.new((i-1)/4,0,0,0);b.Size=UDim2.new(1/4,-8,1,0)end
confirmation.Activated:Connect(function()if pending then local p=pending;request(p.Action,p.Value)else request("State")end end)
local function toggle()
 shade.Visible=not shade.Visible;pending=nil
 if shade.Visible then request("State")end
end
open.Activated:Connect(toggle)
close.Activated:Connect(function()pending=nil end)
Input.InputBegan:Connect(function(input,handled)if not handled and not Input:GetFocusedTextBox()and input.KeyCode==Enum.KeyCode.F8 then toggle()end end)
