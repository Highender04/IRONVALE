-- Pass 192: draws the leaderboards on the Hall of Champions in the walkable lobby (scenery from RTSLobbyDressing192).
-- Screens are parts tagged RTS_RanksScreen192 = 1..3. Screen 1 shows multiplayer wins; screens 2-3 show the siege
-- boards, cycling when there are more than two. Data comes from GetLeaderboards (cached on the server for a minute).
local Players=game:GetService("Players")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local player=Players.LocalPlayer
local GOLD,TEXT,MUTED,INK=Color3.fromRGB(240,196,84),Color3.fromRGB(244,238,224),Color3.fromRGB(176,168,150),Color3.fromRGB(22,28,32)
local MEDAL={Color3.fromRGB(240,196,84),Color3.fromRGB(206,212,220),Color3.fromRGB(214,146,92)}

local function new(class,parent,props)local o=Instance.new(class);for k,v in props do o[k]=v end;o.Parent=parent;return o end
local function surface(part,name)
 local old=part:FindFirstChild(name);if old then return old end
 return new("SurfaceGui",part,{Name=name,Face=Enum.NormalId.Front,SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud,PixelsPerStud=40,LightInfluence=0,MaxDistance=160,ResetOnSpawn=false})
end
local function draw(part,board)
 local gui=surface(part,"Ranks192")
 for _,c in gui:GetChildren()do c:Destroy()end
 local frame=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=INK,BorderSizePixel=0})
 new("UIPadding",frame,{PaddingLeft=UDim.new(0,18),PaddingRight=UDim.new(0,18),PaddingTop=UDim.new(0,16),PaddingBottom=UDim.new(0,12)})
 new("TextLabel",frame,{Size=UDim2.new(1,0,0,52),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextScaled=true,TextColor3=GOLD,Text=board and string.upper(board.Title)or"LEADERBOARD"})
 local list=new("Frame",frame,{Position=UDim2.fromOffset(0,64),Size=UDim2.new(1,0,1,-64),BackgroundTransparency=1})
 new("UIListLayout",list,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
 local rows=board and board.Rows or{}
 if #rows==0 then
  new("TextLabel",list,{Size=UDim2.new(1,0,0,44),BackgroundTransparency=1,Font=Enum.Font.BuilderSansBold,TextScaled=true,TextColor3=MUTED,Text=board and"No scores yet. Be the first!"or"Loading..."})
  return
 end
 for i=1,math.min(10,#rows)do
  local r=rows[i];local mine=r.UserId==player.UserId
  local row=new("Frame",list,{LayoutOrder=i,Size=UDim2.new(1,0,0,42),BackgroundColor3=mine and Color3.fromRGB(70,58,24)or Color3.fromRGB(34,42,48),BackgroundTransparency=mine and 0 or .2,BorderSizePixel=0})
  new("UICorner",row,{CornerRadius=UDim.new(0,8)})
  new("TextLabel",row,{Size=UDim2.new(0,46,1,0),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextScaled=true,TextColor3=MEDAL[i]or MUTED,Text=tostring(i)})
  new("TextLabel",row,{Position=UDim2.fromOffset(52,0),Size=UDim2.new(1,-160,1,0),BackgroundTransparency=1,Font=Enum.Font.BuilderSansBold,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=mine and GOLD or TEXT,Text=r.Name or"?"})
  new("TextLabel",row,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,0),Size=UDim2.new(0,100,1,0),BackgroundTransparency=1,Font=Enum.Font.BuilderSansBold,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Right,TextColor3=GOLD,Text=tostring(r.Score)})
 end
end
-- screen 3 when there is only one siege board: how to get onto the boards
local function howTo(part)
 local gui=surface(part,"Ranks192")
 for _,c in gui:GetChildren()do c:Destroy()end
 local frame=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=INK,BorderSizePixel=0})
 new("UIPadding",frame,{PaddingLeft=UDim.new(0,22),PaddingRight=UDim.new(0,22),PaddingTop=UDim.new(0,16),PaddingBottom=UDim.new(0,16)})
 new("UIListLayout",frame,{Padding=UDim.new(0,14),SortOrder=Enum.SortOrder.LayoutOrder})
 new("TextLabel",frame,{LayoutOrder=0,Size=UDim2.new(1,0,0,52),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextScaled=true,TextColor3=GOLD,Text="GET ON THE BOARD"})
 for i,line in {"Win multiplayer matches to climb Most Wins.","Score points in Beat This Siege.","Walk up and open the Hall to see every board."}do
  new("TextLabel",frame,{LayoutOrder=i,Size=UDim2.new(1,0,0,86),BackgroundTransparency=1,Font=Enum.Font.BuilderSansBold,TextSize=30,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=TEXT,Text=line})
 end
end
local function title(part)
 local gui=surface(part,"Title192");gui.PixelsPerStud=30
 if #gui:GetChildren()>0 then return end
 new("TextLabel",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Font=Enum.Font.LuckiestGuy,TextScaled=true,TextColor3=GOLD,TextStrokeTransparency=.4,Text="HALL OF CHAMPIONS"})
end

local boards,cycle=nil,0
local function render()
 local lobby=workspace:FindFirstChild("RTSLobby");if not lobby then return end
 local screens={}
 for _,d in lobby:GetDescendants()do
  if d:IsA("BasePart")then
   if d:GetAttribute("RTS_RanksScreen192")then screens[d:GetAttribute("RTS_RanksScreen192")]=d
   elseif d:GetAttribute("RTS_RanksTitle192")then title(d)end
  end
 end
 if not screens[1]then return end
 local wins,sieges=nil,{}
 for _,b in boards or{}do if b.Id=="Wins"then wins=b elseif b.Siege then sieges[#sieges+1]=b end end
 draw(screens[1],boards and(wins or{Title="Most multiplayer wins",Rows={}}))
 for slot=2,3 do
  if screens[slot]then
   local n=#sieges;local shift=n>2 and cycle or 0;local b=n>0 and sieges[((shift+slot-2)%n)+1]or nil
   if slot>n+1 and n>0 then howTo(screens[slot])else draw(screens[slot],boards and(b or{Title="Beat This Siege",Rows={}}))end
  end
 end
end

local remote=RTS:WaitForChild("Events"):WaitForChild("GetLeaderboards",60)
task.spawn(function()
 while remote do
  local ok,data=pcall(function()return remote:InvokeServer()end)
  if ok and typeof(data)=="table"then boards=data.Boards or{}end
  for _=1,5 do render();task.wait(12);cycle+=1 end -- refresh the data once a minute, rotate siege boards every 12 s
 end
end)
