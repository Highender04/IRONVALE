local UI=require(script.Parent.IronvaleUI)
local Picker={};Picker.__index=Picker
function Picker.new(o)
 local self=setmetatable({O=o},Picker)
 local p=UI.make("Frame",o.Gui,{Name="FormationPicker",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,1,-200),Size=UDim2.fromOffset(272,230),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,Visible=false,ZIndex=600});UI.panel(p);self.Panel=p
 for i,id in ipairs(o.C.FormationOrder)do
  local b=UI.action(p,id,id.." · "..o.C.Formations[id].Description,function()local list=o.Selected();if #list>0 then o.Command:FireServer("SetFormation",list,nil,id)end;p.Visible=false end)
  b.Position=UDim2.fromOffset(8,8+(i-1)*52);b.Size=UDim2.new(1,-16,0,48);b.TextSize=11;b.TextWrapped=true;b.ZIndex=601
 end
 o.Player:GetAttributeChangedSignal("RTS_MatchPhase"):Connect(function()p.Visible=false end)
 return self
end
function Picker:toggle()
 local size=self.O.Gui.AbsoluteSize;self.Panel.Position=UDim2.new(1,-12,0,math.max(8,math.min(105,size.Y-242)))
 local list=self.O.Selected();local current=list[1]and list[1]:GetAttribute("RTS_Formation")or"Box"
 for _,b in ipairs(self.Panel:GetChildren())do if b:IsA("TextButton")then UI.selected(b,b.Name==current) end end
 self.Panel.Visible=not self.Panel.Visible
end
return Picker
