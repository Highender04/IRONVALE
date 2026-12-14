-- Feedback window. Opened by the "Send feedback" row on the Profile page (BindableEvent RTSOpenFeedback).
local Players=game:GetService("Players")
local RTS=game:GetService("ReplicatedStorage"):WaitForChild("RTS")
local UI=require(RTS:WaitForChild("IronvaleUI"))
local player=Players.LocalPlayer
local C=UI.C
local open=Instance.new("BindableEvent");open.Name="RTSOpenFeedback";open.Parent=player:WaitForChild("PlayerScripts")
local gui=UI.make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="Feedback",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=90,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local shade=UI.make("TextButton",gui,{Name="Shade",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=.45,Text="",AutoButtonColor=false,ZIndex=1})
local panel=UI.make("Frame",gui,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(420,0),AutomaticSize=Enum.AutomaticSize.Y,ZIndex=2})
UI.surface(panel,true,.02,12);UI.stroke(panel,C.Gold,.2)
UI.make("UIPadding",panel,{PaddingLeft=UDim.new(0,16),PaddingRight=UDim.new(0,16),PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,16)})
UI.make("UIListLayout",panel,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,10)})
UI.text(panel,"Title","Send feedback",20,{Font=Enum.Font.BuilderSansBold,TextColor3=C.Bright,Size=UDim2.new(1,0,0,26),LayoutOrder=1,ZIndex=3})
UI.text(panel,"Hint","What felt great? What felt bad or confusing? The developer reads every note.",14,{TextColor3=C.Text,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=2,ZIndex=3})
local box=UI.make("TextBox",panel,{Name="Note",Size=UDim2.new(1,0,0,120),BackgroundColor3=C.Raised,TextColor3=C.Bright,PlaceholderText="Type here…",Text="",
 ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.BuilderSans,TextSize=15,LayoutOrder=3,ZIndex=3})
UI.make("UICorner",box,{CornerRadius=UDim.new(0,6)});UI.make("UIPadding",box,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8),PaddingTop=UDim.new(0,6)})
local status=UI.text(panel,"Status","",13,{TextColor3=C.Muted,Size=UDim2.new(1,0,0,18),LayoutOrder=4,ZIndex=3})
local row=UI.make("Frame",panel,{Name="Buttons",BackgroundTransparency=1,Size=UDim2.new(1,0,0,44),LayoutOrder=5,ZIndex=3})
local busy=false
local function close()gui.Enabled=false end
local send=UI.action(row,"Send","Send",function()
 if busy then return end
 busy=true;status.Text="Sending…"
 local r,err=UI.request(RTS:WaitForChild("Events"):FindFirstChild("SendFeedback"),15,box.Text)
 busy=false
 status.Text=(r and r.Message)or err or"Try again."
 if r and r.Ok then box.Text="";task.delay(1.5,close)end
end,true)
local cancel=UI.action(row,"Cancel","Close",close)
send.Size=UDim2.new(.5,-4,1,0);cancel.Size=UDim2.new(.5,-4,1,0);cancel.Position=UDim2.new(.5,4,0,0)
send.ZIndex=4;cancel.ZIndex=4
box:GetPropertyChangedSignal("Text"):Connect(function()if #box.Text>400 then box.Text=box.Text:sub(1,400)end end)
shade.Activated:Connect(close)
local function fit()local s=gui.AbsoluteSize;if s.X>0 then panel.Size=UDim2.fromOffset(math.min(420,s.X-24),0)end end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
open.Event:Connect(function()status.Text="";gui.Enabled=true;fit()end)
