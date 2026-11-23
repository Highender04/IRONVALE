-- Selected types at a glance: one tile per unit or building type with its count, above the selection dock.
-- Clicking a tile drops that type from the selection. Purely client-side display; no gameplay state.
local UI=require(script.Parent.IronvaleUI)
local P=UI.C
local Strip={};Strip.__index=Strip
local TILE,GAP=58,6

-- o: Gui, Dock, Icons, Constants, Tooltip?, Visible(), Groups() -> {{Kind,Count,Building?,Team?}}, Remove(group)
function Strip.new(o)
 local self=setmetatable({O=o,Tiles={}},Strip)
 self.Root=UI.make("Frame",o.Gui,{Name="SelectionStrip",BackgroundTransparency=1,Size=UDim2.fromOffset(0,TILE),Visible=false,ZIndex=30})
 UI.make("UIListLayout",self.Root,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,GAP),SortOrder=Enum.SortOrder.LayoutOrder})
 return self
end

local function signature(groups)
 local parts={}
 for _,g in groups do parts[#parts+1]=(g.Building and"B"or"U")..tostring(g.Kind)..":"..g.Count..":"..tostring(g.Team) end
 return table.concat(parts,"|")
end

function Strip:build(groups)
 for _,tile in self.Tiles do tile:Destroy() end
 self.Tiles={}
 local C=self.O.Constants
 for i,g in groups do
  local def=(g.Building and C.Buildings or C.Units)[g.Kind] or {}
  local name=def.DisplayName or tostring(g.Kind)
  local b=UI.make("TextButton",self.Root,{Name="Selected_"..tostring(g.Kind),Text="",LayoutOrder=i,Size=UDim2.fromOffset(TILE,TILE),ZIndex=31})
  UI.button(b)
  self.O.Icons:attach(b,g.Building and"Building"or"Unit",g.Kind,g.Team or 1)
  local view=b:FindFirstChild("ModelIcon")
  if view then view.Position=UDim2.fromOffset(3,3);view.Size=UDim2.new(1,-6,1,-6)
  else UI.text(b,"Initials",name:sub(1,3),13,{Font=UI.Strong,TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1),ZIndex=b.ZIndex+1}) end
  local caption=b:FindFirstChild("PortraitCaption");if caption then caption.Visible=false end
  UI.text(b,"Count","x"..g.Count,16,{Font=UI.Heading,TextColor3=P.Text,TextXAlignment=Enum.TextXAlignment.Right,TextYAlignment=Enum.TextYAlignment.Bottom,
   Size=UDim2.new(1,-5,1,-2),TextWrapped=false,TextStrokeTransparency=.2,TextStrokeColor3=P.Ink,ZIndex=b.ZIndex+3})
  if self.O.Tooltip then self.O.Tooltip(b,function()return name.." x"..g.Count.."\nClick to remove from selection."end)end
  b.Activated:Connect(function()self.O.Remove(g)end)
  self.Tiles[#self.Tiles+1]=b
 end
end

function Strip:update()
 local o=self.O
 local groups=o.Visible() and o.Groups() or {}
 local total=0;for _,g in groups do total+=g.Count end
 local show=total>1 and o.Dock.Visible
 self.Root.Visible=show
 if not show then return end
 local key=signature(groups)
 if key~=self.Key then self.Key=key;self:build(groups)end
 local pos=o.Dock.AbsolutePosition
 self.Root.Size=UDim2.fromOffset(#groups*(TILE+GAP)-GAP,TILE)
 self.Root.Position=UDim2.fromOffset(pos.X,pos.Y-TILE-8)
end

return Strip
