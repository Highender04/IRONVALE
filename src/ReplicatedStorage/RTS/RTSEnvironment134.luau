-- One client-side environment owner. Authored scenes and gameplay stay untouched.
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local E={};E.__index=E
local rgb=Color3.fromRGB
local function palette(time,ambient,outdoor,color,decay,density,haze,sea)
 return {Time=time,Ambient=ambient,Outdoor=outdoor,Color=color,Decay=decay,Density=density,Haze=haze,Sea=sea}
end
E.Profiles={
 Default=palette(14.6,rgb(91,103,118),rgb(132,143,153),rgb(207,222,232),rgb(132,151,167),.18,.80,rgb(104,133,145)),
 Pine=palette(15.15,rgb(91,104,116),rgb(137,145,148),rgb(215,229,237),rgb(137,156,171),.18,.75,rgb(99,128,135)),
 Coast=palette(14.5,rgb(92,107,121),rgb(137,153,161),rgb(211,230,236),rgb(130,159,173),.16,.65,rgb(116,149,156)),
 Snow=palette(14.1,rgb(100,116,134),rgb(147,162,177),rgb(216,230,242),rgb(143,164,187),.17,.70,rgb(130,155,169)),
 Ash=palette(15.5,rgb(103,101,102),rgb(145,141,137),rgb(213,211,203),rgb(149,142,135),.21,1.1,rgb(102,119,123)),
 Desert=palette(15.0,rgb(116,107,98),rgb(164,151,132),rgb(235,225,206),rgb(166,150,128),.18,.85,rgb(126,146,147)),
}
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
 local v={Key=key,Time=p.Time,Brightness=2.15,Ambient=p.Ambient,Outdoor=p.Outdoor,Density=p.Density}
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
 Lighting.GlobalShadows=true;Lighting.ShadowSoftness=citadel and .37 or .45
 self:transition(Lighting,{ClockTime=citadel and math.min(18,v.Time+.49)or v.Time,Brightness=v.Brightness,
  Ambient=v.Ambient,OutdoorAmbient=v.Outdoor,ColorShift_Top=rgb(70,52,24),
  ColorShift_Bottom=rgb(0,0,0),EnvironmentDiffuseScale=.82,EnvironmentSpecularScale=.20,
  ExposureCompensation=citadel and .22 or .18},first or reduced)
 local a=self:effect("Atmosphere","Atmosphere",{"Density","Offset","Color","Decay","Haze","Glare"})
 self:transition(a,{Density=v.Density,Offset=.05,Color=p.Color:Lerp(rgb(217,219,210),.28),Decay=p.Decay,Haze=p.Haze,Glare=0},first or reduced)
 local grade=self:effect("ColorCorrectionEffect","IronvaleGrade",{"Enabled","Brightness","Contrast","Saturation","TintColor"})
 grade.Enabled=true;self:transition(grade,{Brightness=.04,Contrast=.05,Saturation=.06,TintColor=rgb(255,250,240)},first or reduced) -- pass 190b bright medieval daylight
 local bloom=self:effect("BloomEffect","Bloom",{"Enabled","Intensity","Size","Threshold"})
 bloom.Enabled=quality~="Low";bloom.Intensity=.015;bloom.Size=16;bloom.Threshold=2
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