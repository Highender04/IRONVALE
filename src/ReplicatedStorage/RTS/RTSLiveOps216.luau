-- Pass 216: shared live-ops rules (server and client agree on these). Pure functions; times are unix seconds (UTC).
-- Weekly live siege, weekly featured mode, daily Royal Gold deals, clan goal / patron / starter constants.
-- Live-tunable values (hours, multipliers, sizes) come from RTSLiveConfig216 on the server and reach clients via LiveOps216 Get.
local Sieges=require(script.Parent.RTSSieges)
local Cosmetics=require(script.Parent.RTSCosmetics189)
local O={}
O.Day=86400
O.FeaturedModes={"SwiftFFA","Coop2v2","Swift1v1","Swift2v2"} -- RTSMatchModes86 ids, one per week
O.DealDiscount=0.25
O.SiegeGold=100;O.SiegeCrest="SiegeNight"
O.ClanWinXP=30;O.ClanLossXP=10;O.ClanChestGold=150;O.ClanChestPets=1
O.PatronDailyGold=40;O.PatronXPBonus=0.5;O.PatronCrest="PatronCrest"
O.StarterHours=24
O.GroupGold=100

function O.day(now)return math.floor((now or os.time())/O.Day)end
function O.week(now)return Sieges.week(now)end
-- ISO weekday (1 = Monday .. 7 = Sunday). Unix day 0 was a Thursday.
function O.weekday(day)return(day+3)%7+1 end
-- The live siege window that is open now, or the next one: start, finish.
function O.siegeWindow(now,weekday,hourUTC,minutes)
 local d=O.day(now)
 local start=(d-(O.weekday(d)-weekday)%7)*O.Day+hourUTC*3600
 if start+minutes*60<=now then start+=7*O.Day end
 return start,start+minutes*60
end
function O.siegeLive(now,weekday,hourUTC,minutes)
 local s,e=O.siegeWindow(now,weekday,hourUTC,minutes)
 return now>=s and now<e,s,e
end
function O.featuredMode(now)return O.FeaturedModes[O.week(now)%#O.FeaturedModes+1]end

-- Skins sold for Royal Gold with no other unlock rule.
local function goldSkin(s)return(s.Price or 0)>0 and not(s.Robux or s.Story or s.Chest or s.Referral or s.Season or s.Event or s.Retired or s.Default)end
function O.dealPrice(skin)return math.floor(skin.Price*(1-O.DealDiscount)+.5)end
-- Same picks on every server for one UTC day.
function O.dealsFor(day,n)
 local pool={};for _,s in ipairs(Cosmetics.Skins)do if goldSkin(s)then pool[#pool+1]=s.Id end end
 table.sort(pool)
 local rng=Random.new(day)
 for i=#pool,2,-1 do local j=rng:NextInteger(1,i);pool[i],pool[j]=pool[j],pool[i]end
 local out={};for i=1,math.min(n,#pool)do out[i]=pool[i]end
 return out
end
function O.isDeal(day,n,id)return table.find(O.dealsFor(day,n),id)~=nil end
function O.starterOpen(firstMatchAt,now,bought)
 return not bought and(firstMatchAt or 0)>0 and now<firstMatchAt+O.StarterHours*3600
end

function O.test()
 local sunday=20800*O.Day -- 2026-12-13, a Sunday
 assert(O.weekday(20800)==7 and O.weekday(0)==4)
 local s,e=O.siegeWindow(sunday+17*3600,7,18,60);assert(s==sunday+18*3600 and e==s+3600)
 assert(O.siegeLive(sunday+18*3600+5,7,18,60)and not O.siegeLive(sunday+19*3600,7,18,60))
 s=O.siegeWindow(sunday+19*3600,7,18,60);assert(s==sunday+7*O.Day+18*3600) -- after the window: next week
 s=O.siegeWindow(sunday+2*O.Day,7,18,60);assert(s==sunday+7*O.Day+18*3600) -- Tuesday: the coming Sunday
 s=O.siegeWindow(sunday-O.Day,6,9,30);assert(s==sunday-O.Day+9*3600) -- Saturday window, same day
 local a,b=O.dealsFor(100,4),O.dealsFor(100,4);assert(#a==4 and table.concat(a)==table.concat(b))
 for _,id in a do local sk=Cosmetics.ById[id];assert(goldSkin(sk)and O.dealPrice(sk)<sk.Price)end
 assert(O.isDeal(100,4,a[1])and not O.isDeal(100,4,"PlainCrest"))
 assert(O.starterOpen(1000,1000+3600,false)and not O.starterOpen(1000,1000+3600,true)and not O.starterOpen(0,5,false)and not O.starterOpen(1000,1000+25*3600,false))
 assert(table.find(O.FeaturedModes,O.featuredMode(sunday)))
 return true
end
return O
