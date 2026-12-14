-- Original rune illustrations built from UI geometry; no borrowed icons or asset requests.
local I={}
local UI=require(script.Parent.IronvaleUI)
local function make(c,p,t)local x=Instance.new(c);for k,v in t do x[k]=v end;x.Parent=p;return x end
function I.mount(parent,id,size)
 size=size or 46
 local f=make("Frame",parent,{Name="SpellRune_"..id,Size=UDim2.fromOffset(size,size),AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,10,.5,0),BackgroundColor3=UI.C.Ink,BorderSizePixel=0,ZIndex=parent.ZIndex+1})
 make("UICorner",f,{CornerRadius=UDim.new(0,6)})
 make("UIStroke",f,{Color=UI.C.Gold,Transparency=.5,Thickness=1})
 local col=({Lightning=Color3.fromRGB(212,225,238),HealingAura=Color3.fromRGB(118,203,157),Mending=Color3.fromRGB(118,203,157),BattleCry=Color3.fromRGB(228,164,94),Meteor=Color3.fromRGB(236,134,84),FrostNova=Color3.fromRGB(132,206,229),Rally=Color3.fromRGB(226,190,113),Cinder=Color3.fromRGB(222,139,85),SiegeBreaker=Color3.fromRGB(240,214,140)})[id]or UI.C.Gold
 local function line(ax,ay,bx,by,width,color)
  local x,y=(ax+bx)/2,(ay+by)/2;local dx,dy=bx-ax,by-ay
  return make("Frame",f,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy)*size,width or 2),Rotation=math.deg(math.atan2(dy,dx)),BackgroundColor3=color or col,BorderSizePixel=0,ZIndex=f.ZIndex+1})
 end
 local function dot(x,y,r)
  local p=make("Frame",f,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(r,r),BackgroundColor3=col,BorderSizePixel=0,ZIndex=f.ZIndex+1})
  make("UICorner",p,{CornerRadius=UDim.new(1,0)});return p
 end
 -- Clear flat glyphs at every quality; no miniature ViewportFrames per spell card.
 if id=="Lightning"then
  line(.60,.15,.36,.49,4);line(.36,.49,.64,.45,4);line(.64,.45,.40,.84,4)
 elseif id=="HealingAura"or id=="Mending"then
  line(.5,.26,.5,.72,4);line(.27,.49,.73,.49,4)
  if id=="HealingAura"then for i=0,7 do local a=i*math.pi/4;dot(.5+math.cos(a)*.34,.5+math.sin(a)*.34,.055)end end
 elseif id=="BattleCry"then
  line(.22,.65,.58,.45,5);line(.58,.45,.74,.26,3);line(.58,.45,.84,.61,3);line(.74,.26,.84,.61,3)
  line(.78,.22,.86,.13,2);line(.89,.36,.98,.32,2);line(.91,.61,.99,.67,2)
 elseif id=="Rally"then
  line(.28,.2,.28,.83,3);line(.28,.23,.75,.23,3);line(.75,.23,.63,.41,3);line(.63,.41,.75,.55,3);line(.75,.55,.28,.55,3)
  if id=="BattleCry"then line(.53,.65,.66,.79,2);line(.66,.65,.53,.79,2)end
 elseif id=="Meteor"then
  dot(.61,.64,.30);line(.18,.16,.5,.52,3);line(.38,.13,.68,.45,2);line(.12,.38,.42,.69,2);dot(.67,.59,.08)
 elseif id=="SiegeBreaker"then -- pass 226: a lance driving down into a broken wheel
  line(.5,.08,.5,.62,4);line(.5,.62,.42,.5,3);line(.5,.62,.58,.5,3);line(.4,.16,.6,.16,2)
  for i=0,5 do local a=i*math.pi/3;line(.5,.78,.5+math.cos(a)*.17,.78+math.sin(a)*.17*.6,2)end
  line(.24,.86,.38,.74,2);line(.62,.74,.78,.88,2)
 elseif id=="FrostNova"then
  for i=0,5 do local a=i*math.pi/3;local x,y=.5+math.cos(a)*.32,.5+math.sin(a)*.32
   line(.5,.5,x,y,2)
   for _,d in {-.7,.7}do line(.5+math.cos(a)*.19,.5+math.sin(a)*.19,.5+math.cos(a)*.19+math.cos(a+math.pi+d)*.12,.5+math.sin(a)*.19+math.sin(a+math.pi+d)*.12,2)end
  end
 else
  line(.31,.73,.29,.48,3);line(.29,.48,.50,.17,3);line(.50,.17,.51,.46,3);line(.51,.46,.69,.34,3);line(.69,.34,.75,.61,3);line(.75,.61,.56,.80,3);line(.56,.80,.31,.73,3)
 end
 local overlay=make("Frame",f,{Name="CooldownShade",Size=UDim2.fromScale(1,0),BackgroundColor3=Color3.new(),BackgroundTransparency=.35,BorderSizePixel=0,ZIndex=f.ZIndex+3})
 make("UICorner",overlay,{CornerRadius=UDim.new(0,6)})
 return f,overlay
end
return I
