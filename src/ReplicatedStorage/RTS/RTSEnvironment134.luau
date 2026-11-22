-- One client-side environment owner. Authored scenes and gameplay stay untouched.
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local E={};E.__index=E
local rgb=Color3.fromRGB
local function palette(time,ambient,outdoor,color,decay,density,haze,sea)
 return {Time=time,Ambient=ambient,Outdoor=outdoor,Color=color,Decay=decay,Density=density,Haze=haze,Sea=sea}
end
-- Late-afternoon light: lower, warmer sun for long shadows, darker cool ambient so shadows read,
-- and thicker haze so the horizon fades instead of ending in flat colour.
E.Profiles={
 Default=palette(16.0,rgb(64,72,84),rgb(118,127,137),rgb(207,222,232),rgb(106,114,128),.32,1.5,rgb(104,133,145)),
 Pine=palette(16.2,rgb(64,73,82),rgb(122,129,132),rgb(215,229,237),rgb(106,116,128),.32,1.4,rgb(99,128,135)),
 Coast=palette(15.8,rgb(64,75,85),rgb(122,136,143),rgb(211,230,236),rgb(108,128,142),.28,1.2,rgb(116,149,156)),
 Snow=palette(15.4,rgb(70,81,94),rgb(131,144,158),rgb(216,230,242),rgb(122,138,158),.30,1.3,rgb(130,155,169)),
 Ash=palette(16.4,rgb(72,64,62),rgb(129,118,112),rgb(213,198,184),rgb(128,110,100),.38,2.0,rgb(102,119,123)),
 Desert=palette(16.0,rgb(81,75,69),rgb(146,134,117),rgb(235,225,206),rgb(150,132,110),.30,1.5,rgb(126,146,147)),
}
-- Snow reflects most light: a weaker sun and lower exposure keep its texture and blue shadows.
E.Profiles.Snow.Brightness=2.1;E.Profiles.Snow.Exposure=-.15
-- Low-saturation unlit water avoids large-part specular/LOD tile bands.
-- This is a cosmetic palette transform, never a liquid/gameplay classification.
function E.waterColor(c)
 local n=(c.R+c.G+c.B)/3
 local v=c:Lerp(Color3.new(n,n,n),.65)
 return Color3.new(v.R*.8,v.G*.8,v.B*.8)
end
function E.profileKey(scene)
 local b=string.lower(tostring(scene and scene:GetAttribute("RTS_Biome")or""))
 if b:find("ash")or b:find("volcan")or b:find("lava")then return "Ash"end
 if b:find("winter")or b:find("snow")or b:find("frost")then return "Snow"end
 if b:find("desert")or b:find("sand")then return "Desert"end
 if b:find("coast")or b:find("ocean")or b:find("island")then return "Coast"end
 if b:find("pine")or b:find("forest")or b:find("jungle")or b:find("marsh")then return "Pine"end
 return "Default"
end
local authored={"RTS_LobbyClockTime74","RTS_LobbyBrightness74","RTS_LobbyAmbient112","RTS_LobbyOutdoor112","RTS_LobbyAtmosphere74"}
local lightProperties={"ClockTime","Brightness","Ambient","OutdoorAmbient","ColorShift_Top","ColorShift_Bottom","EnvironmentDiffuseScale","EnvironmentSpecularScale","ExposureCompensation","GlobalShadows","ShadowSoftness"}
local function numeric(value,fallback,min,max)
 return typeof(value)=="number"and value==value and math.clamp(value,min,max)or fallback
end
local function color(value,fallback)return typeof(value)=="Color3"and value or fallback end
function E.settings(scene,lobby)
 local key=E.profileKey(scene);local p=E.Profiles[key]
 local v={Key=key,Time=p.Time,Brightness=p.Brightness or 3,Ambient=p.Ambient,Outdoor=p.Outdoor,Density=p.Density}
 if lobby and scene then
  v.Time=numeric(scene:GetAttribute(authored[1]),v.Time,0,24)
  v.Brightness=numeric(scene:GetAttribute(authored[2]),v.Brightness,.1,5)
  v.Ambient=color(scene:GetAttribute(authored[3]),v.Ambient)
  v.Outdoor=color(scene:GetAttribute(authored[4]),v.Outdoor)
  v.Density=numeric(scene:GetAttribute(authored[5]),v.Density,0,.65)
 end
 return v,p
end
function E.new(player)
 return setmetatable({Player=player,Next=0,Tweens={},Versions={},Saved={},Created={}},E)
end
function E:remember(object,properties)
 if self.Saved[object]then return end
 local values={}for _,k in properties do values[k]=object[k]end self.Saved[object]=values
end
function E:effect(class,name,properties)
 local object=Lighting:FindFirstChild(name)
 if object and not object:IsA(class)then object=nil end
 if not object then object=Instance.new(class);object.Name=name;object.Parent=Lighting;self.Created[object]=true end
 self:remember(object,properties)
 return object
end
function E:transition(object,values,immediate)
 local old=self.Tweens[object]if old then old:Cancel();self.Tweens[object]=nil end
 local version=(self.Versions[object]or 0)+1;self.Versions[object]=version
 if immediate then for k,v in values do object[k]=v end
 else
  local tween=TweenService:Create(object,TweenInfo.new(.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),values);self.Tweens[object]=tween;tween:Play()
  -- A minimized/headless viewport can pause TweenService. Never leave the old
  -- scene's lighting stuck; an obsolete transition may not overwrite a new one.
  task.delay(.95,function()
   if self.Destroyed or self.Versions[object]~=version or not object.Parent then return end
   tween:Cancel();for k,v in values do object[k]=v end;self.Tweens[object]=nil
  end)
 end
end
function E:update(scene,lobby,force)
 if not scene then return end
 if not force and os.clock()<self.Next then return end self.Next=os.clock()+.3
 local quality=self.Player and self.Player:GetAttribute("RTS_Quality")or"High"
 local reduced=self.Player and self.Player:GetAttribute("RTS_ReducedMotion")==true
 local signature=tostring(scene:GetAttribute("RTS_Biome"))..":"..tostring(lobby)..":"..tostring(quality)..":"..tostring(reduced)
 if lobby then for _,key in authored do signature..=":"..tostring(scene:GetAttribute(key))end end
 if not force and self.Scene==scene and self.Signature==signature then return end
 local first=not self.Scene;self.Scene=scene;self.Signature=signature
 local v,p=E.settings(scene,lobby);self:remember(Lighting,lightProperties)
 local citadel=lobby and scene:GetAttribute("RTS_UpperCitadel171")==true
 Lighting.GlobalShadows=true;Lighting.ShadowSoftness=citadel and .3 or .25
 self:transition(Lighting,{ClockTime=citadel and math.min(18,v.Time+.49)or v.Time,Brightness=v.Brightness,
  Ambient=v.Ambient,OutdoorAmbient=v.Outdoor,ColorShift_Top=rgb(120,85,40),
  ColorShift_Bottom=rgb(0,0,0),EnvironmentDiffuseScale=1,EnvironmentSpecularScale=.35,
  ExposureCompensation=citadel and .14 or(p.Exposure or .1)},first or reduced)
 local a=self:effect("Atmosphere","Atmosphere",{"Density","Offset","Color","Decay","Haze","Glare"})
 self:transition(a,{Density=v.Density,Offset=.12,Color=p.Color:Lerp(rgb(214,200,170),.45),Decay=p.Decay,Haze=p.Haze,Glare=.35},first or reduced)
 local grade=self:effect("ColorCorrectionEffect","IronvaleGrade",{"Enabled","Brightness","Contrast","Saturation","TintColor"})
 grade.Enabled=true;self:transition(grade,{Brightness=0,Contrast=.14,Saturation=.12,TintColor=rgb(255,244,228)},first or reduced) -- warm afternoon grade
 local bloom=self:effect("BloomEffect","Bloom",{"Enabled","Intensity","Size","Threshold"})
 bloom.Enabled=quality~="Low";bloom.Intensity=.4;bloom.Size=28;bloom.Threshold=1.4 -- only lit windows, fire and highlights glow
 local rays=self:effect("SunRaysEffect","SunRays",{"Enabled","Intensity","Spread"})
 rays.Enabled=false;rays.Intensity=.012;rays.Spread=.82
 -- One aligned, illustrated daylight sky shared by the region and the Citadel.
 local sky=Lighting:FindFirstChildOfClass("Sky")
 if sky then self:remember(sky,{"SunAngularSize","MoonAngularSize","StarCount","CelestialBodiesShown"});sky.CelestialBodiesShown=false;sky.SunAngularSize=0;sky.MoonAngularSize=0;sky.StarCount=0 end
 local clouds=workspace.Terrain:FindFirstChild("IronvaleClouds131")
 if clouds then
  self:remember(clouds,{"Color","Cover","Density","Enabled"});clouds.Enabled=false
  self:transition(clouds,{Color=p.Color:Lerp(rgb(255,252,244),.8),Cover=0,Density=0},first or reduced)
 end
 self.AppliedKey=v.Key
end
function E:destroy()
 self.Destroyed=true
 for _,tween in self.Tweens do tween:Cancel()end
 for object,values in self.Saved do if object.Parent then for k,v in values do object[k]=v end end end
 for object in self.Created do object:Destroy()end
 table.clear(self.Saved);table.clear(self.Tweens);table.clear(self.Versions);table.clear(self.Created)
end
return E