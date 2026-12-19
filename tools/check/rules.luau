-- Runs the game's pure rule modules and their built-in test() functions outside Studio.
-- Usage (repo root): lune run tools/check/rules
-- A fake `script` resolves script.Parent.X / WaitForChild("X") to src files, and `game` reaches ReplicatedStorage.RTS.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local ROOTS={RTS="src/ReplicatedStorage/RTS"}
local cache={}
-- shortcut: Lune has no Random; this stand-in is seeded and deterministic but does not reproduce Roblox's sequence.
local Random={new=function(seed)
 local s=math.floor(tonumber(seed)or os.clock()*1e6)%2147483647;if s<=0 then s+=2147483646 end
 local function nxt()s=(s*16807)%2147483647;return s/2147483647 end
 return {NextNumber=function(_,a,b)local x=nxt();return a and a+(b-a)*x or x end,
  NextInteger=function(_,a,b)return a+math.floor(nxt()*(b-a+1))end}
end}
local load
-- folders are read eagerly: Lune cannot yield (read files) inside a metamethod
local folders={}
local function folder(path)
 if folders[path]then return folders[path]end
 local f={}
 folders[path]=f
 for _,n in fs.readDir(path)do
  local p=path.."/"..n
  if fs.isDir(p)then f[n]=folder(p)
  else local base=n:match("^(.-)%.luau$")or n:match("^(.-)%.lua$");if base and not base:find("%.")then f[base]={__module=p}end end
 end
 f.WaitForChild=function(self,n)return self[n]end;f.FindFirstChild=f.WaitForChild
 return f
end
local rts=folder(ROOTS.RTS)
local game={ReplicatedStorage=setmetatable({RTS=rts},{__index=function(_,k)if k=="WaitForChild"or k=="FindFirstChild"then return function(self,n)return self[n]end end end}),
 GetService=function(self,n)return self[n]end}
local function req(m)
 if typeof(m)~="table"or not m.__module then error("not a module: "..tostring(m),2)end
 return load(m.__module)
end
function load(file)
 if cache[file]~=nil then return cache[file]end
 local dir=file:match("^(.*)/[^/]+$")
 local env=setmetatable({script={Parent=folder(dir),Name=file},game=game,require=req,
  Vector3=roblox.Vector3,Vector2=roblox.Vector2,Color3=roblox.Color3,CFrame=roblox.CFrame,UDim2=roblox.UDim2,UDim=roblox.UDim,Enum=roblox.Enum,
  Random=Random,NumberRange=roblox.NumberRange,BrickColor=roblox.BrickColor,
  workspace={GetServerTimeNow=function()return os.time()end},tick=os.clock,task={wait=function()end,spawn=function(f,...)f(...)end,defer=function(f,...)f(...)end,delay=function()end}},
  {__index=_G})
 cache[file]=false
 local ok,res=pcall(luau.load(luau.compile(fs.readFile(file)),{debugName=file,environment=env}))
 if not ok then error(file..": "..tostring(res),0)end
 cache[file]=res
 return res
end
local MODULES={"RTSSandbox","RTSMatchModes86","RTSRanked193","RTSLiveOps216","RTSSieges","RTSCampaign","RTSStoryCast","RTSMapNames216","RTSBotTactics","RTSOpeningGuide","RTSBalance196","RTSBalance214","RTSBalance225","RTSMirrorGuardDefinitions"}
local process=require("@lune/process")
local failed=0
for _,name in MODULES do
 local ok,res=pcall(function()
  local m=load(ROOTS.RTS.."/"..name..".luau")
  if typeof(m)=="table"and typeof(m.test)=="function"then return m.test()or"passed"end
  return "loaded"
 end)
 if not ok then failed+=1 end
 print((ok and"ok   "or"FAIL ")..name..": "..tostring(res))
end
print(failed==0 and"All rule checks passed."or(failed.." rule check(s) failed."))
if failed>0 then process.exit(1)end
