-- Paste into Studio's command bar (Edit mode; Game Settings -> Security -> Studio API access on).
-- Prints the last 7 days of in-game feedback, newest day first. Read-only.
local store=game:GetService("DataStoreService"):GetDataStore("IronvaleFeedback")
local today=os.time()//86400
for d=today,today-6,-1 do
 local ok,list=pcall(function()return store:GetAsync("day:"..d)end)
 if ok and typeof(list)=="table"then
  print(("== %s  (%d notes)"):format(os.date("!%Y-%m-%d",d*86400),#list))
  for _,e in list do print(("[%s] v%s %s: %s"):format(os.date("!%H:%M",e.t),tostring(e.v),tostring(e.mode or"-"),e.m))end
 elseif not ok then warn("DataStore read failed: "..tostring(list))break end
end
