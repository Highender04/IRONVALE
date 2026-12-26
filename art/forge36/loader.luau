-- One Model of anchored parts, `unit` studs per grid cell, standing on the origin.
function M.build(name,unit)
 local model=Instance.new("Model");model.Name=name;unit=unit or .1
 for row in(M.Data[name]or M.Data.coin):gmatch(".......")do
  local v={};for i=1,7 do v[i]=string.find(M.Digits,row:sub(i,i),1,true)-1 end
  local p=Instance.new("Part");p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Material=Enum.Material.SmoothPlastic;p.Color=M.Colors[v[7]]
  p.Size=Vector3.new(v[4],v[5],v[6])*unit;p.CFrame=CFrame.new(Vector3.new(v[1]-24+v[4]/2,v[2]+v[5]/2,v[3]-24+v[6]/2)*unit);p.Parent=model
 end
 return model
end
-- A still picture of a model for menus. Setting the "Turn" attribute (degrees) turns it; it only redraws when something changes.
function M.picture(parent,name,props)
 local view=Instance.new("ViewportFrame");view.Name="ForgePicture";view.BackgroundTransparency=1;view.BorderSizePixel=0
 view.Ambient=Color3.fromRGB(150,150,165);view.LightColor=Color3.fromRGB(255,244,224);view.LightDirection=Vector3.new(-.5,-1,.9)
 if parent and parent:IsA("GuiObject")then view.ZIndex=parent.ZIndex+1 end
 for k,v in props or{}do view[k]=v end
 local camera=Instance.new("Camera");camera.FieldOfView=20;camera.Parent=view;view.CurrentCamera=camera
 local function aim()local a=math.rad(view:GetAttribute("Turn")or 24)
  camera.CFrame=CFrame.lookAt(Vector3.new(0,2.4,0)+Vector3.new(math.sin(a)*15,3.4,-math.cos(a)*15),Vector3.new(0,2.4,0))end
 local function show()
  local old=view:FindFirstChildOfClass("Model");if old then old:Destroy()end
  M.build(view:GetAttribute("Model"),.1).Parent=view
 end
 view:SetAttribute("Model",name);show();aim()
 view:GetAttributeChangedSignal("Turn"):Connect(aim);view:GetAttributeChangedSignal("Model"):Connect(show)
 view.Parent=parent;return view
end
return M
