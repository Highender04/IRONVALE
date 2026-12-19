-- Bounded client-only spell geometry. No damage, targeting or hidden-enemy queries.
-- Pass 226: every spell has its own staged animation (warning build-up, impact, aftermath) built from a fixed set of
-- neon parts plus one-shot particle bursts. Low quality keeps the ring and the main shape, and drops the extras.
local P={};local R=require(script.Parent.RTSSpellRules119)
local TAU=math.pi*2
local Titles={HealingAura="HEALING GROUND",FrostNova="FROST NOVA",Cinder="FIRE RAIN",BattleCry="BATTLE CRY",SiegeBreaker="SIEGEBREAKER"}
local function part(root,name,size,color,shape,material)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color;p.Shape=shape or Enum.PartType.Block
 p.Material=material or Enum.Material.Neon;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Transparency=1;p.Parent=root;return p
end
local function rod(p,a,b,w)
 p.Size=Vector3.new(w,w,math.max(.03,(b-a).Magnitude));p.CFrame=CFrame.lookAt((a+b)/2,b)
end
local function disc(p,at,radius,thick)p.Size=Vector3.new(thick or .08,radius*2,radius*2);p.CFrame=CFrame.new(at)*CFrame.Angles(0,0,math.pi/2)end
local function ring(list,at,radius,w)
 for i,p in ipairs(list)do local x,y=(i-1)/#list*TAU,i/#list*TAU
  rod(p,at+Vector3.new(math.cos(x)*radius,0,math.sin(x)*radius),at+Vector3.new(math.cos(y)*radius,0,math.sin(y)*radius),w)
 end
end
local function fade(list,t)for _,p in ipairs(list)do p.Transparency=t end end
local function many(root,n,name,size,color,shape,material)local t={}for i=1,n do t[i]=part(root,name,size,color,shape,material)end;return t end
local function ease(x)x=math.clamp(x,0,1);return 1-(1-x)^3 end
local function burst(v,texture,color,count,speed,size,life)
 if v.Low then count=math.ceil(count/3)end
 local e=Instance.new("ParticleEmitter");e.Texture=texture;e.Color=ColorSequence.new(color);e.LightEmission=1;e.Rate=0
 e.Speed=NumberRange.new(speed*.5,speed);e.SpreadAngle=Vector2.new(180,180);e.Lifetime=NumberRange.new(life*.6,life)
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size),NumberSequenceKeypoint.new(1,0)})
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,1)});e.Acceleration=Vector3.new(0,-12,0)
 e.Parent=v.Root;e:Emit(count)
end
local SPARK,FIRE,SMOKE="rbxasset://textures/particles/sparkles_main.dds","rbxasset://textures/particles/fire_main.dds","rbxasset://textures/particles/smoke_main.dds"
function P.mount(root,data)
 local m=R.Meta[data.Spell119];if not m then return end
 local low=game.Players.LocalPlayer:GetAttribute("RTS_Quality")=="Low"
 local id=data.Spell119;local c=m.Color
 local v={Root=root,Id=id,Phase=data.Phase119,Start=data.Start119,End=data.End119,Radius=data.Radius119,At=data.CF.Position,Color=c,Low=low,
  Rng=Random.new(math.floor(data.CF.Position.X*7+data.CF.Position.Z*13+(data.Start119 or 0)*10)%100000)}
 v.Ring=many(root,low and 16 or 28,"SpellCircumference",Vector3.one,c)
 v.Fill=part(root,"SpellFill",Vector3.one,c,Enum.PartType.Cylinder,Enum.Material.ForceField)
 v.Light=Instance.new("PointLight");v.Light.Color=c;v.Light.Range=math.min(30,v.Radius*1.5);v.Light.Brightness=0;v.Light.Shadows=false;v.Light.Parent=root
 local r=v.Rng;local rad=v.Radius
 if id=="Lightning"then
  v.Cloud=many(root,low and 3 or 6,"StormCloud",Vector3.one,Color3.fromRGB(58,62,74),Enum.PartType.Ball,Enum.Material.SmoothPlastic)
  v.Bolt=many(root,8,"LightningBolt",Vector3.one,Color3.fromRGB(235,244,255))
  v.Branch=many(root,low and 0 or 4,"LightningBranch",Vector3.one,c)
  v.Scorch=part(root,"Scorch",Vector3.one,Color3.fromRGB(30,30,34),Enum.PartType.Cylinder,Enum.Material.SmoothPlastic)
 elseif id=="Cinder"then
  v.Embers=many(root,6,"GatheringEmber",Vector3.one*.5,c,Enum.PartType.Ball)
  v.Balls={};local n=low and 6 or 12
  for i=1,n do local a,d=r:NextNumber()*TAU,math.sqrt(r:NextNumber())*rad*.9
   v.Balls[i]={Ball=part(root,"Fireball",Vector3.one*1.1,Color3.fromRGB(255,170,70),Enum.PartType.Ball),Tail=part(root,"FireTail",Vector3.one,c),
    Splash=part(root,"FireSplash",Vector3.one,Color3.fromRGB(255,120,40),Enum.PartType.Ball),Land=Vector3.new(math.cos(a)*d,0,math.sin(a)*d),Delay=(i-1)/n*.6,Drift=Vector3.new(-6+r:NextNumber()*3,0,-3+r:NextNumber()*6)}
  end
 elseif id=="Meteor"then
  v.Stone=part(root,"Meteor",Vector3.one*3.4,Color3.fromRGB(92,66,56),Enum.PartType.Ball,Enum.Material.Slate)
  v.Shell=part(root,"MeteorShell",Vector3.one*4.2,c,Enum.PartType.Ball,Enum.Material.ForceField)
  v.Tail=many(root,3,"MeteorTail",Vector3.one,c)
  v.Shadow=part(root,"MeteorShadow",Vector3.one,Color3.new(0,0,0),Enum.PartType.Cylinder,Enum.Material.SmoothPlastic)
  v.Wave=many(root,low and 12 or 20,"Shockwave",Vector3.one,Color3.fromRGB(255,200,150))
  v.Blast=part(root,"Blast",Vector3.one,Color3.fromRGB(255,150,60),Enum.PartType.Ball)
  v.Debris={};for i=1,(low and 5 or 10)do local a=i/(low and 5 or 10)*TAU+r:NextNumber()*.4
   v.Debris[i]={P=part(root,"Debris",Vector3.one*(1.1+r:NextNumber()),i%3==0 and Color3.fromRGB(255,130,50)or Color3.fromRGB(80,62,52),Enum.PartType.Block,i%3==0 and Enum.Material.Neon or Enum.Material.Slate),Dir=Vector3.new(math.cos(a),0,math.sin(a)),Up=9+r:NextNumber()*7,Out=rad*(.5+r:NextNumber()*.6)}end
 elseif id=="FrostNova"then
  v.Shards={};for i=1,(low and 8 or 16)do v.Shards[i]={P=part(root,"IceShard",Vector3.one,i%2==0 and Color3.fromRGB(220,245,255)or c,Enum.PartType.Block,Enum.Material.Glass),A=i/(low and 8 or 16)*TAU+r:NextNumber()*.2,D=.35+r:NextNumber()*.6,H=2.5+r:NextNumber()*3}end
  v.Frost=part(root,"FrostGround",Vector3.one,Color3.fromRGB(215,240,255),Enum.PartType.Cylinder,Enum.Material.Ice)
 elseif id=="Mending"or id=="HealingAura"then
  v.Column=part(root,"LightColumn",Vector3.one,c,Enum.PartType.Cylinder,Enum.Material.ForceField)
  v.Crosses={};for i=1,(low and 3 or 6)do v.Crosses[i]={part(root,"HealingCross",Vector3.one,c),part(root,"HealingCross",Vector3.one,c)}end
  if id=="HealingAura"then v.Runes=many(root,low and 4 or 8,"Rune",Vector3.one,Color3.fromRGB(190,255,215))end
 elseif id=="Rally"then
  v.Pole=part(root,"RallyPole",Vector3.one,Color3.fromRGB(120,86,50),Enum.PartType.Block,Enum.Material.Wood)
  v.Flag=part(root,"RallyStandard",Vector3.new(2.2,1.5,.12),c)
  v.Chevrons={};for i=1,(low and 4 or 8)do v.Chevrons[i]={part(root,"RallyChevron",Vector3.one,c),part(root,"RallyChevron",Vector3.one,c),A=i/(low and 4 or 8)*TAU}end
 elseif id=="BattleCry"then
  v.Waves={};for k=1,(low and 2 or 3)do v.Waves[k]=many(root,low and 12 or 18,"HornWave",Vector3.one,k==1 and Color3.fromRGB(255,120,70)or c)end
  v.Swords=many(root,4,"CrossedSwords",Vector3.one,Color3.fromRGB(255,235,200))
 elseif id=="SiegeBreaker"then
  v.Shaft=part(root,"LanceShaft",Vector3.one,Color3.fromRGB(196,200,210),Enum.PartType.Block,Enum.Material.Metal)
  v.Tip=part(root,"LanceTip",Vector3.one,c)
  v.Guard=part(root,"LanceGuard",Vector3.one,c)
  v.Beam=part(root,"LanceBeam",Vector3.one,c)
  v.Halo=many(root,low and 8 or 14,"LanceHalo",Vector3.one,c)
  v.Brackets=many(root,8,"TargetBracket",Vector3.one,Color3.fromRGB(255,90,60))
  v.Wave=many(root,low and 12 or 20,"Shockwave",Vector3.one,c)
  v.Splinters={};for i=1,(low and 6 or 12)do local a=i/(low and 6 or 12)*TAU+r:NextNumber()*.3
   v.Splinters[i]={P=part(root,"Splinter",Vector3.new(.3,.3,1.6+r:NextNumber()),Color3.fromRGB(122,88,56),Enum.PartType.Block,Enum.Material.Wood),Dir=Vector3.new(math.cos(a),0,math.sin(a)),Up=8+r:NextNumber()*8,Spin=r:NextNumber()*8}end
 end
 local tag=Instance.new("BillboardGui");tag.Name="SpellCallout";tag.Adornee=root;tag.Size=UDim2.fromOffset(160,24);tag.StudsOffsetWorldSpace=Vector3.new(0,7,0);tag.AlwaysOnTop=false;tag.MaxDistance=180;tag.Parent=root
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(19,27,31);label.BackgroundTransparency=.18;label.BorderSizePixel=0;label.TextColor3=c;label.Font=Enum.Font.BuilderSansBold;label.TextSize=11;label.Parent=tag
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=label;v.Label=label;v.Tag=tag
 return v
end
function P.render(v,t)
 if not v or not v.Root.Parent then return end
 if t>=v.End then for _,p in ipairs(v.Root:GetChildren())do if p:IsA("BasePart")then p.Transparency=1 end end;v.Tag.Enabled=false;v.Light.Brightness=0;return end
 local duration=math.max(.1,v.End-v.Start);local e=t-v.Start;local a=math.clamp(e/duration,0,1);local left=math.max(0,v.End-t)
 local warning=v.Phase=="Warning";local zone=v.Phase=="Zone";local impact=not warning and not zone
 local radius=v.Radius;local at=v.At+Vector3.new(0,.2,0);local id=v.Id
 -- the circle: warning draws itself round like a clock and the inside fills; impact flashes and fades
 ring(v.Ring,at,radius*((warning or zone)and 1 or(.6+.4*ease(a*3))),warning and .2 or .14)
 for i,p in ipairs(v.Ring)do p.Transparency=warning and(i/#v.Ring<=a and .05 or .62)or(zone and .3+.08*math.sin(e*7)or .1+.85*a)end
 disc(v.Fill,at,warning and radius*ease(a)or radius,.06);v.Fill.Transparency=warning and .55 or zone and .7 or .4+.6*a
 v.Label.Text=(Titles[id]or string.upper(id))..(warning and string.format(" · %.1fs",left)or zone and(" · "..math.ceil(left).."s")or"")
 v.Tag.Enabled=warning or zone or a<.5
 if impact and not v.Burst then v.Burst=true
  local big=id=="Meteor"or id=="SiegeBreaker"or id=="Lightning"
  burst(v,SPARK,v.Color,big and 40 or 24,big and 30 or 16,big and 1.4 or 1,big and 1.2 or .9)
  if id=="Cinder"or id=="Meteor"then burst(v,FIRE,Color3.fromRGB(255,140,60),30,14,2.4,1.1)end
  if id=="Meteor"or id=="SiegeBreaker"then burst(v,SMOKE,Color3.fromRGB(120,110,100),18,10,4,2)end
 end
 v.Light.Brightness=impact and 3*(1-a)^2 or warning and a or zone and .6 or 0
 if id=="Lightning"then
  local top=at+Vector3.new(0,26,0)
  for i,p in ipairs(v.Cloud)do local ang=i/#v.Cloud*TAU+e*.8
   p.Size=Vector3.one*(3+i%3)*(warning and(.4+.6*ease(a))or 1);p.CFrame=CFrame.new(top+Vector3.new(math.cos(ang)*2.4,math.sin(i)*.6,math.sin(ang)*2.4))
   p.Transparency=impact and .2+.8*a or .25
  end
  local flicker=impact and e<.35;local jitter=v.Rng
  local prev=top
  for i,p in ipairs(v.Bolt)do
   local y=26*(1-i/#v.Bolt);local nxt=i==#v.Bolt and at or at+Vector3.new(jitter:NextNumber(-1.6,1.6),y,jitter:NextNumber(-1.6,1.6))
   if flicker or not v.Locked then rod(p,prev,nxt,.45)end;prev=nxt
   p.Transparency=warning and 1 or(flicker and(e%.1<.05 and 0 or .3)or .3+.7*a)
  end
  for i,p in ipairs(v.Branch)do local s=v.Bolt[i*2-1];if s then local o=s.Position
   if flicker then rod(p,o,o+Vector3.new(jitter:NextNumber(-4,4),-jitter:NextNumber(2,5),jitter:NextNumber(-4,4)),.22)end
   p.Transparency=warning and 1 or(flicker and .1 or 1)end end
  if impact and e>=.35 then v.Locked=true end
  disc(v.Scorch,at-Vector3.new(0,.08,0),radius*.5*(impact and ease(a*4)or 0),.05);v.Scorch.Transparency=impact and .3+.7*a or 1
 elseif id=="Cinder"then
  for i,p in ipairs(v.Embers)do local ang=i/#v.Embers*TAU+e*3
   p.CFrame=CFrame.new(at+Vector3.new(math.cos(ang)*radius*.4,24+math.sin(e*4+i),math.sin(ang)*radius*.4))
   p.Size=Vector3.one*(.4+(warning and a or 1)*.9);p.Transparency=warning and 1-a*.9 or 1
  end
  for _,b in ipairs(v.Balls)do
   local k=math.clamp((e-b.Delay)/.45,0,1);local land=at+b.Land
   local pos=land+Vector3.new(0,30,0):Lerp(Vector3.zero,k)+b.Drift*(1-k)
   b.Ball.CFrame=CFrame.new(pos);rod(b.Tail,pos,pos+Vector3.new(0,4,0)+b.Drift*.25,.55)
   local flying=impact and k>0 and k<1
   b.Ball.Transparency=flying and 0 or 1;b.Tail.Transparency=flying and .25 or 1
   local s=math.clamp((e-b.Delay-.45)/.5,0,1)
   b.Splash.Size=Vector3.one*(.5+s*3.5);b.Splash.CFrame=CFrame.new(land+Vector3.new(0,.3,0));b.Splash.Transparency=impact and k>=1 and .2+.8*s or 1
  end
 elseif id=="Meteor"then
  if warning then
   local f=ease(a)^2;local sky=at+Vector3.new(-45,75,-20);local pos=sky:Lerp(at+Vector3.new(0,1.8,0),f)
   v.Stone.CFrame=CFrame.new(pos)*CFrame.Angles(e*2,e,0);v.Shell.CFrame=v.Stone.CFrame;v.Stone.Transparency=0;v.Shell.Transparency=.35
   local dir=(sky-pos).Unit
   for i,p in ipairs(v.Tail)do rod(p,pos+dir*(i*.6),pos+dir*(5+i*3.5),1.6-i*.4);p.Transparency=.1+i*.2 end
   disc(v.Shadow,at-Vector3.new(0,.06,0),radius*(.9-.6*f),.05);v.Shadow.Transparency=.85-.45*f
   fade(v.Wave,1);v.Blast.Transparency=1;for _,d in ipairs(v.Debris)do d.P.Transparency=1 end
  else
   v.Stone.Transparency=1;v.Shell.Transparency=1;fade(v.Tail,1);v.Shadow.Transparency=1
   ring(v.Wave,at+Vector3.new(0,.4,0),radius*(.2+1.2*ease(a*1.6)),.5);fade(v.Wave,.1+.9*a)
   local b=ease(e/.5);v.Blast.Size=Vector3.one*(2+radius*1.3*b);v.Blast.CFrame=CFrame.new(at);v.Blast.Transparency=.15+.85*b
   for _,d in ipairs(v.Debris)do local k=math.min(e,1.2)
    d.P.CFrame=CFrame.new(at+d.Dir*d.Out*ease(k/1.2)+Vector3.new(0,math.max(0,d.Up*k-14*k*k),0))*CFrame.Angles(k*6,k*4,0);d.P.Transparency=a>.8 and(a-.8)*5 or 0 end
  end
 elseif id=="FrostNova"then
  local grow=ease(a*2.5)
  for _,s in ipairs(v.Shards)do local d=radius*s.D*grow;local h=s.H*math.sin(math.min(1,a*3)*math.pi*.5)
   s.P.Size=Vector3.new(.8,math.max(.05,h),.8);s.P.CFrame=CFrame.new(at+Vector3.new(math.cos(s.A)*d,h*.4,math.sin(s.A)*d))*CFrame.Angles(.4*math.cos(s.A),s.A,.4*math.sin(s.A))
   s.P.Transparency=a>.7 and(a-.7)/.3 or .05
  end
  disc(v.Frost,at-Vector3.new(0,.05,0),radius*grow,.05);v.Frost.Transparency=.35+.65*math.max(0,a-.5)*2
 elseif id=="Mending"or id=="HealingAura"then
  local h=zone and 2 or 18*(1-ease(a))+.5
  v.Column.Size=Vector3.new(h*2,radius*(zone and 1.6 or .9),radius*(zone and 1.6 or .9));v.Column.CFrame=CFrame.new(at+Vector3.new(0,h,0))*CFrame.Angles(0,0,math.pi/2)
  v.Column.Transparency=zone and .85 or .45+.55*a
  for i,pair in ipairs(v.Crosses)do local ph=(e*(zone and .45 or .9)+i/#v.Crosses)%1;local ang=i/#v.Crosses*TAU+e*1.5
   local pos=at+Vector3.new(math.cos(ang)*radius*.5,.4+ph*4,math.sin(ang)*radius*.5)
   pair[1].Size=Vector3.new(.22,1.1,.22);pair[2].Size=Vector3.new(.85,.22,.22);pair[1].CFrame=CFrame.new(pos)*CFrame.Angles(0,ang,0);pair[2].CFrame=pair[1].CFrame
   local tr=zone and ph*.8+.1 or math.max(ph*.8,a);pair[1].Transparency=tr;pair[2].Transparency=tr
  end
  if v.Runes then for i,p in ipairs(v.Runes)do local ang=i/#v.Runes*TAU-e*.6;local o=at+Vector3.new(math.cos(ang)*radius*.85,.1,math.sin(ang)*radius*.85)
   rod(p,o,o+Vector3.new(math.cos(ang+1.6)*1.4,0,math.sin(ang+1.6)*1.4),.25);p.Transparency=.2+.2*math.sin(e*3+i)end end
 elseif id=="Rally"then
  local rise=ease(a*3);local top=at+Vector3.new(0,5*rise,0)
  v.Pole.Size=Vector3.new(.25,math.max(.05,5*rise),.25);v.Pole.CFrame=CFrame.new(at+Vector3.new(0,2.5*rise,0));v.Pole.Transparency=a>.75 and(a-.75)*4 or 0
  v.Flag.CFrame=CFrame.new(top+Vector3.new(1.1,-.8,0))*CFrame.Angles(0,math.sin(e*7)*.25,math.sin(e*5)*.06);v.Flag.Transparency=v.Pole.Transparency
  for _,ch in ipairs(v.Chevrons)do local d=radius*(.15+.85*ease(a*1.4));local dir=Vector3.new(math.cos(ch.A),0,math.sin(ch.A));local side=Vector3.new(-dir.Z,0,dir.X)
   local tip=at+dir*d+Vector3.new(0,.6+a*1.5,0)
   rod(ch[1],tip,tip-dir*1.1+side*1.1,.28);rod(ch[2],tip,tip-dir*1.1-side*1.1,.28);ch[1].Transparency=.05+.95*a;ch[2].Transparency=ch[1].Transparency end
 elseif id=="BattleCry"then
  for k,w in ipairs(v.Waves)do local s=math.clamp((e-(k-1)*.18)/.8,0,1)
   ring(w,at+Vector3.new(0,.5+k*.35,0),radius*(.15+1.05*ease(s)),.35);fade(w,s>0 and .05+.95*s or 1) end
  local y=2.5+3*ease(a*2);local c=at+Vector3.new(0,y,0)
  rod(v.Swords[1],c+Vector3.new(-1.3,-1.3,0),c+Vector3.new(1.3,1.3,0),.3);rod(v.Swords[2],c+Vector3.new(1.3,-1.3,0),c+Vector3.new(-1.3,1.3,0),.3)
  rod(v.Swords[3],c+Vector3.new(-.9,-.5,0),c+Vector3.new(-.5,-.9,0),.35);rod(v.Swords[4],c+Vector3.new(.9,-.5,0),c+Vector3.new(.5,-.9,0),.35)
  fade(v.Swords,a>.6 and(a-.6)*2.5 or 0)
 elseif id=="SiegeBreaker"then
  local drop=math.clamp((left-.45)/(duration-.45),0,1) -- 1 at the start of the warning, 0 when the slam begins
  local y
  if warning then y=left>.45 and 12+48*drop^1.5 or 12*(left/.45)^2 else y=0 end
  local base=at+Vector3.new(0,y,0);local spin=CFrame.Angles(0,e*(warning and 1.2+3*(1-drop)or 0),0)
  local L=18
  v.Shaft.Size=Vector3.new(1.2,L,1.2);v.Shaft.CFrame=CFrame.new(base+Vector3.new(0,L/2+4,0))*spin
  v.Tip.Size=Vector3.new(1.8,5,1.8);v.Tip.CFrame=CFrame.new(base+Vector3.new(0,2.2,0))*spin*CFrame.Angles(0,math.pi/4,0)
  v.Guard.Size=Vector3.new(4.5,.8,.8);v.Guard.CFrame=CFrame.new(base+Vector3.new(0,5,0))*spin
  if warning and y>.5 then rod(v.Beam,base,at,.35);v.Beam.Transparency=.75-.45*(1-drop)else v.Beam.Transparency=1 end
  local lance=warning and 0 or math.clamp((a-.55)*2.2,0,1)
  v.Shaft.Transparency=lance;v.Tip.Transparency=lance;v.Guard.Transparency=lance
  for i,p in ipairs(v.Halo)do local ang=i/#v.Halo*TAU+e*2;local hr=2.2+math.sin(e*3)*.2;local o=base+Vector3.new(0,L*.7,0)
   rod(p,o+Vector3.new(math.cos(ang)*hr*1.6,0,math.sin(ang)*hr*1.6),o+Vector3.new(math.cos(ang+TAU/#v.Halo)*hr*1.6,0,math.sin(ang+TAU/#v.Halo)*hr*1.6),.3)
   p.Transparency=warning and .2 or 1 end
  local br=radius*(1.5-.5*(warning and a or 1))
  for k=0,3 do local ang=k*math.pi/2+math.pi/4+(warning and e*.3 or 0);local corner=at+Vector3.new(math.cos(ang)*br,.3,math.sin(ang)*br)
   local s1=Vector3.new(math.cos(ang+2.4),0,math.sin(ang+2.4))*2;local s2=Vector3.new(math.cos(ang-2.4),0,math.sin(ang-2.4))*2
   rod(v.Brackets[k*2+1],corner,corner+s1,.3);rod(v.Brackets[k*2+2],corner,corner+s2,.3)
   local blink=warning and left<1.5 and(e*6%1<.5)
   v.Brackets[k*2+1].Transparency=warning and(blink and .6 or .05)or 1;v.Brackets[k*2+2].Transparency=v.Brackets[k*2+1].Transparency end
  if warning then fade(v.Wave,1);for _,s in ipairs(v.Splinters)do s.P.Transparency=1 end
  else
   ring(v.Wave,at+Vector3.new(0,.4,0),radius*(.2+1.3*ease(a*1.5)),.55);fade(v.Wave,.05+.95*a)
   for _,s in ipairs(v.Splinters)do local k=math.min(e,1.2)
    s.P.CFrame=CFrame.new(at+s.Dir*radius*.9*ease(k/1.2)+Vector3.new(0,math.max(0,s.Up*k-15*k*k),0))*CFrame.Angles(k*s.Spin,k*3,0);s.P.Transparency=a>.8 and(a-.8)*5 or 0 end
  end
 end
end
return P
