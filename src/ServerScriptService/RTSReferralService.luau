-- Friend referral rewards (server). Owned by RTSProfileService; never trusts the client.
-- * The inviter comes from Player:GetJoinData().ReferredByPlayerId (set by Roblox for in-game invites).
-- * Invited friend: welcome gift once, on a brand-new profile.
-- * Once the friend finishes a qualifying match, their id is appended to a cross-server ledger keyed by
--   the inviter. The inviter's server pulls that ledger on load and every minute and pays each new
--   recruit once (Data.Referral.Recruits makes it idempotent, so a lost save only re-pays nothing).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Rules = require(game.ReplicatedStorage.RTS.RTSReferral190)

local Service = {}
Service.__index = Service

local function memoryStore()
	local values = {}
	local function copy(v)
		if typeof(v) ~= "table" then
			return v
		end
		local r = {}
		for k, x in pairs(v) do
			r[k] = copy(x)
		end
		return r
	end
	return {
		GetAsync = function(_, key)
			return copy(values[key])
		end,
		UpdateAsync = function(_, key, transform)
			local updated = transform(copy(values[key]))
			if updated == nil then
				return nil
			end
			values[key] = copy(updated)
			return copy(updated)
		end,
	}
end

local function ledgerStore()
	if RunService:IsStudio() and game.GameId == 0 then
		return memoryStore() -- unpublished local copy: no DataStore access
	end
	return DataStoreService:GetDataStore(RunService:IsStudio() and "RTS_Referrals_Studio_v1" or "RTS_Referrals_v1")
end

function Service.new(profiles, options)
	options = options or {}
	local self = setmetatable({ PS = profiles, Store = options.Store or ledgerStore(), Pulling = {} }, Service)
	task.spawn(function()
		while true do
			task.wait(options.PollSeconds or 60)
			for _, p in ipairs(Players:GetPlayers()) do
				task.spawn(self.pull, self, p)
			end
		end
	end)
	if RunService:IsStudio() then
		-- Studio-only test hook (real invites need two accounts on a published place).
		-- Invoke("Join", userId, referrerId, treatAsNew) / ("Credit", recruitUserId, referrerId) / ("Pull", userId)
		local hook = game.ServerStorage:FindFirstChild("RTSReferralTest190") or Instance.new("BindableFunction")
		hook.Name = "RTSReferralTest190"
		hook.Parent = game.ServerStorage
		hook.OnInvoke = function(action, a, b, c)
			if action == "Join" then
				local p = Players:GetPlayerByUserId(a)
				return p and self:welcome(p, b, c == true)
			elseif action == "Credit" then
				return self:appendRecruit(b, a)
			elseif action == "Pull" then
				local p = Players:GetPlayerByUserId(a)
				return p and self:pull(p)
			end
		end
	end
	return self
end

local function ready(profile)
	return profile and profile.Loaded and not profile.Released and not profile.Closing and profile.Status == "Ready"
end

local function notify(p, text)
	p:SetAttribute("RTS_ReferralNotice190", text .. "|" .. tostring(os.clock()))
end

function Service:touch(p, profile)
	profile.Revision = (profile.Revision or 0) + 1
	self.PS:publish(p)
	task.spawn(function()
		self.PS:save(p, false)
	end)
end

-- Called once the profile has loaded.
function Service:onReady(p)
	local ok, joinData = pcall(function()
		return p:GetJoinData()
	end)
	local referrer = ok and typeof(joinData) == "table" and joinData.ReferredByPlayerId or nil
	if referrer ~= nil then
		self:welcome(p, referrer, false)
	end
	self:pull(p)
end

-- treatAsNew is only reachable from the Studio test hook.
function Service:welcome(p, referrerId, treatAsNew)
	local profile = self.PS.Profiles[p.UserId]
	if not ready(profile) then
		return false
	end
	local d = profile.Data
	d.Referral = Rules.normalize(d.Referral)
	local probe = treatAsNew and { Matches = 0 } or d
	if not Rules.canWelcome(d.Referral, probe, referrerId, p.UserId) then
		return false
	end
	d.Referral.By = referrerId
	d.Referral.Welcomed = true
	d.Progression.Gold = math.min(100000000, (d.Progression.Gold or 0) + Rules.InviteeGold)
	d.Progression.LifetimeGold = math.min(100000000, (d.Progression.LifetimeGold or 0) + Rules.InviteeGold)
	notify(p, "Welcome! A friend invited you: +" .. Rules.InviteeGold .. " Royal Gold. Finish your first match to reward them too.")
	self:touch(p, profile)
	return true
end

-- Appends a recruit to the inviter's ledger. Returns true once the id is stored.
function Service:appendRecruit(referrerId, recruitId)
	if not Rules.validUserId(referrerId) or not Rules.validUserId(recruitId) or referrerId == recruitId then
		return false
	end
	local entry = "u" .. tostring(recruitId)
	local ok, result = pcall(function()
		return self.Store:UpdateAsync("r_" .. tostring(referrerId), function(old)
			old = typeof(old) == "table" and old or {}
			local list = typeof(old.Recruits) == "table" and old.Recruits or {}
			if table.find(list, entry) then
				return nil -- already recorded; nothing to write
			end
			if #list >= Rules.LedgerLimit then
				return nil
			end
			table.insert(list, entry)
			return { Recruits = list }
		end)
	end)
	if not ok then
		warn("[RTS REFERRAL] Ledger write deferred:", result)
		return false
	end
	return true -- nil result means it was already recorded or the ledger is full; both are final
end

-- Called after a qualifying match. Credits the inviter once.
function Service:matchQualified(p)
	local profile = self.PS.Profiles[p.UserId]
	if not ready(profile) then
		return
	end
	local d = profile.Data
	d.Referral = Rules.normalize(d.Referral)
	if not d.Referral.By or d.Referral.Credited then
		return
	end
	task.spawn(function()
		if not self:appendRecruit(d.Referral.By, p.UserId) then
			return -- retried after the next qualifying match
		end
		if self.PS.Profiles[p.UserId] == profile then
			d.Referral.Credited = true
			profile.Revision = (profile.Revision or 0) + 1
		end
		local inviter = Players:GetPlayerByUserId(d.Referral.By)
		if inviter then
			self:pull(inviter)
		end
	end)
end

-- Pays any recruits recorded in this player's ledger that the profile has not seen yet.
function Service:pull(p)
	if self.Pulling[p] then
		return false
	end
	local profile = self.PS.Profiles[p.UserId]
	if not ready(profile) then
		return false
	end
	self.Pulling[p] = true
	local ok, ledger = pcall(function()
		return self.Store:GetAsync("r_" .. tostring(p.UserId))
	end)
	self.Pulling[p] = nil
	if not ok then
		warn("[RTS REFERRAL] Ledger read deferred:", ledger)
		return false
	end
	if self.PS.Profiles[p.UserId] ~= profile or not ready(profile) then
		return false
	end
	local d = profile.Data
	d.Referral = Rules.normalize(d.Referral)
	local reward = Rules.credit(
		d.Referral,
		d.Cosmetics,
		d.Progression,
		typeof(ledger) == "table" and ledger.Recruits or {},
		p.UserId,
		os.time()
	)
	if not reward then
		return false
	end
	local parts = { "+" .. reward.Gold .. " Royal Gold" }
	if #reward.Crests > 0 then
		parts[#parts + 1] = "the Recruiter's Laurel crest"
	end
	if #reward.Titles > 0 then
		parts[#parts + 1] = "the title Banner Recruiter"
	end
	notify(
		p,
		(reward.Recruits == 1 and "A friend you invited" or (reward.Recruits .. " friends you invited"))
			.. " finished their first match: "
			.. table.concat(parts, ", ")
			.. "!"
	)
	self:touch(p, profile)
	return reward
end

return Service
