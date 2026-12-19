-- Small ready-spell portraits, grouped by spell. Clicking only enters the existing aim flow.
local UI=require(script.Parent.IronvaleUI)
local Icons=require(script.Parent.RTSSpellIcons)
local Rules=require(script.Parent.RTSSpellRules119)
local D={};D.__index=D
local Names={Rally="Rally",Cinder="Fire Rain",Mending="Mending",Lightning="Lightning",HealingAura="Healing",BattleCry="Battle Cry",Meteor="Meteor",FrostNova="Frost",SiegeBreaker="Siegebreaker"}
local function now()return workspace:GetServerTimeNow()end
local function label(p,name,value,size,position,dim)
 return UI.make("TextLabel",p,{Name=name,Text=value,TextSize=size,Font=Enum.Font.BuilderSansBold,TextColor3=UI.C.Text,Position=position,Size=dim,BackgroundTransparency=1,TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=p.ZIndex+5})
end
function D.layout(size,count,mobile,block)
 local w,h=math.max(320,size.X),math.max(320,size.Y)
 local columns=count>3 and 2 or 1;local width=columns*72+(columns-1)*8+4
 local desired=math.min(250,math.ceil(math.max(1,count)/columns)*86-8)
 local top=h>=600 and 216 or 144
 local bottom=h-(mobile and 148 or 20);local x=14
 local function vertical(limit)
  local height=math.min(desired,limit-top)
  return math.clamp(h*.5-height*.5,top,math.max(top,limit-height)),height
 end
 local y,height=vertical(bottom)
 if block and block.Visible and block.X<x+width and block.X+block.Width>x and block.Y<y+height and block.Y+block.Height>y then
  local upper=block.Y-10
  if upper-top>=78 then y,height=vertical(math.min(bottom,upper))
  elseif block.X+block.Width+12+width<=w-14 then x=block.X+block.Width+12
  else return {Visible=false,X=x,Y=y,Width=width,Height=math.max(1,height),Columns=columns}end
 end
 return {Visible=height>=78,X=x,Y=y,Width=width,Height=math.max(1,height),Columns=columns}
end
function D.new(view)
 local self=setmetatable({View=view,O=view.O,Cards={},Groups={},Consumed=setmetatable({},{__mode="k"})},D)
 self.Frame=UI.make("ScrollingFrame",self.O.Gui,{Name="ReadySpells120",Position=UDim2.new(0,14,.5,-39),Size=UDim2.fromOffset(76,78),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollingDirection=Enum.ScrollingDirection.Y,Visible=false,ClipsDescendants=true,ZIndex=122})
 self.Grid=UI.make("UIGridLayout",self.Frame,{CellSize=UDim2.fromOffset(72,78),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})
 self.Hint=UI.make("TextLabel",self.O.Gui,{Name="ReadySpellHint120",Size=UDim2.fromOffset(220,58),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,TextColor3=UI.C.Text,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextWrapped=true,Visible=false,ZIndex=625});UI.panel(self.Hint)
 return self
end
function D:consume(b,stamp)
 if b and stamp then self.Consumed[b]=stamp end
end
function D:ready(b,id,t)
 local state,current=Rules.state(b,t);local stamp=b:GetAttribute("RTS_SpellReadyAt")
 if self.Consumed[b]and self.Consumed[b]~=stamp then self.Consumed[b]=nil end
 return state=="Ready"and current==id and self.Consumed[b]~=stamp
end
function D:press(id)
 if self.View.Pending then return end
 local group=self.Groups[id];if not group then return end
 for _,b in ipairs(group)do
  if b.Parent and self:ready(b,id,now())and(b:GetAttribute("RTS_SpellGlobalReadyAt119")or 0)<=now()then
   if self.View.Aiming and self.View.Aiming.Building==b and self.View.Aiming.Id==id then self.View:cancel("Spell kept ready")
   else self.View.Building=b;self.View.Selected=id;self.View:aim(b,id)end
   self.Hint.Visible=false;self:refresh();return
  end
 end
 self:hint(id,"Shared spell cooldown · your spell stays ready")
end
function D:hint(id,message)
 if not self.Frame.Visible then return end
 local d=self.O.C.Spells[id];self.Hint.Text=d.Name.."\n"..(message or"Ready · click to aim · cancel keeps this spell")
 local width=math.max(320,self.O.Gui.AbsoluteSize.X)
 self.Hint.Position=UDim2.fromOffset(math.clamp(self.Frame.Position.X.Offset+self.Frame.Size.X.Offset+8,8,width-228),self.Frame.Position.Y.Offset)
 self.Hint.Visible=true
end
function D:card(id,index)
 local b=UI.make("TextButton",self.Frame,{Name="Ready_"..id,Text="",Size=UDim2.fromOffset(72,78),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,LayoutOrder=index,ZIndex=123});UI.button(b)
 b:SetAttribute("SpellId",id)
 local icon,shade=Icons.mount(b,id,56);icon.AnchorPoint=Vector2.new(.5,0);icon.Position=UDim2.new(.5,0,0,3)
 local edge=icon:FindFirstChildOfClass("UIStroke");if edge then edge.Color=Rules.Meta[id].Color;edge.Thickness=1.5 end
 local title=label(b,"SpellName",Names[id]or self.O.C.Spells[id].Name,10,UDim2.new(0,3,1,-19),UDim2.new(1,-6,0,17))
 local count=label(b,"Charges","",10,UDim2.new(1,-22,0,2),UDim2.fromOffset(20,20));count.BackgroundTransparency=.08;count.BackgroundColor3=UI.C.Ink;count.TextColor3=UI.C.Gold;count.TextXAlignment=Enum.TextXAlignment.Center;UI.make("UICorner",count,{CornerRadius=UDim.new(1,0)})
 local timer=label(b,"Cooldown","",15,UDim2.fromOffset(4,20),UDim2.new(1,-8,0,24));timer.TextXAlignment=Enum.TextXAlignment.Center
 b.Activated:Connect(function()self:press(id)end)
 b.MouseEnter:Connect(function()self:hint(id)end);b.MouseLeave:Connect(function()self.Hint.Visible=false end)
 b.SelectionGained:Connect(function()self:hint(id)end);b.SelectionLost:Connect(function()self.Hint.Visible=false end)
 local card={Button=b,Icon=icon,Shade=shade,Count=count,Timer=timer,Title=title};self.Cards[id]=card;return card
end
function D:block()
 if not self.Construction or not self.Construction.Parent then self.Construction=self.O.Gui:FindFirstChild("ConstructionTray",true)end
 local f=self.Construction;if not f or not f.Visible then return end
 local inset=Vector2.zero
 if self.O.Gui:IsA("ScreenGui")and not self.O.Gui.IgnoreGuiInset then inset=game:GetService("GuiService"):GetGuiInset()end
 return {Visible=true,X=f.AbsolutePosition.X-inset.X,Y=f.AbsolutePosition.Y-inset.Y,Width=f.AbsoluteSize.X,Height=f.AbsoluteSize.Y}
end
function D:refresh(list,playing)
 list=list or self.View:makers();if playing==nil then playing=self.O.Playing()end
 local t=now();local groups={};local types=0
 if playing then for _,b in ipairs(list)do local id=b:GetAttribute("RTS_PreparedSpell")
  if Rules.Meta[id]and self:ready(b,id,t)then if not groups[id]then groups[id]={};types+=1 end;groups[id][#groups[id]+1]=b end
 end end
 self.Groups=groups
 local overlay=typeof(self.O.Player)=="Instance"and self.O.Player:GetAttribute("RTS_OverlayOpen")==true
 local layout=D.layout(self.O.Gui.AbsoluteSize,types,self.O.Mobile,self:block())
 self.Frame.Position=UDim2.fromOffset(layout.X,layout.Y);self.Frame.Size=UDim2.fromOffset(layout.Width,layout.Height)
 self.Frame.Visible=playing and types>0 and not overlay and not self.View.Shade.Visible and layout.Visible
 if not self.Frame.Visible then self.Hint.Visible=false end
 if self.Frame.Visible and not self.ShowedOpeningHint149 and typeof(self.O.Player)=="Instance"
  and self.O.Player:GetAttribute("RTS_GuidedOpening149")==true
  and self.O.Player:GetAttribute("RTS_ShowTutorial")~=false and self.O.Player:GetAttribute("RTS_OpeningHelpSkipped149")~=true then
  self.ShowedOpeningHint149=true
  if self.O.Message then
   self.O.Message(self.O.Mobile and "Spell ready. Tap its icon, choose ground, then tap Cast here. Cancel keeps it ready."
    or "Spell ready. Click its icon, then click the target. Esc cancels and keeps it ready.")
  end
 end
 for index,id in ipairs(self.O.C.SpellOrder)do local group=groups[id];local card=self.Cards[id]
  if group then
   card=card or self:card(id,index);card.Button.Visible=true;card.Count.Visible=#group>1;card.Count.Text=tostring(#group)
   local wait=math.huge
   for _,b in ipairs(group)do wait=math.min(wait,math.max(0,(b:GetAttribute("RTS_SpellGlobalReadyAt119")or 0)-t))end
   local aiming=self.View.Aiming and self.View.Aiming.Id==id
   local pending=self.View.Pending and self.View.Pending.Action=="CastSpell"and table.find(group,self.View.Pending.Building)~=nil
   UI.selected(card.Button,aiming==true);card.Shade.Size=UDim2.fromScale(1,math.clamp(wait/Rules.GlobalCooldown,0,1))
   card.Timer.Text=pending and"…"or wait>0 and(math.ceil(wait).."s")or"";card.Timer.Visible=card.Timer.Text~=""
   card.Title.Text=aiming and"Aiming…"or(Names[id]or self.O.C.Spells[id].Name)
  elseif card then card.Button.Visible=false end
 end
 if not playing then table.clear(self.Consumed)end
end
return D