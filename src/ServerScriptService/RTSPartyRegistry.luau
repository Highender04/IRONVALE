-- Shared current-server party data. Only server scripts can access this module.
local Players = game:GetService("Players")
local Registry = { Parties = {}, PlayerParty = {} }
function Registry:get(player)
 local id = self.PlayerParty[player.UserId]
 return id and self.Parties[id] or nil
end
function Registry:group(player)
 local party = self:get(player)
 if not party then return {player}, nil end
 local group = {}
 for _, id in ipairs(party.MemberUserIds) do
  local member = Players:GetPlayerByUserId(id)
  if member then table.insert(group, member) end
 end
 return group, party
end
return Registry
