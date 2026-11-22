-- Shared title catalogue and display. Only the server selects an equipped ID.
local Progression = require(script.Parent.RTSProgressionRules87)
local Titles = {}
Titles.Attribute = "RTS_CommanderTitleId"
Titles.Default = "Commander"
Titles.Catalogue = {
	{Id = "Commander", Name = "Commander", Rarity = "Common", Renown = 0},
	{Id = "Warden", Name = "Border Warden", Rarity = "Uncommon", Renown = 50},
	{Id = "Captain", Name = "Crossing Captain", Rarity = "Rare", Renown = 150},
	{Id = "Oathkeeper", Name = "Oathkeeper", Rarity = "Epic", Renown = 400},
	{Id = "Marshal", Name = "Ironvale Marshal", Rarity = "Legendary", Renown = 900},
	{Id = "Bannerbearer", Name = "Bannerbearer", Rarity = "Common", Medal = "FirstCampaign"},
	{Id = "Fieldwarden", Name = "Fieldwarden", Rarity = "Uncommon", Medal = "Builder"},
	{Id = "Pikebreaker", Name = "Pike Captain", Rarity = "Rare", Medal = "CavalryHunter"},
	{Id = "RiverReaver", Name = "River Reaver", Rarity = "Uncommon", Medal = "Sailor"},
	{Id = "StormSage", Name = "Storm Sage", Rarity = "Epic", Medal = "WizardFire"},
	{Id = "SiegeMaster", Name = "Siege Master", Rarity = "Epic", Medal = "Siegebreaker"},
	{Id = "Crownslayer", Name = "Crownslayer", Rarity = "Epic", Medal = "Kingslayer"},
	{Id = "TheUnbroken", Name = "The Unbroken", Rarity = "Legendary", Medal = "WinStreak5"},
	{Id = "IronvaleLegend", Name = "Ironvale Legend", Rarity = "Legendary", Medal = "IronvaleLegend"},
	-- pass 190: Season 1 pass titles
	{Id = "S1Levy", Name = "Levy of Ironvale", Rarity = "Common", Medal = "S1Levy"},
	{Id = "S1Shieldbearer", Name = "Shieldbearer", Rarity = "Uncommon", Medal = "S1Shieldbearer"},
	{Id = "S1Pathfinder", Name = "Pathfinder", Rarity = "Uncommon", Medal = "S1Pathfinder"},
	{Id = "S1Wallbreaker", Name = "Wallbreaker", Rarity = "Rare", Medal = "S1Wallbreaker"},
	{Id = "S1Warlord", Name = "Warlord", Rarity = "Epic", Medal = "S1Warlord"},
	{Id = "S1BoneCollector", Name = "Bone Collector", Rarity = "Epic", Medal = "S1BoneCollector"},
	{Id = "S1CryptLord", Name = "Lord of the Crypt", Rarity = "Legendary", Medal = "S1CryptLord"},
	-- pass 192: War Chest prizes
	{Id = "ChestTreasureHunter", Name = "Treasure Hunter", Rarity = "Rare", Medal = "ChestTreasureHunter"},
	{Id = "ChestFortune", Name = "Fortune's Favourite", Rarity = "Epic", Medal = "ChestFortune"},
	{Id = "ChestDragonHoard", Name = "Keeper of the Hoard", Rarity = "Legendary", Medal = "ChestDragonHoard"},
	{Id = "Recruiter190", Name = "Banner Recruiter", Rarity = "Epic", Medal = "Recruiter190"},
	-- story mode: final chapter of The Ironvale Chronicle
	{Id = "StoryHero", Name = "Hero of Ironvale", Rarity = "Legendary", Medal = "StoryHero"},
}

local byId = {}
for _, definition in Titles.Catalogue do
	byId[definition.Id] = definition
end

function Titles.get(id)
	return typeof(id) == "string" and byId[id] or nil
end

function Titles.unlocked(definition, challenges, progression)
	if not definition then return false end
	if definition.Medal then
		return progression ~= nil and progression.Badges[definition.Medal] ~= nil
	end
	return (challenges.Renown or 0) >= definition.Renown
end

function Titles.equipped(id, challenges, progression)
	local definition = Titles.get(id)
	return Titles.unlocked(definition, challenges, progression) and definition or byId[Titles.Default]
end

function Titles.requirement(definition)
	if definition.Medal then
		local medal = Progression.badge(definition.Medal)
		return medal.Description
	end
	return "Earn " .. definition.Renown .. " Renown from orders."
end

function Titles.color(definition)
	return Progression.rarity(definition.Rarity).Color
end

local function escape(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Titles.prefix(id)
	local definition = Titles.get(id)
	if not definition or id == Titles.Default then return "" end
	local accent = Titles.color(definition):ToHex()
	return '<font color="#' .. accent .. '"><b>[' .. escape(definition.Name) .. ']</b></font> '
end

function Titles.name(id, displayName)
	return Titles.prefix(id) .. escape(displayName)
end

return Titles
