-- Friend referral rules (shared by server and client). Roblox supplies the inviter through
-- Player:GetJoinData().ReferredByPlayerId when a friend joins from an in-game invite.
-- The invited friend gets a welcome gift on a brand-new profile; the inviter is rewarded once that
-- friend finishes their first qualifying match (same rule as Royal Gold: active, at least 3 minutes).
local R = {}

R.InviteeGold = 100 -- welcome gift for the invited friend
R.RecruitGold = 150 -- for the inviter, per friend who finishes a qualifying match
R.MaxRewardedRecruits = 20 -- rewards stop after this many recruits (they are still counted)
R.LedgerLimit = 100 -- recruit ids kept per inviter in the cross-server ledger
R.Milestones = {
	{ Count = 3, Crest = "RecruiterLaurel" },
	{ Count = 5, Title = "Recruiter190" },
	{ Count = 10, Gold = 500 },
}

local function count(t)
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end

local function validUserId(v)
	return typeof(v) == "number" and v == v and v > 0 and v % 1 == 0 and v < 2 ^ 53
end
R.validUserId = validUserId

-- Profile Data.Referral. Recruits is keyed "u<userId>" (DataStores reject sparse numeric tables).
function R.normalize(raw)
	raw = typeof(raw) == "table" and raw or {}
	local state = { Recruits = {}, Welcomed = raw.Welcomed == true, Credited = raw.Credited == true }
	if validUserId(raw.By) then
		state.By = raw.By
	end
	if typeof(raw.Recruits) == "table" then
		for k, v in pairs(raw.Recruits) do
			if v == true and typeof(k) == "string" and k:match("^u%d+$") then
				state.Recruits[k] = true
			end
		end
	end
	return state
end

function R.count(state)
	return count(state.Recruits)
end

-- The joining player is "new" only on a fresh profile that has never been referred.
function R.canWelcome(state, data, referrerId, selfId)
	return validUserId(referrerId)
		and referrerId ~= selfId
		and state.By == nil
		and not state.Welcomed
		and (data.Matches or 0) == 0
end

-- Grants rewards for newly seen recruits. ledger = array of "u<id>" strings.
-- Mutates state, cosmetics and progression; returns a summary or nil when nothing changed.
function R.credit(state, cosmetics, progression, ledger, selfId, now)
	local added = {}
	for _, id in ipairs(ledger or {}) do
		if typeof(id) == "string" and id:match("^u%d+$") and id ~= ("u" .. tostring(selfId)) and not state.Recruits[id] then
			state.Recruits[id] = true
			added[#added + 1] = id
		end
	end
	if #added == 0 then
		return nil
	end
	local total = count(state.Recruits)
	local before = total - #added
	local reward = { Recruits = #added, Total = total, Gold = 0, Crests = {}, Titles = {} }
	for i = before + 1, total do
		if i <= R.MaxRewardedRecruits then
			reward.Gold += R.RecruitGold
		end
		for _, m in ipairs(R.Milestones) do
			if m.Count == i then
				if m.Gold then
					reward.Gold += m.Gold
				end
				if m.Crest and not cosmetics.Owned[m.Crest] then
					cosmetics.Owned[m.Crest] = true
					reward.Crests[#reward.Crests + 1] = m.Crest
				end
				if m.Title then
					progression.Badges = progression.Badges or {}
					if not progression.Badges[m.Title] then
						progression.Badges[m.Title] = math.max(1, math.floor(now or os.time()))
						reward.Titles[#reward.Titles + 1] = m.Title
					end
				end
			end
		end
	end
	progression.Gold = math.min(100000000, (progression.Gold or 0) + reward.Gold)
	progression.LifetimeGold = math.min(100000000, (progression.LifetimeGold or 0) + reward.Gold)
	return reward
end

function R.snapshot(state)
	local total = count(state.Recruits)
	local nextMilestone
	for _, m in ipairs(R.Milestones) do
		if m.Count > total then
			nextMilestone = m
			break
		end
	end
	return {
		Recruits = total,
		Rewarded = math.min(total, R.MaxRewardedRecruits),
		MaxRewarded = R.MaxRewardedRecruits,
		ReferredBy = state.By,
		Credited = state.Credited,
		Next = nextMilestone and nextMilestone.Count or nil,
	}
end

return R
