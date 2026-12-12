-- One renderer for attack, vision and support. All lengths are horizontal studs.
local Rules=require(script.Parent.RTSRangeRules)
local Projection=require(script.Parent.RTSRangeProjection109)
local UI=require(script.Parent.IronvaleUI)
local View={};View.__index=View
local colors={Attack=Color3.fromRGB(239,190,92),Vision=Color3.fromRGB(92,200,217),Support=Color3.fromRGB(229,194,98),Repair=Color3.fromRGB(126,207,158),Minimum=Color3.fromRGB(216,108,97)}
local function make(c,p,t)local x=Instance.new(c);for k,v in t do x[k]=v end;x.Parent=p;return x end
local function number(n)return string.format("%g",math.round(n*10)/10)end
function View.new(o)
 local self=setmetatable({O=o,Visible={Attack=true,Vision=true,Support=true,Repair=true},Rings={}},View)
 self.Bar=make("Frame",o.Gui,{Name="SelectionRangeControls",AnchorPoint=Vector2.new(1,0),Size=UDim2.fromOffset(284,44),BackgroundTransparency=1,Visible=false,ZIndex=24})
 self.Buttons={}
 for _,key in {"Attack","Vision","Support","Repair"}do
  local button=make("TextButton",self.Bar,{Name=key,BackgroundColor3=UI.C.Panel,BorderSizePixel=0,TextColor3=colors[key],TextSize=12,Font=Enum.Font.BuilderSansBold,ZIndex=25,Visible=false})
  UI.button(button);self.Buttons[key]=button
  button.Activated:Connect(function()self.Visible[key]=not self.Visible[key];self.Signature=nil end)
  if o.Tooltip then o.Tooltip(button,key=="Attack"and"Maximum firing distance. Terrain and structures can block shots. Released projectiles may still hit a target that moves outside it."or key=="Vision"and"This object's vision contribution. Terrain can block sight; allies and friendly territory can reveal more."or"Effective reach, measured horizontally across the battlefield.")end
 end
 return self
end
function View:clear()
 for key,ring in self.Rings do ring.Root:Destroy();self.Rings[key]=nil end
 self.Signature=nil;self.Center=nil
end
function View:draw(key,object,radius,minimum)
 local root=make("Folder",workspace,{Name="Selected"..key.."Radius"})
 local ring={Root=root,Parts={},Width=key=="Attack"and .23 or .14,Transparency=key=="Vision"and .40 or .18,Radius=radius,Dashed=key~="Attack"}
 root:SetAttribute("Radius",radius);root:SetAttribute("RangeKind",key);self.Rings[key]=ring
 for i=1,Projection.count(radius)do ring.Parts[i]=make("Part",root,{Name=key,Color=colors[key]or colors.Attack,Material=Enum.Material.Neon,Transparency=ring.Transparency,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})end
 Projection.project(self.O.Map(),Rules.position(object),radius,ring,ring.Dashed)
 return ring
end
function View:update(object,active,context)
 local valid=active and object and object.Parent and object:GetAttribute("RTS_Garrisoned")~=true and(object:GetAttribute("RTS_Health")or 1)>0
 if not valid then self:clear();self.Bar.Visible=false;return false end
 local attack=Rules.attack(self.O.C,object,self.O.HasResearch)
 local vision=Rules.vision(self.O.C,object)
 local extra=Rules.support(self.O.C,object,context)
 local definitions={};if attack>0 then definitions[#definitions+1]={Key="Attack",Radius=attack,Label="Attack"}end
 if vision>0 then definitions[#definitions+1]={Key="Vision",Radius=vision,Label="Vision"}end
 for _,row in extra do definitions[#definitions+1]=row end
 if #definitions==0 then self:clear();self.Bar.Visible=false;return false end
 -- phones: rings on the ground only; the chip row covered the selection
 self.Bar.Visible=not(require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch() and self.O.Gui.AbsoluteSize.Y<440)
 local size=self.O.Gui.AbsoluteSize;local width=math.min(#definitions*126,size.X-24)
 self.Bar.Size=UDim2.fromOffset(width,44);self.Bar.Position=UDim2.new(1,-12,0,size.X<600 and 158 or 108)
 for _,button in self.Buttons do button.Visible=false end
 local wanted={};local signature={tostring(object),tostring(self.O.Map())}
 local d,unit=Rules.definition(self.O.C,object);local min=unit and attack>0 and d.MinAttackRange or 0
 for i,row in definitions do
  local key=row.Key;local button=self.Buttons[key];button.Visible=true;button.Size=UDim2.new(1/#definitions,-4,1,0);button.Position=UDim2.new((i-1)/#definitions,0,0,0)
  local label=row.Label.." "..number(row.Radius)
  if key=="Attack"and min>0 then label="Attack "..number(min).."–"..number(row.Radius)end
  local activeRing=self.Visible[key]
  button.Text=(activeRing and (key=="Attack"and"━  "or"┄  ")or"○  ")..label
  button.TextColor3=activeRing and colors[key] or UI.C.Muted
  button.BackgroundTransparency=activeRing and .03 or .3
  if self.Visible[key]then wanted[key]=row.Radius end
  signature[#signature+1]=key..row.Radius..tostring(self.Visible[key])
 end
 if min>0 and self.Visible.Attack then wanted.Minimum=min;signature[#signature+1]="min"..min end
 local sig=table.concat(signature,"|");local center=Rules.position(object)
 local changed=sig~=self.Signature
 if changed then
  for key,ring in self.Rings do if not wanted[key]or wanted[key]~=ring.Radius then ring.Root:Destroy();self.Rings[key]=nil end end
  for key,radius in wanted do if not self.Rings[key]then self:draw(key,object,radius)end end
  self.Signature=sig
 end
 local delta=self.Center and center-self.Center or Vector3.zero
 if not changed and delta.Magnitude>.001 then
  for _,ring in self.Rings do for _,p in ring.Parts do p.CFrame+=Vector3.new(delta.X,0,delta.Z)end end
 end
 self.Center=center
 if changed or os.clock()-(self.ProjectedAt or 0)>.2 or math.abs(delta.Y)>.3 then
  for _,ring in self.Rings do Projection.project(self.O.Map(),center,ring.Radius,ring,ring.Dashed)end
  self.ProjectedAt=os.clock()
 end
 return attack>0
end
return View
