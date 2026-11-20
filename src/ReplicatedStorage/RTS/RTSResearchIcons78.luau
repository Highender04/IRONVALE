-- Lightweight vector seals: no external image permissions or dozens of live model viewports.
local I={}
function I.mount(parent,kind,size)
 local f=Instance.new("Frame");f.Name="ResearchSeal";f.Size=UDim2.fromOffset(size or 32,size or 32);f.BackgroundTransparency=1;f.ZIndex=parent.ZIndex+1;f.Parent=parent
 local palette={Poison=Color3.fromRGB(142,191,111),Frost=Color3.fromRGB(145,201,218),Lightning=Color3.fromRGB(182,180,226),Ward=Color3.fromRGB(211,194,151),Smoke=Color3.fromRGB(162,180,185)}
 local c=palette[kind]or Color3.fromRGB(210,183,123)
 local function line(x,y,u,v,w)
  local d=Vector2.new(u-x,v-y);local p=Instance.new("Frame");p.AnchorPoint=Vector2.new(.5,.5);p.Position=UDim2.fromScale((x+u)/2,(y+v)/2);p.Size=UDim2.new(d.Magnitude,0,0,w or 2);p.Rotation=math.deg(math.atan2(d.Y,d.X));p.BackgroundColor3=c;p.BorderSizePixel=0;p.ZIndex=f.ZIndex;p.Parent=f
 end
 if kind=="Lightning"then line(.62,.08,.28,.52,4);line(.28,.52,.57,.49,4);line(.57,.49,.38,.92,4)
 elseif kind=="Frost"then for a=0,2 do local t=a*math.pi/3;local x,y=math.cos(t)*.36,math.sin(t)*.36;line(.5-x,.5-y,.5+x,.5+y,2)end
 elseif kind=="Poison"then line(.38,.12,.62,.12,3);line(.42,.12,.42,.38,2);line(.58,.12,.58,.38,2);line(.42,.38,.23,.76,3);line(.23,.76,.36,.88,3);line(.36,.88,.68,.88,3);line(.68,.88,.78,.76,3);line(.78,.76,.58,.38,3);line(.3,.65,.7,.65,2)
 elseif kind=="Ward"then line(.5,.08,.82,.26,3);line(.82,.26,.73,.68,3);line(.73,.68,.5,.92,3);line(.5,.92,.27,.68,3);line(.27,.68,.18,.26,3);line(.18,.26,.5,.08,3);line(.36,.5,.47,.62,2);line(.47,.62,.68,.36,2)
 elseif kind=="Smoke"then line(.15,.78,.85,.78,3);line(.2,.6,.35,.45,3);line(.35,.45,.27,.26,3);line(.5,.69,.63,.48,3);line(.63,.48,.51,.29,3);line(.51,.29,.62,.12,3)
 elseif kind=="Sword"then line(.22,.8,.77,.2,3);line(.4,.7,.28,.58,3);line(.3,.62,.19,.74,3);line(.74,.2,.83,.14,3)
 elseif kind=="Bow"then line(.3,.12,.7,.5);line(.7,.5,.3,.88);line(.3,.12,.3,.88,1);line(.14,.5,.83,.5);line(.73,.4,.83,.5);line(.73,.6,.83,.5)
 elseif kind=="Horse"then line(.25,.83,.35,.55,4);line(.35,.55,.28,.31,3);line(.28,.31,.52,.13,3);line(.52,.13,.59,.25);line(.59,.25,.78,.41,3);line(.78,.41,.69,.5);line(.69,.5,.48,.42,3);line(.48,.42,.7,.83,4);line(.25,.83,.7,.83,3)
 elseif kind=="Siege"then line(.14,.73,.86,.73,3);line(.3,.7,.5,.24,3);line(.5,.24,.68,.7,3);line(.27,.28,.81,.4,3);line(.27,.28,.22,.1,3);line(.24,.82,.33,.82,4);line(.68,.82,.77,.82,4)
 elseif kind=="Wheat"then line(.5,.89,.5,.16);for j=0,2 do line(.5,.3+j*.16,.25,.15+j*.16,3);line(.5,.3+j*.16,.75,.15+j*.16,3)end
 elseif kind=="Tower"then line(.25,.85,.25,.3,3);line(.75,.85,.75,.3,3);line(.2,.3,.8,.3,3);line(.2,.3,.2,.12,3);line(.5,.3,.5,.12,3);line(.8,.3,.8,.12,3);line(.2,.85,.8,.85,3);line(.46,.83,.46,.63,3)
 elseif kind=="Flame"then line(.5,.1,.26,.57,3);line(.26,.57,.37,.85,3);line(.37,.85,.68,.8,3);line(.68,.8,.8,.54,3);line(.8,.54,.64,.32,3);line(.64,.32,.58,.58,3);line(.58,.58,.5,.1,3)
 elseif kind=="Leaf"then line(.2,.85,.78,.2);line(.2,.85,.22,.4);line(.22,.4,.78,.2);line(.78,.2,.7,.73);line(.7,.73,.2,.85);line(.4,.62,.37,.43);line(.52,.5,.68,.51)
 elseif kind=="Anchor"then line(.5,.1,.5,.82,3);line(.25,.34,.75,.34);line(.2,.6,.3,.78,3);line(.3,.78,.5,.88,3);line(.5,.88,.7,.78,3);line(.7,.78,.8,.6,3);line(.13,.64,.2,.6);line(.87,.64,.8,.6)
 elseif kind=="Wing"then line(.17,.2,.7,.44,3);line(.7,.44,.83,.8,3);line(.83,.8,.38,.64,3);line(.38,.64,.17,.2,3);line(.32,.3,.57,.58);line(.49,.38,.68,.66)
 end
 return f
end
return I