-- pass 211: redeem codes (server only, so the code list never reaches clients).
-- Add a code: one line in Codes. Keys are upper-case letters/digits; Expires is the last valid UTC day.
-- Each player can use a code once (profile Data.Codes.Used). Rewards: Royal Gold, optionally one cosmetic id.
local R = {}

R.Codes = {
	IRONVALE = { Gold = 150, Expires = "2027-03-31" },
	HUSS = { Gold = 100, Expires = "2027-01-15" }, -- "In this town" TikTok
}
R.MaxUsed = 200 -- remembered codes per profile
R.MaxFails = 8 -- wrong codes per server session before the box locks

local function expiry(day)
	local y, m, d = day:match("^(%d+)-(%d+)-(%d+)$")
	return DateTime.fromUniversalTime(tonumber(y), tonumber(m), tonumber(d), 23, 59, 59).UnixTimestamp
end

-- Data.Codes = { Used = { CODE = unixTime } }
function R.normalize(raw)
	local state = { Used = {} }
	local n = 0
	if typeof(raw) == "table" and typeof(raw.Used) == "table" then
		for k, v in pairs(raw.Used) do
			if typeof(k) == "string" and k:match("^[A-Z0-9]+$") and #k <= 24 and typeof(v) == "number" and v == v and n < R.MaxUsed then
				state.Used[k] = math.floor(v)
				n += 1
			end
		end
	end
	return state
end

function R.clean(input)
	if typeof(input) ~= "string" or #input > 40 then
		return nil
	end
	local code = input:gsub("%s", ""):upper()
	return code:match("^[A-Z0-9]+$") and #code <= 24 and code or nil
end

-- Mutates state/progression/cosmetics on success. Returns reward table, or nil + message.
function R.redeem(state, progression, cosmetics, input, now)
	local code = R.clean(input)
	local def = code and R.Codes[code]
	if not def then
		return nil, "That code doesn't exist. Check the spelling."
	end
	if now > expiry(def.Expires) then
		return nil, "That code has expired."
	end
	if state.Used[code] then
		return nil, "You already used this code."
	end
	state.Used[code] = math.floor(now)
	local gold = def.Gold or 0
	progression.Gold = math.min(100000000, (progression.Gold or 0) + gold)
	progression.LifetimeGold = math.min(100000000, (progression.LifetimeGold or 0) + gold)
	if def.Item then
		cosmetics.Owned[def.Item] = true
	end
	return { Code = code, Gold = gold, Item = def.Item }
end

-- Self-check (Studio): require(...).selfTest()
function R.selfTest()
	local now = expiry("2026-12-03")
	R.Codes.ZZTEST = { Gold = 5, Expires = "2026-12-03" }
	R.Codes.ZZOLD = { Gold = 5, Expires = "2026-12-02" }
	local st, pr, co = R.normalize(nil), { Gold = 10 }, { Owned = {} }
	assert(R.redeem(st, pr, co, " zztest ", now).Gold == 5 and pr.Gold == 15, "pays once")
	assert(not R.redeem(st, pr, co, "ZZTEST", now) and pr.Gold == 15, "second use refused")
	assert(not R.redeem(st, pr, co, "ZZOLD", now), "expired refused")
	assert(not R.redeem(st, pr, co, "NOPE", now) and not R.redeem(st, pr, co, 5, now), "unknown/bad refused")
	assert(R.normalize(st).Used.ZZTEST == now, "survives normalize")
	R.Codes.ZZTEST, R.Codes.ZZOLD = nil, nil
	return true
end

return R
