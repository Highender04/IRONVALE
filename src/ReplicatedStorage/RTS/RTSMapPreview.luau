-- Detailed static previews use a separate Camera and never alter the player's camera.
local Preview={}
local Assets=require(script.Parent:WaitForChild("RTSAssets213")) -- pass 213: previews arrive on demand
local function status(parent,text)
 local l=Instance.new("TextLabel");l.Name="PreviewStatus";l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1
 l.Text=text;l.TextColor3=Color3.fromRGB(175,187,183);l.Font=Enum.Font.BuilderSansMedium;l.TextSize=12;l.Parent=parent;return l
end
function Preview.mount(parent,name)
 local view=Instance.new("ViewportFrame");view.Name="MapPreview";view.BackgroundColor3=Color3.fromRGB(24,34,38);view.BorderSizePixel=0
 view.Ambient=Color3.fromRGB(185,194,190);view.LightColor=Color3.fromRGB(255,245,224);view.LightDirection=Vector3.new(-.35,-1,-.25)
 view.Active=false;view:SetAttribute("MapName",name or "");view.Parent=parent
 local loading=status(view,"Preview loading…")
 task.spawn(function()
  local deadline=os.clock()+45;local template -- a player who just joined is still downloading the place: keep waiting
  repeat
   if not view.Parent then return end
   template=Assets.find("MapPreviews",name or "")
   if template and template:GetAttribute("RTS_PreviewReady")and #template:GetChildren()>=(template:GetAttribute("RTS_PreviewPartCount")or math.huge)then break end
   task.wait(.1)
  until os.clock()>deadline
  if not view.Parent then return end
  if not template or #template:GetChildren()<(template:GetAttribute("RTS_PreviewPartCount")or math.huge)then loading.Text="Preview unavailable";return end
  local scene=template:Clone();scene.Name="MapScene"
  if not view.Parent then scene:Destroy();return end
  scene.Parent=view
  local camera=Instance.new("Camera");camera.Name="PreviewCamera";camera.FieldOfView=12
  local extent=math.max(template:GetAttribute("RTS_PreviewWidth")or 560,template:GetAttribute("RTS_PreviewDepth")or 560)
  local function fit()
   if not view.Parent then return end
   local aspect=math.max(.2,view.AbsoluteSize.X/math.max(1,view.AbsoluteSize.Y))
   local bounds,size=scene:GetBoundingBox();local target=bounds.Position
   local direction=Vector3.new(0,math.sin(math.rad(62)),math.cos(math.rad(62)))
   local rotation=CFrame.lookAt(direction,Vector3.zero)
   local tangent=math.tan(math.rad(camera.FieldOfView/2));local distance=1
   for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
    local corner=bounds:PointToWorldSpace(size*Vector3.new(x,y,z)/2)-target
    local q=rotation:VectorToObjectSpace(corner)
    distance=math.max(distance,q.Z+math.max(math.abs(q.X)/(tangent*aspect),math.abs(q.Y)/tangent))
   end end end
   camera.CFrame=CFrame.new(target+direction*distance*1.08)*rotation.Rotation
  end
  fit();camera.Parent=view;view.CurrentCamera=camera
  local connection=view:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
  view.Destroying:Once(function()connection:Disconnect()end)
  loading:Destroy()
  do
   local badge=Instance.new("TextLabel");badge.Name="NavalMapBadge";badge.Text=template:GetAttribute("RTS_NavalEnabled")and"RIVER FLEETS"or"LAND ONLY";badge.Font=Enum.Font.BuilderSansBold;badge.TextSize=10;badge.TextColor3=Color3.fromRGB(218,206,168);badge.BackgroundColor3=Color3.fromRGB(28,43,48);badge.BackgroundTransparency=.12;badge.BorderSizePixel=0;badge.Size=UDim2.fromOffset(102,22);badge.Position=UDim2.fromOffset(5,5);badge.Parent=view
  end
  view:SetAttribute("Ready",true);view:SetAttribute("PartCount",template:GetAttribute("RTS_PreviewPartCount"))
 end)
 return view
end
return Preview