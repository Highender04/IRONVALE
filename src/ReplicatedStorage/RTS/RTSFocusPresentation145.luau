-- One reused accent per visible replica; shared frame budget is enforced by ResearchPresentation142.
local P={}
local styles={
 -- drips fall off the wound; frost glitters and drifts down like rime
 Bleed={Color=Color3.fromRGB(176,28,34),Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=8,Size=.34,Speed=.9,Gravity=-16,Light=.1},
 Frost={Color=Color3.fromRGB(190,236,255),Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=10,Size=.7,Speed=.8,Gravity=-.6,Light=.6},
 Ward={Color=Color3.fromRGB(216,195,143),Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=2,Size=.59,Speed=1,Gravity=.5},
 Smoke={Color=Color3.fromRGB(145,160,168),Texture="rbxasset://textures/particles/smoke_main.dds",Rate=3,Size=.82,Speed=.72,Gravity=.8},
 Cleanse={Color=Color3.fromRGB(165,214,177),Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=0,Size=.48,Speed=1.35,Gravity=1.4},
 Lightning={Color=Color3.fromRGB(185,188,245),Texture="rbxasset://textures/particles/sparkles_main.dds",Rate=0,Size=.63,Speed=1.05,Gravity=.4},
}
-- Pass 237: a weapon glows in the colour of the damage type its owner chose at the Blacksmith. The weapon is part of the
-- hand mesh, so the sparks rise from the bigger hand.
local Forge=require(script.Parent.RTSForge36)
function P.weapon(record,quality,camera)
 local m=record.Model;local root=m.PrimaryPart;if not root then return end
 local element=m:GetAttribute("RTS_ForgeElement")
 if element=="Steel"or not Forge.Choices[element or""]then element=nil end
 local e=record.ForgeGlow
 if not element and not e then return end
 if element and(not e or not e.Parent)then
  local hand=root
  for _,name in{"LHand","RHand"}do local p=m:FindFirstChild(name,true);if p and p:IsA("BasePart")and(hand==root or p.Size.Magnitude>=hand.Size.Magnitude)then hand=p end end
  e=Instance.new("ParticleEmitter");e.Name="ForgeGlow";e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Lifetime=NumberRange.new(.35,.7);e.Speed=NumberRange.new(.1,.5);e.SpreadAngle=Vector2.new(180,180)
  e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,0)});e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(1,1)})
  e.LightEmission=.7;e.Parent=hand;record.ForgeGlow=e
 end
 if element and record.ForgeElement~=element then
  record.ForgeElement=element;e.Color=ColorSequence.new(Forge.Choices[element].Color)
  e.Acceleration=Vector3.new(0,element=="Fire"and 3 or(element=="Blood"or element=="Poison")and-5 or 0,0)
 end
 e.Rate=element and quality~="Low"and camera and(camera.CFrame.Position-root.Position).Magnitude<130 and 5 or 0
end
function P.render(record,quality,camera,allow)
 local m=record.Model;local root=m.PrimaryPart;if not root then return false end
 local now=workspace:GetServerTimeNow()
 local element=m:GetAttribute("RTS_ResearchElement145")
 local untilTime=m:GetAttribute("RTS_ResearchUntil145")or 0
 if not styles[element]or untilTime<=now then
  element,untilTime=nil,0
  for _,entry in ipairs({{"Ward","RTS_FocusWardUntil145"},{"Bleed","RTS_BleedUntil147"},{"Frost","RTS_FocusFrostUntil145"}})do
   local at=m:GetAttribute(entry[2])or 0;if at>now then element,untilTime=entry[1],at;break end
  end
 end
 local style=element and styles[element]
 local active=allow and style and untilTime>now and camera and(camera.CFrame.Position-root.Position).Magnitude<170
 if active and(not record.FocusMotes145 or not record.FocusMotes145.Parent)then
  local a=Instance.new("Attachment");a.Name="ResearchAccent145";a.Position=Vector3.new(0,-.65,0);a.Parent=root
  local e=Instance.new("ParticleEmitter");e.Name="ResearchMotes";e.Rate=0;e.LightEmission=.22;e.Lifetime=NumberRange.new(.3,.6)
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})
  e.SpreadAngle=Vector2.new(65,65);e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-18,18);e.Parent=a;record.FocusMotes145=e
 end
 local e=record.FocusMotes145
 if e then
  if active then
   if record.FocusElement145~=element then
    e.Color=ColorSequence.new(style.Color);e.Texture=style.Texture;e.Speed=NumberRange.new(style.Speed*.5,style.Speed)
    e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,style.Size),NumberSequenceKeypoint.new(1,0)})
    e.Acceleration=Vector3.new(0,style.Gravity,0);e.LightEmission=style.Light or .22;record.FocusElement145=element
   end
   e.Rate=quality=="Low"and math.floor(style.Rate*.5)or style.Rate
   if style.Rate==0 and record.FocusPulseUntil147~=untilTime and now-(record.FocusLastPulse147 or-math.huge)>=.75 then
    e:Emit(quality=="Low"and 2 or 4);record.FocusLastPulse147=now;record.FocusPulseUntil147=untilTime
   end
  else e.Rate=0 end
 end
 return active==true
end
return P
