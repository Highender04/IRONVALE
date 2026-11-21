-- Bounded client-only spell geometry. No damage, targeting or hidden-enemy queries.
local P={};local R=require(script.Parent.RTSSpellRules119)
local function part(root,name,size,color,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color;p.Shape=shape or Enum.PartType.Block
 p.Material=Enum.Material.Neon;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Parent=root;return p
end
local function rod(p,a,b,w)
 p.Size=Vector3.new(w,w,math.max(.03,(b-a).Magnitude));p.CFrame=CFrame.lookAt((a+b)/2,b)
end
function P.mount(root,data)
 local m=R.Meta[data.Spell119];if not m then return end
 local count=game.Players.LocalPlayer:GetAttribute("RTS_Quality")=="Low"and 16 or 28
 local v={Root=root,Id=data.Spell119,Phase=data.Phase119,Start=data.Start119,End=data.End119,Radius=data.Radius119,At=data.CF.Position,Ring={},Marks={},Color=m.Color}
 for i=1,count do v.Ring[i]=part(root,"SpellCircumference",Vector3.one,m.Color)end
 if v.Id=="Lightning"then for i=1,7 do v.Marks[i]=part(root,"StormArc",Vector3.one,m.Color)end
 elseif v.Id=="Meteor"then
  v.Stone=part(root,"Meteor",Vector3.new(2.4,2.4,2.4),Color3.fromRGB(102,75,64),Enum.PartType.Ball);v.Stone.Material=Enum.Material.Slate
  v.Glow=part(root,"MeteorTail",Vector3.new(.8,.8,4),m.Color)
  for i=1,6 do v.Marks[i]=part(root,"Falling Ember",Vector3.one*.24,m.Color,Enum.PartType.Ball)end
 elseif v.Id=="FrostNova"then for i=1,8 do v.Marks[i]=part(root,"IceShard",Vector3.new(.24,1.8,.24),m.Color)end
 elseif v.Id=="Mending"or v.Id=="HealingAura"then for i=1,3 do v.Marks[#v.Marks+1]=part(root,"HealingCross",Vector3.one,m.Color);v.Marks[#v.Marks+1]=part(root,"HealingCross",Vector3.one,m.Color)end
 elseif v.Id=="Rally"then v.Pole=part(root,"RallyPole",Vector3.new(.12,4,.12),m.Color);v.Flag=part(root,"RallyStandard",Vector3.new(1.5,1.1,.10),m.Color)
 elseif v.Id=="BattleCry"then for i=1,4 do v.Marks[i]=part(root,"HornWave",Vector3.one,m.Color)end
 else for i=1,7 do v.Marks[i]=part(root,"CinderEmber",Vector3.new(.25,.25,.25),m.Color,Enum.PartType.Ball)end end
 local tag=Instance.new("BillboardGui");tag.Name="SpellCallout";tag.Adornee=root;tag.Size=UDim2.fromOffset(160,24);tag.StudsOffsetWorldSpace=Vector3.new(0,2.2,0);tag.AlwaysOnTop=false;tag.MaxDistance=180;tag.Parent=root
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(19,27,31);label.BackgroundTransparency=.18;label.BorderSizePixel=0;label.TextColor3=m.Color;label.Font=Enum.Font.BuilderSansBold;label.TextSize=11;label.Parent=tag
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=label;v.Label=label;v.Tag=tag
 return v
end
function P.render(v,t)
 if not v or not v.Root.Parent then return end
 if t>=v.End then for _,p in ipairs(v.Root:GetChildren())do if p:IsA("BasePart")then p.Transparency=1 end end;v.Tag.Enabled=false;return end
 local duration=math.max(.1,v.End-v.Start);local a=math.clamp((t-v.Start)/duration,0,1);local left=math.max(0,v.End-t)
 local warning=v.Phase=="Warning";local zone=v.Phase=="Zone";local radius=v.Radius
 local expansion=(warning or zone)and 1 or(.35+.65*a)
 if warning then expansion=1 end
 local pulse=.08*math.sin((t-v.Start)*7);local at=v.At+Vector3.new(0,.20,0)
 local color=v.Color
 for i,p in ipairs(v.Ring)do
  local x,y=(i-1)/#v.Ring*math.pi*2,i/#v.Ring*math.pi*2
  local rad=radius*expansion
  rod(p,at+Vector3.new(math.cos(x)*rad,0,math.sin(x)*rad),at+Vector3.new(math.cos(y)*rad,0,math.sin(y)*rad),warning and .18 or .12)
  p.Transparency=warning and(i/#v.Ring<=a and .05 or .62)or(zone and .28+pulse or .18+.8*a)
 end
 v.Label.Text=(v.Id=="HealingAura"and"HEALING GROUND"or v.Id=="FrostNova"and"FROST NOVA"or string.upper(v.Id))..(warning and string.format(" · %.1fs",left)or zone and(" · "..math.ceil(left).."s")or"")
 v.Tag.Enabled=warning or zone or a<.65
 if v.Id=="Lightning"then
  for i,p in ipairs(v.Marks)do local y=14-(i-1)*2;local dx=i%2==0 and .9 or -.9
   local dz=i%3==0 and .62 or -.32
   rod(p,at+Vector3.new(dx,y,dz),at+Vector3.new(-dx,y-2,-dz),.21);p.Transparency=warning and 1 or math.clamp(a+.05,0,1)
  end
 elseif v.Id=="Meteor"then
  local fall=warning and math.clamp((t-(v.End-.65))/.65,0,1)or 1
  local pos=at+Vector3.new(-12*(1-fall),1.4+32*(1-fall),0)
  v.Stone.CFrame=CFrame.new(pos)*CFrame.Angles(t*2,t,0)
  rod(v.Glow,pos,pos+Vector3.new(-2.1,5,0),.7)
  local alpha=warning and(fall>0 and 0 or 1)or a;v.Stone.Transparency=alpha
  v.Glow.Transparency=warning and math.max(.16,alpha)or 1
  for i,p in ipairs(v.Marks)do
   local theta=i/#v.Marks*math.pi*2
   local spread=radius*(.14+.48*a)
   p.CFrame=CFrame.new(at+Vector3.new(math.cos(theta)*spread,.3+2.5*math.sin(a*math.pi),math.sin(theta)*spread))
   p.Transparency=warning and 1 or math.clamp(a+.12,0,1)
  end
 elseif v.Id=="FrostNova"then
  for i,p in ipairs(v.Marks)do local angle=i/#v.Marks*math.pi*2;p.CFrame=CFrame.new(at+Vector3.new(math.cos(angle)*radius*(.2+.7*a),.6,math.sin(angle)*radius*(.2+.7*a)))*CFrame.Angles(.36+math.sin(angle)*.22,angle,.47);p.Size=Vector3.new(.28,1.25+math.sin(a*math.pi)*(i%2==0 and 2.7 or 1.5),.3);p.Transparency=warning and .68 or a end
 elseif v.Id=="Mending"or v.Id=="HealingAura"then
  for i=1,3 do local phase=((t-v.Start)*.5+i/3)%1;local angle=i/3*math.pi*2
   local pos=at+Vector3.new(math.cos(angle)*radius*.45,.5+phase*2,math.sin(angle)*radius*.45)
   local x,y=v.Marks[i*2-1],v.Marks[i*2];x.Size=Vector3.new(.15,.9,.15);y.Size=Vector3.new(.7,.15,.15);x.CFrame=CFrame.new(pos);y.CFrame=CFrame.new(pos);x.Transparency=phase*.7;y.Transparency=x.Transparency
  end
 elseif v.Id=="Rally"then v.Pole.CFrame=CFrame.new(at+Vector3.new(0,2,0));v.Flag.CFrame=CFrame.new(at+Vector3.new(.72,3.2,0))*CFrame.Angles(0,math.sin(t*4)*.15,0);v.Pole.Transparency=a;v.Flag.Transparency=a
 elseif v.Id=="BattleCry"then for i,p in ipairs(v.Marks)do local y=.5+i*.4;local width=1+i*.6+a*4;rod(p,at+Vector3.new(-width,y,0),at+Vector3.new(width,y,0),.12);p.Transparency=a end
 else for i,p in ipairs(v.Marks)do local angle=i/#v.Marks*math.pi*2;p.CFrame=CFrame.new(at+Vector3.new(math.cos(angle)*radius*a,warning and .1 or 1+math.sin(a*math.pi)*2,math.sin(angle)*radius*a));p.Transparency=warning and .65 or a end end
end
return P