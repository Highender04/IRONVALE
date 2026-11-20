-- Renders inside the existing council panel; no permanent battlefield panel.
local UI=require(script.Parent.IronvaleUI);local P=UI.C
local V={}
local Titles=require(script.Parent.RTSEarnedTitles)
local function heading(parent,name,title,detail)
 local f=UI.make("Frame",parent,{Name=name,BackgroundTransparency=1,Size=UDim2.new(1,-6,0,52)})
 UI.text(f,"Title",title,24,{Font=UI.Heading,TextColor3=P.Bright,Size=UDim2.new(1,0,0,28)})
 return UI.text(f,"Reset",detail,11,{Position=UDim2.fromOffset(0,31),Size=UDim2.new(1,0,0,18),TextColor3=P.Muted})
end
local function objective(parent,def,weekly)
 local f=UI.make("Frame",parent,{Name="Order_"..def.Id,Size=UDim2.new(1,-6,0,118),BackgroundColor3=P.Raised,BorderSizePixel=0});UI.panel(f,true)
 local complete=def.Earned
 UI.make("Frame",f,{Name="Edge",Size=UDim2.new(0,3,1,0),BackgroundColor3=complete and P.Green or P.Gold,BorderSizePixel=0})
 UI.text(f,"Name",def.Name,16,{Font=UI.Strong,Position=UDim2.fromOffset(14,9),Size=UDim2.new(1,-28,0,24),TextColor3=complete and P.Green or P.Text})
 UI.text(f,"Description",def.Description,11,{Position=UDim2.fromOffset(14,35),Size=UDim2.new(1,-28,0,36),TextYAlignment=Enum.TextYAlignment.Top,TextColor3=P.Muted})
 local bar=UI.make("Frame",f,{Name="Track",Position=UDim2.fromOffset(14,78),Size=UDim2.new(1,-28,0,4),BackgroundColor3=P.Ink,BorderSizePixel=0})
 UI.make("Frame",bar,{Name="Progress",Size=UDim2.fromScale(math.clamp(def.Progress/math.max(1,def.Goal),0,1),1),BackgroundColor3=complete and P.Green or P.Gold,BorderSizePixel=0})
 UI.text(f,"Count",complete and"REWARD EARNED"or string.format("%d / %d",math.floor(def.Progress),def.Goal),10,{Position=UDim2.fromOffset(14,89),Size=UDim2.new(.43,0,0,20),TextColor3=complete and P.Green or P.Bright})
 UI.text(f,"Reward",def.XP.." XP · "..def.Renown.." Renown"..((def.Gold or 0)>0 and(" · "..def.Gold.." Royal Gold")or""),10,{Position=UDim2.new(.43,0,0,89),Size=UDim2.new(.57,-14,0,20),TextXAlignment=Enum.TextXAlignment.Right,TextColor3=P.Gold})
 return f
end
local function textCard(parent,name,text,height)
 local f=UI.make("Frame",parent,{Name=name,Size=UDim2.new(1,-6,0,height),BackgroundTransparency=1})
 UI.text(f,"Copy",text,12,{Size=UDim2.fromScale(1,1),TextYAlignment=Enum.TextYAlignment.Top,TextColor3=P.Muted});return f
end
function V.render(parent,profile,equip)
 local s=profile and profile.Challenges
 if not s then textCard(parent,"LoadingOrders","Loading your orders and saved rewards…",60);return end
 if profile.Status~="Ready"then
  textCard(parent,"SaveStatus",profile.Status=="Guest"and"Temporary session: progress and rewards cannot be saved until you reconnect successfully."or"Your profile is loading or saving needs a retry. Keep the session open; saved progress will be confirmed automatically.",74)
 end
 heading(parent,"DailyHeader","Daily orders  /  "..s.PaidCount.." of 3","")
 for _,def in s.Daily do objective(parent,def,false)end
 textCard(parent,"DailyBonus",s.Bonus and"All daily orders complete. Bonus earned: +40 XP, +20 Renown and +5 Royal Gold."or"Complete all three orders for an extra 40 XP, 20 Renown and 5 Royal Gold. Rewards are added automatically.",42)
 heading(parent,"WeeklyHeader","The weekly campaign","")
 objective(parent,s.Weekly,true)
 textCard(parent,"FairRules","Solo and team battles both count. Only server-recorded actions advance orders. Active matches require 3 minutes and 3 construction, training, research or combat actions. Leaving/disconnecting does not complete the match order.",78)
 heading(parent,"LegacyHeader","Your standing  /  "..s.Renown.." Renown",s.Completed.." daily orders  ·  "..s.Campaigns.." weekly campaigns")
 textCard(parent,"CosmeticRules","Renown and medals unlock commander titles. XP unlocks the existing banners. Royal Gold unlocks playstyles in the Home menu. It never adds battlefield gold, damage, health or unit limits. There is no login streak to lose.",66)
 for _,title in s.Titles do
  local unlocked=title.Unlocked
  local button=UI.action(parent,"Title_"..title.Id,(title.Equipped and"Equipped  ·  "or"")..(title.Id==Titles.Default and "No title" or title.Name)..(not unlocked and("  /  "..title.Progress.." of "..title.Goal)or""),function()if unlocked and not title.Equipped then equip(title.Id)end end,title.Equipped)
  button.Size=UDim2.new(1,-6,0,44);UI.enabled(button,unlocked and not title.Equipped)
  local def=Titles.get(title.Id);if def then button.TextColor3=Titles.color(def)end
 end
 V.updateTimers(parent,s,workspace:GetServerTimeNow())
end
local function duration(seconds)
 seconds=math.max(0,math.floor(seconds));local days=math.floor(seconds/86400);seconds%=86400
 local h=math.floor(seconds/3600);local m=math.floor(seconds%3600/60)
 return days>0 and string.format("%dd %02dh %02dm",days,h,m)or string.format("%02d:%02d:%02d",h,m,seconds%60)
end
function V.updateTimers(parent,s,now)
 if not s then return end
 local day=parent:FindFirstChild("DailyHeader");local week=parent:FindFirstChild("WeeklyHeader")
 if day and day:FindFirstChild("Reset")then day.Reset.Text="New orders in "..duration(s.DailyResetAt-now).."  ·  00:00 UTC"end
 if week and week:FindFirstChild("Reset")then week.Reset.Text="Campaign ends in "..duration(s.WeeklyResetAt-now).."  ·  Monday 00:00 UTC"end
end
return V
