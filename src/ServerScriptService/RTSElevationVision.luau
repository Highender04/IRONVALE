-- Reusable terrain advantage. A bridge lip or tiny irregularity grants no bonus.
local V={};V.__index=V
function V.new(o)return setmetatable({O=o,Last=setmetatable({},{__mode="k"})},V)end
function V:update(building)
 local kind=building:GetAttribute("RTS_BuildingType");local def=self.O.C.Buildings[kind]
 if not def then return end
 local base=def.VisionRadius or 38
 if kind~="Outpost"then return end
 local map=self.O.Map();local ground=map and map:FindFirstChild("Ground");if not ground then return end
 local root=building.PrimaryPart;local position=root and root.Position or building:GetPivot().Position
 local previous=self.Last[building];local clock=os.clock()
 if previous and previous.Map==map and(position-previous.Position).Magnitude<.1 and clock-previous.At<2 then return end
 self.Last[building]={Map=map,Position=position,At=clock}
 local root=building.PrimaryPart;local p=building:GetPivot().Position;local foundation=root and root.Position.Y-root.Size.Y/2 or p.Y
 local cfg=self.O.C.HighGroundVision;local heights={}
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.RespectCanCollide=true;ray.FilterDescendantsInstances={map}
 for i=0,7 do local a=i*math.pi/4;local hit=workspace:Raycast(Vector3.new(p.X+math.cos(a)*cfg.SampleRadius,foundation+8,p.Z+math.sin(a)*cfg.SampleRadius),Vector3.new(0,-160,0),ray)
  if hit then heights[#heights+1]=hit.Position.Y end
 end
 table.sort(heights)
 local surrounding=#heights>0 and heights[math.ceil(#heights/2)]or ground.Position.Y+ground.Size.Y/2
 local rise=math.max(0,foundation-surrounding)
 local bonus=rise>=cfg.MinimumHeight and math.min(cfg.MaximumBonus,math.floor(rise*cfg.PerStud))or 0
 building:SetAttribute("RTS_ElevationVisionBonus",bonus);building:SetAttribute("RTS_EffectiveVision",base+bonus);building:SetAttribute("RTS_VisionRadius",base+bonus)
end
return V
