-- Pass 216: live-tunable values through ConfigService (Creator Hub -> Configs). Server only.
-- Every key has a default here, so the game behaves exactly as before until the owner publishes a value, and a
-- published value of the wrong type is ignored. Global values refresh as soon as Roblox says new ones are available.
-- Player values (forPlayer) are what experiments use: the first read enrolls that player, so read them only at the
-- moment the player reaches the tested feature.
local ConfigService=game:GetService("ConfigService")
local Players=game:GetService("Players")
local L={}
L.Defaults={
 TutorialVariant="FightFirst",   -- pass 231: two Swordsmen and early scouts; A/B hook: "Classic" or "FightFirst"; sent to the client as RTS_TutorialVariant216
 CoPlayXPBonus=0.5,              -- extra Season XP share when a Roblox friend played the same match (0 = off)
 WeeklySiegeEnabled=true,        -- scheduled weekly live siege (RTSLive216)
 WeeklySiegeWeekday=7,           -- 1 = Monday ... 7 = Sunday, UTC
 WeeklySiegeHourUTC=18,          -- start hour, UTC
 WeeklySiegeMinutes=60,          -- how long the event window stays open
 FeaturedModeEnabled=true,       -- weekly rotating limited-time mode
 FeaturedModeXPMultiplier=2,     -- Season XP multiplier in the featured mode
 ShopRotationEnabled=true,       -- daily rotating cosmetic shop (RTSLive216 deals)
 ShopRotationSize=4,             -- items on sale per day
 ClanGoalEnabled=true,           -- weekly clan goal (RTSLive216)
 ClanGoalTarget=3000,            -- clan XP needed to fill the weekly chest
 RatingPromptEnabled=true,       -- ask for a rating after a win (RTSLive216)
 ReturnerDays=7,                 -- away this many days -> welcome-back Royal Gold (RTSLive216.welcome)
 ReturnerGold=150,
 WhatsNewId="",                  -- change it (e.g. "2026-12-pets") to show WhatsNew once to every player
 WhatsNew="",
}
local global=nil
local function load()
 local ok,snap=pcall(function()return ConfigService:GetConfigAsync()end)
 if not ok or not snap then return nil end
 snap.UpdateAvailable:Connect(function()pcall(function()snap:Refresh()end)end)
 return snap
end
local function typed(value,default)
 if value==nil or typeof(value)~=typeof(default)then return default end
 if typeof(value)=="number"and value~=value then return default end
 return value
end
-- A global value (the same for every player). Never enrolls anyone in an experiment.
function L.get(key)
 local default=L.Defaults[key];assert(default~=nil,"unknown live config key "..tostring(key))
 if global==nil then global=load()or false end
 if not global then return default end
 local ok,value=pcall(function()return global:GetValue(key)end)
 return typed(ok and value or nil,default)
end
-- A per-player value (enrolls the player in a running experiment on that key). Yields on the first call per player.
local snapshots={}
function L.forPlayer(player,key)
 local default=L.Defaults[key];assert(default~=nil,"unknown live config key "..tostring(key))
 local snap=snapshots[player]
 if snap==nil then
  local ok,s=pcall(function()return ConfigService:GetConfigForPlayerAsync(player)end)
  snap=ok and s or false
  if player.Parent==Players then snapshots[player]=snap end
 end
 if not snap then return default end
 local ok,value=pcall(function()return snap:GetValue(key)end)
 return typed(ok and value or nil,default)
end
Players.PlayerRemoving:Connect(function(p)snapshots[p]=nil end)
-- Tutorial A/B hook: call when a player starts the guided opening. Sets RTS_TutorialVariant216 once, off-thread.
function L.tutorialVariant(player)
 if player:GetAttribute("RTS_TutorialVariant216")~=nil then return end
 player:SetAttribute("RTS_TutorialVariant216",L.Defaults.TutorialVariant)
 task.spawn(function()
  local v=L.forPlayer(player,"TutorialVariant")
  if v~="Classic"and v~="FightFirst"then v=L.Defaults.TutorialVariant end
  if player.Parent==Players then player:SetAttribute("RTS_TutorialVariant216",v)end
 end)
end
return L
