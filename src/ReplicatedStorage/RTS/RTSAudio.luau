-- Local audio has a bounded voice pool so large fights cannot spawn unlimited sounds.
-- Every asset is from Roblox's licensed library (Pro Sound Effects, APM Music) or ships with the client.
local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local TweenService=game:GetService("TweenService")
local Audio={}
Audio.__index=Audio
-- Each list picks a random take.
local SFX={
 Blast={9125869504,9125869138},      -- rock hitting rock, debris
 ArrowHit={9113162981,9113162463},   -- arrow in and hit
 Clang={9119747120,9119747138},      -- sword impact
 Fall={9113469292,9113470178},       -- body fall
 Bow={9113166206,9113166218},        -- arrow out, whoosh
 MagicHit={9114159981,9114157694},   -- crackly airy burst
 Snap={9119215650,9119215940},       -- slingshot firing snap
 Whoosh={9120728815},                -- heavy whoosh
 Creak={9125407239},                 -- wood under tension
 Thud={9113225986,9113225979},       -- giant axe on wood
 Splinter={9120801590},              -- wood break
 Yell={9125905743,9125905929,9125905021}, -- running, yelling
 Horn={9114821239},HornShort={9114821071},
 Coins={9113849492,9113849445},Pouch={9113849651},
 Draw={9119751240,9119750762},       -- blade whipped out
 Hammer={9114756916,9114756156},Anvil={9113447467},
 Page={9118835650},Chime={9116395089},
 Collapse={9120479831},              -- wall crash
}
for _,list in SFX do for i,id in list do list[i]="rbxassetid://"..id end end
Audio.SFX=SFX
local function one(id)return{"rbxassetid://"..id}end

-- Volume is before the player's setting. Life cuts long takes (with a fade). Then={cue,delay}: a second layer.
local CUES={
 Command={Cooldown=.22,Volume=.16,Takes={"rbxasset://sounds/button.wav"},Exact=true},
 Invalid={Cooldown=.7,Volume=.14,Pitch=.75,Takes={"rbxasset://sounds/button.wav"},Exact=true},
 Blade={Cooldown=.2,Volume=.12,Pitch=1.12,Takes=SFX.Clang},
 Cavalry={Cooldown=.28,Volume=.17,Pitch=.88,Takes=SFX.Clang},
 Bow={Cooldown=.22,Volume=.1,Takes=SFX.Bow},
 Magic={Cooldown=.4,Volume=.1,Pitch=1.2,Takes=SFX.MagicHit},
 Clash={Cooldown=1.5,Volume=.26,Pitch=.85,Takes=SFX.Clang,Then={"Roar",.1}}, -- first contact of two lines
 Roar={Cooldown=9,Volume=.2,Pitch=.85,Takes=SFX.Yell,Then={"Roar2",.25}},
 Roar2={Cooldown=9,Volume=.16,Pitch=.72,Takes=SFX.Yell},
 -- a throw: the arm snaps free, the stone whooshes away, the frame creaks as it settles
 Siege={Cooldown=.5,Volume=.26,Pitch=.6,Takes=SFX.Snap,Then={"SiegeWhoosh",.06}},
 SiegeWhoosh={Cooldown=.3,Volume=.24,Pitch=.7,Takes=SFX.Whoosh,Then={"SiegeCreak",.3}},
 SiegeCreak={Cooldown=.3,Volume=.16,Pitch=.65,Takes=SFX.Creak},
 Cannon={Cooldown=.5,Volume=.24,Pitch=1.25,Takes=SFX.Blast},
 RamHit={Cooldown=.3,Volume=.34,Pitch=.7,Takes=SFX.Thud,Then={"RamSplinter",.04}},
 RamSplinter={Cooldown=.3,Volume=.18,Pitch=.85,Takes=SFX.Splinter},
 Blast={Cooldown=.18,Volume=.28,Pitch=.92,Takes=SFX.Blast},
 Collapse={Cooldown=.6,Volume=.3,Pitch=.85,Takes=SFX.Collapse,Life=6},
 ArrowHit={Cooldown=.12,Volume=.08,Takes=SFX.ArrowHit},
 MagicHit={Cooldown=.25,Volume=.16,Takes=SFX.MagicHit},
 Fall={Cooldown=.3,Volume=.12,Takes=SFX.Fall},
 Mirror={Cooldown=.12,Volume=.2,Pitch=1.7,Takes=SFX.Clang}, -- Mirror Guard reflection: a high, ringing clang
 Impact={Cooldown=.16,Volume=.1,Pitch=.95,Takes=SFX.Clang},
 Healing={Cooldown=2.5,Volume=.07,Pitch=1.2,Takes=SFX.Chime},
 Immobilized={Cooldown=.7,Volume=.14,Pitch=.9,Takes=SFX.Creak},
 Theft={Cooldown=2,Volume=.12,Takes=SFX.Coins},
 Work={Cooldown=.65,Volume=.07,Takes=SFX.Hammer,Life=1.2},
 Ping={Cooldown=.5,Volume=.2,Pitch=1.1,Takes=SFX.Chime,Reach=2},
 Warhorn={Cooldown=5,Volume=.22,Pitch=.9,Takes=SFX.Horn,Reach=2,Life=6},
 FieldHorn={Cooldown=5,Volume=.2,Pitch=1.1,Takes=SFX.Horn,Reach=2,Life=6},
 -- interface and town
 Claim={Cooldown=.3,Volume=.34,Takes=SFX.Coins,Then={"Sparkle",.12}},
 Sparkle={Cooldown=.3,Volume=.2,Takes=SFX.Chime},
 Buy={Cooldown=.3,Volume=.36,Takes=SFX.Pouch},
 Recruit={Cooldown=1.2,Volume=.12,Pitch=1.05,Takes=SFX.Draw},
 Construction={Cooldown=1.2,Volume=.2,Takes=SFX.Hammer,Life=1.6,Then={"BuiltChime",.5}},
 BuiltChime={Cooldown=1.2,Volume=.12,Takes=SFX.Chime},
 Upgrade={Cooldown=1.2,Volume=.18,Takes=SFX.Anvil,Then={"BuiltChime",.25}},
 Research={Cooldown=1.2,Volume=.22,Takes=SFX.Page,Then={"Sparkle",.3}},
 Result={Cooldown=2,Volume=.3,Takes={"rbxassetid://16480570986"}},
}
-- Spells: a gathering sound while the warning ring fills, then the hit. Zone spells only have the hit.
local SPELLS={
 Lightning={Warning={Takes=one(9116281189),Volume=.2},Hit={Takes=one(9120016256),Volume=.42,Life=6,Exact=true,Then={"Spell_LightningCrack",0}}},
 Cinder={Warning={Takes=one(9114446852),Volume=.24,Pitch=.85},Hit={Takes=one(9114439216),Volume=.36,Life=6}},
 Meteor={Warning={Takes=one(9114428742),Volume=.36,Pitch=.8,Life=6},Hit={Takes=one(9114224354),Volume=.46,Life=7,Exact=true,Then={"Blast",.03}}},
 FrostNova={Hit={Takes={"rbxassetid://9114855870","rbxassetid://9114856016"},Volume=.36,Then={"Spell_FrostCrackle",.3}}},
 Rally={Hit={Takes=SFX.Horn,Volume=.26,Pitch=1.15,Life=5}},
 BattleCry={Hit={Takes=SFX.HornShort,Volume=.24,Then={"Roar",.4}}},
 Mending={Hit={Takes=SFX.Chime,Volume=.34}},
 HealingAura={Hit={Takes=one(9116395179),Volume=.32,Life=5}},
 SiegeBreaker={Warning={Takes=one(9125647212),Volume=.34,Pitch=.6,Life=6},Hit={Takes=one(9120838475),Volume=.42,Life=7,Exact=true,Then={"Blast",0}}},
}
for id,def in SPELLS do for phase,cue in def do
 cue.Cooldown=.3;cue.Reach=1.6;cue.Priority=true
 if phase=="Warning"then CUES["Spell_"..id.."Warning"]=cue else CUES["Spell_"..id.."Impact"]=cue;CUES["Spell_"..id.."Zone"]=cue end
end end
CUES.Spell_LightningCrack={Cooldown=.3,Volume=.3,Takes=one(9126082854),Reach=1.6,Priority=true,Life=5}
CUES.Spell_FrostCrackle={Cooldown=.3,Volume=.24,Takes=one(9114858583),Reach=1.6,Priority=true,Life=4}
Audio.Cues=CUES
for name,cue in CUES do assert(cue.Takes and #cue.Takes>0 and cue.Volume and(not cue.Then or CUES[cue.Then[1]]),"RTSAudio: bad cue "..name)end

-- Music. Every list plays in a random order; the lobby theme is authored in SoundService.
local MUSIC={
 Calm={Volume=.6,1847223700,1847223666,1838165833},              -- lute duet, medieval market, Polish lute
 Battle={Volume=.75,1838617399,1848089099,1846664364,1843066537}, -- Drums Of War, Siege And Conquest (2), March To War
}
local STING={Won=1836473398,Lost=1848015959} -- Victory Fanfare Sting, The Fallen Hero
local HOT,COLD,HEAT_MAX=5,1,9 -- fighting near the camera: music turns to battle at HOT, back to calm below COLD (~12 s later)

function Audio.new()
 if Audio.Current then return Audio.Current end
 local self=setmetatable({Last={},Voices=0,Heat=0},Audio);Audio.Current=self
 local p=Players.LocalPlayer
 local ambience=SoundService:FindFirstChild("River Ambience")
 local function update()
  if not ambience then return end
  ambience.Looped=true;ambience.Volume=(p:GetAttribute("RTS_SfxVolume")or .65)*.12
  local map=workspace:FindFirstChild("RTSMap")
  local water=map and(map:GetAttribute("RTS_WaterCount")or 0)>0
  if p:GetAttribute("RTS_MatchPhase")=="Playing"and water and ambience.Volume>0 then
   if not ambience.IsPlaying then ambience:Play()end
  else ambience:Stop()end
 end
 -- Missing/delayed audio must never block world replication or client readiness.
 SoundService.ChildAdded:Connect(function(o)if o:IsA("Sound")and o.Name=="River Ambience"then ambience=o;update()end end)
 workspace.ChildAdded:Connect(function(o)if o.Name=="RTSMap"then task.defer(update)end end)
 for _,attr in {"RTS_SfxVolume","RTS_MatchPhase"}do p:GetAttributeChangedSignal(attr):Connect(update)end
 update()
 task.spawn(function()self:music()end)
 local function bind(o)
  if o:IsA("GuiButton")then o.Activated:Connect(function()self:play("Command")end)end
 end
 local gui=p:WaitForChild("PlayerGui");for _,o in gui:GetDescendants()do bind(o)end;gui.DescendantAdded:Connect(bind)
 return self
end

-- One loop owns all music: it picks the wanted track and cross-fades towards it.
function Audio:music()
 local p=Players.LocalPlayer
 local decks={}
 for name,list in MUSIC do
  local s=Instance.new("Sound");s.Name="Ironvale "..name.." music";s.Volume=0;s.Parent=SoundService
  local n=math.random(#list)
  local function load()s.SoundId="rbxassetid://"..list[n]end
  load();decks[name]={Sound=s,Gain=list.Volume}
  s.Ended:Connect(function()n=n%#list+1;load();s:Play()end)
 end
 while true do
  local dt=task.wait(.1)
  local theme=SoundService:FindFirstChild("Ravensmoor Keep")
  if theme and not decks.Lobby then theme.Looped=true;theme.Volume=0;decks.Lobby={Sound=theme,Gain=.65}end
  self.Heat=math.max(0,self.Heat-dt*.65)
  local phase=p:GetAttribute("RTS_MatchPhase")
  if phase~="Playing"then self.Heat=0;self.Hot=false elseif self.Heat>=HOT then self.Hot=true elseif self.Heat<COLD then self.Hot=false end
  local want=phase=="Playing"and(self.Hot and"Battle"or"Calm")or"Lobby"
  if self.Sting and self.Sting.Parent then want=nil end
  local master=p:GetAttribute("RTS_MusicVolume")or .35
  if self.Sting then self.Sting.Volume=master*.9 end
  for name,deck in decks do
   local s=deck.Sound;local goal=name==want and master*deck.Gain or 0
   local rate=(name=="Battle"and goal>0)and .5 or .22 -- battle comes in fast, everything else drifts
   if s.Volume<goal then s.Volume=math.min(goal,s.Volume+rate*dt)else s.Volume=math.max(goal,s.Volume-rate*dt)end
   if s.Volume>.001 then if not s.IsPlaying then s:Resume();if not s.IsPlaying then s:Play()end end
   elseif s.IsPlaying then s:Pause()end
  end
 end
end
-- The match ended: a fanfare or a lament instead of the music. nil = no winner.
function Audio:result(won)
 if won==nil then self:play("Result");return end
 if self.Sting then self.Sting:Destroy()end
 local s=Instance.new("Sound");s.Name="Ironvale result music";s.SoundId="rbxassetid://"..(won and STING.Won or STING.Lost)
 s.Volume=(Players.LocalPlayer:GetAttribute("RTS_MusicVolume")or .35)*.9;s.Parent=SoundService;self.Sting=s;s:Play()
 local function stop()if self.Sting==s then self.Sting=nil end;s:Destroy()end
 s.Ended:Once(stop);task.delay(34,stop) -- also covers a track that never loads
end

-- Battle sounds are heard only near where the camera looks, and quieter when zoomed out.
local function gainAt(position,reach)
 local cam=workspace.CurrentCamera
 if not position or not cam then return 1 end
 local focus=cam.Focus.Position;local zoom=(cam.CFrame.Position-focus).Magnitude
 local radius=(55+zoom*.25)*(reach or 1)
 local d=Vector2.new(position.X-focus.X,position.Z-focus.Z).Magnitude
 if d>radius then return 0 end
 return(1-d/radius)*math.clamp(1.3-zoom/150,.3,1)
end
function Audio:play(kind,position)
 local cue=CUES[kind];if not cue then return end
 local gain=gainAt(position,cue.Reach);if gain<.04 then return end
 local now=os.clock()
 if self.Voices>=(cue.Priority and 18 or 12)or now-(self.Last[kind]or-math.huge)<cue.Cooldown then return end
 local volume=Players.LocalPlayer:GetAttribute("RTS_SfxVolume")or .65;if volume<=0 then return end
 self.Last[kind]=now;self.Voices+=1
 local sound=Instance.new("Sound");sound.Name="Ironvale_"..kind
 sound.SoundId=cue.Takes[math.random(#cue.Takes)]
 sound.PlaybackSpeed=(cue.Pitch or 1)*(cue.Exact and 1 or .92+math.random()*.16)
 sound.Volume=volume*cue.Volume*gain
 local anchor
 if position then
  -- Spatial only for left/right panning; the distance fade is the gain above, so Roblox rolloff stays flat.
  anchor=Instance.new("Attachment");anchor.Name="SoundPoint";anchor.WorldPosition=position;anchor.Parent=workspace.Terrain
  sound.RollOffMode=Enum.RollOffMode.Linear;sound.RollOffMinDistance=1000;sound.RollOffMaxDistance=1001;sound.Parent=anchor
 else sound.Parent=SoundService end
 sound:Play()
 local cleaned=false
 local function cleanup()
  if cleaned then return end;cleaned=true
  if anchor then anchor:Destroy()else sound:Destroy()end;self.Voices=math.max(0,self.Voices-1)
 end
 sound.Ended:Once(cleanup)
 local life=cue.Life or 3
 task.delay(life-.4,function()if not cleaned then TweenService:Create(sound,TweenInfo.new(.4),{Volume=0}):Play()end end)
 task.delay(life,cleanup)
 local after=cue.Then
 if after then
  if after[2]>0 then task.delay(after[2],function()self:play(after[1],position)end)else self:play(after[1],position)end
 end
end
function Audio:attack(kind,position)
 local C=require(script.Parent.Constants);local d=kind and C.Units[kind];if not d then return end
 local heavy=d.MovementLayer=="Sea"and(d.AttackDamage or 0)>20
 local name=heavy and"Cannon"or d.CombatClass=="Siege"and"Siege"or d.Ranged and"Bow"or d.CombatClass=="Cavalry"and"Cavalry"or"Blade"
 if kind=="Wizard"or kind=="Wyvern"then name="Magic"end
 if gainAt(position)>.04 then self.Heat=math.min(HEAT_MAX,self.Heat+.5)end
 if kind~="BatteringRam"then self:play(name,position)end -- the ram is heard when it hits (RamHit)
 return name
end

return Audio
