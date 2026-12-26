-- A damage type recolours the metal of a weapon: normal, light and dark tone.
local function rgb(...)return Color3.fromRGB(...)end
M.Tint={Fire={rgb(255,142,40),rgb(255,214,92),rgb(190,58,50)},Frost={rgb(126,214,250),rgb(220,244,255),rgb(64,140,200)},Poison={rgb(128,226,84),rgb(206,255,150),rgb(62,140,48)},
 Storm={rgb(150,150,255),rgb(226,222,255),rgb(92,84,200)},Blood={rgb(200,44,52),rgb(255,120,120),rgb(120,20,34)}}
local tones={[1]=1,[2]=2,[3]=3,[4]=1,[5]=2,[6]=3,[16]=1,[17]=3}
local stone={[18]=1,[19]=2,[20]=3}
-- One Model of anchored parts, `unit` studs per grid cell, standing on the origin.
function M.build(name,unit,element)
 local tint=element and M.Tint[element]
 local model=Instance.new("Model");model.Name=name;unit=unit or .1
 for row in(M.Data[name]or M.Data.coin):gmatch(".......")do
  local v={};for i=1,7 do v[i]=string.find(M.Digits,row:sub(i,i),1,true)-1 end
  local p=Instance.new("Part");p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
  p.Material=Enum.Material.SmoothPlastic;p.Color=tint and(tones[v[7]]or name:sub(1,5)=="siege"and stone[v[7]])and tint[tones[v[7]]or stone[v[7]]]or M.Colors[v[7]]
  p.Size=Vector3.new(v[4],v[5],v[6])*unit;p.CFrame=CFrame.new(Vector3.new(v[1]-24+v[4]/2,v[2]+v[5]/2,v[3]-24+v[6]/2)*unit);p.Parent=model
 end
 return model
end
-- A still picture of a model for menus. Setting the "Turn" attribute (degrees) turns it; it only redraws when something changes.
function M.picture(parent,name,props)
 local view=Instance.new("ViewportFrame");view.Name="ForgePicture";view.BackgroundTransparency=1;view.BorderSizePixel=0
 view.Ambient=Color3.fromRGB(150,150,165);view.LightColor=Color3.fromRGB(255,244,224);view.LightDirection=Vector3.new(-.5,-1,.9)
 if parent and parent:IsA("GuiObject")then view.ZIndex=parent.ZIndex+1 end
 for k,v in props or{}do if k=="Element"then view:SetAttribute(k,v)else view[k]=v end end
 local camera=Instance.new("Camera");camera.FieldOfView=20;camera.Parent=view;view.CurrentCamera=camera
 local function aim()local a=math.rad(view:GetAttribute("Turn")or 24)
  camera.CFrame=CFrame.lookAt(Vector3.new(0,2.4,0)+Vector3.new(math.sin(a)*15,3.4,-math.cos(a)*15),Vector3.new(0,2.4,0))end
 local function show()
  local old=view:FindFirstChildOfClass("Model");if old then old:Destroy()end
  M.build(view:GetAttribute("Model"),.1,view:GetAttribute("Element")).Parent=view
 end
 view:SetAttribute("Model",name);show();aim()
 view:GetAttributeChangedSignal("Turn"):Connect(aim);view:GetAttributeChangedSignal("Model"):Connect(show)
 view.Parent=parent;return view
end
return M
