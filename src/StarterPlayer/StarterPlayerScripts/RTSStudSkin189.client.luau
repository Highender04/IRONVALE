-- Pass 189 stud-voxel interface skin: maps the old serif/Gotham type to the stud theme fonts on every IRONVALE screen.
-- Presentation only: no layout, input or state changes. Admin tools and Roblox core GUIs are left alone.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local Theme=require(game.ReplicatedStorage:WaitForChild("RTS"):WaitForChild("RTSInterfaceTheme90"))
local UI=require(game.ReplicatedStorage.RTS:WaitForChild("IronvaleUI"))
if not(Theme.Stud or Theme.War)then return end
local F=Enum.Font
local map={
 [F.FredokaOne]=Theme.Heading,[F.Antique]=Theme.Heading,[F.LuckiestGuy]=Theme.Heading,[F.Cartoon]=Theme.Heading,
 [F.Gotham]=F.BuilderSansMedium,[F.GothamMedium]=F.BuilderSansBold,[F.GothamSemibold]=F.BuilderSansBold,
 [F.GothamBold]=F.BuilderSansExtraBold,[F.GothamBlack]=F.BuilderSansExtraBold,
 [F.SourceSans]=F.BuilderSans,[F.SourceSansSemibold]=F.BuilderSansBold,[F.SourceSansBold]=F.BuilderSansBold,
 [F.Arial]=F.BuilderSans,[F.ArialBold]=F.BuilderSansBold,
}
local skip={IronvaleAdministration89=true,Freecam=true,TouchGui=true,BubbleChat=true}
local seen=setmetatable({},{__mode="k"})
local function fix(x)
 -- size-aware: the all-caps heading font only on large text (UI.readableFont); stable, so no set/reset loop
 if not x.TextScaled and x.TextSize<11 then x.TextSize=11 end -- 11px floor: smaller is unreadable on phones
 local to=UI.readableFont(map[x.Font]or x.Font,x.TextSize)
 if to~=x.Font then x.Font=to end
end
local function watch(x)
 local screen=x:FindFirstAncestorWhichIsA("ScreenGui")
 if screen and screen:GetAttribute("RTS_PreserveTypography")==true then return end
 if seen[x]then return end
 if not(x:IsA("TextLabel")or x:IsA("TextButton")or x:IsA("TextBox"))then return end
 seen[x]=true;fix(x)
 x:GetPropertyChangedSignal("Font"):Connect(function()fix(x)end)
 if not x:IsA("TextBox")then x:GetPropertyChangedSignal("TextSize"):Connect(function()fix(x)end)end
end
local function gui(g)
 if not g:IsA("LayerCollector")or skip[g.Name]then return end
 for _,d in g:GetDescendants()do watch(d)end
 g.DescendantAdded:Connect(watch)
end
for _,g in pg:GetChildren()do gui(g)end
pg.ChildAdded:Connect(gui)
