-- Static model portraits use public blueprints, never private world replicas.
local Icons={}
Icons.__index=Icons
local function visibleBounds(model)
 local low=Vector3.new(math.huge,math.huge,math.huge)
 local high=-low
 local found=false
 for _,part in ipairs(model:GetDescendants())do
  if part:IsA("BasePart")and part.Transparency<.995 then
   found=true
   local half=part.Size*.5
   for _,x in ipairs({-1,1})do for _,y in ipairs({-1,1})do for _,z in ipairs({-1,1})do
    local p=part.CFrame:PointToWorldSpace(half*Vector3.new(x,y,z))
    low=Vector3.new(math.min(low.X,p.X),math.min(low.Y,p.Y),math.min(low.Z,p.Z))
    high=Vector3.new(math.max(high.X,p.X),math.max(high.Y,p.Y),math.max(high.Z,p.Z))
   end end end
  end
 end
 if found then return(low+high)*.5,high-low end
 local bounds,size=model:GetBoundingBox()
 return bounds.Position,size
end
function Icons.new(RTS)
 return setmetatable({Assets=RTS:WaitForChild("Visuals")},Icons)
end
function Icons:attach(button,kind,typeName,team)
 if button:FindFirstChild("ModelIcon")then return end
 if typeName=="Castle"then kind="Castle"end
 local template=self.Assets:FindFirstChild(kind.."_"..typeName.."_"..tostring(team or 1))
  or self.Assets:FindFirstChild(kind.."_"..typeName.."_1")
 if not template then return end
 local view=Instance.new("ViewportFrame")
 view.Name="ModelIcon";view.BackgroundTransparency=1;view.BorderSizePixel=0
 view.Position=UDim2.new(0,3,0,3);view.Size=UDim2.new(.36,-3,1,-6)
 view.Ambient=Color3.fromRGB(202,200,181);view.LightColor=Color3.fromRGB(255,231,186)
 view.LightDirection=Vector3.new(-1,-1,-1);view.ZIndex=button.ZIndex+1
 view.Active=false;view.Parent=button
 local world=Instance.new("WorldModel");world.Parent=view
 local model=template:Clone();model.Name="Portrait"
 for _,x in model:GetDescendants()do
  if x:IsA("BasePart")then x.Anchored=true;x.CanCollide=false;x.CanTouch=false;x.CanQuery=false
  elseif x:IsA("LuaSourceContainer")or x:IsA("BillboardGui")or x:IsA("Humanoid")then x:Destroy()end
 end
 model:PivotTo(CFrame.new());model.Parent=world
 local center,size=visibleBounds(model)
 local radius=math.max(size.X,size.Y,size.Z)*.5
 local camera=Instance.new("Camera");camera.FieldOfView=32
 camera.CFrame=CFrame.lookAt(center+Vector3.new(-1.1,.8,-1.65).Unit*math.max(4,radius*4.2),center)
 camera.Parent=view;view.CurrentCamera=camera
 local text=Instance.new("TextLabel");text.Name="PortraitCaption"
 text.BackgroundTransparency=1;text.Position=UDim2.new(.38,1,0,3);text.Size=UDim2.new(.62,-8,1,-6)
 text.Font=button.Font;text.TextSize=math.max(12,button.TextSize);text.TextWrapped=true;text.RichText=true
 text.TextColor3=button.TextColor3;text.TextXAlignment=Enum.TextXAlignment.Left
 text.TextYAlignment=Enum.TextYAlignment.Center;text.ZIndex=button.ZIndex+2
 text.TextStrokeTransparency=1
 text.Text=button.Text;text.Parent=button
 button:SetAttribute("RTS_PortraitCaption91",true)
 button.TextTransparency=1;button.TextStrokeTransparency=1
 -- A portrait has one rendered label. Clear the legacy button text as well as
 -- hiding it, so availability refreshes cannot draw a second text layer.
 local connections={}
 local function connect(signal,callback)
  table.insert(connections,signal:Connect(callback))
 end
 local function escape(label)
  return (label:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"))
 end
 local function syncLabel()
  local label=button.Text
  if label==""or not text.Parent then return end
  local title,details=label:match("^([^\n]+)\n(.+)$")
  text.Text=title and ('<b>'..escape(title)..'</b>\n<font color="#D7C28F" size="11">'..escape(details)..'</font>') or escape(label)
  button:SetAttribute("RTS_PortraitLabel102",label)
  button.Text=""
 end
 syncLabel()
 local correcting=false
 connect(button:GetPropertyChangedSignal("TextTransparency"),function()
  if correcting or not text.Parent then return end
  local opacity=button.TextTransparency
  if opacity~=1 then text.TextTransparency=opacity;correcting=true;button.TextTransparency=1;correcting=false end
 end)
 connect(button:GetPropertyChangedSignal("TextStrokeTransparency"),function()
  if button.TextStrokeTransparency~=1 then button.TextStrokeTransparency=1 end
 end)
 connect(button:GetPropertyChangedSignal("Text"),syncLabel)
 connect(button:GetPropertyChangedSignal("TextColor3"),function()if text.Parent then text.TextColor3=button.TextColor3 end end)
 connect(button:GetPropertyChangedSignal("Font"),function()if text.Parent then text.Font=button.Font end end)
 connect(button:GetPropertyChangedSignal("TextSize"),function()if text.Parent then text.TextSize=math.max(12,button.TextSize) end end)
 -- Selection portraits are reused. Disconnect listeners when their old caption
 -- is removed, rather than retaining every previously selected model.
 connect(text.Destroying,function()
  for _,connection in ipairs(connections)do connection:Disconnect()end
  table.clear(connections)
 end)
end
return Icons
