-- Pass 190: Robux purchases. Game passes: Double Vote + cosmetic effects. Developer products: Season Pass tiers.
-- Nothing here affects battles. Season tier purchases are granted only after the profile save succeeds.
local Players=game:GetService("Players")
local MPS=game:GetService("MarketplaceService")
local RunService=game:GetService("RunService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local Store=require(RTS:WaitForChild("RTSStore190"))
local Season=require(RTS:WaitForChild("RTSSeason189"))
local Cosmetics=require(RTS:WaitForChild("RTSCosmetics189"))
local Pets=require(RTS:WaitForChild("RTSPets"))
local PS=require(game.ServerScriptService:WaitForChild("RTSProfileService"))
local function service()local t=os.clock()+60;while not PS.Current and os.clock()<t do task.wait(.2)end;return PS.Current end

local owned={} -- [userId][passKey]=true
-- Paid random items (Robux Pet Chests): players whose policy restricts them never see or get them. A failed lookup counts
-- as restricted. The client reads RTS_PaidRandomRestricted to hide the buy buttons.
local Policy=game:GetService("PolicyService")
local restrictedCache={}
local function paidRandomRestricted(p)
 local cached=restrictedCache[p.UserId];if cached~=nil then return cached end
 local ok,info=pcall(function()return Policy:GetPolicyInfoForPlayerAsync(p)end)
 local restricted=not ok or typeof(info)~="table"or info.ArePaidRandomItemsRestricted~=false
 if p.Parent==Players then restrictedCache[p.UserId]=restricted;p:SetAttribute("RTS_PaidRandomRestricted",restricted)end
 return restricted
end
local function ownsPass(p,pass)
 if pass.Id<=0 then return false end
 local ok,res=pcall(function()return MPS:UserOwnsGamePassAsync(p.UserId,pass.Id)end)
 return ok and res==true
end
local function applyPass(p,pass)
 owned[p.UserId]=owned[p.UserId]or{}
 owned[p.UserId][pass.Key]=true
 p:SetAttribute("RTS_Pass_"..pass.Key,true)
 if pass.Key=="DoubleVote"then p:SetAttribute("RTS_DoubleVote190",true)end
 local grants=pass.Skins or(pass.Effect and{pass.Effect})
 if grants then
  local ps=service();local profile=ps and ps.Profiles[p.UserId]
  if profile and profile.Data and profile.Data.Cosmetics then
   local c=profile.Data.Cosmetics
   for _,id in grants do if not c.Owned[id]then c.Owned[id]=true;profile.Revision=(profile.Revision or 0)+1 end end
   ps:publish(p)
  end
 end
end
local function sync(p)
 -- wait for the profile so effect ownership lands in saved cosmetics
 local t=os.clock()+40
 while p.Parent==Players and p:GetAttribute("RTS_ProfileStatus")~="Ready"and os.clock()<t do task.wait(.5)end
 if p.Parent~=Players then return end
 for _,pass in Store.Passes do
  if ownsPass(p,pass)or(RunService:IsStudio()and p:GetAttribute("RTS_TestPass_"..pass.Key)==true)then applyPass(p,pass)end
 end
end
Players.PlayerAdded:Connect(function(p)task.spawn(sync,p);task.spawn(paidRandomRestricted,p)end)
for _,p in Players:GetPlayers()do task.spawn(sync,p);task.spawn(paidRandomRestricted,p)end
Players.PlayerRemoving:Connect(function(p)owned[p.UserId]=nil;restrictedCache[p.UserId]=nil end)
MPS.PromptGamePassPurchaseFinished:Connect(function(p,id,purchased)
 local pass=Store.PassById[id]
 if purchased and pass then applyPass(p,pass)end
end)

-- Season tiers (developer products). Idempotent through Data.Receipts.
local function grantTiers(profile,n,now)
 local d=profile.Data
 d.Season=d.Season or Season.normalize(nil)
 local before=Season.tier(d.Season)
 local want=math.min(Season.Tiers,before+n)
 local need=want*Season.XPPerTier-d.Season.XP
 if need>0 then Season.addXP(d.Season,need,now)end
 local got=Season.tier(d.Season)-before
 local refund=(n-got)*50 -- tiers that could not be used (max tier / season over) become Royal Gold
 if refund>0 then d.Progression.Gold=math.min(100000000,(d.Progression.Gold or 0)+refund)end
 return got,refund
end
local function receipt(info)
 local p=Players:GetPlayerByUserId(info.PlayerId)
 local product=Store.ProductById[info.ProductId]
 if not product then return Enum.ProductPurchaseDecision.NotProcessedYet end
 if not p then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local ps=service();local profile=ps and ps.Profiles[p.UserId]
 if not profile or not profile.Loaded or profile.Status=="Loading"or profile.Closing then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local d=profile.Data;d.Receipts=d.Receipts or{}
 local id=tostring(info.PurchaseId)
 -- The buy buttons are hidden for restricted players, so this only stops a scripted prompt. Never grant the random item.
 if product.Chests and not table.find(d.Receipts,id)and paidRandomRestricted(p)then
  warn("[RTS STORE] Pet Chest purchase refused: paid random items are restricted for",p.UserId)
  return Enum.ProductPurchaseDecision.NotProcessedYet
 end
 if not table.find(d.Receipts,id)then
  if product.Skins then -- skin bundle: unlock its skins
   d.Cosmetics=d.Cosmetics or Cosmetics.normalize(nil);d.Cosmetics.Owned=d.Cosmetics.Owned or{}
   for _,skin in product.Skins do d.Cosmetics.Owned[skin]=true end
   if product.Gold then d.Progression.Gold=math.min(100000000,(d.Progression.Gold or 0)+product.Gold)end -- pass 216: Starter Pack
   if product.Starter and d.Live216 then d.Live216.StarterBought=true end
   p:SetAttribute("RTS_LastStorePurchase190",product.Name.." unlocked"..(product.Gold and(" (+"..product.Gold.." Royal Gold)")or"")..". Equip it in Skins.")
  elseif product.Chests then -- Pet Chests: stored, opened in the Pets menu
   d.Pets=d.Pets or Pets.normalize(nil)
   local got=Pets.addChests(d.Pets,product.Chests)
   p:SetAttribute("RTS_LastStorePurchase190",product.Name..": +"..got.." Pet Chest"..(got==1 and""or"s")..". Open them in Pets.")
  else
   local got,refund=grantTiers(profile,product.Tiers or 1,os.time())
   p:SetAttribute("RTS_LastStorePurchase190",product.Name..": +"..got.." tier"..(got==1 and""or"s")..(refund>0 and(" (+"..refund.." Royal Gold for unused tiers)")or""))
  end
  table.insert(d.Receipts,id);while #d.Receipts>60 do table.remove(d.Receipts,1)end
  profile.Revision=(profile.Revision or 0)+1
 end
 profile.PendingPurchase={Id="Robux",Revision=profile.Revision}
 local ok,saved=pcall(function()return ps:save(p,false)end)
 if ok and saved and(profile.SavedRevision or -1)>=profile.Revision then
  ps:publish(p)
  return Enum.ProductPurchaseDecision.PurchaseGranted
 end
 return Enum.ProductPurchaseDecision.NotProcessedYet
end
MPS.ProcessReceipt=receipt
-- Studio-only test hook: grant a pass without buying (ServerStorage.RTSStoreTest190:Invoke(userId, key))
if RunService:IsStudio()then
 local hook=game.ServerStorage:FindFirstChild("RTSStoreTest190")or Instance.new("BindableFunction")
 hook.Name="RTSStoreTest190";hook.Parent=game.ServerStorage
 hook.OnInvoke=function(userId,key)local p=Players:GetPlayerByUserId(userId);local pass=Store.PassByKey[key]
  local bundle=Store.BundleByKey[key]or Store.ProductByKey[key] -- products run the real receipt path with a fake purchase id
  if p and bundle and bundle.Id>0 then return receipt({PlayerId=userId,ProductId=bundle.Id,PurchaseId="StudioTest"..os.clock()})==Enum.ProductPurchaseDecision.PurchaseGranted end
 if p and pass then applyPass(p,pass);return true end;return false end
end
