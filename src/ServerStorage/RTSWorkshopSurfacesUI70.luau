-- Surface authoring UI. Uses the existing dock widget and owns only its active tool/history action.
local Module={}
function Module.new(ctx)
 local E=ctx.E;local S=E.Surfaces;local L=S.Library
 local plugin=ctx.Plugin;local Selection=game:GetService("Selection");local Input=game:GetService("UserInputService");local History=game:GetService("ChangeHistoryService")
 local make,button,caption,ordered,list,bind=ctx.Make,ctx.Button,ctx.Caption,ctx.Ordered,ctx.List,ctx.Bind
 local P=ctx.Theme;local page=ctx.Pages.Surfaces
 local self={Active=false,Mode="Pick",Busy=false,Dead=false};local selected={};local setting=L.settings(L.entries()[1]);local sample;local layer
 local scope="Part";local filter="All";local paintTarget="Visible";local replaceScope="Selected";local replaceMatch="Both"
 local brush={Size=24,Shape="Circle",Edge="Hard",Spacing=.3,Grid=0}
 local personal={Colors={},FavoriteColors={},Materials={},FavoriteMaterials={},FavoritePresets={}}
 local loaded,saved=pcall(function()return plugin:GetSetting("IronvaleSurfaces70")end)
 if loaded and type(saved)=="table"then for k,v in saved do if type(v)=="table"and personal[k]then personal[k]=v end end end
 local function persist()pcall(function()plugin:SetSetting("IronvaleSurfaces70",personal)end)end
 local function recent(key,value)
  local values=personal[key];local at=table.find(values,value);if at then table.remove(values,at)end;table.insert(values,1,value)
  while #values>16 do table.remove(values)end;persist()
 end
 local function favorite(key,value)
  local values=personal[key];local at=table.find(values,value)
  if at then table.remove(values,at)else table.insert(values,1,value)end;persist()
 end
 local function safe(fn)return function(...)local ok,err=pcall(fn,...);if not ok then ctx.Say(tostring(err):gsub("^.-:%d+: ",""),true)end end end
 local function row(parent,height)
  return ordered(make("Frame",parent,{Size=UDim2.new(1,0,0,height or 34),BackgroundTransparency=1}))
 end
 local function pair(parent,a,b,fa,fb)
  local f=row(parent);local ba=button(f,a:gsub("%W",""),a,safe(fa),34);ba.Size=UDim2.new(.5,-3,1,0)
  local bb=button(f,b:gsub("%W",""),b,safe(fb),34);bb.Position=UDim2.new(.5,3,0,0);bb.Size=UDim2.new(.5,-3,1,0);return ba,bb
 end
 local choiceGroups={};local choiceValues={}
 local function choices(parent,values,chosen,callback,group)
  local f=row(parent);local buttons={}
  if group then choiceGroups[group]=choiceGroups[group]or{};table.insert(choiceGroups[group],buttons);if chosen then choiceValues[group]=chosen end end
  for i,v in values do local b=button(f,tostring(v):gsub("%W",""),tostring(v),nil,34);b.Size=UDim2.new(1/#values,-4,1,0);b.Position=UDim2.new((i-1)/#values,0,0,0);b.TextSize=11;buttons[v]=b
   bind(b.Activated,safe(function()callback(v);if group then choiceValues[group]=v end;for _,set in group and choiceGroups[group]or{buttons}do for key,x in set do x.BackgroundColor3=key==v and P.Gold or P.Raised;x.TextColor3=key==v and P.Ink or P.Text end end end))
   local active=group and choiceValues[group]or chosen;b.BackgroundColor3=v==active and P.Gold or P.Raised;b.TextColor3=v==active and P.Ink or P.Text
  end;return buttons
 end
 local fieldBoxes={}
 local function field(parent,label,value,callback)
  local f=row(parent,32);local labelUi=make("TextLabel",f,{Text=label,TextSize=11,Font=Enum.Font.BuilderSansMedium,TextColor3=P.Muted,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(.49,0,1,0)})
  local box=make("TextBox",f,{Name=label:gsub("%W",""),Text=tostring(value),ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=P.Text,BackgroundColor3=P.Panel,BorderSizePixel=0,Position=UDim2.new(.5,0,0,0),Size=UDim2.new(.5,0,1,0)})
  fieldBoxes[label]=box;bind(box.FocusLost,safe(function()callback(box.Text)end));return box
 end
 local function fold(parent,title,open)
  local b=ordered(button(parent,title:gsub("%W",""),(open and"- "or"+ ")..title,nil,34))
  local f=ordered(make("Frame",parent,{Name=title:gsub("%W",""),Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=open==true}));list(f,6)
  bind(b.Activated,function()f.Visible=not f.Visible;b.Text=(f.Visible and"- "or"+ ")..title end);return f,b
 end
 local status=caption(page,"Click Pick surface, then click your map. Shift-click adds targets.",26)
 local targetInfo=caption(page,"No surface selected",40)
 local liveRow=row(page,88)
 local preview=make("ViewportFrame",liveRow,{Name="FinishPreview",Size=UDim2.fromOffset(98,86),BackgroundColor3=P.Panel,BorderSizePixel=0,Ambient=Color3.fromRGB(195,199,187),LightColor=Color3.fromRGB(255,241,213),LightDirection=Vector3.new(-.6,-1,-.8)})
 local previewWorld=Instance.new("WorldModel");previewWorld.Parent=preview
 local previewCamera=Instance.new("Camera");previewCamera.FieldOfView=35;previewCamera.Parent=preview;preview.CurrentCamera=previewCamera
 local swatch=make("Frame",liveRow,{Name="ChosenColor",Position=UDim2.fromOffset(110,0),Size=UDim2.new(1,-110,0,28),BackgroundColor3=L.color(setting.Color),BorderSizePixel=0})
 local chosenInfo=make("TextLabel",liveRow,{Name="ChosenAppearance",Text="",Position=UDim2.fromOffset(110,32),Size=UDim2.new(1,-110,0,54),TextSize=11,Font=Enum.Font.BuilderSansMedium,TextColor3=P.Text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1})
 local refresh,changed,rebuildPresets,rebuildMaterials,refreshColors
 local previewOp,previewHistory,stroke,strokeHistory;local previewDirty=false;local previewTime=0;local lastHit,lastDab;local changingSelection=false;local cancelled=false
 local hover=Instance.new("SelectionBox");hover.Name="IronvaleSurfaceHover70";hover.LineThickness=.035;hover.SurfaceTransparency=1;hover.Color3=P.Gold;hover.Parent=game.CoreGui
 local footprint=Instance.new("CylinderHandleAdornment");footprint.Name="IronvaleSurfaceBrush70";footprint.Color3=P.Gold;footprint.Transparency=.65;footprint.Height=.04;footprint.AlwaysOnTop=false;footprint.Visible=false;footprint.Parent=game.CoreGui
 local square=Instance.new("BoxHandleAdornment");square.Name="IronvaleSurfaceSquare70";square.Color3=P.Gold;square.Transparency=.8;square.AlwaysOnTop=false;square.Visible=false;square.Parent=game.CoreGui
 local function parts()
  return S.parts(ctx.Working(),selected,{Scope=scope,Filter=filter})
 end
 local function cancelPreview()
  if previewOp then previewOp:cancel();previewOp=nil end
  if previewHistory then local id=previewHistory;previewHistory=nil;History:FinishRecording(id,Enum.FinishRecordingOperation.Cancel)end
 end
 local function finishStroke(commit)
  if stroke then
   local active=stroke;stroke=nil
   if commit then local ok,n=pcall(function()return active:commit()end);if ok then ctx.Dirty();status.Text="Painted "..n.." surfaces · Ctrl+Z to undo this stroke."else active:cancel();ctx.Say(n,true);commit=false end
   else active:cancel()end
  end
  if strokeHistory then local id=strokeHistory;strokeHistory=nil;History:FinishRecording(id,commit and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)end
  lastDab=nil
 end
 function self:Stop()
  self.Active=false;hover.Adornee=nil;footprint.Visible=false;square.Visible=false
  finishStroke(true);cancelPreview()
 end
 local function start(mode)
  ctx.Stop();self.Active=true;self.Mode=mode;plugin:Activate(true)
  status.Text=mode=="Pick"and"Click a surface. Shift-click adds/removes targets. X stops."or mode=="Brush"and"Drag to paint · release for one Undo action · X stops."or mode=="Layer"and"Click a surface to restrict painting to its layer."or mode=="Fill"and"Click a connected material region to fill."or"Click to sample an existing appearance."
  ctx.Say(status.Text)
 end
 local targeting,targetToggle=fold(page,"Selection & targeting",false)
 pair(targeting,"Pick surface","Use Studio selection",function()start("Pick")end,function()
  cancelPreview();selected={}
  for _,p in Selection:Get()do if p~=ctx.Working()and p:IsDescendantOf(ctx.Working())then selected[#selected+1]=p end end;refresh()
 end)
 choices(targeting,{"Part","Object","Selected"},scope,function(v)cancelPreview();scope=v;refresh()end)
 caption(targeting,"Target filter · Ground picks below decorative objects",20)
 choices(targeting,{"All","Ground","Rocks"},filter,function(v)filter=v;refresh()end,"TargetFilter")
 choices(targeting,{"Vegetation","Structures","Liquids"},nil,function(v)filter=v;refresh()end,"TargetFilter")
 pair(targeting,"Copy appearance","Eyedropper",function()
  local p=parts();assert(p[1],"Select a surface first.");sample=S.read(p[1]);setting=table.clone(sample);changed(true);ctx.Say("Appearance copied. Select another surface and Apply.")
 end,function()start("Sample")end)
 local applyButton,cancelButton=pair(page,"Apply finish","Cancel preview",function()
  if previewOp then
   local n=previewOp:commit();previewOp=nil;History:FinishRecording(previewHistory,Enum.FinishRecordingOperation.Commit);previewHistory=nil;ctx.Dirty();ctx.Say("Applied to "..n.." surfaces.")
  else
   local targets=parts();assert(#targets>0,"Pick editable surfaces first.");local d=S.normalize(setting)
   ctx.Run("Apply surface finish",function()
    self.Busy=true;cancelled=false
    local ok,n=pcall(S.apply,ctx.Working(),targets,d,function(i,total)status.Text="Applying "..i.." / "..total.." surfaces…"end,function()return cancelled end)
    self.Busy=false;if not ok then error(n)end
    recent("Colors",d.Color);return "Applied finish to "..n.." surfaces."
   end)
  end
  refresh()
 end,function()
  if self.Busy then cancelled=true;status.Text="Cancelling safely…"else cancelPreview();refresh();status.Text="Preview cancelled; original appearance restored.";ctx.Say(status.Text)end
 end)
 local previewButton=ordered(button(page,"PreviewOnMap","Preview on map",safe(function()
  cancelPreview();local targets=parts();assert(#targets>0,"Select surfaces first.")
  assert(#targets<=S.PreviewLimit,"Live map preview supports 128 parts. Apply supports larger scopes.")
  local id=History:TryBeginRecording("IronvaleSurfacePreview70","Paint surface finish");assert(id,"Finish the current Studio action first.")
  local ok,err=pcall(function()previewOp=S.operation(ctx.Working(),targets);previewOp:render(setting)end)
  if not ok then if previewOp then previewOp:cancel();previewOp=nil end;History:FinishRecording(id,Enum.FinishRecordingOperation.Cancel);error(err)end
  previewHistory=id;status.Text="LIVE PREVIEW · Apply keeps it; Cancel restores the original."
 end),34))
 local channelButtons=choices(targeting,{"Both","Color","Material"},setting.Channel,function(v)setting.Channel=v;changed()end)

 -- Visual HSV picker, numeric HSV/RGB and hex all edit the same draft appearance.
 local colorPanel,colorToggle=fold(page,"Colour studio",false)
 local hue,saturation,value=L.color(setting.Color):ToHSV();local syncing=false;local drag
 local picker=row(colorPanel,116)
 local sv=make("TextButton",picker,{Name="SaturationValue",Text="",Size=UDim2.new(1,-32,1,0),BackgroundColor3=Color3.fromHSV(hue,1,1),BorderSizePixel=0,AutoButtonColor=false})
 local white=make("Frame",sv,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Active=false})
 make("UIGradient",white,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})})
 local black=make("Frame",sv,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,Active=false})
 make("UIGradient",black,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)})})
 local cursor=make("Frame",sv,{Name="ColorCursor",AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(8,8),BackgroundTransparency=1,BorderSizePixel=0})
 make("UIStroke",cursor,{Color=Color3.new(1,1,1),Thickness=2});make("UICorner",cursor,{CornerRadius=UDim.new(1,0)})
 local hbar=make("TextButton",picker,{Name="Hue",Text="",Position=UDim2.new(1,-24,0,0),Size=UDim2.fromOffset(24,116),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,AutoButtonColor=false})
 local keys={};for i=0,6 do keys[#keys+1]=ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1))end
 make("UIGradient",hbar,{Rotation=90,Color=ColorSequence.new(keys)})
 local hcursor=make("Frame",hbar,{Size=UDim2.new(1,0,0,3),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0})
 local hsvBoxes,rgbBoxes={},{}
 local function threeFields(parent,names,boxes,cb)
  local f=row(parent,46)
  for i,n in names do
   local label=make("TextLabel",f,{Text=n,Font=Enum.Font.BuilderSansMedium,TextColor3=P.Muted,TextSize=10,BackgroundTransparency=1,Position=UDim2.new((i-1)/3,0,0,0),Size=UDim2.new(1/3,-5,0,16)})
   local b=make("TextBox",f,{Name=n,Text="",ClearTextOnFocus=false,Font=Enum.Font.BuilderSansMedium,TextSize=12,TextColor3=P.Text,BackgroundColor3=P.Panel,BorderSizePixel=0,Position=UDim2.new((i-1)/3,0,0,18),Size=UDim2.new(1/3,-5,0,28)});boxes[i]=b
   bind(b.FocusLost,safe(function()if not syncing then cb(i,tonumber(b.Text));recent("Colors",setting.Color);refreshColors()end end))
  end
 end
 threeFields(colorPanel,{"Hue °","Saturation %","Brightness %"},hsvBoxes,function(i,n)
  assert(n,"Use a number.");if i==1 then hue=math.clamp(n,0,360)/360 elseif i==2 then saturation=math.clamp(n,0,100)/100 else value=math.clamp(n,0,100)/100 end
  setting.Color=L.hex(Color3.fromHSV(hue,saturation,value));changed()
 end)
 threeFields(colorPanel,{"Red","Green","Blue"},rgbBoxes,function(i,n)
  assert(n,"Use a number.");local c=L.color(setting.Color);local r={math.round(c.R*255),math.round(c.G*255),math.round(c.B*255)};r[i]=math.clamp(n,0,255);setting.Color=L.hex(Color3.fromRGB(table.unpack(r)));changed(true)
 end)
 local hexBox=field(colorPanel,"Hexadecimal",setting.Color,function(t)setting.Color=L.hex(L.color(t));changed(true);recent("Colors",setting.Color);refreshColors()end)
 local function pickerInput(kind,pos)
  if kind=="SV"then saturation=math.clamp((pos.X-sv.AbsolutePosition.X)/sv.AbsoluteSize.X,0,1);value=1-math.clamp((pos.Y-sv.AbsolutePosition.Y)/sv.AbsoluteSize.Y,0,1)
  else hue=math.clamp((pos.Y-hbar.AbsolutePosition.Y)/hbar.AbsoluteSize.Y,0,1)end
  setting.Color=L.hex(Color3.fromHSV(hue,saturation,value));changed()
 end
 for kind,object in {SV=sv,Hue=hbar}do bind(object.InputBegan,safe(function(i)
  if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=kind;pickerInput(kind,i.Position)end
 end));bind(object.InputEnded,function(i)if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=nil end end)end
 bind(Input.InputChanged,safe(function(i)
  if drag and i.UserInputType==Enum.UserInputType.MouseMovement and not Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)then drag=nil;return end
  if drag and(i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch)then pickerInput(drag,i.Position)end end))
 bind(Input.InputEnded,function(i)if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then if drag then recent("Colors",setting.Color);if refreshColors then refreshColors()end end;drag=nil end end)
 local paletteIndex=1
 local colorsFrame=ordered(make("Frame",colorPanel,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(colorsFrame,4)
 refreshColors=function()
  for _,o in colorsFrame:GetChildren()do if o:IsA("GuiObject")then o:Destroy()end end
  local palettes={};for _,p in L.Palettes do palettes[#palettes+1]=p end;for _,p in S.presets(ctx.UserId,"Palette")do palettes[#palettes+1]=p end
  paletteIndex=math.clamp(paletteIndex,1,#palettes);local palette=palettes[paletteIndex]
  local function swatches(title,colors)
   caption(colorsFrame,title,18);local f=row(colorsFrame,28)
   for i,hex in colors do if i>12 then break end
    local b=button(f,"Color"..i,"",safe(function()setting.Color=hex;changed(true);recent("Colors",hex)end),28);b.Position=UDim2.new((i-1)/math.min(12,#colors),0,0,0);b.Size=UDim2.new(1/math.min(12,#colors),-3,1,0);b.BackgroundColor3=L.color(hex);b.AutoButtonColor=false
   end
  end
  swatches(palette.Name,palette.Colors)
  if #personal.Colors>0 then swatches("Recent colours",personal.Colors)end
  if #personal.FavoriteColors>0 then swatches("Favourite colours",personal.FavoriteColors)end
 end
 pair(colorPanel,"Previous palette","Next palette",function()paletteIndex=math.max(1,paletteIndex-1);refreshColors()end,function()paletteIndex+=1;refreshColors()end)
 pair(colorPanel,"★ Colour favourite","Reset draft to target",function()favorite("FavoriteColors",setting.Color);refreshColors()end,function()
  cancelPreview();local p=parts();assert(p[1],"Select a surface first.");setting=S.read(p[1]);changed(true)
 end)

 -- Actual material samples, filtered and paged. Cards reuse project MaterialVariants.
 local materialPanel,materialToggle=fold(page,"Material library",false)
 local search=ctx.Entry(materialPanel,"Search materials","")
 local matCategory="All";local matMode="All";local matPage=1;local entries=L.entries();local chosenMaterial="Finish1"
 local categories=choices(materialPanel,{"All","Ground","Stone","Masonry"},matCategory,function(v)matCategory=v;matPage=1;rebuildMaterials()end,"MaterialCategory")
 choices(materialPanel,{"Timber","Roof","Props","Liquids","Project"},nil,function(v)matCategory=v;matPage=1;rebuildMaterials()end,"MaterialCategory")
 choices(materialPanel,{"All","Favorites","Recent"},matMode,function(v)matMode=v;matPage=1;rebuildMaterials()end)
 local materialGrid=ordered(make("Frame",materialPanel,{Size=UDim2.new(1,0,0,294),BackgroundTransparency=1}))
 local materialPageLabel=caption(materialPanel,"",20)
 local materialConnections={}
 local function clearMaterialConnections()for _,c in materialConnections do c:Disconnect()end;table.clear(materialConnections)end
 rebuildMaterials=function()
  clearMaterialConnections();for _,o in materialGrid:GetChildren()do o:Destroy()end
  local result={};local q=search.Text:lower()
  for _,d in entries do if(matCategory=="All"or d.Category==matCategory)and(matMode~="Favorites"or table.find(personal.FavoriteMaterials,d.Id))and(matMode~="Recent"or table.find(personal.Materials,d.Id))and(d.Name.." "..d.Category):lower():find(q,1,true)then result[#result+1]=d end end
  if matMode=="Recent"then table.sort(result,function(a,b)return(table.find(personal.Materials,a.Id)or 99)<(table.find(personal.Materials,b.Id)or 99)end)end
  local count=math.max(1,math.ceil(#result/9));matPage=math.clamp(matPage,1,count);materialPageLabel.Text=#result.." materials · page "..matPage.." / "..count
  for i=(matPage-1)*9+1,math.min(matPage*9,#result)do
   local d=result[i];local slot=(i-1)%9;local card=make("TextButton",materialGrid,{Name="Material_"..d.Id:gsub("%W",""),Text="",BackgroundColor3=d.Id==chosenMaterial and P.Gold or P.Raised,BorderSizePixel=0,Position=UDim2.new(slot%3/3,0,0,math.floor(slot/3)*98),Size=UDim2.new(1/3,-5,0,92),AutoButtonColor=true})
   local view=make("ViewportFrame",card,{Size=UDim2.new(1,-6,0,62),Position=UDim2.fromOffset(3,3),BackgroundColor3=P.Panel,BorderSizePixel=0,Ambient=Color3.fromRGB(194,201,188),LightColor=Color3.fromRGB(255,244,218),LightDirection=Vector3.new(-1,-1,-.5)})
   local wm=Instance.new("WorldModel");wm.Parent=view;local p=Instance.new("Part");p.Size=Vector3.new(5,1.8,5);p.Anchored=true;p.Material=Enum.Material[d.Material];p.MaterialVariant=d.Variant;p.Color=L.color(d.Color);p.Transparency=d.Transparency;p.Parent=wm
   local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(7,7,8),Vector3.zero);camera.FieldOfView=38;camera.Parent=view;view.CurrentCamera=camera
   local label=make("TextLabel",card,{Text=d.Name,Position=UDim2.new(0,3,0,66),Size=UDim2.new(1,-6,0,22),TextSize=10,TextWrapped=true,Font=Enum.Font.BuilderSansBold,TextColor3=d.Id==chosenMaterial and P.Ink or P.Text,BackgroundTransparency=1})
   materialConnections[#materialConnections+1]=card.Activated:Connect(safe(function()
    local color=setting.Color;local channel=setting.Channel;local face=setting.Face;local strength=setting.Strength;local variation=setting.Variation
    setting=L.settings(d);setting.Channel=channel;setting.Face=face;setting.Strength=strength;setting.Variation=variation
    if channel=="Material"then setting.Color=color end
    setting.ApplyTransparency=true;chosenMaterial=d.Id;recent("Materials",d.Id);changed(true);rebuildMaterials()
   end))
  end
 end
 bind(search:GetPropertyChangedSignal("Text"),function()matPage=1;rebuildMaterials()end)
 pair(materialPanel,"Previous materials","Next materials",function()matPage-=1;rebuildMaterials()end,function()matPage+=1;rebuildMaterials()end)
 pair(materialPanel,"★ Material favourite","Refresh project materials",function()favorite("FavoriteMaterials",chosenMaterial);rebuildMaterials()end,function()entries=L.entries();rebuildMaterials()end)

 -- Mapping controls are limited to real engine capabilities.
 local mapping=fold(page,"Transparency & texture mapping",false)
 field(mapping,"Transparency · 0–0.95",setting.Transparency,function(t)setting.Transparency=math.clamp(assert(tonumber(t),"Use a number."),0,.95);setting.ApplyTransparency=true;changed()end)
 field(mapping,"Reflectance · 0–0.3",setting.Reflectance,function(t)setting.Reflectance=math.clamp(assert(tonumber(t),"Use a number."),0,.3);setting.ApplyReflectance=true;changed()end)
 local faceButtons=choices(mapping,{"Whole","Top","Sides","All faces"},setting.Face,function(v)setting.Face=v;changed()end)
 caption(mapping,"Whole: native materials / PBR. Separate faces: texture-backed finishes on block Parts. Material rotation is engine-controlled; face textures support tiling and offsets.",65)
 field(mapping,"PBR tile size · studs",setting.Tile,function(t)setting.Tile=math.clamp(assert(tonumber(t),"Use a number."),.5,128);changed()end)
 local faceMapping=ordered(make("Frame",mapping,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Visible=false}));list(faceMapping,5)
 field(faceMapping,"Texture tile width",setting.TileU,function(t)setting.TileU=math.clamp(assert(tonumber(t),"Use a number."),.5,128);changed()end)
 field(faceMapping,"Texture tile height",setting.TileV,function(t)setting.TileV=math.clamp(assert(tonumber(t),"Use a number."),.5,128);changed()end)
 field(faceMapping,"Texture offset U",0,function(t)setting.OffsetU=math.clamp(assert(tonumber(t),"Use a number."),-128,128);changed()end)
 field(faceMapping,"Texture offset V",0,function(t)setting.OffsetV=math.clamp(assert(tonumber(t),"Use a number."),-128,128);changed()end)

 local paintPanel=fold(page,"Brush, connected fill & replace",false)
 choices(paintPanel,{"Visible","Selected","Layer"},paintTarget,function(v)paintTarget=v;ctx.Say(v=="Layer"and"Pick a layer below before painting."or"Brush target: "..v)end)
 pair(paintPanel,"Paint brush","Connected fill",function()start("Brush")end,function()start("Fill")end)
 pair(paintPanel,"Choose layer in map","Clear chosen layer",function()start("Layer")end,function()layer=nil;refresh()end)
 field(paintPanel,"Brush size · studs",brush.Size,function(t)brush.Size=math.clamp(assert(tonumber(t),"Use a number."),4,96)end)
 field(paintPanel,"Colour strength · %",100,function(t)setting.Strength=math.clamp(assert(tonumber(t),"Use a number."),5,100)/100;changed()end)
 field(paintPanel,"Colour variation · %",0,function(t)setting.Variation=math.clamp(assert(tonumber(t),"Use a number."),0,12)/100;changed()end)
 field(paintPanel,"Brush spacing · %",30,function(t)brush.Spacing=math.clamp(assert(tonumber(t),"Use a number."),10,100)/100 end)
 field(paintPanel,"Snap spacing · 0 off",0,function(t)brush.Grid=math.clamp(assert(tonumber(t),"Use a number."),0,16)end)
 choices(paintPanel,{"Grid off","Grid on"},"Grid off",function(v)ctx.SetGrid(v=="Grid on",brush.Grid>0 and brush.Grid or 4)end)
 choices(paintPanel,{"Circle","Square"},brush.Shape,function(v)brush.Shape=v end)
 choices(paintPanel,{"Hard","Soft"},"Hard",function(v)brush.Edge=v end)
 caption(paintPanel,"Soft edges blend colour on existing parts/cells; materials have hard boundaries. Bare ground uses 8-stud cosmetic patches without changing walkable height.",60)
 caption(paintPanel,"Replace uses your copied / sampled source appearance.",22)
 choices(paintPanel,{"Selected","Layer","Canvas"},replaceScope,function(v)replaceScope=v end)
 choices(paintPanel,{"Both","Color","Material"},replaceMatch,function(v)replaceMatch=v end)
 ordered(button(paintPanel,"ReplaceMatches","Replace matching surfaces",safe(function()
  assert(sample,"Copy an appearance or use the eyedropper first.")
  local m=ctx.Working();local roots=replaceScope=="Layer"and{assert(layer,"Pick a layer first.")}or selected
  local targets=S.parts(m,roots,{Scope=replaceScope,Filter=filter});targets=S.replaceTargets(m,targets,sample,replaceMatch)
  assert(#targets>0,"No matching surfaces in that scope.")
  local d=S.normalize(setting)
  ctx.Run("Replace matching surfaces",function()
   self.Busy=true;cancelled=false;local ok,n=pcall(S.apply,m,targets,d,function(i,total)status.Text="Replacing "..i.." / "..total end,function()return cancelled end);self.Busy=false;if not ok then error(n)end
   return "Replaced "..n.." matching surfaces in "..replaceScope.." only."
  end);refresh()
 end),38))

 local biomePanel=fold(page,"Biome & custom appearance",false)
 caption(biomePanel,"Custom paint survives biome changes. Follow restores the original finish and lets biome colours change it again.",48)
 pair(biomePanel,"Keep custom finish","Restore / follow biome",function()
  local targets=parts();assert(#targets>0,"Select surfaces.");ctx.Run("Keep custom surface",function()return "Protected "..S.keep(ctx.Working(),targets).." custom finishes."end);refresh()
 end,function()
  local targets=parts();assert(#targets>0,"Select surfaces.");ctx.Run("Restore biome surface",function()return "Restored "..S.restore(ctx.Working(),targets).." surfaces to biome rules."end);refresh()
 end)
 local chosenBiome=E.working()and E.biome(E.working())or"Greenlands"
 field(biomePanel,"Selection biome",chosenBiome,function(t)assert(E.Catalog.Biomes[t],"Use an exact biome ID from Setup.");chosenBiome=t end)
 ordered(button(biomePanel,"ApplySelectionBiome","Apply chosen biome to selection only",safe(function()
  local targets=parts();assert(#targets>0,"Select surfaces.");ctx.Run("Biome palette on selection",function()return "Applied to "..S.restore(ctx.Working(),targets,chosenBiome,true).." selected surfaces."end);refresh()
 end),36))

 local liquids=fold(page,"Liquid layer appearance & behaviour",false)
 caption(liquids,"Library water/lava finishes change appearance only. The conversion buttons below also change hazards and boat rules.",50)
 pair(liquids,"Convert to Water","Convert to Lava",function()
  local targets=parts();ctx.Run("Convert layer to water",function()return "Converted "..S.convert(ctx.Working(),targets,"Water").." liquid tiles."end);refresh()
 end,function()
  local targets=parts();ctx.Run("Convert layer to lava",function()return "Converted "..S.convert(ctx.Working(),targets,"Lava").." liquid tiles. Lava sailing still requires its upgrade."end);refresh()
 end)
 ordered(button(liquids,"ConvertOcean","Convert selected liquid to Ocean",safe(function()
  local targets=parts();ctx.Run("Convert layer to ocean",function()return "Converted "..S.convert(ctx.Working(),targets,"OceanWater").." tiles to Ocean. River boats take damage here; ocean ships require sufficient clearance."end);refresh()
 end)))
 local liquidLevel,liquidDepth=0,2
 field(liquids,"Level above base ground",0,function(t)liquidLevel=math.clamp(assert(tonumber(t),"Use a number."),-32,128)end)
 field(liquids,"Liquid depth",2,function(t)liquidDepth=math.clamp(assert(tonumber(t),"Use a number."),.1,16)end)
 ordered(button(liquids,"LiquidGeometry","Apply level / depth to chosen liquid layer",safe(function()
  assert(layer and layer:GetAttribute("RTS_LiquidLayer64"),"Choose a liquid layer with Choose layer in map.")
  ctx.Run("Edit liquid layer",function()return "Updated "..S.liquidGeometry(ctx.Working(),{layer},liquidLevel,liquidDepth).." liquid tiles using existing geometry tools."end)
 end),40))

 local presets=fold(page,"Reusable finishes & palettes",false)
 local presetName=ctx.Entry(presets,"Preset name","My finish");local presetGroup=ctx.Entry(presets,"Folder / category","Custom")
 local shared=true;local chosenPreset;local presetPage=1;local presetOnlyFavorites=false
 choices(presets,{"Shared","Personal"},"Shared",function(v)shared=v=="Shared"end)
 choices(presets,{"All finishes","Favorites"},"All finishes",function(v)presetOnlyFavorites=v=="Favorites";presetPage=1;rebuildPresets()end)
 local presetSearch=ctx.Entry(presets,"Find saved finish","")
 local presetList=ordered(make("Frame",presets,{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1}));list(presetList,4)
 local presetConnections={}
 rebuildPresets=function()
  for _,c in presetConnections do c:Disconnect()end;table.clear(presetConnections)
  for _,o in presetList:GetChildren()do if o:IsA("GuiObject")then o:Destroy()end end
  local all=S.presets(ctx.UserId);local found={};local q=presetSearch.Text:lower()
  for _,d in all do if(not presetOnlyFavorites or table.find(personal.FavoritePresets,d.Id))and(d.Name.." "..d.Group):lower():find(q,1,true)then found[#found+1]=d end end
  local count=math.max(1,math.ceil(#found/8));presetPage=math.clamp(presetPage,1,count)
  for i=(presetPage-1)*8+1,math.min(presetPage*8,#found)do local d=found[i]
   local b=button(presetList,d.Id,d.Name.." · "..d.Group..(d.Builtin and" / starter"or d.Shared and" / shared"or" / personal"),nil,36)
   b.BackgroundColor3=d.Id==chosenPreset and P.Gold or P.Raised;b.TextColor3=d.Id==chosenPreset and P.Ink or P.Text
   presetConnections[#presetConnections+1]=b.Activated:Connect(safe(function()
    chosenPreset=d.Id;setting=S.normalize(d.Settings);presetName.Text=d.Name;presetGroup.Text=d.Group;changed(true);rebuildPresets()
   end))
  end
  caption(presetList,"Page "..presetPage.." / "..count.." · "..#found.." finishes",20)
 end
 bind(presetSearch:GetPropertyChangedSignal("Text"),function()presetPage=1;rebuildPresets()end)
 pair(presets,"Previous presets","Next presets",function()presetPage-=1;rebuildPresets()end,function()presetPage+=1;rebuildPresets()end)
 pair(presets,"Save new finish","Update chosen finish",function()
  ctx.Run("Save surface preset",function()chosenPreset=S.savePreset(ctx.UserId,presetName.Text,presetGroup.Text,setting,shared);return "Finish saved in "..(shared and"shared project library."or"your personal library.")end);rebuildPresets()
 end,function()
  assert(chosenPreset and not chosenPreset:find("^Starter:"),"Choose your own saved preset first; starter presets can be duplicated.")
  ctx.Run("Update surface preset",function()S.savePreset(ctx.UserId,presetName.Text,presetGroup.Text,setting,shared,chosenPreset);return "Preset updated."end);rebuildPresets()
 end)
 pair(presets,"Duplicate chosen finish","★ Preset favourite",function()
  ctx.Run("Duplicate surface preset",function()chosenPreset=S.savePreset(ctx.UserId,presetName.Text.." copy",presetGroup.Text,setting,shared);return "Independent preset copy saved."end);rebuildPresets()
 end,function()
  assert(chosenPreset,"Choose a preset first.");favorite("FavoritePresets",chosenPreset);rebuildPresets();ctx.Say("Preset favourite updated.")
 end)
 local paletteColors=ctx.Entry(presets,"Palette hex colours · comma separated","")
 pair(presets,"Use recent colours","Save colour palette",function()
  local colors={setting.Color};for _,v in personal.Colors do if not table.find(colors,v)then colors[#colors+1]=v end;if #colors>=12 then break end end;paletteColors.Text=table.concat(colors,", ")
 end,function()
  local colors={};for token in paletteColors.Text:gmatch("[^,%s]+")do colors[#colors+1]=L.hex(L.color(token))end
  ctx.Run("Save workshop palette",function()S.savePreset(ctx.UserId,presetName.Text,presetGroup.Text,colors,shared,nil,"Palette");return "Palette saved. Use Next palette in Colour studio to find it."end);refreshColors()
 end)
 local transfer=ctx.Entry(presets,"Preset transfer JSON","")
 pair(presets,"Export current finish","Import draft finish",function()
  transfer.Text=S.export(setting,presetName.Text);transfer:CaptureFocus();ctx.Say("Copy the selected JSON to transfer this finish to another project.")
 end,function()
  local d,name=S.import(transfer.Text);setting=d;presetName.Text=name;changed(true);ctx.Say("Imported as a draft. Save new finish keeps it in this project.")
 end)
 caption(presets,"Presets and palettes live inside the place; File → Save to Roblox makes them durable. Shared presets are visible to collaborators. No save checklist.",60)

 local function refreshPreview()
  for _,o in previewWorld:GetChildren()do o:Destroy()end
  local target
  local ok,targets=pcall(parts);if ok then target=targets[1]end
  local success,p=pcall(S.stylePreview,target,setting)
  if success then
   p.CFrame=CFrame.identity
   local max=math.max(p.Size.X,p.Size.Y,p.Size.Z);if max>8 then p.Size=p.Size*(8/max)end
   p.Parent=previewWorld
   local extent=math.max(p.Size.X,p.Size.Y,p.Size.Z)
   previewCamera.CFrame=CFrame.lookAt(Vector3.new(1,.8,1)*extent*1.6,Vector3.zero)
  else
   status.Text=tostring(p):gsub("^.-:%d+: ","")
  end
  swatch.BackgroundColor3=L.color(setting.Color)
  chosenInfo.Text=setting.Material..(setting.Variant~=""and"\n"..setting.Variant or"").."\n#"..setting.Color.." · "..setting.Face.."\n"..setting.Channel.." · "..setting.Policy
 end
 changed=function(resetHSV)
  setting.Policy="Custom"
  if resetHSV then hue,saturation,value=L.color(setting.Color):ToHSV()end
  syncing=true;hexBox.Text=setting.Color;local c=L.color(setting.Color)
  hsvBoxes[1].Text=tostring(math.round(hue*360));hsvBoxes[2].Text=tostring(math.round(saturation*100));hsvBoxes[3].Text=tostring(math.round(value*100))
  rgbBoxes[1].Text=tostring(math.round(c.R*255));rgbBoxes[2].Text=tostring(math.round(c.G*255));rgbBoxes[3].Text=tostring(math.round(c.B*255))
  sv.BackgroundColor3=Color3.fromHSV(hue,1,1);cursor.Position=UDim2.fromScale(saturation,1-value);hcursor.Position=UDim2.new(0,0,hue,-1)
  faceMapping.Visible=setting.Face~="Whole"and(setting.Texture or"")~=""
  if fieldBoxes["PBR tile size · studs"]then fieldBoxes["PBR tile size · studs"].Parent.Visible=setting.Face=="Whole"and(setting.Variant or"")~=""end
  if fieldBoxes["Reflectance · 0–0.3"]then fieldBoxes["Reflectance · 0–0.3"].Parent.Visible=setting.Face=="Whole"end
  syncing=false
  for key,b in channelButtons do b.BackgroundColor3=key==setting.Channel and P.Gold or P.Raised;b.TextColor3=key==setting.Channel and P.Ink or P.Text end
  for key,b in faceButtons do
   local enabled=key=="Whole"or(setting.Texture or"")~=""
   b.Interactable=enabled;b.AutoButtonColor=enabled
   b.BackgroundColor3=key==setting.Face and P.Gold or P.Raised;b.TextColor3=not enabled and P.Muted or key==setting.Face and P.Ink or P.Text
  end
  local fields={["Transparency · 0–0.95"]="Transparency",["Reflectance · 0–0.3"]="Reflectance",["PBR tile size · studs"]="Tile",["Texture tile width"]="TileU",["Texture tile height"]="TileV",["Texture offset U"]="OffsetU",["Texture offset V"]="OffsetV"}
  for label,key in fields do local b=fieldBoxes[label];if b and not b:IsFocused()then b.Text=tostring(setting[key]or 0)end end
  refreshPreview();if previewOp then previewDirty=true end
 end
 refresh=function()
  local ok,p=pcall(parts);if not ok then p={}end
  local info=S.inspect(p)
  if info then
   local d=info.First;local mixed={};for k in info.Mixed do mixed[#mixed+1]=k end;table.sort(mixed)
   targetInfo.Text=#p.." surfaces · "..(#selected==1 and selected[1].Name or #selected.." selected").."\n"..d.Material.." / #"..d.Color.." / alpha "..math.round(d.Transparency*100).."%\n"..(#mixed>0 and"Mixed: "..table.concat(mixed,", ")or d.Policy.." appearance")..(layer and"\nLayer: "..layer.Name or"")
  else targetInfo.Text="No editable surfaces selected · locked targets are skipped."..(layer and"\nLayer: "..layer.Name or"")end
  refreshPreview()
 end
 function self:Open()refresh();start("Pick")end
 local function selectHit(hit,shift)
  cancelPreview()
  local root=(scope=="Part")and hit.Part or(E.root(ctx.Working(),hit.Part)or hit.Part)
  if not shift then selected={root}else local at=table.find(selected,root);if at then table.remove(selected,at)else selected[#selected+1]=root end end
  changingSelection=true;Selection:Set(selected);changingSelection=false
  local targets=parts();if targets[1]then setting=S.read(targets[1]);changed(true)end;refresh()
 end
 local cached,cachedMap,cachedFilter,cachedLayer,cacheTime
 local function hitAtPointer()
  local m=ctx.Working();local now=os.clock();local useFilter=self.Mode=="Layer"and"All"or filter
  local useLayer=paintTarget=="Layer"and self.Mode~="Layer"and layer or nil
  if not cached or m~=cachedMap or useFilter~=cachedFilter or useLayer~=cachedLayer or now-(cacheTime or 0)>1 then cached=S.candidates(m,useFilter,useLayer);cachedMap=m;cachedFilter=useFilter;cachedLayer=useLayer;cacheTime=now end
  return S.pick(m,plugin:GetMouse().UnitRay,useFilter,useLayer,cached)
 end
 local function dab(hit)
  if not stroke then return end
  local spacing=math.max(2,brush.Size*brush.Spacing)
  if lastDab and(hit.Position-lastDab).Magnitude<spacing then return end
  if lastDab then
   local delta=hit.Position-lastDab;local steps=math.min(96,math.max(1,math.ceil(delta.Magnitude/spacing)))
   for i=1,steps do stroke:dab({Part=hit.Part,Position=lastDab:Lerp(hit.Position,i/steps),Normal=hit.Normal})end
  else stroke:dab(hit)end;lastDab=hit.Position
 end
 local mouse=plugin:GetMouse();local lastDown=0
 local function pointerDown()
  if not self.Active or self.Busy or game.RunService:IsRunning()or Input:GetFocusedTextBox()then return end
  local viewport=workspace.CurrentCamera.ViewportSize
  if mouse.X<0 or mouse.Y<0 or mouse.X>=viewport.X or mouse.Y>=viewport.Y then return end
  if os.clock()-lastDown<.08 then return end;lastDown=os.clock()
  local hit=hitAtPointer();assert(hit,"Point at a matching surface on your canvas.")
  if S.locked(ctx.Working(),hit.Part)then error("This surface is locked. Unlock its object in Edit first.")end
  local shift=Input:IsKeyDown(Enum.KeyCode.LeftShift)or Input:IsKeyDown(Enum.KeyCode.RightShift)
  if self.Mode=="Pick"then selectHit(hit,shift)
  elseif self.Mode=="Layer"then layer=hit.Layer;status.Text="Chosen layer: "..layer.Name..". Select Brush to paint it.";refresh()
  elseif self.Mode=="Sample"then sample=S.read(hit.Part);setting=table.clone(sample);recent("Colors",setting.Color);changed(true);refreshColors();ctx.Say("Sampled "..hit.Part.Name..". Choose targets, then Apply.")
  elseif self.Mode=="Fill"then
   local targets=S.connected(ctx.Working(),hit.Part,{Filter=filter,Layer=paintTarget=="Layer"and layer or nil});local d=S.normalize(setting)
   ctx.Run("Fill connected surfaces",function()return "Filled "..S.apply(ctx.Working(),targets,d).." adjoining matching parts."end);refresh()
  elseif self.Mode=="Brush"then
   cancelPreview();local id=History:TryBeginRecording("IronvaleSurfaceStroke70","Paint surfaces");assert(id,"Finish the current Studio operation first.")
   local ok,err=pcall(function()
    local options=table.clone(brush);options.Filter=filter;options.Target=paintTarget;options.Layer=paintTarget=="Layer"and assert(layer,"Choose a layer first.")or nil;options.Parts=paintTarget=="Selected"and parts()or nil
    if options.Parts then assert(#options.Parts>0,"Select surfaces before using a Selected brush.")end
    stroke=S.stroke(ctx.Working(),setting,options);strokeHistory=id;dab(hit)
   end)
   if not ok then if stroke then stroke:cancel();stroke=nil end;strokeHistory=nil;History:FinishRecording(id,Enum.FinishRecordingOperation.Cancel);error(err)end
  end
 end
 bind(mouse.Button1Down,safe(pointerDown));bind(mouse.Button1Up,function()drag=nil;finishStroke(true)end)
 bind(Input.InputBegan,safe(function(i)
  if not self.Active or not plugin:IsActivated()then return end
  if i.KeyCode==Enum.KeyCode.X and not Input:GetFocusedTextBox()then ctx.Stop();return end
  if i.UserInputType==Enum.UserInputType.MouseButton1 and not Input:GetFocusedTextBox()then
   local same=(Vector2.new(i.Position.X,i.Position.Y)-Vector2.new(mouse.X,mouse.Y)).Magnitude<=4
   if same then pointerDown()end
  end
 end))
 bind(Input.InputEnded,function(i)if i.UserInputType==Enum.UserInputType.MouseButton1 then finishStroke(true)end end)
 bind(Selection.SelectionChanged,function()
  if changingSelection or self.Busy then return end
  cancelPreview();local m=E.working();selected={}
  if m then for _,p in Selection:Get()do if p~=m and p:IsDescendantOf(m)then selected[#selected+1]=p end end end;refresh()
 end)
 local lastTick=0
 function self:Pending()return previewOp~=nil or stroke~=nil or self.Busy end
 function self:tick()
  if previewOp and previewDirty and os.clock()-previewTime>.12 then
   previewDirty=false;previewTime=os.clock();local ok,err=pcall(function()previewOp:render(setting)end);if not ok then cancelPreview();ctx.Say(err,true)end
  end
  if self.Dead or not self.Active or game.RunService:IsRunning()or not ctx.Pages.Surfaces.Visible then return end
  if os.clock()-lastTick<.07 then return end;lastTick=os.clock()
  local viewport=workspace.CurrentCamera.ViewportSize
  if mouse.X<0 or mouse.Y<0 or mouse.X>=viewport.X or mouse.Y>=viewport.Y or Input:GetFocusedTextBox()then hover.Adornee=nil;footprint.Visible=false;square.Visible=false;return end
  local ok,hit=pcall(hitAtPointer)
  if not ok or not hit then hover.Adornee=nil;footprint.Visible=false;square.Visible=false;return end
  lastHit=hit;hover.Adornee=hit.Part
  local painting=self.Mode=="Brush";footprint.Visible=painting and brush.Shape=="Circle";square.Visible=painting and brush.Shape=="Square"
  if painting then
   local g=E.working().Ground;local cf=CFrame.lookAt(hit.Position+hit.Normal*.06,hit.Position+hit.Normal)
   footprint.Adornee=g;footprint.CFrame=g.CFrame:ToObjectSpace(cf);footprint.Radius=brush.Size/2
   square.Adornee=g;square.CFrame=g.CFrame:ToObjectSpace(cf);square.Size=Vector3.new(brush.Size,brush.Size,.04)
  end
  if stroke then local yes,err=pcall(dab,hit);if not yes then finishStroke(false);ctx.Say(err,true)end end
 end
 function self:SavedSelection()return table.clone(selected)end
 function self:Refresh()cached=nil;refresh()end
 function self:Destroy()
  if self.Dead then return end;self.Dead=true;self:Stop();clearMaterialConnections()
  for _,c in presetConnections do c:Disconnect()end
  hover:Destroy();footprint:Destroy();square:Destroy()
 end
 status.LayoutOrder=1;targetInfo.LayoutOrder=2;liveRow.LayoutOrder=3;applyButton.Parent.LayoutOrder=4;previewButton.LayoutOrder=5
 colorToggle.LayoutOrder=6;colorPanel.LayoutOrder=7;materialToggle.LayoutOrder=8;materialPanel.LayoutOrder=9;targetToggle.LayoutOrder=10;targeting.LayoutOrder=11
 changed(true);refreshColors();rebuildMaterials();rebuildPresets();refresh()
 return self
end
return Module
