-- Per-plugin adornments live in CoreGui, never in shared maps or saved templates.
local Grid={};Grid.__index=Grid
function Grid.new()
 local self=setmetatable({Lines={}},Grid);self.Root=Instance.new("Folder");self.Root.Name="IronvaleLocalGrid64";self.Root.Parent=game.CoreGui
 for i=1,66 do local a=Instance.new("BoxHandleAdornment");a.Name="GridLine";a.AlwaysOnTop=true;a.ZIndex=2;a.Transparency=.65;a.Visible=false;a.Parent=self.Root;self.Lines[i]=a end
 self.Cell=Instance.new("BoxHandleAdornment");self.Cell.AlwaysOnTop=true;self.Cell.ZIndex=3;self.Cell.Transparency=.78;self.Cell.Color3=Color3.fromRGB(230,190,88);self.Cell.Parent=self.Root
 return self
end
function Grid:update(m,p,o)
 if not m or not p or not o.GridVisible then self.Root.Parent=nil;return end
 self.Root.Parent=game.CoreGui
 local step=math.max(1,o.Grid or 4);local extent=math.min(64,step*15);local g=m.Ground
 local y=o.GridPlane=="Ground"and(g.Position.Y+g.Size.Y/2)or o.GridPlane=="Height"and(g.Position.Y+g.Size.Y/2+(o.PlacementHeight or 0))or p.Y
 y+=.06
 local x=g.Position.X+math.round((p.X-g.Position.X)/step)*step;local z=g.Position.Z+math.round((p.Z-g.Position.Z)/step)*step
 local camera=workspace.CurrentCamera;local distance=camera and(camera.CFrame.Position-p).Magnitude or 80
 local stroke=math.clamp(distance*.0015,.06,.6)
 local index=0
 for axis=1,2 do for i=-15,15 do
  index+=1;local a=self.Lines[index];local offset=i*step
  local at=axis==1 and Vector3.new(x+offset,y,z)or Vector3.new(x,y,z+offset)
  local lo=axis==1 and math.max(g.Position.Z-g.Size.Z/2,z-extent)or math.max(g.Position.X-g.Size.X/2,x-extent)
  local hi=axis==1 and math.min(g.Position.Z+g.Size.Z/2,z+extent)or math.min(g.Position.X+g.Size.X/2,x+extent)
  local inside=math.abs(at.X-g.Position.X)<=g.Size.X/2 and math.abs(at.Z-g.Position.Z)<=g.Size.Z/2 and hi>lo
  a.Visible=inside;a.Adornee=g;a.Transparency=i%4==0 and .3 or .48;a.Color3=i%4==0 and Color3.fromRGB(225,197,125)or Color3.fromRGB(108,183,207)
  if inside then
   at=axis==1 and Vector3.new(at.X,y,(lo+hi)/2)or Vector3.new((lo+hi)/2,y,at.Z)
   a.CFrame=g.CFrame:ToObjectSpace(CFrame.new(at));a.Size=axis==1 and Vector3.new(stroke,.055,hi-lo)or Vector3.new(hi-lo,.055,stroke)
  end
 end end
 for i=index+1,#self.Lines do self.Lines[i].Visible=false end
 self.Cell.Adornee=g;self.Cell.Visible=true;self.Cell.Size=Vector3.new(step,.035,step);self.Cell.CFrame=g.CFrame:ToObjectSpace(CFrame.new(x,y+.02,z))
end
function Grid:Destroy()self.Root:Destroy()end
return Grid