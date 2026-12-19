-- Pass 211: Army Sandbox. Set up two armies on one battlefield, watch them fight with the real combat rules, then
-- Reset (the same setup comes back), change one thing and run it again. A sandbox is a solo match on its own map
-- that never ends on its own and records nothing: no progression, challenges, rewards or leaderboards.
local C=require(script.Parent.Constants)
local Tactics=require(script.Parent.RTSBotTactics)
local S={}
-- travels like a siege challenge (MatchService/MatchmakingService look it up through RTSSieges.ById)
S.Def={Id="SANDBOX",Siege=true,Sandbox=true,Title="Army Sandbox",Kicker="Army Sandbox",Mode="Singleplayer",Difficulty="Normal",
 Map="Sandbox: Proving Grounds",Pitch="Set up two armies, watch them fight, then change one thing and run it again."}
-- per army. Player research 2026-12: "who wins?" battles need scale. shortcut: 60 is unmeasured on phones; lower it
-- if a 60 vs 60 fight drops below 30 fps on a mid phone.
S.Max=60
S.TimeLimit=180
-- land troops that fight other troops (Trebuchets and naval units cannot)
S.Units={}
for _,id in {"Swordsman","Shieldman","Spearman","Halberdier","Bowman","Crossbowman","Longbowman","LightCavalry","Knight","MountedArcher","Wizard","Catapult","MirrorGuard"}do -- new troops go last: share codes index this list
 if C.Units[id]then table.insert(S.Units,id)end
end
S.Allowed={};for _,id in S.Units do S.Allowed[id]=true end
-- Starting spots on Sandbox: Proving Grounds (tools/maps/story_maps.lua X1): {x, z, facing x, facing z}. Pass: the
-- staging hollows at both ends of the 16-stud pass. Field: either side of the completely open plain.
S.Map="Sandbox: Proving Grounds"
S.Layouts={
 Pass={Name="Narrow pass",A={-74,95,1,0},B={74,95,-1,0}},
 Field={Name="Open field",A={-50,-45,1,0},B={50,-45,-1,0}},
}
S.LayoutOrder={"Pass","Field"}
S.Preset={Layout="Pass",A={Shieldman=4,Swordsman=4,Crossbowman=4},B={Spearman=4,Knight=3,Bowman=5}}
-- One-tap battles for the "who wins?" crowd.
S.Presets={
 {Name="Knights vs spears",Setup={Layout="Field",A={Knight=24},B={Spearman=36}}},
 {Name="Arrow storm",Setup={Layout="Pass",A={Shieldman=12,Longbowman=30},B={Knight=20,LightCavalry=20}}},
 {Name="Grand battle",Setup={Layout="Field",A={Shieldman=12,Swordsman=16,Crossbowman=16,Knight=8,Catapult=4},B={Spearman=14,Halberdier=12,Bowman=18,LightCavalry=10,Wizard=6}}},
 {Name="Wizards vs horses",Setup={Layout="Field",A={Wizard=20,Shieldman=10},B={MountedArcher=20,LightCavalry=15}}},
}
-- Share codes: "P-" / "F-" for the layout, then each army as (troop index, count) pairs in base 36, armies split by "-".
-- e.g. "F-80o-210": 24 Knights vs 36 Spearmen. Decoding goes through S.clean, so a code can never break the limits.
local B36="0123456789abcdefghijklmnopqrstuvwxyz"
local function d36(c)local i=B36:find(c,1,true);return i and i-1 end
function S.encode(setup)
 local parts={setup.Layout=="Field"and"F"or"P"}
 for _,side in {"A","B"}do
  local s={}
  for i,id in S.Units do local n=setup[side][id];if n and n>0 then s[#s+1]=B36:sub(i,i)..B36:sub(n//36+1,n//36+1)..B36:sub(n%36+1,n%36+1)end end
  parts[#parts+1]=table.concat(s)
 end
 return table.concat(parts,"-")
end
function S.decode(code)
 if typeof(code)~="string"or #code>120 then return nil end
 local l,a,b=code:lower():gsub("%s",""):match("^([pf])%-(%w*)%-(%w*)$")
 if not l then return nil end
 local raw={Layout=l=="f"and"Field"or"Pass",A={},B={}}
 for side,s in {A=a,B=b}do
  if #s%3~=0 then return nil end
  for k=1,#s,3 do
   local i,h,t=d36(s:sub(k,k)),d36(s:sub(k+1,k+1)),d36(s:sub(k+2,k+2))
   local id=i and S.Units[i+1] -- digit 0 = the first troop type
   if not id or not h or not t then return nil end
   raw[side][id]=h*36+t
  end
 end
 return S.clean(raw)
end

function S.count(army)local n=0;for _,v in army or{}do n+=v end;return n end
-- A setup from the client: known layout and troop types, whole counts, at most S.Max per army. Returns a clean copy.
function S.clean(raw)
 if typeof(raw)~="table"or not S.Layouts[raw.Layout]then return nil,"Unknown layout."end
 local out={Layout=raw.Layout}
 for _,side in {"A","B"}do
  local army={}
  if typeof(raw[side])~="table"then return nil,"Missing army."end
  for id,n in raw[side]do
   if not S.Allowed[id]or typeof(n)~="number"or n~=n then return nil,"Unknown troop."end
   n=math.clamp(math.floor(n),0,S.Max);if n>0 then army[id]=n end
  end
  if S.count(army)>S.Max then return nil,string.format("Each army holds at most %d troops.",S.Max)end
  out[side]=army
 end
 return out
end
-- Formation offsets in the army's own frame (X = right, Z = toward the enemy): shields and spears in front, then
-- infantry, horses, archers, casters and siege at the back; rows of six.
local rank={Front=1,Line=2,Flank=3,Back=4,Support=5,Siege=6}
function S.place(army)
 local list={}
 for _,id in S.Units do for _=1,army[id]or 0 do table.insert(list,id)end end
 table.sort(list,function(a,b)
  local ra,rb=rank[Tactics.role(C.Units[a])]or 2,rank[Tactics.role(C.Units[b])]or 2
  if ra~=rb then return ra<rb end;return table.find(S.Units,a)<table.find(S.Units,b)
 end)
 local out,perRow={},#list>30 and 10 or 6 -- big armies stand wider so they still reach the fight
 for i,id in list do
  local row,col=(i-1)//perRow,(i-1)%perRow
  local inRow=math.min(perRow,#list-row*perRow)
  table.insert(out,{Type=id,X=(col-(inRow-1)/2)*3.6,Z=-row*4.2})
 end
 return out
end
function S.test()
 assert(S.clean(S.Preset)and S.count(S.Preset.A)==12 and S.count(S.Preset.B)==12)
 assert(not S.clean({Layout="Moon",A={},B={}})and not S.clean({Layout="Pass",A={Dragon=1},B={}})and not S.clean({Layout="Pass",A={Knight=S.Max,Swordsman=1},B={}}))
 local c=S.clean({Layout="Field",A={Knight=2.7,Bowman=-3},B={Wizard=1}});assert(c and c.A.Knight==2 and c.A.Bowman==nil and c.B.Wizard==1)
 local p=S.place({Crossbowman=2,Shieldman=7})
 assert(#p==9 and p[1].Type=="Shieldman"and p[9].Type=="Crossbowman"and p[1].Z==0 and p[9].Z<0 and p[7].Z<0)
 for _,p in S.Presets do local c=S.clean(p.Setup);assert(c,p.Name);local back=S.decode(S.encode(c));assert(back and S.encode(back)==S.encode(c),p.Name)end
 assert(not S.decode("x-1-2")and not S.decode("p-zz1-")and not S.decode(string.rep("a",200)))
 return "RTSSandbox: 7/7 checks passed"
end
return S
