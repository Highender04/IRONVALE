-- Pass 236: the Blacksmith screen. Six gear cards with Blender-made models, one button each, and the anvil on top.
-- Same interface as RTSResearchTree (Root, openBuilding, update), so RTSDevelopmentView can show either.
local View={};View.__index=View
local UI=require(script.Parent.IronvaleUI)
local Forge=require(script.Parent.RTSForge36)
local Models=require(script.Parent.RTSForgeModels36)
local Ember=Color3.fromRGB(255,150,58)
local function light(r,g,b)return Color3.fromRGB(r,g,b)end
local function card(parent,name,props)
 local x=UI.make("Frame",parent,{Name=name,BackgroundColor3=UI.C.Raised,BorderSizePixel=0});UI.panel(x,true)
 for k,v in props or{}do x[k]=v end;return x
end
function View.new(parent,o)
 local self=setmetatable({O=o,Cards={}},View)
 local root=UI.make("Frame",parent,{Name="Forge36",Position=UDim2.fromOffset(16,60),Size=UDim2.new(1,-32,1,-74),BackgroundTransparency=1,Visible=false,ZIndex=652});self.Root=root
 -- The anvil: what is being made now.
 local job=card(root,"Anvil",{Size=UDim2.new(1,0,0,72),BackgroundColor3=light(38,26,20)});self.Job=job
 Models.picture(job,"anvil",{Position=UDim2.fromOffset(8,0),Size=UDim2.fromOffset(92,72)})
 self.Hammer=Models.picture(job,"hammer",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(74,26),Size=UDim2.fromOffset(52,52)})
 self.JobText=UI.text(job,"JobText","",19,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.fromOffset(112,8),Size=UDim2.new(1,-240,0,28),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=654})
 self.JobNote=UI.text(job,"JobNote","",14,{TextColor3=UI.C.Muted,Position=UDim2.fromOffset(112,38),Size=UDim2.new(1,-240,0,24),ZIndex=654})
 self.Track=UI.make("Frame",job,{Name="Track",Position=UDim2.fromOffset(112,44),Size=UDim2.new(1,-250,0,12),BackgroundColor3=UI.C.Ink,BorderSizePixel=0,ZIndex=654});UI.make("UICorner",self.Track,{CornerRadius=UDim.new(0,4)})
 self.Fill=UI.make("Frame",self.Track,{Name="Heat",Size=UDim2.fromScale(0,1),BackgroundColor3=Ember,BorderSizePixel=0,ZIndex=655});UI.make("UICorner",self.Fill,{CornerRadius=UDim.new(0,4)})
 self.Cancel=UI.make("TextButton",job,{Name="CancelForging",Text="Cancel",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.fromOffset(104,44),TextSize=15,ZIndex=654});UI.button(self.Cancel)
 self.Cancel.Activated:Connect(function()if self.Building and o.Cancel then o.Cancel(self.Building)end end)
 local list=UI.make("ScrollingFrame",root,{Name="Gear",Position=UDim2.fromOffset(0,82),Size=UDim2.new(1,0,1,-82),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=UI.C.Accent,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=653})
 self.Grid=UI.make("UIGridLayout",list,{CellPadding=UDim2.fromOffset(10,10),SortOrder=Enum.SortOrder.LayoutOrder})
 for i,track in Forge.Order do self.Cards[track]={Frame=card(list,track,{LayoutOrder=i,ClipsDescendants=true})}end
 local function fit()
  local w,h=list.AbsoluteSize.X-6,list.AbsoluteSize.Y
  local columns=w>=690 and 3 or w>=440 and 2 or 1
  local cell=Vector2.new(math.floor((w-(columns-1)*10)/columns),columns==3 and math.max(260,math.floor((h-12)/2))or 260)
  self.Grid.CellSize=UDim2.fromOffset(cell.X,cell.Y)
  self.K=math.clamp(math.min(cell.X/340,cell.Y/235),1,1.35) -- bigger cards, bigger text
  for _,c in self.Cards do c.Key=nil end
 end
 list:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
 return self
end
function View:openBuilding(building)self.Building=building end
-- A buy button: price, or the reason it cannot be bought now.
function View:buy(parent,id,text,props)
 local C=self.O.C;local cost=C.Upgrades[id].GoldCost;local b=UI.make("TextButton",parent,{Name="Forge_"..id,Text="",TextSize=16,ZIndex=656})
 for k,v in props do b[k]=v end
 local rich=self.O.Gold()>=cost;local busy=self.Busy
 UI.button(b,rich and not busy);b.TextSize=16
 UI.enabled(b,rich and not busy,busy==id and"Forging..."or text.." · "..cost.." gold")
 b.Activated:Connect(function()if b.Active then self.O.Upgrade:FireServer(id,self.Building)end end)
 return b
end
function View:draw(track)
 local t=Forge.Tracks[track];local frame=self.Cards[track].Frame;local has=self.O.HasResearch
 for _,x in frame:GetChildren()do if x:IsA("GuiObject")then x:Destroy()end end
 local level,mastery=Forge.level(track,has),Forge.mastery(track,has)
 local k=self.K
 local function text(name,value,size,props)props.ZIndex=656;return UI.text(frame,name,value,math.floor(size*k+.5),props)end
 local function stage(on,props)local x=UI.make("Frame",on,{Name="Stage",BackgroundColor3=light(74,56,38),BackgroundTransparency=.35,BorderSizePixel=0,ZIndex=655});UI.make("UICorner",x,{CornerRadius=UDim.new(0,6)});for p,v in props do x[p]=v end end
 -- three notches, then the mastery star
 local notches=UI.make("Frame",frame,{Name="Levels",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,15),Size=UDim2.fromOffset(86,12),BackgroundTransparency=1,ZIndex=655})
 for i=1,4 do
  local on=i<=level or i==4 and mastery~=nil
  local n=UI.make("Frame",notches,{Name="Level"..i,Position=UDim2.fromOffset((i-1)*22,i==4 and 0 or 2),Size=i==4 and UDim2.fromOffset(11,11)or UDim2.fromOffset(18,8),Rotation=i==4 and 45 or 0,BackgroundColor3=on and(i==4 and Ember or UI.C.Gold)or UI.C.Ink,BorderSizePixel=0,ZIndex=655})
  UI.make("UICorner",n,{CornerRadius=UDim.new(0,2)})
 end
 text("Name",t.Name,21,{Font=UI.Heading,TextColor3=UI.C.Bright,Position=UDim2.fromOffset(14,7),Size=UDim2.new(1,-120,0,28)})
 if level==3 and not mastery then
  text("Pick","Fully forged. Now choose one mastery:",14,{TextColor3=UI.C.Gold,Position=UDim2.fromOffset(14,36),Size=UDim2.new(1,-28,0,20)})
  for i,m in t.Masteries do
   local half=card(frame,m.Id,{Position=UDim2.new((i-1)*.5,i==1 and 10 or 4,0,60),Size=UDim2.new(.5,-14,1,-70),BackgroundColor3=UI.C.Panel,ZIndex=655})
   stage(half,{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-122)})
   Models.picture(half,m.Model,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,4),Size=UDim2.new(1,0,1,-118),ZIndex=656})
   UI.text(half,"MasteryName",m.Name,math.floor(15*k),{Font=UI.Strong,TextColor3=UI.C.Bright,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.new(0,6,1,-112),Size=UDim2.new(1,-12,0,20),ZIndex=656})
   UI.text(half,"MasteryText",m.Text,math.floor(12*k),{TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Top,Position=UDim2.new(0,6,1,-91),Size=UDim2.new(1,-12,0,42),ZIndex=656})
   local b=self:buy(half,m.Id,"Choose",{Position=UDim2.new(0,6,1,-46),Size=UDim2.new(1,-12,0,40)})
   b.TextSize=14
  end
  return
 end
 text("Who",t.Who,13,{TextColor3=UI.C.Muted,Position=UDim2.fromOffset(14,34),Size=UDim2.new(1,-28,0,18),TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
 local bottom=mastery and 12 or 62
 stage(frame,{Position=UDim2.fromOffset(12,62),Size=UDim2.new(.44,-16,1,-68-bottom)})
 Models.picture(frame,mastery and mastery.Model or t.Model..(level+1),{Name="Gear",Position=UDim2.fromOffset(12,60),Size=UDim2.new(.44,-16,1,-64-bottom),ZIndex=656})
 local y=66
 local function line(name,value,size,color,height)
  text(name,value,size,{TextColor3=color,Font=UI.Strong,Position=UDim2.new(.44,8,0,y),Size=UDim2.new(.56,-20,0,height*k),TextYAlignment=Enum.TextYAlignment.Top});y+=height*k
 end
 if mastery then
  line("Mastery",mastery.Name,18,Ember,24);line("MasteryText",mastery.Text,13,UI.C.Text,52)
  line("Now",table.concat(Forge.effectLines(track,3),"\n"),14,light(150,214,112),40)
 else
  local lines=Forge.effectLines(track,level+1)
  for i,value in lines do line("Next"..i,value,#lines>1 and 16 or 20,light(150,214,112),#lines>1 and 38 or 50)end
  line("Now",level>0 and"Now "..table.concat(Forge.effectLines(track,level),", ")or"Nothing forged yet",13,UI.C.Muted,34)
  local id=Forge.id(track,level+1)
  self:buy(frame,id,level==0 and"Forge"or"Improve",{Position=UDim2.new(0,12,1,-56),Size=UDim2.new(1,-24,0,44)})
 end
end
function View:update()
 local b=self.Building;if not b or not self.Root.Visible then return end
 local C=self.O.C;local id=b:GetAttribute("RTS_Researching");local under=b:GetAttribute("RTS_UnderConstruction")==true
 self.Busy=under and"Building"or id
 local r=id and C.Upgrades[id];local progress=b:GetAttribute("RTS_ResearchProgress")or 0
 self.JobText.Text=r and"Forging "..r.DisplayName or under and"The Blacksmith is still being built"or"The forge is hot. What shall we make?"
 self.JobNote.Text=r and""or"One job at a time. Upgrades work for every troop you have and every troop you train."
 self.JobNote.Visible=r==nil;self.Track.Visible=r~=nil;self.Cancel.Visible=r~=nil
 self.Fill.Size=UDim2.fromScale(progress,1)
 -- The hammer strikes while something is being made.
 if r and not self.Striking and not UI.reducedMotion()then
  self.Striking=true
  task.spawn(function()
   while self.Root.Parent and self.Root.Visible and self.Building and self.Building:GetAttribute("RTS_Researching")do
    local t=os.clock()*2.4%1
    self.Hammer.Rotation=t<.65 and -58*math.sin(t/.65*math.pi/2)or -58*(1-(t-.65)/.35)+14*(t-.65)/.35
    self.Fill.BackgroundColor3=Ember:Lerp(light(255,226,140),t>.92 and .8 or 0)
    task.wait()
   end
   self.Hammer.Rotation=-24;self.Striking=false
  end)
 elseif not r then self.Hammer.Rotation=-24 end
 local gold=self.O.Gold()
 for _,track in Forge.Order do
  local level,mastery=Forge.level(track,self.O.HasResearch),Forge.mastery(track,self.O.HasResearch)
  local cost=mastery and 0 or level<3 and C.Upgrades[Forge.id(track,level+1)].GoldCost or Forge.MasteryCost
  local key=table.concat({level,mastery and mastery.Id or"",tostring(gold>=cost),tostring(self.Busy)},"|")
  if self.Cards[track].Key~=key then self.Cards[track].Key=key;self:draw(track)end
 end
end
return View
