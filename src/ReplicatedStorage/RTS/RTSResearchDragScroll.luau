-- Mouse dragging supplements native wheel, touch and scrollbar controls.
local Input=game:GetService("UserInputService")
local Pan={};Pan.__index=Pan
function Pan.new(scroll)
 local self=setmetatable({Scroll=scroll,Connections={},BlockedUntil=0},Pan)
 local function connect(signal,callback)self.Connections[#self.Connections+1]=signal:Connect(callback)end
 connect(scroll.InputBegan,function(input)self:begin(input)end)
 connect(Input.InputChanged,function(input)if input.UserInputType==Enum.UserInputType.MouseMovement then self:move(Vector2.new(input.Position.X,input.Position.Y))end end)
 connect(Input.InputEnded,function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 then self:finish()end end)
 connect(Input.WindowFocusReleased,function()self:finish()end)
 connect(scroll:GetPropertyChangedSignal("Visible"),function()if not scroll.Visible then self:finish()end end)
 connect(scroll.Destroying,function()self:finish();for _,c in self.Connections do c:Disconnect()end;table.clear(self.Connections)end)
 return self
end
function Pan:bind(button)
 self.Connections[#self.Connections+1]=button.InputBegan:Connect(function(input)self:begin(input)end)
end
function Pan:begin(input)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 or self.Start then return end
 local at=Vector2.new(input.Position.X,input.Position.Y)-self.Scroll.AbsolutePosition
 local size=self.Scroll.AbsoluteSize;local bar=self.Scroll.ScrollBarThickness+3
 if (self.Scroll.AbsoluteCanvasSize.X>size.X and at.Y>size.Y-bar)or(self.Scroll.AbsoluteCanvasSize.Y>size.Y and at.X>size.X-bar)then return end
 self.Start=Vector2.new(input.Position.X,input.Position.Y);self.Origin=self.Scroll.CanvasPosition;self.Scrolling=self.Scroll.ScrollingEnabled;self.Dragging=false
end
function Pan:move(point)
 if not self.Start then return end
 local delta=point-self.Start
 if not self.Dragging and delta.Magnitude<6 then return end
 self.Dragging=true;self.BlockedUntil=os.clock()+.2;self.Scroll.ScrollingEnabled=false
 local maximum=self.Scroll.AbsoluteCanvasSize-self.Scroll.AbsoluteWindowSize
 -- Same direction as dragging the scrollbar: mouse right reveals the right side.
 local at=self.Origin+delta
 self.Scroll.CanvasPosition=Vector2.new(math.clamp(at.X,0,math.max(0,maximum.X)),math.clamp(at.Y,0,math.max(0,maximum.Y)))
end
function Pan:finish()
 if not self.Start then return end
 if self.Dragging then self.BlockedUntil=os.clock()+.2 end
 self.Scroll.ScrollingEnabled=self.Scrolling;self.Start=nil;self.Dragging=false
end
function Pan:blocksClick()return self.Dragging or os.clock()<self.BlockedUntil end
return Pan
