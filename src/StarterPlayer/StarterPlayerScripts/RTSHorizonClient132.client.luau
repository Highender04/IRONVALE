local horizon=require(game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("RTSWorldLook201")).start()
script.Destroying:Once(function()horizon.destroy()end)
