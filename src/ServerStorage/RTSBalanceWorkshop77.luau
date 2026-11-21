-- A separate Studio dock and toolbar. It never creates a gameplay GUI or a RemoteEvent.
local UI={}
function UI.new(plugin)
 local Core=require(script.Parent.RTSBalanceCore77)
 local Run=game:GetService("RunService")
 local P={Ink=Color3.fromRGB(25,31,30),Panel=Color3.fromRGB(34,42,39),Raised=Color3.fromRGB(44,53,47),Gold=Color3.fromRGB(199,167,99),Text=Color3.fromRGB(235,231,214),Muted=Color3.fromRGB(162,177,163),Red=Color3.fromRGB(220,135,116)}
 local toolbar=plugin:CreateToolbar("IRONVALE Balance")
 local toggle=toolbar:CreateButton("IronvaleBalance77_"..game.HttpService:GenerateGUID(false),"Edit shared unit, building and ability values","rbxasset://studio_svg_textures/Shared/Navigation/Dark/Standard/Settings.png","Balance")
 toggle.ClickableWhenViewportHidden=true
 local widget=plugin:CreateDockWidgetPluginGuiAsync("IronvaleBalanceWorkshop77",DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float,false,false,560,760,440,500))
 widget.Title="IRONVALE · Balance Workshop"
 local connections={};local disposed=false;local snapshot;local pending={};local category="Units";local chosen;local query="";local refresh
 local function bind(signal,fn)local c=signal:Connect(fn);connections[#connections+1]=c;return c end
 local function make(class,parent,props)local x=Instance.new(class);for k,v in props do x[k]=v end;x.Parent=parent;return x end
 local function round(x)make("UICorner",x,{CornerRadius=UDim.new(0,5)})end
 local function label(parent,name,text,size,height,colour)
  return make("TextLabel",parent,{Name=name,Text=text,Font=Enum.Font.BuilderSansMedium,TextSize=size or 12,TextColor3=colour or P.Text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,0,0,height or 24)})
 end
 local function button(parent,name,text,fn,primary)
  local x=make("TextButton",parent,{Name=name,Text=text,Font=Enum.Font.BuilderSansBold,TextSize=12,TextWrapped=true,TextColor3=primary and P.Ink or P.Text,BackgroundColor3=primary and P.Gold or P.Raised,BorderSizePixel=0,Size=UDim2.new(1,0,0,34)})
  round(x);if fn then x.Activated:Connect(fn)end;return x
 end
 local function list(parent,pad)make("UIListLayout",parent,{Padding=UDim.new(0,pad or 6),SortOrder=Enum.SortOrder.LayoutOrder})end
 local function clear(frame)for _,x in frame:GetChildren()do if not x:IsA("UIListLayout")and not x:IsA("UIPadding")then x:Destroy()end end end
 local root=make("Frame",widget,{Name="BalanceWorkshop77",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,BorderSizePixel=0})
 local title=label(root,"Title","BALANCE WORKSHOP",18,28,P.Gold);title.Position=UDim2.fromOffset(12,8);title.Size=UDim2.new(1,-24,0,28)
 local subtitle=label(root,"Guide","Shared Constants · changes take effect in a fresh Play session",11,32,P.Muted);subtitle.Position=UDim2.fromOffset(12,37);subtitle.Size=UDim2.new(1,-24,0,32)
 local tabs=make("Frame",root,{Position=UDim2.fromOffset(12,76),Size=UDim2.new(1,-24,0,34),BackgroundTransparency=1})
 local search=make("TextBox",root,{Name="Search",Text="",PlaceholderText="Find a unit, building or ability…",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=13,TextColor3=P.Text,PlaceholderColor3=P.Muted,BackgroundColor3=P.Panel,BorderSizePixel=0,Position=UDim2.fromOffset(12,118),Size=UDim2.new(1,-24,0,34)});round(search)
 local body=make("Frame",root,{Position=UDim2.fromOffset(12,162),Size=UDim2.new(1,-24,1,-322),BackgroundTransparency=1})
 local entities=make("ScrollingFrame",body,{Name="EntityList",Size=UDim2.new(.31,-6,1,0),BackgroundColor3=P.Panel,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=5});round(entities);list(entities)
 local detail=make("Frame",body,{Position=UDim2.new(.31,4,0,0),Size=UDim2.new(.69,-4,1,0),BackgroundTransparency=1})
 local entityName=label(detail,"SelectedName","Choose an item",15,42,P.Gold)
 local summary=label(detail,"ActualSummary","",11,66,P.Muted);summary.Position=UDim2.fromOffset(0,44)
 local fields=make("ScrollingFrame",detail,{Name="Fields",Position=UDim2.fromOffset(0,116),Size=UDim2.new(1,0,1,-116),BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=5});list(fields,8)
 local status=label(root,"Status","",11,48,P.Muted);status.Position=UDim2.new(0,12,1,-150);status.Size=UDim2.new(1,-24,0,48)
 local actions=make("Frame",root,{Position=UDim2.new(0,12,1,-94),Size=UDim2.new(1,-24,0,36),BackgroundTransparency=1})
 local secondary=make("Frame",root,{Position=UDim2.new(0,12,1,-48),Size=UDim2.new(1,-24,0,34),BackgroundTransparency=1})
 local review=make("Frame",root,{Name="ChangeReview",Visible=false,Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,BorderSizePixel=0,ZIndex=10})
 local reviewTitle=label(review,"Title","REVIEW CHANGES",17,42,P.Gold);reviewTitle.Position=UDim2.fromOffset(14,12);reviewTitle.Size=UDim2.new(1,-28,0,42);reviewTitle.ZIndex=11
 local reviewList=make("ScrollingFrame",review,{Position=UDim2.fromOffset(14,66),Size=UDim2.new(1,-28,1,-144),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ZIndex=11});list(reviewList,8)
 local function say(text,bad)status.Text=text;status.TextColor3=bad and P.Red or P.Muted end
 local function count()local n=0;for _ in pending do n+=1 end;return n end
 local function effective(path)local row=pending[Core.key(path)];if row then return row.Value end;return Core.get(snapshot.Current,path)end
 local function formatted(value,f)
  if type(value)=="boolean"then return value and"On"or"Off"end
  if type(value)=="number"then return string.format("%.4g",value*(f and f.Factor or 1))end
  return tostring(value or"—")
 end
 local function updateSummary()
  if not snapshot or not chosen then summary.Text="";return end
  local path=chosen.Path;local d=Core.get(snapshot.Current,path);local function v(k)local p=table.clone(path);p[#p+1]=k;return effective(p)end
  if chosen.Category=="Units"or chosen.Category=="Buildings"then
   local damage=v(chosen.Category=="Units"and"AttackDamage"or"Damage")or 0;local cooldown=v("AttackCooldown")or 1
   summary.Text=string.format("%s HP · %s damage · %.1f DPS\nRange %s · vision %s\n%s",formatted(v("MaxHealth")),formatted(damage),damage/math.max(.05,cooldown),formatted(v("AttackRange")),formatted(v("VisionRadius")),chosen.Category=="Units"and("Speed "..formatted(v("WalkSpeed")).." · "..formatted(v("TrainTime")).."s training")or("Construction "..formatted(v("BuildTime")).."s · "..formatted(v("GoldCost")).." gold"))
  else summary.Text=d.Description or"Changes are saved into shared Constants. Values marked as fractions use 0–1; multipliers use 1 as normal."end
 end
 local function stage(f,value)
  local ok,err=pcall(Core.validateField,f,value)
  if not ok then say(tostring(err):gsub("^.-:%d+: ",""),true);return false end
  local original=Core.get(snapshot.Current,f.Path)
  if value==original or(original==nil and value==f.Value)then pending[f.Key]=nil
  else pending[f.Key]={Path=f.Path,Value=value}end
  say(count().." unsaved balance change(s). Review before applying.")
  updateSummary();return true
 end
 local function drawFields()
  clear(fields);if not snapshot or not chosen then return end
  entityName.Text=chosen.Name;updateSummary()
  for i,f in Core.fields(snapshot,chosen)do
   local row=make("Frame",fields,{Name="Field_"..i,LayoutOrder=i,Size=UDim2.new(1,-8,0,72),BackgroundColor3=P.Panel,BorderSizePixel=0});round(row)
   local t=label(row,"Label",f.Label,11,28);t.Position=UDim2.fromOffset(8,2);t.Size=UDim2.new(1,-16,0,28)
   local hint=label(row,"Unit",f.Unit,10,30,P.Muted);hint.Position=UDim2.fromOffset(8,34);hint.Size=UDim2.new(.58,-10,0,30)
   local current=effective(f.Path);if current==nil then current=f.Value end
   if f.Kind=="boolean"or f.Kind=="string"then
    local b=button(row,"Value",formatted(current),function()
     local value=effective(f.Path);if value==nil then value=f.Value end
     if f.Kind=="boolean"then value=not value else value=value=="Splash"and"Direct"or"Splash"end
     if stage(f,value)then drawFields()end
    end)
    b.Position=UDim2.new(.58,0,0,33);b.Size=UDim2.new(.42,-8,0,31)
   else
    local input=make("TextBox",row,{Name="Value",Text=formatted(current,f),ClearTextOnFocus=false,Font=Enum.Font.BuilderSansBold,TextSize=13,TextColor3=P.Gold,BackgroundColor3=P.Raised,BorderSizePixel=0,Position=UDim2.new(.58,0,0,33),Size=UDim2.new(.42,-8,0,31)});round(input)
    input.FocusLost:Connect(function()
     local value=tonumber(input.Text)
     if not value then say(f.Label..": enter a number.",true);input.Text=formatted(effective(f.Path)or f.Value,f);return end
     if not stage(f,value/f.Factor)then input.Text=formatted(effective(f.Path)or f.Value,f)end
    end)
   end
  end
 end
 local tabButtons={}
 refresh=function()
  clear(entities)
  if not snapshot then return end
  local all=Core.entities(snapshot,category);local filtered={}
  for _,e in all do if query==""or(e.Name.." "..e.Id):lower():find(query,1,true)then filtered[#filtered+1]=e end end
  if not chosen or chosen.Category~=category then chosen=filtered[1]end
  for i,e in filtered do
   local b=button(entities,"Entity_"..e.Id,e.Name,function()chosen=e;refresh()end,chosen and chosen.Id==e.Id)
   b.LayoutOrder=i;b.Size=UDim2.new(1,-6,0,42)
  end
  if #filtered==0 then label(entities,"Empty","No matches. Clear the search.",11,60,P.Muted)end
  for name,b in tabButtons do b.BackgroundColor3=name==category and P.Gold or P.Raised;b.TextColor3=name==category and P.Ink or P.Text end
  drawFields()
 end
 for i,name in {"Units","Buildings","Abilities","Research"}do
  local b=button(tabs,name,name,function()category=name;chosen=nil;refresh()end);b.Position=UDim2.new((i-1)/4,0,0,0);b.Size=UDim2.new(.25,-4,1,0);tabButtons[name]=b
 end
 bind(search:GetPropertyChangedSignal("Text"),function()query=search.Text:lower();refresh()end)
 local function reload()
  if Run:IsRunning()then say("Stop Play first. Balance changes apply to a fresh session.",true);return end
  local ok,result=pcall(Core.open)
  if ok then snapshot=result;pending={};review.Visible=false;refresh();say("Loaded effective Constants. Existing gameplay and map data are preserved.")else say(tostring(result),true)end
 end
 local apply=button(actions,"Apply","Apply changes",function()
  if not snapshot then reload();return end
  if count()==0 then say("No pending changes.");return end
  local ok,err=pcall(Core.validate,snapshot,pending)
  if not ok then say(tostring(err):gsub("^.-:%d+: ",""),true);return end
  clear(reviewList)
  local fieldsByKey=Core.fieldMap(snapshot);local keys={};for k in pending do keys[#keys+1]=k end;table.sort(keys)
  for i,k in keys do local r=pending[k];local f=fieldsByKey[k];local group=Core.get(snapshot.Current,{r.Path[1],r.Path[2]});local name=type(group)=="table"and(group.DisplayName or group.Name)or nil;local t=label(reviewList,"Change",(name or tostring(r.Path[1])).." · "..f.Label.."\n"..formatted(Core.get(snapshot.Current,r.Path),f).." → "..formatted(r.Value,f).." "..f.Unit,12,64);t.LayoutOrder=i;t.ZIndex=12 end
  review.Visible=true
 end,true);apply.Size=UDim2.new(.5,-4,1,0)
 local revert=button(actions,"Revert","Revert unsaved",function()pending={};review.Visible=false;refresh();say("Unsaved edits discarded; applied values remain.")end);revert.Position=UDim2.new(.5,4,0,0);revert.Size=UDim2.new(.5,-4,1,0)
 local defaults=button(secondary,"Defaults","Restore selected defaults",function()
  if not snapshot or not chosen then return end
  for _,f in Core.fields(snapshot,chosen)do
   local value=f.Default
   if value~=nil then stage(f,value)end
  end
  refresh();say("Selected item's defaults staged. Apply changes to review and commit.")
 end);defaults.Size=UDim2.new(.65,-4,1,0)
 local loadButton=button(secondary,"Reload","Reload",reload);loadButton.Position=UDim2.new(.65,4,0,0);loadButton.Size=UDim2.new(.35,-4,1,0)
 local confirm=button(review,"Confirm","Confirm and apply",function()
  local ok,result=pcall(Core.apply,snapshot,pending)
  if ok then snapshot=result;pending={};review.Visible=false;refresh();say("Applied with backup. Start a fresh Play session; File → Save to Roblox saves privately.")
  else review.Visible=false;say(tostring(result):gsub("^.-:%d+: ",""),true)end
 end,true);confirm.Position=UDim2.new(0,14,1,-60);confirm.Size=UDim2.new(.65,-21,0,38);confirm.ZIndex=12
 local cancel=button(review,"Back","Back",function()review.Visible=false end);cancel.Position=UDim2.new(.65,0,1,-60);cancel.Size=UDim2.new(.35,-14,0,38);cancel.ZIndex=12
 bind(toggle.Click,function()
  if Run:IsRunning()then return end
  widget.Enabled=not widget.Enabled
  if widget.Enabled and not snapshot then reload()end
 end)
 local lastRunning=false
 bind(Run.Heartbeat,function()
  local running=Run:IsRunning()
  if running~=lastRunning then lastRunning=running;if running then widget.Enabled=false end end
 end)
 bind(widget:GetPropertyChangedSignal("Enabled"),function()toggle:SetActive(widget.Enabled);if widget.Enabled and not snapshot and not Run:IsRunning()then reload()end end)
 local function destroy()
  if disposed then return end;disposed=true
  for _,c in connections do c:Disconnect()end
  widget:Destroy();toolbar:Destroy()
 end
 return{Widget=widget,Destroy=destroy}
end
return UI
