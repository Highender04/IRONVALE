local UI=require(script.Parent.IronvaleUI)
local Tray={};Tray.__index=Tray
function Tray.new(o)
 local self=setmetatable({O=o,Expanded=false},Tray)
 local frame=UI.make("Frame",o.Gui,{Name="ConstructionTray",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,12,1,-12),Size=UDim2.fromOffset(146,44),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,ClipsDescendants=true,ZIndex=75});UI.panel(frame);self.Frame=frame
 local toggle=UI.action(frame,"ToggleConstruction","Construction  +",function()self.Expanded=not self.Expanded;self:layout(true)end);toggle.Size=UDim2.new(1,0,0,44);toggle.ZIndex=76;self.Toggle=toggle
 self.TabButtons={}
 self.Search=UI.make("TextBox",frame,{Name="FindBuilding",Text="",PlaceholderText="Find a building…",ClearTextOnFocus=false,TextColor3=UI.C.Text,PlaceholderColor3=UI.C.Muted,Font=UI.Body,TextSize=13,BackgroundColor3=UI.C.Ink,BorderSizePixel=0,Position=UDim2.fromOffset(8,94),Size=UDim2.new(1,-16,0,44),ZIndex=78})
 UI.make("UIPadding",self.Search,{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
 UI.input(self.Search)
 self.Search:GetPropertyChangedSignal("Text"):Connect(function()o.Hud.Search=self.Search.Text;o.Hud:filterBuild()end)
 local tabs=UI.make("Frame",frame,{Position=UDim2.fromOffset(6,46),Size=UDim2.new(1,-12,0,44),BackgroundTransparency=1,ZIndex=76})
 self.Tabs=tabs;self.TabIcons={}
 for i,name in ipairs({"Economy","Army","Defenses","Navy"})do local b=UI.action(tabs,name,name,function()o.Hud.Category=name;o.Hud:filterBuild();self:layout(false)end);b.Position=UDim2.new((i-1)/4,0,0,0);b.Size=UDim2.new(1/4,-3,1,0);b.ZIndex=77;b.TextSize=12;self.TabButtons[name]=b
  local icon=UI.icon(b,({Economy="Wheat",Army="Sword",Defenses="Tower",Navy="Anchor"})[name],26);icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5);icon.ZIndex=78;icon.Visible=false;self.TabIcons[name]=icon end
 -- phones: the closed tray is one square button with a castle icon
 self.ToggleIcon=UI.icon(toggle,"Castle",28);self.ToggleIcon.AnchorPoint=Vector2.new(.5,.5);self.ToggleIcon.Position=UDim2.fromScale(.5,.5);self.ToggleIcon.ZIndex=77;self.ToggleIcon.Visible=false
 o.Panel.ZIndex=77;local function layer(x)if x:IsA("GuiObject")then x.ZIndex=x:IsA("TextButton")and 78 or 79 end end;for _,x in ipairs(o.Panel:GetDescendants())do layer(x)end;o.Panel.DescendantAdded:Connect(layer)
 o.Panel.Parent=frame;o.Panel.Position=UDim2.fromOffset(6,138);o.Panel.Size=UDim2.new(1,-12,1,-144);o.Panel.BackgroundTransparency=1
 o.Grid.CellSize=UDim2.new(.5,-4,0,72);o.Grid.CellPadding=UDim2.fromOffset(4,6)
 task.spawn(function()while o.Gui.Parent do task.wait(.15);self:layout(false)end end)
 return self
end
function Tray:open(category)
 if category then self.O.Hud.Category=category;self.O.Hud:filterBuild()end
 self.Expanded=true;self:layout(true)
end
-- Selection events open construction once; periodic HUD refreshes must not
-- override a player's decision to collapse it. Keep the current category/search.
function Tray:selectionChanged(units)
 if not self.O.Playing()then return end
 for _,unit in ipairs(units)do
  if unit.Parent and unit:GetAttribute("RTS_UnitType")=="Builder"and unit:GetAttribute("RTS_Garrisoned")~=true then
   self:open();return
  end
 end
end
function Tray:layout(animate)
 local o=self.O;local playing=o.Playing();self.Frame.Visible=playing and o.Player:GetAttribute("RTS_OverlayOpen")~=true
 for name,b in self.TabButtons do UI.selected(b,o.Hud.Category==name)end
 local size=o.Gui.AbsoluteSize;local expanded=self.Expanded and not o.BuildingPlacement()
 local touch=require(game:GetService("ReplicatedStorage").RTS.RTSInput216).touch() or size.X<600
 self.Frame.AnchorPoint=touch and Vector2.new(1,1)or Vector2.new(0,1)
 self.Frame.Position=touch and UDim2.new(1,-12,1,expanded and-12 or-156)or UDim2.new(0,12,1,-12)
 o.Player:SetAttribute("RTS_BuildTrayExpanded",expanded)
 local phone=touch and size.Y<440
 local target=UDim2.fromOffset(expanded and math.min(phone and 300 or 360,size.X-24)or(phone and 52 or 154),expanded and math.min(size.Y-24,math.max(228,math.min(410,size.Y-(size.Y<440 and 80 or 180))))or(phone and 52 or 44))
 self.Toggle.Text=expanded and(phone and o.Hud.Category.."  −"or"Construction / "..o.Hud.Category.."  −")or(phone and""or"Construction  +")
 self.Toggle.Size=UDim2.new(1,0,0,phone and not expanded and 52 or 44);self.ToggleIcon.Visible=phone and not expanded
 for name,b in self.TabButtons do b.Text=phone and""or name;self.TabIcons[name].Visible=phone end
 -- phones have no room for the search box; the icon tabs sit right under the header
 self.Search.Visible=not phone
 local gridTop=phone and 94 or 138
 if self.Target~=target then self.Target=target
  if self.Tween then self.Tween:Cancel();self.Tween=nil end
  if animate and not UI.reducedMotion()then self.Tween=game.TweenService:Create(self.Frame,TweenInfo.new(.13),{Size=target});self.Tween:Play()else self.Frame.Size=target end
 end
 o.Panel.Visible=expanded;o.Panel.Position=UDim2.fromOffset(6,gridTop);o.Panel.Size=UDim2.new(1,-12,1,-gridTop-6)
 o.Grid.CellSize=UDim2.new(.5,-4,0,72)
end
return Tray
