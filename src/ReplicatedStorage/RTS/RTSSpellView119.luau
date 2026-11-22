-- Spellbook and explicit aiming workflow; all purchases/casts await authoritative replies.
local V={};V.__index=V
local UI=require(script.Parent.IronvaleUI)
local R=require(script.Parent.RTSSpellRules119)
local Icons=require(script.Parent.RTSSpellIcons)
local Run=game:GetService("RunService")
local ReadyDock120=require(script.Parent.RTSReadySpells120)
local function make(c,p,t)local x=Instance.new(c);for k,v in t do x[k]=v end;x.Parent=p;return x end
local function text(p,name,value,size,pos,dim)
 return make("TextLabel",p,{Name=name,Text=value,TextSize=size,Position=pos,Size=dim,Font=Enum.Font.BuilderSansMedium,TextColor3=UI.C.Text,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,BackgroundTransparency=1,ZIndex=p.ZIndex+1})
end
local function button(p,name,value,pos,dim,fn)
 local b=make("TextButton",p,{Name=name,Text=value,TextSize=13,Position=pos,Size=dim,Font=Enum.Font.BuilderSansBold,TextColor3=UI.C.Text,BackgroundColor3=UI.C.Raised,BorderSizePixel=0,ZIndex=p:IsA("GuiObject")and p.ZIndex+2 or 120});UI.button(b);b.Activated:Connect(fn);return b
end
local function now()return workspace:GetServerTimeNow()end
function V.new(o)
 local self=setmetatable({O=o,Cards={},Selected="Lightning",Serial=0,Timer=0,PreviewParts={}},V)
 self.Launch=button(o.Gui,"Spellbook119","Spells",UDim2.new(1,-142,0,140),UDim2.fromOffset(130,44),function()self:open()end);self.Launch.ZIndex=120;self.Launch.Visible=false
 local shade=make("Frame",o.Gui,{Name="Spellbook119",Size=UDim2.fromScale(1,1),Visible=false,Active=true,BackgroundColor3=UI.C.Ink,BackgroundTransparency=.4,ZIndex=670});self.Shade=shade
 local panel=make("Frame",shade,{Name="Book",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(660,590),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ZIndex=671});self.Panel=panel;UI.modal(shade,panel);UI.skin(panel)
 self.Title=text(panel,"Title","Spellbook",25,UDim2.fromOffset(18,10),UDim2.new(1,-110,0,34));self.Title.Font=Enum.Font.LuckiestGuy
 button(panel,"Close","Close",UDim2.new(1,-84,0,8),UDim2.fromOffset(70,40),function()shade.Visible=false end)
 self.Maker=button(panel,"ChooseMaker","",UDim2.fromOffset(16,52),UDim2.new(1,-32,0,42),function()self:cycleMaker()end)
 self.List=make("ScrollingFrame",panel,{Name="Spells",Position=UDim2.fromOffset(16,104),Size=UDim2.new(1,-32,1,-285),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ZIndex=672})
 self.Grid=make("UIGridLayout",self.List,{CellSize=UDim2.fromOffset(295,92),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,id in ipairs(o.C.SpellOrder)do local d=o.C.Spells[id];local meta=R.Meta[id]
  if meta then
   local b=button(self.List,id,"",UDim2.new(),UDim2.fromOffset(295,92),function()self.Selected=id;self.DiscardArmed=nil;self:refresh()end);b.LayoutOrder=i
   local icon=Icons.mount(b,id,48);icon.Position=UDim2.new(0,10,.5,0)
   local title=text(b,"Name",d.Name,13,UDim2.fromOffset(68,9),UDim2.new(1,-78,0,22));title.Font=Enum.Font.BuilderSansBold
   text(b,"Role",meta.Role,11,UDim2.fromOffset(68,33),UDim2.new(1,-78,0,18)).TextColor3=meta.Color
   local state=text(b,"State",d.Cost.."G",11,UDim2.fromOffset(68,56),UDim2.new(1,-78,0,23));self.Cards[id]={Button=b,State=state}
  end
 end
 self.Detail=make("Frame",panel,{Name="SpellDetails",Position=UDim2.new(0,16,1,-172),Size=UDim2.new(1,-32,0,156),BackgroundColor3=UI.C.Ink,BorderSizePixel=0,ZIndex=674});UI.panel(self.Detail)
 self.Description=text(self.Detail,"Description","",11,UDim2.fromOffset(12,8),UDim2.new(1,-24,0,76))
 self.Status=text(self.Detail,"Status","",11,UDim2.fromOffset(12,82),UDim2.new(1,-24,0,22));self.Status.TextColor3=UI.C.Gold
 self.Primary=button(self.Detail,"Primary","",UDim2.fromOffset(10,108),UDim2.new(.6,-14,0,40),function()self:primary()end)
 self.Discard=button(self.Detail,"CancelPreparation","",UDim2.new(.6,0,0,108),UDim2.new(.4,-10,0,40),function()self:discard()end)
 self.TargetPanel=make("Frame",o.Gui,{Name="SpellAim119",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,106),Size=UDim2.fromOffset(460,112),Visible=false,BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ZIndex=620});UI.panel(self.TargetPanel)
 self.AimLabel=text(self.TargetPanel,"AimStatus","",12,UDim2.fromOffset(12,8),UDim2.new(1,-24,0,52))
 self.Confirm=button(self.TargetPanel,"ConfirmCast","Cast here",UDim2.fromOffset(10,66),UDim2.new(.6,-14,0,38),function()self:confirm()end)
 self.CancelAim=button(self.TargetPanel,"CancelAim","Cancel",UDim2.new(.6,0,0,66),UDim2.new(.4,-10,0,38),function()self:cancel("Spell kept ready")end)
 self.ReadyDock120=ReadyDock120.new(self)
 o.Remote.OnClientEvent:Connect(function(kind,data)if kind=="SpellReply119"then self:reply(data)end end)
 self.Connection=Run.Heartbeat:Connect(function(dt)
  self.Timer+=dt;if self.Timer<.1 then return end;self.Timer=0
  if not o.Gui.Parent then self:cancel();self.Connection:Disconnect();return end
  self:tick()
 end)
 return self
end
function V:makers()
 local list={};for _,b in ipairs(self.O.Buildings:GetChildren())do
  if b:IsA("Model")and b:GetAttribute("RTS_BuildingType")=="SpellFactory"and b:GetAttribute("RTS_OwnerUserId")==self.O.Player.UserId and b:GetAttribute("RTS_UnderConstruction")~=true and(b:GetAttribute("RTS_Health")or 0)>0 then list[#list+1]=b end
 end
 table.sort(list,function(a,b)return tostring(a:GetAttribute("RTS_NetworkId"))<tostring(b:GetAttribute("RTS_NetworkId"))end);return list
end
function V:open(b)
 local list=self:makers();if #list==0 then self.O.Message("Build a Spell Maker to prepare tactical spells.");return end
 self:cancel();local preferred
 if not b then for _,maker in ipairs(list)do if R.state(maker,now())=="Ready"then preferred=maker;break end end end
 self.Building=table.find(list,b)and b or preferred or table.find(list,self.Building)and self.Building or list[1]
 local _,id=R.state(self.Building,now());if id then self.Selected=id end
 self.Shade.Visible=true;self:refresh()
end
function V:cycleMaker()
 local list=self:makers();if #list<2 then return end
 self.Building=list[(table.find(list,self.Building)or 0)%#list+1];local _,id=R.state(self.Building,now());if id then self.Selected=id end;self.DiscardArmed=nil;self:refresh()
end
function V:request(action,b,value)
 if self.Pending then return end
 self.Serial+=1;local requestId="spell119_"..self.Serial
 self.Pending={Id=requestId,Action=action,At=now(),Building=b,ReadyAt120=b:GetAttribute("RTS_SpellReadyAt")};self.O.Remote:FireServer(action,b:GetAttribute("RTS_NetworkId"),{RequestId=requestId,Value=value})
 self.Notice="Waiting for server…";self:refresh()
end
function V:reply(data)
 if typeof(data)~="table"or not self.Pending or data.RequestId~=self.Pending.Id then return end
 local pending=self.Pending;local action=pending.Action;self.Pending=nil;self.Notice=data.Reason or(data.Accepted and"Confirmed"or"Action unavailable")
 if data.Accepted and action=="CastSpell"then self.ReadyDock120:consume(pending.Building,pending.ReadyAt120);self:cancel("Cast confirmed")end
 self:refresh();self.ReadyDock120:refresh()
end
function V:primary()
 if self.Pending then return end
 local b=self.Building;if not b or not b.Parent then return end
 local state,id=R.state(b,now())
 if state=="Ready"and id==self.Selected then self:aim(b,id)
 elseif state=="Idle"then self:request("PrepareSpell",b,self.Selected)end
end
function V:discard()
 local b=self.Building;if not b or not b.Parent or self.Pending then return end
 local state=R.state(b,now());if state~="Preparing"and state~="Ready"then return end
 if self.DiscardArmed and now()<self.DiscardArmed then self.DiscardArmed=nil;self:request("CancelSpell",b)
 else self.DiscardArmed=now()+4;self:refresh()end
end
function V:refresh()
 if not self.Shade.Visible then return end
 local list=self:makers();if not table.find(list,self.Building)then self.Building=list[1]end
 local b=self.Building;if not b then self.Shade.Visible=false;return end
 local dim=self.O.Gui.AbsoluteSize;local narrow=dim.X<650
 self.Panel.Size=UDim2.fromOffset(math.max(280,math.min(660,dim.X-20)),math.max(330,math.min(590,dim.Y-20)))
 local short=dim.Y<480;local footer=short and 148 or 192
 self.Detail.Position=UDim2.new(0,16,1,-footer-16);self.Detail.Size=UDim2.new(1,-32,0,footer)
 self.List.Size=UDim2.new(1,-32,1,-footer-132)
 self.Description.Size=UDim2.new(1,-24,0,short and 58 or 100)
 self.Status.Position=UDim2.fromOffset(12,short and 68 or 110)
 self.Primary.Position=UDim2.fromOffset(10,footer-48);self.Discard.Position=UDim2.new(.6,0,0,footer-48)
 self.Grid.CellSize=UDim2.new(narrow and 1 or .5,narrow and -6 or -7,0,88)
 local state,prepared,remaining=R.state(b,now());local d=self.O.C.Spells[self.Selected];local meta=R.Meta[self.Selected]
 local index=table.find(list,b)or 1
 self.Maker.Text="Maker "..index.." / "..#list.." · "..state..(remaining>0 and(" · "..math.ceil(remaining).."s")or"")..(#list>1 and"   ›"or"")
 for id,card in pairs(self.Cards)do
  UI.selected(card.Button,id==self.Selected)
  card.State.Text=id==prepared and(state=="Ready"and"READY · select to aim"or"Preparing · "..math.ceil(remaining).."s")or(self.O.C.Spells[id].Cost.."G · "..(state=="Idle"and"Select spell"or"Maker occupied"))
  card.State.TextColor3=id==prepared and UI.C.Gold or UI.C.Muted
 end
 self.Description.Text=R.details(self.O.C,self.Selected)..(short and""or("\n"..meta.Hint))
 local global=math.max(0,(b:GetAttribute("RTS_SpellGlobalReadyAt119")or 0)-now())
 self.Status.Text=self.Notice or(state=="Ready"and"Aiming is free. Cancel keeps the prepared spell."or"Prepare → aim → server-confirmed cast")
 local enabled=false;local label
 if self.Pending then label="Confirming…"
 elseif state=="Idle"then enabled=self.O.Gold()>=d.Cost;label=enabled and("Prepare · "..d.Cost.."G")or("Need "..math.ceil(d.Cost-self.O.Gold()).."G")
 elseif state=="Preparing"then label="Preparing · "..math.ceil(remaining).."s"
 elseif state=="Recovering"then label="Maker cooldown · "..math.ceil(remaining).."s"
 elseif prepared~=self.Selected then label="Select the ready spell"
 elseif global>0 then label="Shared cooldown · "..math.ceil(global).."s"
 else enabled=true;label="Aim "..d.Name end
 self.Primary.Text=label;self.Primary.Active=enabled;self.Primary.AutoButtonColor=enabled;self.Primary.TextColor3=enabled and UI.C.Gold or UI.C.Muted
 self.Discard.Visible=state=="Preparing"or state=="Ready"
 self.Discard.Text=self.DiscardArmed and now()<self.DiscardArmed and"Confirm cancellation"or(state=="Preparing"and"Cancel · 80% refund"or"Discard · no refund")
end
function V:clearPreview()
 if self.Preview then self.Preview:Destroy();self.Preview=nil end;self.PreviewParts={}
end
function V:cancel(message)
 self.Aiming=nil;self.TargetPanel.Visible=false;self:clearPreview();self.O.ClearAim()
 if self.Pending and self.Pending.Action=="CastSpell"then message="Cast request sent; awaiting server confirmation."end
 if message then self.Notice=message end
end
function V:ring(count,color)
 local parts={};for i=1,count do
  local p=Instance.new("Part");p.Name="SpellPreview";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=color;p.Transparency=1;p.Parent=self.Preview;parts[i]=p
 end;return parts
end
function V:draw(parts,pos,radius,color,dotted)
 local points={}
 for i=1,#parts do local a=(i-1)/#parts*math.pi*2;local point=pos+Vector3.new(math.cos(a)*radius,0,math.sin(a)*radius);points[i]=(self.O.OutlineGround and self.O.OutlineGround(point)or point)+Vector3.new(0,.2,0)end
 for i,p in ipairs(parts)do local a=(i-1)/#parts*math.pi*2;local b=(i-(dotted and .45 or 0))/#parts*math.pi*2
  local x=points[i];local y=points[i%#parts+1];if dotted then y=x:Lerp(y,.55)end
  p.Size=Vector3.new(dotted and .10 or .17,.08,math.max(.02,(y-x).Magnitude));p.CFrame=CFrame.lookAt((x+y)/2,y);p.Color=color;p.Transparency=dotted and .5 or .12
 end
end
function V:aim(b,id)
 self:cancel();self.Shade.Visible=false;self.Aiming={Building=b,Id=id};self.O.BeginAim()
 self.Preview=Instance.new("Folder");self.Preview.Name="SpellAim119";self.Preview.Parent=workspace
 self.Area=self:ring(28,R.Meta[id].Color);self.Range=self:ring(48,Color3.fromRGB(147,179,204))
 self.TargetPanel.Visible=true;self.Point=nil;self.TouchPlaced=false;self.Notice=nil;self.RangeOrigin=nil;self:updateAim()
end
function V:validate(pos)
 local a=self.Aiming;if not a or not a.Building.Parent then return false,"Spell Maker unavailable"end
 local state,id=R.state(a.Building,now());if state~="Ready"or id~=a.Id then return false,"Spell is no longer ready"end
 local d=self.O.C.Spells[id]
 if(a.Building:GetAttribute("RTS_SpellGlobalReadyAt119")or 0)>now()then return false,"Shared spell cooldown"end
 return R.target(d,a.Building:GetPivot().Position,pos,self.O.OnMap,self.O.See,self.O.Ground)
end
function V:updateAim()
 local a=self.Aiming;if not a then return end
 if not a.Building.Parent or not self.O.Playing()or not self.O.IsAiming()then self:cancel();return end
 local state,id=R.state(a.Building,now());if state~="Ready"or id~=a.Id then if not self.Pending then self:cancel()end;return end
 if not self.O.Mobile or not self.TouchPlaced then local _,p=self.O.Pointer();self.Point=p end
 local ok,reason,at=self:validate(self.Point);self.Valid=ok;self.At=at;local d=self.O.C.Spells[a.Id];local meta=R.Meta[a.Id]
 if R.finite(self.Point)then self:draw(self.Area,at or self.Point,d.Radius,ok and meta.Color or Color3.fromRGB(231,111,103))end
 local origin=a.Building:GetPivot().Position
 if not self.RangeOrigin or(self.RangeOrigin-origin).Magnitude>.2 then local ground=self.O.Ground(origin)or origin;self:draw(self.Range,ground,d.Range,Color3.fromRGB(147,179,204),true);self.RangeOrigin=origin end
 self.AimLabel.Text=d.Name.." · "..meta.Targets.."\n"..(self.Pending and"Confirming with server…"or(self.Notice or reason)).." · area "..d.Radius.." / cast range "..d.Range
 self.AimLabel.TextColor3=ok and UI.C.Text or Color3.fromRGB(239,151,139)
 self.Confirm.Text=self.Pending and"Confirming…"or(self.O.Mobile and not self.TouchPlaced and"Tap ground first"or"Cast here")
 self.Confirm.Active=ok and not self.Pending and(not self.O.Mobile or self.TouchPlaced)
 self.CancelAim.Text=self.Pending and"Close"or"Cancel"
 local width=math.max(280,math.min(460,self.O.Gui.AbsoluteSize.X-20));self.TargetPanel.Size=UDim2.fromOffset(width,112)
end
function V:worldTap(pos)
 if not self.Aiming then return false end
 self.Point=pos;self.TouchPlaced=true;self.Notice=nil
 if self.O.Mobile then self:updateAim()else self:confirm()end
 return true
end
function V:confirm()
 if not self.Aiming or self.Pending then return end
 local ok,reason,at=self:validate(self.Point)
 if not ok then self.Notice=reason;self:updateAim();return end
 self:request("CastSpell",self.Aiming.Building,at);self:updateAim()
end
function V:input(input)
 if not self.Aiming and not self.Shade.Visible then if input.UserInputType==Enum.UserInputType.MouseButton2 then self.CancelledRight119=false end;return false end
 if input.KeyCode==Enum.KeyCode.Escape or input.UserInputType==Enum.UserInputType.MouseButton2 then
  if self.Aiming and input.UserInputType==Enum.UserInputType.MouseButton2 then self.CancelledRight119=true end
  if self.Aiming then self:cancel("Spell kept ready")else self.Shade.Visible=false end;return true
 end
 return false
end
function V:tick()
 local playing=self.O.Playing();local list=self:makers();local ready,preparing=0,0
 for _,b in ipairs(list)do local s=R.state(b,now());if s=="Ready"then ready+=1 elseif s=="Preparing"then preparing+=1 end end
 self.Launch.Visible=playing and #list>0 and not self.Aiming
 self.Launch.Text="Spells"..(ready>0 and(" · "..ready.." ready")or preparing>0 and" · preparing"or"")
 if not playing then self.Shade.Visible=false;if self.Aiming then self:cancel()end end
 if self.Pending and now()-self.Pending.At>4 then self.Pending=nil;self.Notice="No confirmation yet. Your Maker's state is shown; try again if still ready."end
 if self.Shade.Visible then self:refresh()end;if self.Aiming then self:updateAim()end
 self.ReadyDock120:refresh(list,playing)
end
return V