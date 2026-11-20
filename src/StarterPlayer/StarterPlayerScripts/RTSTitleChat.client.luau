-- Keep Roblox's own prefix, channel labels and filtered message body.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local RTS = game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local Titles = require(RTS:WaitForChild("RTSEarnedTitles"))

local configuration = TextChatService:WaitForChild("ChatWindowConfiguration")

TextChatService.OnChatWindowAdded = function(message)
	local source = message.TextSource
	if not source then return nil end
	local sender = Players:GetPlayerByUserId(source.UserId)
	if not sender then return nil end
	local prefix = Titles.prefix(sender:GetAttribute(Titles.Attribute))
	if prefix == "" then return nil end
	local properties = configuration:DeriveNewMessageProperties()
	properties.PrefixText = prefix .. message.PrefixText
	return properties
end
