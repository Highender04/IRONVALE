-- Cosmetic feedback uses only visible replicas. It never requests hidden target state.
local View={}
function View.new(o)
 local self={Target=nil,Outline=nil,Label=nil}
 local function clear()
  if self.Outline then self.Outline:Destroy();self.Outline=nil end
  if self.Label then self.Label:Destroy();self.Label=nil end
  self.Target=nil
 end
 local function visible(id)
  if not id then return nil end
  for _,u in o.Units:GetChildren()do if u:GetAttribute("RTS_NetworkId")==id then return u end end
 end
 task.spawn(function()
  while o.Gui.Parent do
   task.wait(.2)
   local selected=o.Selected();local handler=#selected==1 and selected[1]or nil
   if handler and handler:GetAttribute("RTS_UnitType")=="WarHound"then handler=visible(handler:GetAttribute("RTS_HandlerId"))end
   local target
   if o.Active()and handler and handler.Parent and handler:GetAttribute("RTS_UnitType")=="BeastTamer"and handler:GetAttribute("RTS_OwnerUserId")==o.Player.UserId and(handler:GetAttribute("RTS_MarkUntil")or 0)>workspace:GetServerTimeNow()then
    target=visible(handler:GetAttribute("RTS_PackTarget"))
   end
   if target~=self.Target or(self.Outline and not self.Outline.Parent)then
    clear()
    if target and target.PrimaryPart and(target:GetAttribute("RTS_Health")or 0)>0 then
     self.Target=target
     local outline=Instance.new("Highlight");outline.Name="BeastHuntSelection";outline.Adornee=target
     outline.FillTransparency=1;outline.OutlineColor=Color3.fromRGB(219,182,103);outline.OutlineTransparency=.25
     outline.DepthMode=Enum.HighlightDepthMode.Occluded;outline.Parent=target;self.Outline=outline
     local label=Instance.new("BillboardGui");label.Name="BeastHuntMark";label.Adornee=target.PrimaryPart
     label.Size=UDim2.fromOffset(54,16);label.StudsOffset=Vector3.new(0,4.2,0);label.MaxDistance=160;label.AlwaysOnTop=false
     local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text="HUNT"
     text.TextColor3=outline.OutlineColor;text.Font=Enum.Font.FredokaOne;text.TextSize=11;text.TextStrokeTransparency=.4;text.Parent=label
     label.Parent=target;self.Label=label
    end
   end
  end
  clear()
 end)
 return self
end
return View
