local Players=game:GetService("Players")
local player=Players.LocalPlayer
local Guide=require(game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("RTSFirstJoinGuide132"))
local offered=false
local function consider()
 if offered then return end
 if Guide.eligible(player:GetAttribute("RTS_ProfileStatus"),player:GetAttribute("RTS_Matches"),player:GetAttribute("RTS_VisualGuideSeen132"),player:GetAttribute("RTS_ShowTutorial"),player:GetAttribute("RTS_MatchPhase"))then
  offered=true
  task.delay(2,function()
   if Guide.eligible(player:GetAttribute("RTS_ProfileStatus"),player:GetAttribute("RTS_Matches"),player:GetAttribute("RTS_VisualGuideSeen132"),player:GetAttribute("RTS_ShowTutorial"),player:GetAttribute("RTS_MatchPhase"))then Guide.open()else offered=false end
  end)
 end
end
for _,key in {"RTS_ProfileStatus","RTS_Matches","RTS_VisualGuideSeen132","RTS_ShowTutorial","RTS_MatchPhase"}do player:GetAttributeChangedSignal(key):Connect(consider)end
consider()
