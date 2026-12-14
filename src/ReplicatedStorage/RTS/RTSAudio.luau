-- Local audio has a bounded voice pool so large fights cannot spawn unlimited sounds.
local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local Debris=game:GetService("Debris")
local Audio={}
-- Battle SFX: free Creator Store sounds from Roblox's licensed Pro Sound Effects library (the earlier
-- ElevenLabs takes were made on the free plan, which doesn't cover commercial use). Each list picks a random take.
local SFX={
 Blast={"rbxassetid://9125869504","rbxassetid://9125869138"},     -- Rock Hitting Rock Impact Debris 6 / 3
 ArrowHit={"rbxassetid://9113162981","rbxassetid://9113162463"},  -- Arrow In And Hit 6 / 10
 Clang={"rbxassetid://9119747120","rbxassetid://9119747138"},     -- Sword Impact 102 / 202
 Fall={"rbxassetid://9113469292","rbxassetid://9113470178"},      -- Body Fall 1 / Body Fall Heavy 3
 Bow={"rbxassetid://9113166206","rbxassetid://9113166218"},       -- Arrow Out Whooshing Pass By 1 / 2
 MagicHit={"rbxassetid://9114159981","rbxassetid://9114157694"},  -- Doppler Whooshes Crackly Airy Bursts 3 / 1
}
Audio.SFX=SFX
Audio.__index=Audio
function Audio.new()
 if Audio.Current then return Audio.Current end
 local self=setmetatable({Last={},Voices=0},Audio);Audio.Current=self
 local p=Players.LocalPlayer
 local music=SoundService:FindFirstChild("Ravensmoor Keep")
 local ambience=SoundService:FindFirstChild("River Ambience")
 local function update()
  if music then
   music.Looped=true;music.Volume=(p:GetAttribute("RTS_MusicVolume")or .35)*.65
   if music.Volume>0 and not music.IsPlaying then music:Play()elseif music.Volume==0 then music:Stop()end
  end
  if ambience then
   ambience.Looped=true;ambience.Volume=(p:GetAttribute("RTS_SfxVolume")or .65)*.12
   local map=workspace:FindFirstChild("RTSMap")
   local water=map and(map:GetAttribute("RTS_WaterCount")or 0)>0
   if p:GetAttribute("RTS_MatchPhase")=="Playing"and water and ambience.Volume>0 then
    if not ambience.IsPlaying then ambience:Play()end
   else ambience:Stop()end
  end
 end
 -- Missing/delayed audio must never block world replication or client readiness.
 SoundService.ChildAdded:Connect(function(o)
  if o:IsA("Sound")then
   if o.Name=="Ravensmoor Keep"then music=o;update()
   elseif o.Name=="River Ambience"then ambience=o;update()end
  end
 end)
 workspace.ChildAdded:Connect(function(o)if o.Name=="RTSMap"then task.defer(update)end end)
 for _,attr in ipairs({"RTS_MusicVolume","RTS_SfxVolume","RTS_MatchPhase"}) do p:GetAttributeChangedSignal(attr):Connect(update) end
 local function bind(o)
  if o:IsA("GuiButton") then o.Activated:Connect(function() self:play("Command") end) end
 end
 local gui=p:WaitForChild("PlayerGui");for _,o in ipairs(gui:GetDescendants()) do bind(o) end;gui.DescendantAdded:Connect(bind)
 p:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function() if p:GetAttribute("RTS_MatchPhase")=="Results" then self:play("Result") end end)
 update();return self
end
function Audio:play(kind,position)
 -- Production has visual confirmation; horns are reserved for horn abilities.
 if kind=="Construction"or kind=="Recruit"or kind=="Upgrade"then return end
 local spell=string.sub(kind,1,6)=="Spell_"
 local horn=kind=="Warhorn"or kind=="FieldHorn"
 -- Battle sounds are heard only near where the camera looks, and quieter when zoomed out.
 local gain=1
 local cam=workspace.CurrentCamera
 if position and cam then
  local focus=cam.Focus.Position;local zoom=(cam.CFrame.Position-focus).Magnitude
  local radius=(55+zoom*.25)*((horn or kind=="Result")and 2 or 1)
  local d=Vector2.new(position.X-focus.X,position.Z-focus.Z).Magnitude
  if d>radius then return end
  gain=(1-d/radius)*math.clamp(1.3-zoom/150,.3,1)
  if gain<.04 then return end
 end
 local profiles={
  Command={Cooldown=.22,Volume=.16,Pitch=1},
  Invalid={Cooldown=.7,Volume=.14,Pitch=.75},
  Blade={Cooldown=.20,Volume=.12,Pitch=1.12,Source="Sword Impact",Assets=SFX.Clang},
  Bow={Cooldown=.22,Volume=.09,Pitch=1,Source="Sword Impact",Assets=SFX.Bow}, -- bowstring twang on release; the old pitched sword ting while unuploaded
  Cavalry={Cooldown=.28,Volume=.17,Pitch=.88,Source="Sword Impact",Assets=SFX.Clang},
  Clash={Cooldown=1.5,Volume=.26,Pitch=.85,Assets=SFX.Clang,Only=true}, -- first contact of two lines: a lower, louder clang
  Siege={Cooldown=.65,Volume=.20,Pitch=.58,Source="Sword Impact"},
  Magic={Cooldown=.40,Volume=.12,Pitch=1.45,Source="Warhorn Signal"},
  Healing={Cooldown=2.5,Volume=.07,Pitch=1.65},
  Immobilized={Cooldown=.7,Volume=.10,Pitch=.8},
  Theft={Cooldown=2,Volume=.09,Pitch=1.3},
  Research={Cooldown=1.2,Volume=.08,Pitch=1.3},
  Work={Cooldown=.65,Volume=.07,Pitch=1.1,Source="Sword Impact"},
  Blast={Cooldown=.18,Volume=.26,Pitch=.92,Asset="rbxasset://sounds/impact_explosion_03.mp3",Assets=SFX.Blast}, -- siege landing (RTSBattleFX); the fallback file ships with every client
  ArrowHit={Cooldown=.12,Volume=.08,Pitch=1,Assets=SFX.ArrowHit,Only=true}, -- arrow/bolt landing (RTSBattleFX)
  MagicHit={Cooldown=.25,Volume=.16,Pitch=1,Assets=SFX.MagicHit,Only=true}, -- wizard fire orb landing (RTSBattleFX)
  Fall={Cooldown=.30,Volume=.12,Pitch=1,Assets=SFX.Fall,Only=true}} -- unit death (RTSBattleFX)
 local profile=profiles[kind]
 if profile and profile.Only and #profile.Assets==0 then return end -- new cue with nothing uploaded yet: stay silent
 local now=os.clock();local cooldown=profile and profile.Cooldown or horn and 5 or(kind=="Impact"and .16 or(kind=="Construction"or kind=="Upgrade"or kind=="Recruit")and 1.2 or .16)
 if self.Voices>=8 or now-(self.Last[kind] or -math.huge)<cooldown then return end
 local volume=Players.LocalPlayer:GetAttribute("RTS_SfxVolume") or 0.65;if volume<=0 then return end
 self.Last[kind]=now;self.Voices+=1
 local source=profile and profile.Source and SoundService:FindFirstChild(profile.Source)or(horn or kind=="Upgrade")and SoundService:FindFirstChild("Warhorn Signal")or((kind=="Impact"or kind=="Construction"or kind=="Recruit")and SoundService:FindFirstChild("Sword Impact"))
 local sound=source and source:Clone() or Instance.new("Sound")
 sound.Name="Ironvale_"..kind;sound.Looped=false
 if not source then sound.SoundId=spell and "rbxassetid://9116395089" or kind=="Result"and "rbxassetid://16480570986" or "rbxasset://sounds/button.wav" end -- sparkle / chime from Roblox's licensed library (same as the pet chest), not the electronic ping
 sound.Volume=volume*(spell and .14 or horn and .18 or(kind=="Impact"and .28 or .3))
 if kind=="Upgrade"or kind=="Construction"or kind=="Recruit"then sound.Volume=volume*.1 end
 sound.PlaybackSpeed=kind=="FieldHorn"and 1.15 or(kind=="Warhorn"and .9 or(kind=="Impact"and .9+math.random()*.2 or 1))
 if kind=="Construction"then sound.PlaybackSpeed=.75 elseif kind=="Upgrade"then sound.PlaybackSpeed=1.2 elseif kind=="Recruit"then sound.PlaybackSpeed=1.35 end
 if profile then sound.Volume=volume*profile.Volume;sound.PlaybackSpeed=profile.Pitch end
 local takes=profile and profile.Assets
 local asset=takes and #takes>0 and takes[math.random(#takes)]or profile and profile.Asset
 if asset then sound.SoundId=asset;sound.PlaybackSpeed=profile.Pitch*(.9+math.random()*.2)end
 if kind=="Magic"or kind=="Healing"then local eq=Instance.new("EqualizerSoundEffect");eq.LowGain=-4;eq.MidGain=-2;eq.HighGain=-9;eq.Parent=sound end
 if spell then sound.PlaybackSpeed=string.find(kind,"Meteor",1,true)and .55 or string.find(kind,"Frost",1,true)and 1.25 or string.find(kind,"Healing",1,true)and .85 or 1.05 end
 sound.Volume*=gain
 local anchor
 if position then
  -- Spatial only for left/right panning; the distance fade is the gain above, so Roblox rolloff stays flat.
  anchor=Instance.new("Part");anchor.Name="SoundPoint";anchor.Anchored=true;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Transparency=1;anchor.Size=Vector3.new(0.1,0.1,0.1);anchor.Position=position;anchor.Parent=workspace
  sound.RollOffMode=Enum.RollOffMode.Linear;sound.RollOffMinDistance=1000;sound.RollOffMaxDistance=1001;sound.Parent=anchor
 else sound.Parent=SoundService end
 sound:Play()
 local cleaned=false
 local function cleanup()
  if cleaned then return end;cleaned=true
  if anchor then anchor:Destroy()else sound:Destroy()end;self.Voices=math.max(0,self.Voices-1)
 end
 sound.Ended:Once(cleanup)
 task.delay(horn and 8 or(takes and #takes>0)and 2 or 3,cleanup) -- library takes run 2-3 s; free the voice by 2 s
end
function Audio:attack(kind,position)
 local C=require(script.Parent.Constants);local d=kind and C.Units[kind];if not d then return end
 local cue=d.CombatClass=="Siege"or d.MovementLayer=="Sea"and(d.AttackDamage or 0)>20
 local name=cue and"Siege"or d.Ranged and"Bow"or d.CombatClass=="Cavalry"and"Cavalry"or"Blade"
 if kind=="Wizard"or kind=="Wyvern"then name="Magic"end
 self:play(name,position)
 return name
end

return Audio
