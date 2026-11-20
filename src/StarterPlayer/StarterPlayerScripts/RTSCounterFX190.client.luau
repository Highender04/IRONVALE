-- Pass 190 (client): "COUNTER!" / "COUNTERED" pop-ups when a counter bonus lands (event from the server).
local TweenService=game:GetService("TweenService")
local RTS=game.ReplicatedStorage:WaitForChild("RTS")
local ev=RTS:WaitForChild("Events"):WaitForChild("CounterHit190")
local reduced=function()return game.Players.LocalPlayer:GetAttribute("RTS_ReducedMotion")==true end
ev.OnClientEvent:Connect(function(pos,good,attackerName,targetName)
 if typeof(pos)~="Vector3"then return end
 local anchor=Instance.new("Part");anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
 anchor.Transparency=1;anchor.Size=Vector3.new(.2,.2,.2);anchor.CFrame=CFrame.new(pos+Vector3.new(0,4,0));anchor.Parent=workspace
 local bb=Instance.new("BillboardGui");bb.Size=UDim2.fromOffset(170,54);bb.AlwaysOnTop=true;bb.MaxDistance=2500;bb.LightInfluence=0;bb.Parent=anchor
 local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,.62);t.BackgroundTransparency=1
 t.Text=good and"COUNTER!"or"COUNTERED";t.Font=Enum.Font.Merriweather;t.TextScaled=true
 t.TextColor3=good and Color3.fromRGB(255,214,96)or Color3.fromRGB(240,90,70);t.TextStrokeTransparency=.15;t.TextStrokeColor3=Color3.fromRGB(20,14,8);t.Parent=bb
 local s=Instance.new("TextLabel");s.Size=UDim2.fromScale(1,.36);s.Position=UDim2.fromScale(0,.62);s.BackgroundTransparency=1
 s.Text=tostring(attackerName).." > "..tostring(targetName);s.Font=Enum.Font.BuilderSansBold;s.TextScaled=true
 s.TextColor3=Color3.fromRGB(245,236,214);s.TextStrokeTransparency=.3;s.Parent=bb
 local scale=Instance.new("UIScale");scale.Scale=reduced()and 1 or .6;scale.Parent=t
 if not reduced()then
  TweenService:Create(scale,TweenInfo.new(.18,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1.1}):Play()
  TweenService:Create(anchor,TweenInfo.new(1.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=anchor.CFrame+Vector3.new(0,4,0)}):Play()
 end
 task.delay(.7,function()
  for _,l in ipairs({t,s})do TweenService:Create(l,TweenInfo.new(.4),{TextTransparency=1,TextStrokeTransparency=1}):Play()end
 end)
 game:GetService("Debris"):AddItem(anchor,1.2)
end)
