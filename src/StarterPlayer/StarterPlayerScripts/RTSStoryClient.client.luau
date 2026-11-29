-- Pass 212: story characters speaking during battles (RTSServer V9.storyLine -> StoryLine) shown by RTSStoryDialogue.
local Players=game:GetService("Players")
local RTS=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local Dialogue=require(RTS:WaitForChild("RTSStoryDialogue"))
local player=Players.LocalPlayer
RTS:WaitForChild("Events"):WaitForChild("StoryLine").OnClientEvent:Connect(function(speaker,text)
 if typeof(speaker)=="string"and typeof(text)=="string"then Dialogue.say(speaker,text)end
end)
player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()
 if player:GetAttribute("RTS_MatchPhase")~="Playing"then Dialogue.clear()end
end)
