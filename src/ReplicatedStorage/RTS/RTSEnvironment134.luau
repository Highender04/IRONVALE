-- One client-side environment owner. Authored scenes and gameplay stay untouched.
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local E={};E.__index=E
local rgb=Color3.fromRGB
local function palette(time,ambient,outdoor,color,decay,density,haze,sea)
 return {Time=time,Ambient=ambient,Outdoor=outdoor,Color=color,Decay=decay,Density=density,Haze=haze,Sea=sea}
end
-- "Storybook afternoon" (visual audit fix 2): sun ~35 deg up so voxel faces get clear light and shadow,
-- cool ambient for blue shadows, warm outdoor fill, and light haze so the far map keeps its colour.
E.Profiles={
 Default=palette(15.6,rgb(60,66,88),rgb(128,124,120),rgb(199,220,235),rgb(120,150,180),.28,1,rgb(104,133,145)),
 Pine=palette(15.8,rgb(60,68,86),rgb(124,124,118),rgb(205,224,234),rgb(112,140,166),.28,1,rgb(99,128,135)),
 Coast=palette(15.3,rgb(62,72,90),rgb(132,132,126),rgb(205,228,238),rgb(116,146,170),.24,.9,rgb(116,149,156)),
 Snow=palette(14.5,rgb(80,92,120),rgb(131,144,158),rgb(216,230,242),rgb(122,138,158),.30,1.2,rgb(130,155,169)),
 Ash=palette(17.2,rgb(72,64,62),rgb(129,118,112),rgb(213,198,184),rgb(128,110,100),.40,2.2,rgb(102,119,123)),
 Desert=palette(16.2,rgb(81,75,69),rgb(150,136,116),rgb(235,225,206),rgb(150,132,110),.25,1.4,rgb(126,146,147)),
}
-- Snow reflects most light: lower exposure keeps its texture and blue shadows. Ash: dimmer sun so lava glows.
E.Profiles.Snow.Exposure=-.15;E.Profiles.Ash.Brightness=2.2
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
-- Match moods: the same map at another hour or in rain. Looks only; vision and fog of war never read this.
-- Colours are pulled from the biome palette, so a snow dawn still reads as snow.
E.Moods={
 Dawn={Time=7.5,Brightness=2.35,Color=rgb(240,212,204),Decay=rgb(156,132,146),Mix=.6,Haze=.4,Tint=rgb(255,240,234),Top=rgb(120,78,60)},
 Sunset={Time=17,Brightness=2.35,Color=rgb(255,206,160),Decay=rgb(188,122,92),Mix=.6,Haze=.4,Tint=rgb(255,234,212),Top=rgb(140,78,30)},
 Rain={Brightness=1.7,Color=rgb(172,184,196),Decay=rgb(112,124,138),Mix=.75,Haze=.7,Tint=rgb(236,243,250),Top=rgb(40,44,52),Saturation=.08},
}
E.MoodChoices={
 Default={"Day","Day","Dawn","Sunset","Rain"},Pine={"Day","Day","Dawn","Sunset","Rain"},Coast={"Day","Day","Dawn","Sunset","Rain"},
 Snow={"Day","Day","Dawn","Sunset"},Desert={"Day","Day","Dawn","Sunset"},Ash={"Day"}, -- ash is already a low red sun
}
function E.pickMood(key,seed)
 local n=7;for i=1,#seed do n=(n*31+string.byte(seed,i))%2147483647 end
 local list=E.MoodChoices[key]or E.MoodChoices.Default;return list[n%#list+1]
end
-- Same answer on every client: server, round and map. Story and siege maps keep their authored light.
function E.mood(scene)
 local name=tostring(scene and scene:GetAttribute("RTS_MapName")or"")
 if not scene or name:find("^Story")or name:find("^Siege")then return "Day"end
 return E.pickMood(E.profileKey(scene),game.JobId..":"..tostring(script.Parent:GetAttribute("RTS_RoundEpoch"))..":"..name)
end
local authored={"RTS_LobbyClockTime74","RTS_LobbyBrightness74","RTS_LobbyAmbient112","RTS_LobbyOutdoor112","RTS_LobbyAtmosphere74"}
local lightProperties={"ClockTime","GeographicLatitude","Brightness","Ambient","OutdoorAmbient","ColorShift_Top","ColorShift_Bottom","EnvironmentDiffuseScale","EnvironmentSpecularScale","ExposureCompensation","GlobalShadows","ShadowSoftness"}
local function numeric(value,fallback,min,max)
 return typeof(value)=="number"and value==value and math.clamp(value,min,max)or fallback
end
local function color(value,fallback)return typeof(value)=="Color3"and value or fallback end
function E.settings(scene,lobby)
 local key=E.profileKey(scene);local p=E.Profiles[key]
 -- battle fill is 12% under the palette so shaded voxel faces separate from lit ones (visual audit 2026-12)
 local v={Key=key,Time=p.Time,Brightness=p.Brightness or 2.6,Ambient=p.Ambient,Outdoor=p.Outdoor:Lerp(Color3.new(0,0,0),.12),Density=p.Density}
 local mood=not lobby and E.Moods[E.mood(scene)]
 if mood then
  v.Mood=mood;v.Time=mood.Time or v.Time;v.Brightness=math.min(mood.Brightness,v.Brightness)
  p=table.clone(p);p.Color=p.Color:Lerp(mood.Color,mood.Mix);p.Decay=p.Decay:Lerp(mood.Decay,mood.Mix);p.Haze+=mood.Haze
 end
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
 local signature=tostring(scene:GetAttribute("RTS_Biome"))..":"..tostring(lobby)..":"..tostring(quality)..":"..tostring(reduced)..":"..(lobby and""or E.mood(scene))
 if lobby then for _,key in authored do signature..=":"..tostring(scene:GetAttribute(key))end end
 if not force and self.Scene==scene and self.Signature==signature then return end
 local first=not self.Scene;self.Scene=scene;self.Signature=signature
 local v,p=E.settings(scene,lobby);self:remember(Lighting,lightProperties);local mood=v.Mood or{}
 local citadel=lobby and scene:GetAttribute("RTS_UpperCitadel171")==true
 Lighting.GlobalShadows=true;Lighting.ShadowSoftness=citadel and .3 or .2
 self:transition(Lighting,{ClockTime=citadel and math.min(18,v.Time+.49)or v.Time,Brightness=v.Brightness,
  Ambient=v.Ambient,OutdoorAmbient=v.Outdoor,ColorShift_Top=lobby and rgb(70,50,24)or mood.Top or rgb(120,85,40),
  ColorShift_Bottom=rgb(0,0,0),EnvironmentDiffuseScale=lobby and 1 or .6,EnvironmentSpecularScale=lobby and .35 or .5,
  GeographicLatitude=lobby and 0 or 20,ExposureCompensation=citadel and .14 or lobby and 0 or(p.Exposure or 0)},first or reduced)
 local a=self:effect("Atmosphere","Atmosphere",{"Density","Offset","Color","Decay","Haze","Glare"})
 self:transition(a,{Density=v.Density,Offset=lobby and .12 or .2,Color=lobby and rgb(196,205,218)or p.Color,Decay=lobby and rgb(122,136,164)or p.Decay,Haze=p.Haze,Glare=lobby and .35 or 0},first or reduced)
 local grade=self:effect("ColorCorrectionEffect","IronvaleGrade",{"Enabled","Brightness","Contrast","Saturation","TintColor"})
 grade.Enabled=true;self:transition(grade,{Brightness=0,Contrast=lobby and .05 or .18,Saturation=lobby and-.08 or mood.Saturation or .16,TintColor=lobby and rgb(255,248,236)or mood.Tint or rgb(255,247,235)},first or reduced) -- warm afternoon grade
 local bloom=self:effect("BloomEffect","Bloom",{"Enabled","Intensity","Size","Threshold"})
 bloom.Enabled=quality~="Low";bloom.Intensity=lobby and .4 or v.Key=="Ash"and .55 or .42;bloom.Size=lobby and 28 or 24;bloom.Threshold=lobby and 1.4 or 1.15 -- only lit windows, fire and highlights glow
 -- Diorama focus: in battle (not on Low), the far map softens so the fight under the camera reads like a miniature.
 -- The focus follows the zoom every frame; the cutscene's own focus effect takes over while it exists.
 local dof=self:effect("DepthOfFieldEffect","IronvaleFocus",{"Enabled","FarIntensity","NearIntensity","FocusDistance","InFocusRadius"})
 dof.NearIntensity=0;dof.FarIntensity=.22
 local focusOn=not lobby and quality~="Low"
 if focusOn and not self.FocusConn then
  self.FocusConn=game:GetService("RunService").RenderStepped:Connect(function()
   local cam=workspace.CurrentCamera;if not cam or not dof.Parent then return end
   local d=(cam.CFrame.Position-cam.Focus.Position).Magnitude
   dof.Enabled=Lighting:FindFirstChild("RTSCutsceneFocus")==nil
   dof.FocusDistance=math.clamp(d,10,200);dof.InFocusRadius=math.clamp(d*.6,25,50) -- Roblox limits: 200 and 50
  end)
 elseif not focusOn then
  if self.FocusConn then self.FocusConn:Disconnect();self.FocusConn=nil end
  dof.Enabled=false
 end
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
 if self.FocusConn then self.FocusConn:Disconnect();self.FocusConn=nil end
 for _,tween in self.Tweens do tween:Cancel()end
 for object,values in self.Saved do if object.Parent then for k,v in values do object[k]=v end end end
 for object in self.Created do object:Destroy()end
 table.clear(self.Saved);table.clear(self.Tweens);table.clear(self.Versions);table.clear(self.Created)
end
for key in E.Profiles do assert(E.MoodChoices[key],"RTSEnvironment134: no moods for "..key)end
return E