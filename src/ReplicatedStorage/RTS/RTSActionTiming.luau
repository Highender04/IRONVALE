-- Shared existing combat windups; visual posing never advances a server cooldown.
local Timing={}
function Timing.windup(kind,def,cooldown)
 local value=kind=="Trebuchet"and .60 or kind=="Catapult"and .42 or kind=="BatteringRam"and .35
  or kind=="Crossbowman"and .38 or def.Ranged and .32
  or(kind=="Spearman"or kind=="Halberdier")and .26 or .22
 return math.min(value,(cooldown or def.AttackCooldown or 1)*.60)
end
return Timing
