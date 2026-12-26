-- Pass 237: the Blacksmith screen. Left: your six gear slots and what your army is becoming. Right: the damage types (or armour)
-- you can give the chosen slot. Same interface as RTSResearchTree (Root, openBuilding, update), so RTSDevelopmentView can show either.
local View={};View.__index=View
local UI=require(script.Parent.IronvaleUI)
local Forge=require(script.Parent.RTSForge36)
local Models=require(script.Parent.RTSForgeModels36)
local Ember=Color3.fromRGB(255,150,58)
local Green=Color3.fromRGB(150,214,112)
local Wood=Color3.fromRGB(74,56,38)
local roman={"I","II","III"}
local function card(parent,name,props)
 local x=UI.make("Frame",parent,{Name=name,BackgroundColor3=UI.C.Raised,BorderSizePixel=0});UI.panel(x,true)
 for k,v in props or{}do x[k]=v end;return x
end
local function text(parent,name,value,size,props)props.ZIndex=props.ZIndex or 657;return UI.text(parent,name,value,size,props)end
local function clear(x)for _,o in x:GetChildren()do if o:IsA("GuiObject")then o:Destroy()end end end
function View.new(parent,o)
 local self=setmetatable({O=o,Slot="Blades"},View)
 local root=UI.make("Frame",parent,{Name="Forge36",Position=UDim2.fromOffset(16,60),Size=UDim2.new(1,-32,1,-74),BackgroundTransparency=1,Visible=false,ZIndex=652});self.Root=root
 -- The anvil: what is being made now.
 local job=card(root,"Anvil",{BackgroundColor3=Color3.fromRGB(38,26,20)});self.Job=job
 Models.picture(job,"anvil",{Position=UDim2.fromOffset(8,0),Size=UDim2.new(0,92,1,0)})
 self.Hammer=Models.picture(job,"hammer",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(0,74,.36,0),Size=UDim2.fromOffset(50,50)})
 self.JobText=text(job,"JobText","",19,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.new(0,112,.5,-26),Size=UDim2.new(1,-240,0,26),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 self.JobNote=text(job,"JobNote","",14,{TextColor3=UI.C.Muted,Position=UDim2.new(0,112,.5,2),Size=UDim2.new(1,-240,0,20),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 self.Track=UI.make("Frame",job,{Name="Track",Position=UDim2.new(0,112,.5,6),Size=UDim2.new(1,-250,0,12),BackgroundColor3=UI.C.Ink,BorderSizePixel=0,ZIndex=654});UI.make("UICorner",self.Track,{CornerRadius=UDim.new(0,4)})
 self.Fill=UI.make("Frame",self.Track,{Name="Heat",Size=UDim2.fromScale(0,1),BackgroundColor3=Ember,BorderSizePixel=0,ZIndex=655});UI.make("UICorner",self.Fill,{CornerRadius=UDim.new(0,4)})
 self.Cancel=UI.make("TextButton",job,{Name="CancelForging",Text="Cancel",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(104,44),TextSize=15,ZIndex=654});UI.button(self.Cancel)
 self.Cancel.Activated:Connect(function()if self.Building and o.Cancel then o.Cancel(self.Building)end end)
 local function scroll(name)return UI.make("ScrollingFrame",root,{Name=name,BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=UI.C.Accent,CanvasSize=UDim2.new(),ZIndex=653})end
 self.Left,self.Right=scroll("Slots"),scroll("Choices")
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self.Key=nil end)
 return self
end
function View:openBuilding(building)if self.Building~=building then self.Building=building;self.Key=nil end end
function View:buy(parent,id,label,props)
 local cost=self.O.C.Upgrades[id].GoldCost;local b=UI.make("TextButton",parent,{Name="Forge_"..id,Text="",TextSize=15,ZIndex=658})
 local ok=self.O.Gold()>=cost and not self.Busy
 UI.button(b,ok);for k,v in props do b[k]=v end
 UI.enabled(b,ok,self.Busy==id and"Forging..."or label.." · "..cost.." gold")
 b.Activated:Connect(function()if b.Active then self.O.Upgrade:FireServer(id,self.Building)end end)
 return b
end
-- One gear slot: the weapon in the colour of its damage type.
function View:slotCard(slot,y,w,h)
 local has=self.O.HasResearch;local s=Forge.Slots[slot];local choice,level=Forge.choice(slot,has),Forge.level(slot,has)
 local d=choice and Forge.Choices[choice];local on=self.Slot==slot
 local b=UI.make("TextButton",self.Left,{Name=slot,Text="",Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=on and Color3.fromRGB(62,46,30)or UI.C.Raised,BorderSizePixel=0,AutoButtonColor=true,ZIndex=654});UI.panel(b,true)
 if on then local line=UI.make("Frame",b,{Name="Chosen",Size=UDim2.new(0,4,1,-8),Position=UDim2.fromOffset(0,4),BackgroundColor3=UI.C.Gold,BorderSizePixel=0,ZIndex=657});UI.make("UICorner",line,{CornerRadius=UDim.new(0,2)})end
 local model=s.Model..(slot=="Towers"and(level>1 and 3 or 2)or math.max(1,level))
 local pic=math.min(h-8,84)
 Models.picture(b,model,{Position=UDim2.fromOffset(8,(h-pic)/2),Size=UDim2.fromOffset(pic,pic),ZIndex=656,Element=not s.Armour and choice or nil})
 local x=pic+16;local big=h>=64
 text(b,"SlotName",s.Name,big and 19 or 15,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.new(0,x,.5,big and-26 or-19),Size=UDim2.new(1,-x-6,0,big and 24 or 19),TextWrapped=false})
 text(b,"Now",d and d.Name.." "..roman[level]or"Not chosen yet",big and 15 or 13,{Font=UI.Strong,TextColor3=d and d.Color or UI.C.Muted,Position=UDim2.new(0,x,.5,big and 0 or 1),Size=UDim2.new(1,-x-6,0,20),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 b.Activated:Connect(function()self.Slot=slot;self.Key=nil;self.Right.CanvasPosition=Vector2.zero;self:update()end)
end
function View:drawLeft(w,h)
 clear(self.Left)
 local box=h>=420 and 104 or 0;local gap=6
 local row=math.max(48,math.floor((h-box-gap*(#Forge.Order-(box>0 and 0 or 1)))/#Forge.Order))
 for i,slot in Forge.Order do self:slotCard(slot,(i-1)*(row+gap),w-6,row)end
 local y=#Forge.Order*(row+gap)
 local army,most,best=Forge.army(self.O.HasResearch)
 local x=card(self.Left,"Army",{Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(w-6,98),BackgroundColor3=Color3.fromRGB(38,26,20),ZIndex=654})
 local d=(army or best)and Forge.Choices[army or best]
 text(x,"ArmyName",army and"Army of "..d.Name or most>0 and"Mixed army"or"Your army",18,{Font=UI.Heading,TextColor3=army and d.Color or UI.C.Bright,Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-20,0,24)})
 local percent=math.floor((Forge.ArmyPower-1)*100+.5)
 text(x,"ArmyText",army and d.Name.." is "..percent.."% stronger, because "..most.." weapon groups use it."
  or"Give "..Forge.ArmySize.." weapon groups the same damage type to make it "..percent.."% stronger."..(most>0 and" "..d.Name..": "..most.." of "..Forge.ArmySize.."."or""),
  13,{Position=UDim2.fromOffset(12,32),Size=UDim2.new(1,-20,1,-38),TextYAlignment=Enum.TextYAlignment.Top})
 self.Left.CanvasSize=UDim2.fromOffset(0,y+98)
end
function View:choiceCard(choice,pos,size)
 local slot,has=self.Slot,self.O.HasResearch;local d=Forge.Choices[choice];local current=Forge.choice(slot,has);local mine=current==choice
 local level=math.max(1,Forge.level(slot,has))
 local x=card(self.Right,choice,{Position=pos,Size=size,BackgroundColor3=mine and Color3.fromRGB(58,44,30)or UI.C.Raised,ZIndex=654})
 if mine then UI.make("UIStroke",x,{Color=d.Color,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})end
 local k=math.clamp(math.min(size.X.Offset/310,size.Y.Offset/270),1,1.3)
 local function px(v)return math.floor(v*k+.5)end
 local words=px(24)+px(54)+px(34)+58 -- name, what it does, best against, button
 local stage=UI.make("Frame",x,{Name="Stage",Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,1,-words-12),BackgroundColor3=Wood,BackgroundTransparency=.35,BorderSizePixel=0,ZIndex=655});UI.make("UICorner",stage,{CornerRadius=UDim.new(0,6)})
 Models.picture(stage,d.Model,{Position=UDim2.fromOffset(0,2),Size=UDim2.new(1,0,1,-4),ZIndex=656})
 local y=-words
 text(x,"ChoiceName",d.Name,px(19),{Font=UI.Heading,TextColor3=d.Color,Position=UDim2.new(0,12,1,y),Size=UDim2.new(1,-24,0,px(24))});y+=px(24)
 text(x,"Does",Forge.text(slot,choice,Forge.power(slot,has,choice),level),px(14),{Position=UDim2.new(0,12,1,y),Size=UDim2.new(1,-24,0,px(54)),TextYAlignment=Enum.TextYAlignment.Top});y+=px(54)
 text(x,"Good","Good against: "..d.Good,px(13),{TextColor3=Green,Position=UDim2.new(0,12,1,y),Size=UDim2.new(1,-24,0,px(34)),TextYAlignment=Enum.TextYAlignment.Top})
 if d.Health then x.Good.Text="Good for: "..d.Good;if choice=="Ward"or choice=="Spikes"then x.Good.Text="Good against: "..d.Good end end
 if mine then text(x,"InUse","In use",16,{Font=UI.Strong,TextColor3=d.Color,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.new(0,8,1,-52),Size=UDim2.new(1,-16,0,44)})
 else self:buy(x,Forge.id(slot,choice),current and"Change"or"Choose",{Position=UDim2.new(0,8,1,-52),Size=UDim2.new(1,-16,0,44)})end
end
function View:drawRight(w,h)
 clear(self.Right)
 local slot,has=self.Slot,self.O.HasResearch;local s=Forge.Slots[slot];local level=Forge.level(slot,has)
 local compact=h<420;local button=compact and 180 or 270;local room=level>0 and-button-30 or-28
 local head=card(self.Right,"Head",{Size=UDim2.fromOffset(w-8,compact and 60 or 72),ZIndex=654})
 text(head,"Question",s.Armour and"How do your troops protect themselves?"or"What should your "..s.Name.." do to the enemy?",compact and 17 or 22,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.fromOffset(14,compact and 6 or 10),Size=UDim2.new(1,room,0,28),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 text(head,"Who",level==0 and s.Who..". Pick one. You can change it later."or level<3 and"Make it stronger: "..Forge.levelText(slot,level+1)..". This stays when you change."or"Full strength: "..Forge.levelText(slot,3)..".",14,{TextColor3=UI.C.Muted,Position=UDim2.fromOffset(14,compact and 32 or 40),Size=UDim2.new(1,room,0,22),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 if level>0 and level<3 then self:buy(head,Forge.id(slot,level+1),compact and"Level "..roman[level+1]or"Strengthen to "..roman[level+1],{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(button,46)})end
 local top=(compact and 60 or 72)+8;local list=Forge.choices(slot);local gap=8
 local columns=w>=700 and(#list==4 and 2 or 3)or w>=430 and 2 or 1
 if compact and w>=560 then columns=3 end
 local rows=math.ceil(#list/columns)
 local cw=math.floor((w-8-(columns-1)*gap)/columns);local ch=math.max(compact and 215 or 250,math.floor((h-top-(rows-1)*gap)/rows))
 for i,choice in list do self:choiceCard(choice,UDim2.fromOffset((i-1)%columns*(cw+gap),top+math.floor((i-1)/columns)*(ch+gap)),UDim2.fromOffset(cw,ch))end
 self.Right.CanvasSize=UDim2.fromOffset(0,top+rows*(ch+gap)-gap)
end
function View:update()
 local b=self.Building;if not b or not self.Root.Visible then return end
 local C,has=self.O.C,self.O.HasResearch;local id=b:GetAttribute("RTS_Researching");local under=b:GetAttribute("RTS_UnderConstruction")==true
 self.Busy=under and"Building"or id
 local r=id and C.Upgrades[id];local progress=b:GetAttribute("RTS_ResearchProgress")or 0
 self.JobText.Text=r and"Forging "..r.DisplayName or under and"The Blacksmith is still being built"or"How will your army fight?"
 self.JobNote.Text="Your choice works for every troop you have and every troop you train."
 self.JobNote.Visible=r==nil;self.Track.Visible=r~=nil;self.Cancel.Visible=r~=nil
 self.Fill.Size=UDim2.fromScale(progress,1)
 -- The hammer strikes while something is being made.
 if r and not self.Striking and not UI.reducedMotion()then
  self.Striking=true
  task.spawn(function()
   while self.Root.Parent and self.Root.Visible and self.Building and self.Building:GetAttribute("RTS_Researching")do
    local t=os.clock()*2.4%1
    self.Hammer.Rotation=t<.65 and -58*math.sin(t/.65*math.pi/2)or -58*(1-(t-.65)/.35)+14*(t-.65)/.35
    self.Fill.BackgroundColor3=Ember:Lerp(Color3.fromRGB(255,226,140),t>.92 and .8 or 0)
    task.wait()
   end
   self.Hammer.Rotation=-24;self.Striking=false
  end)
 elseif not r then self.Hammer.Rotation=-24 end
 -- Redraw only when a choice, a price you can pay or the size changed.
 local gold=self.O.Gold();local key={self.Slot,tostring(self.Busy),tostring(gold>=Forge.ChoiceCost),tostring(gold>=Forge.LevelCosts[2]),tostring(gold>=Forge.LevelCosts[3])}
 for _,slot in Forge.Order do key[#key+1]=tostring(Forge.choice(slot,has))..Forge.level(slot,has)end
 local size=self.Root.AbsoluteSize;local value=table.concat(key,"|")
 if self.Key==value or size.X<50 then return end
 self.Key=value
 local small=size.Y<420;local job=small and 54 or 72 -- a phone shows the anvil only while it works
 self.Job.Visible=not small or self.Busy~=nil;local top=self.Job.Visible and job+8 or 0
 self.Job.Size=UDim2.new(1,0,0,job)
 local w=math.floor(math.clamp(size.X*.24,168,310));local h=size.Y-top
 self.Left.Position=UDim2.fromOffset(0,top);self.Left.Size=UDim2.fromOffset(w,h)
 self.Right.Position=UDim2.fromOffset(w+8,top);self.Right.Size=UDim2.new(1,-w-8,0,h)
 self:drawLeft(w,h);self:drawRight(size.X-w-8,h)
end
return View
