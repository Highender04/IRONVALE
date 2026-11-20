-- Static spell warning geometry is generated locally from a single replicated record.
local View={}
function View.mount(root,data)
 if not data.Ring then return end
 root.Transparency=1
 local radius=data.Size.Y/2;local center=data.CF.Position
 for i=0,31 do
  local a=i/32*math.pi*2;local b=(i+.86)/32*math.pi*2
  local p=center+Vector3.new(math.cos(a)*radius,0,math.sin(a)*radius)
  local q=center+Vector3.new(math.cos(b)*radius,0,math.sin(b)*radius)
  local r=Instance.new("Part");r.Name="WarningRune";r.Size=Vector3.new(.16,.1,(q-p).Magnitude)
  r.CFrame=CFrame.lookAt((p+q)/2,q);r.Color=data.Color;r.Material=Enum.Material.Neon;r.Transparency=.24
  r.Anchored=true;r.CanCollide=false;r.CanTouch=false;r.CanQuery=false;r.CastShadow=false;r.Parent=root
 end
end
return View
