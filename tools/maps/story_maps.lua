-- Story map generator (Studio command bar / MCP). Builds the six "The Ironvale Chronicle" battlefields into
-- ServerStorage.RTSMaps by cloning parts from "Briarwatch Vale" so the stud style matches. Re-running replaces them.
-- Usage: run this chunk once (defines _G.StoryMaps), then _G.StoryMaps.build("C1") ... ("C6"), then .validate(id).
-- Story maps carry RTS_StoryOnly=true and RTS_LaunchReady=false: normal ballots skip them, only their chapter plays them.
local SS=game.ServerStorage
local src=SS.RTSMaps["Briarwatch Vale"]
local T={}
for _,t in src.TerrainTiles:GetChildren() do
 if t:GetAttribute("RTS_MapObjectType")=="Road" then T.overlay=T.overlay or t
 elseif t.Name=="Playable ground" then T.grass=T.grass or t
 elseif t.Name=="Shared courtyard" then T.court=T.court or t end
end
for _,d in src.Static:GetChildren() do
 local k=d:GetAttribute("RTS_MapObjectType")
 if k=="Mountain" and d:IsA("Part") then T.ridge=T.ridge or d
 elseif k=="Border" then T.border=T.border or d
 elseif d.Name=="Pine tree" then T.pine=T.pine or d
 elseif d.Name=="Ridge crown" then T.rock=T.rock or d
 elseif d.Name=="Ruined abbey" then T.abbey=d
 elseif d.Name=="Mill ruin" then T.mill=d end
end
T.perim=src.Static.PerimeterRidges156:GetChildren()[1]
T.castle=src.Static.Castle_P1 T.spawn=src.Markers.PlayerSpawn_P1
for _,f in src.FarmSpots:GetChildren() do local r=f:GetAttribute("RTS_FarmPlanRole153") T[r]=T[r] or f end
for _,k in {"overlay","grass","court","ridge","border","pine","rock","abbey","mill","perim","castle","spawn","home","expansion","central"} do assert(T[k],"missing template "..k) end

local TEAM={Color3.fromRGB(73,126,213),Color3.fromRGB(202,66,59)}
local LOOK={
 snow={Color3.fromRGB(232,238,245),Enum.Material.Snow},ice={Color3.fromRGB(190,205,220),Enum.Material.Ice},
 snowrock={Color3.fromRGB(176,182,194),Enum.Material.Rock},scorch={Color3.fromRGB(104,86,62),Enum.Material.Ground},
 basalt={Color3.fromRGB(66,60,58),Enum.Material.Basalt},ash={Color3.fromRGB(52,48,48),Enum.Material.Slate},
 lava={Color3.fromRGB(255,110,30),Enum.Material.Neon},darkrock={Color3.fromRGB(44,40,40),Enum.Material.Basalt},
 slate={Color3.fromRGB(78,74,70),Enum.Material.Slate},fortress={Color3.fromRGB(120,116,110),Enum.Material.Cobblestone},
}
local function seg(px,pz,ax,az,bx,bz) -- distance from point to segment
 local dx,dz=bx-ax,bz-az local t=math.clamp(((px-ax)*dx+(pz-az)*dz)/(dx*dx+dz*dz),0,1)
 return math.sqrt((px-ax-dx*t)^2+(pz-az-dz*t)^2)
end
-- Each theme: size, castles {x,z,slot,team}, farm offsets, terrain rule obstacle(x,z) -> kind,h,look and ground look.
-- kind: "ridge" (impassable rock), "outcrop" (low rock), "lava" (impassable glow) or nil.
local THEMES={
 C1={Name="Story: The Border Farms",W=352,D=256,Seed=11,Mode="1v1",
  Desc="Rolling farmland on the northern border. Open fields, pine groves and low rocks between two keeps.",
  Ground=nil,Lanes={{-140,0,140,0}},
  Obstacle=function(x,z,n) if n(x/38,z/38,1.3)>.42 then return "outcrop",8 end end,
  Pines=150,Rocks=10},
 C2={Name="Story: Snowbound Watch",W=352,D=256,Seed=22,Mode="1v1",
  Desc="A frozen valley split by two snow ridges. A crooked pass winds between them.",
  Ground="snow",Court="ice",Rock="snowrock",Lanes={{-140,0,140,0}},
  Obstacle=function(x,z,n)
   local w=9+n(x/30,z/30,2)*3
   if seg(x,z,-70,-128,25,40)<w or seg(x,z,70,128,-25,-40)<w then return "ridge",22 end
   if n(x/30,z/30,5.5)>.5 then return "outcrop",10 end
  end,Pines=90,Rocks=14},
 C3={Name="Story: The Orc Vanguard",W=352,D=256,Seed=33,Mode="1v1",
  Desc="A stone wall cuts the field in two. Narrow gaps lead into the orcs' scorched half.",
  EnemyGround="scorch",Lanes={{-140,0,140,0},{-40,-80,40,-80},{-40,80,40,80}},
  Obstacle=function(x,z,n)
   if math.abs(x-n(z/40,0,3)*8)<7 then return "ridge",20 end
   if x>30 and n(x/26,z/26,7)>.48 then return "outcrop",10 end
  end,Pines=80,PineSide=-1,Rocks=16},
 C4={Name="Story: Brothers in Arms",W=448,D=352,Seed=44,Mode="2v2",
  Desc="Two allied keeps on each side of a raised plateau ringed by four ramps.",
  Lanes={{-176,-96,176,-96},{-176,96,176,96},{-120,0,120,0},{0,-130,0,130}},
  Obstacle=function(x,z,n)
   local r=math.sqrt(x*x+z*z)
   if r>58 and r<70+n(x/20,z/20,1)*4 then return "ridge",18 end
   if n(x/36,z/36,8.8)>.47 then return "outcrop",10 end
  end,Pines=170,Rocks=12},
 C5={Name="Story: Fire Mountain",W=384,D=256,Seed=55,Mode="1v1",
  Desc="Black basalt around a smoking volcano. Lava streams run north and south; cross where they cooled.",
  Ground="basalt",Court="ash",Rock="darkrock",Lanes={{-150,0,-60,84},{-60,84,60,84},{60,84,150,0},{-150,0,-60,-84},{-60,-84,60,-84},{60,-84,150,0}},
  Obstacle=function(x,z,n)
   local r=math.sqrt(x*x+z*z)
   if r<20 then return "lava",3 end
   if r<34+n(x/14,z/14,4)*4 then return "ridge",28-math.floor(r/3) end
   if math.abs(z)>40 and math.abs(x-22*math.sin(z/30))<4.5 then return "lava",3 end
   if n(x/24,z/24,6.6)>.52 then return "outcrop",8 end
  end,Pines=0,Rocks=26,CentralZ=52},
 C6={Name="Story: The Iron Crown",W=384,D=288,Seed=66,Mode="1v1",
  Desc="The orc king's walled stronghold. Two gates breach the wall around his keep.",
  EnemyGround="slate",LaneReserve=false,Lanes={{-150,0,150,0}},
  Obstacle=function(x,z,n)
   local dx,dz=x-150,z local r=math.sqrt(dx*dx+dz*dz)
   local a=math.deg(math.atan2(dz,dx))%360
   if r>62 and r<71 and dx<20 and not(math.abs(a-150)<11 or math.abs(a-210)<11) then return "wall",26 end
   if x>0 and n(x/28,z/28,9.1)>.5 then return "outcrop",10 end
  end,Pines=90,PineSide=-1,Rocks=18},
}

local function onGround(t,pos,face) local py=t:GetPivot().Position.Y return CFrame.lookAt(Vector3.new(pos.X,py,pos.Z),Vector3.new(face.X,py,face.Z)) end
local function paint(p,look)
 if not look then return end
 for _,c in p:GetChildren() do if c:IsA("Texture") or c:IsA("Decal") then c:Destroy() end end
 p.Color=LOOK[look][1] p.Material=LOOK[look][2]
end

local M={}
function M.build(id)
 local th=THEMES[id] assert(th,"unknown story map "..tostring(id))
 local rng=Random.new(th.Seed)
 local function n(a,b,c) return math.noise(a,b,(c or 0)+th.Seed) end
 local W,D=th.W,th.D local HX,HZ=W/2,D/2
 local old=SS.RTSMaps:FindFirstChild(th.Name) if old then old:Destroy() end
 local map=Instance.new("Model") map.Name=th.Name
 local function folder(name,parent) local f=Instance.new("Folder") f.Name=name f.Parent=parent or map return f end
 local Static,Tiles,Markers,Farms=folder("Static"),folder("TerrainTiles"),folder("Markers"),folder("FarmSpots")
 folder("NavalSites")
 local Perim=folder("PerimeterRidges156",Static) Perim:SetAttribute("RTS_DecorativeOnly140",true)
 local g=src.Ground:Clone() g.Size=Vector3.new(W,7,D) g.CFrame=CFrame.new(0,-12,0) g.Parent=map

 -- starts and farm plan
 local starts={}
 if th.Mode=="2v2"then
  starts={{-176,-96,1,1},{-176,96,2,1},{176,-96,3,2},{176,96,4,2}}
 else local cx=HX-42 starts={{-cx,0,1,1},{cx,0,2,2}} end
 local reserved={} -- circles kept clear of rock
 local plots={}
 local function reserve(x,z,r) reserved[#reserved+1]={x,z,r} end
 for _,s in starts do
  local x,z=s[1],s[2] local inward=x<0 and 1 or -1
  reserve(x,z,36)
  for _,o in {{30,-36},{30,36},{-4,-46},{-4,46}} do plots[#plots+1]={T.home,"home",s[3],x+inward*o[1],z+o[2]} end
  for _,o in(th.Mode=="2v2"and{{70,-28},{70,28}}or{{70,-58},{70,58}})do plots[#plots+1]={T.expansion,"expansion",s[3],x+inward*o[1],z+o[2]} end
 end
 if th.Mode=="2v2"then
  plots[#plots+1]={T.central,"central",0,-30,0} plots[#plots+1]={T.central,"central",0,30,0}
 else local cz=th.CentralZ or 46 plots[#plots+1]={T.central,"central",0,0,-cz} plots[#plots+1]={T.central,"central",0,0,cz} end
 for _,p in plots do reserve(p[4],p[5],15) end
 local function isReserved(x,z,pad)
  for _,r in reserved do if (x-r[1])^2+(z-r[2])^2<(r[3]+(pad or 0))^2 then return true end end
  if th.LaneReserve~=false then for _,l in th.Lanes do if seg(x,z,l[1],l[2],l[3],l[4])<(pad and 10 or 7) then return true end end end
  return false
 end
 local function onRoad(x,z) for _,l in th.Lanes do if seg(x,z,l[1],l[2],l[3],l[4])<4.5 then return true end end return false end
 local function classify(x,z)
  local edgeX,edgeZ=HX-14+n(x/50,z/50,9)*4,HZ-14+n(z/50,x/50,9)*4
  if math.abs(x)>edgeX or math.abs(z)>edgeZ then return "perim" end
  if not isReserved(x,z) then
   local k,h=th.Obstacle(x,z,n)
   if k then return k,h end
  end
  if math.sqrt(x*x+z*z)<26 then return "court" end
  return "grass",onRoad(x,z)
 end

 -- terrain grid (run-length rows, 4-stud cells)
 local CELL=4
 local function clonePart(t,parent,size,cf) local p=t:Clone() p.Size=size p.CFrame=cf p.Parent=parent return p end
 local counts={tiles=0,rock=0,road=0}
 for row=0,D/CELL-1 do
  local z=-HZ+CELL*(row+.5)
  local runKind,runStart,runH,runLook=nil,0,0,nil
  local roadStart
  local function flush(col)
   if not runKind then return end
   local x0=-HX+CELL*runStart local x1=-HX+CELL*col local w,cx=x1-x0,(x0+x1)/2
   if runKind=="grass" or runKind=="court" then
    local p=clonePart(runKind=="grass" and T.grass or T.court,Tiles,Vector3.new(w,6,CELL),CFrame.new(cx,-3,z)) paint(p,runLook) counts.tiles+=1
   elseif runKind=="perim" then
    local p=clonePart(T.perim,Perim,Vector3.new(w,runH+6,CELL),CFrame.new(cx,(runH-6)/2,z)) paint(p,runLook)
   else
    local p=clonePart(T.ridge,Static,Vector3.new(w,runH+6,CELL),CFrame.new(cx,(runH-6)/2,z))
    p.Name=runKind=="outcrop" and "Rock outcrop" or runKind=="lava" and "Lava flow" or runKind=="wall" and "Fortress wall" or "Natural ridge"
    paint(p,runLook) counts.rock+=1
   end
  end
  local function flushRoad(col)
   if not roadStart then return end
   local x0=-HX+CELL*roadStart local x1=-HX+CELL*col
   local p=clonePart(T.overlay,Tiles,Vector3.new(x1-x0,T.overlay.Size.Y,CELL),CFrame.new((x0+x1)/2,T.overlay.Position.Y,z)) p.Name="Battlefield road" counts.road+=1
   roadStart=nil
  end
  for col=0,W/CELL do
   local kind,h,road,look
   if col<W/CELL then
    local x=-HX+CELL*(col+.5)
    kind,h=classify(x,z)
    if kind=="grass" then road=h==true h=0 look=(x>0 and th.EnemyGround) or th.Ground
    elseif kind=="court" then h=0 look=th.Court or(x>0 and th.EnemyGround) or nil
    elseif kind=="perim" then h=22+4*math.floor((n(x/60,z/60,1.7)+1)*2.5) look=th.Rock or(x>0 and th.EnemyGround and "slate") or nil
    elseif kind=="lava" then look="lava"
    elseif kind=="wall" then look="fortress"
    else h=(h or 18)+4*math.floor((n(x/28,z/28,3.1)+1)*1.5) look=th.Rock or(x>0 and th.EnemyGround and "slate") or nil end
   end
   local key=kind and(kind..(h or 0)..(look or ""))
   local runKey=runKind and(runKind..runH..(runLook or ""))
   if key~=runKey then flush(col) runKind,runStart,runH,runLook=kind,col,h or 0,look end
   if road and not roadStart then roadStart=col elseif not road and roadStart then flushRoad(col) end
  end
  if row%16==15 then task.wait() end
 end

 -- castles, spawns, farms
 for _,s in starts do
  local x,z,slot,team=s[1],s[2],s[3],s[4] local inward=x<0 and 1 or -1
  local c=T.castle:Clone() c.Name="Castle_P"..slot
  c:PivotTo(onGround(T.castle,Vector3.new(x,0,z),Vector3.new(0,0,z)))
  c:SetAttribute("RTS_PlayerSlot",slot) c:SetAttribute("RTS_TeamId",team)
  for _,d in c:GetDescendants() do if d:GetAttribute("RTS_PlayerSlot") then d:SetAttribute("RTS_PlayerSlot",slot) end if d:GetAttribute("RTS_TeamId") then d:SetAttribute("RTS_TeamId",team) end end
  c.Parent=Static
  local sp=T.spawn:Clone() sp.Name="PlayerSpawn_P"..slot sp.CFrame=CFrame.new(x+inward*28,T.spawn.Position.Y,z)
  sp:SetAttribute("RTS_PlayerSlot",slot) sp:SetAttribute("RTS_TeamId",team) sp.Color=TEAM[team] sp.Parent=Markers
 end
 for i,p in plots do
  local f=p[1]:Clone() f.CFrame=CFrame.new(p[4],p[1].Position.Y,p[5]) f.Name=(p[3]>0 and("P"..p[3].."_") or "Centre_")..p[2].."_"..i
  f:SetAttribute("RTS_FarmPlanRole153",p[2]) f:SetAttribute("RTS_FarmPlanSlot153",p[3]) f:SetAttribute("RTS_CentralContested",p[3]==0) f:SetAttribute("Occupied",false)
  f.Parent=Farms
 end

 -- dressing: pines and rock crowns only on open, unreserved ground off the roads
 local function free(x,z) local k,r=classify(x,z) return k=="grass" and r~=true and not isReserved(x,z,10) end
 local placed=0
 for i=1,(th.Pines or 0)*6 do
  if placed>=(th.Pines or 0) then break end
  local x,z=rng:NextNumber(-HX+20,HX-20),rng:NextNumber(-HZ+20,HZ-20)
  if (not th.PineSide or x*th.PineSide>0) and n(x/45,z/45,12)>-.05 and free(x,z) then
   local t=T.pine:Clone() t:PivotTo(onGround(T.pine,Vector3.new(x,0,z),Vector3.new(x+rng:NextNumber(-1,1),0,z+1)))
   local s=rng:NextNumber(1.2,2) t:ScaleTo(s) t:PivotTo(onGround(T.pine,Vector3.new(x,0,z),Vector3.new(x+1,0,z)))
   t.Parent=Static placed+=1
  end
 end
 local rocks=0
 for i=1,(th.Rocks or 0)*8 do
  if rocks>=(th.Rocks or 0) then break end
  local x,z=rng:NextNumber(-HX+24,HX-24),rng:NextNumber(-HZ+24,HZ-24)
  if free(x,z) then local r=T.rock:Clone() r:PivotTo(onGround(T.rock,Vector3.new(x,0,z),Vector3.zero)) r.Parent=Static rocks+=1 end
 end
 for _,b in {{Vector3.new(W,35,15),Vector3.new(0,10,-HZ+8)},{Vector3.new(W,35,15),Vector3.new(0,10,HZ-8)},{Vector3.new(15,35,D),Vector3.new(-HX+8,10,0)},{Vector3.new(15,35,D),Vector3.new(HX-8,10,0)}} do
  local p=T.border:Clone() p.Name="Battlefield boundary" p.Size=b[1] p.CFrame=CFrame.new(b[2]) p.Parent=Static
 end

 for k,v in pairs(src:GetAttributes()) do map:SetAttribute(k,v) end
 for _,k in {"RTS_ApproachCount151","RTS_LandRouteCount151","RTS_NavalRouteCount151","RTS_MapRecoveryId160","RTS_ReplacesContentVersion153","RTS_EditedAt59","RTS_EditorRevision59","RTS_WaterCount"} do map:SetAttribute(k,nil) end
 map:SetAttribute("RTS_GameMode",th.Mode) map:SetAttribute("RTS_MapName",th.Name) map:SetAttribute("RTS_Description",th.Desc)
 map:SetAttribute("RTS_Width",W) map:SetAttribute("RTS_Depth",D) map:SetAttribute("RTS_PlayableSizeStuds",math.min(W,D)-28)
 map:SetAttribute("RTS_MapContentVersion",math.floor(DateTime.now().UnixTimestampMillis))
 -- not launch-ready on purpose: only story mode (RTSMatchService:mapOptions with story=true) plays these
 map:SetAttribute("RTS_StoryOnly",true) map:SetAttribute("RTS_StoryChapter",id)
 map:SetAttribute("RTS_LaunchReady",false)
 map.Parent=SS.RTSMaps
 return string.format("%s built: %d tiles, %d rock, %d road, %d farms, %d pines, %d rocks",th.Name,counts.tiles,counts.rock,counts.road,#Farms:GetChildren(),placed,rocks)
end
function M.validate(id)
 local th=THEMES[id] local map=SS.RTSMaps:FindFirstChild(th.Name)
 if not map then return "missing" end
 local ok,errs=require(game.ServerScriptService.RTSMapValidation).check(map,th.Mode,require(game.ReplicatedStorage.RTS.Constants))
 local d={} for _,e in errs do d[e]=(d[e] or 0)+1 end local t={} for e,c in pairs(d) do t[#t+1]=e.." x"..c end
 return th.Name..": valid="..tostring(ok)..(#t>0 and(" | "..table.concat(t,"; ")) or "")
end
M.Themes=THEMES
_G.StoryMaps=M
return "StoryMaps ready"
