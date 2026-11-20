-- Shared Farm plot geometry. Size changes the footprint and art, never the economy or upgrade rules.
local F={}
local V=Vector3.new
F.Version="10.2.69"
F.Styles=table.freeze({"Wheat","Vegetables","Vines"})
function F.style(value)
 if typeof(value)=="Instance"then value=value:GetAttribute("RTS_FarmStyle69")end
 return table.find(F.Styles,value)and value or"Wheat"
end
F.Order=table.freeze({"Small","Medium","Normal"})
F.Widths=table.freeze({Small=8,Medium=11,Normal=14})
F.Default="Normal"
F.MinimumScale=8/14
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
function F.choice(value)return F.Widths[value]and value or F.Default end
function F.markerSize(value)local w=F.Widths[F.choice(value)];return V(w,.25,w)end
function F.plotKey(plot)return plot and plot:GetAttribute("RTS_FarmPlotSize68")end
function F.validPlot(plot)
 if not plot or not plot:IsA("BasePart")then return false end
 local key=F.plotKey(plot)
 if key==nil then return true end -- Old authored fields retain their original normal Farm.
 local w=F.Widths[key]
 return w~=nil and math.abs(plot.Size.X-w)<.05 and math.abs(plot.Size.Z-w)<.05 and plot.CFrame.UpVector.Y>.999
end
function F.plotScale(plot)
 local key=F.plotKey(plot)
 return F.validPlot(plot)and key and F.Widths[key]/14 or 1
end
function F.scale(building)
 local s=building and building:GetAttribute("RTS_FarmScale68")
 return finite(s)and math.clamp(s,F.MinimumScale,1)or 1
end
function F.footprint(target,normal)
 local s=target and target:IsA("BasePart")and F.plotScale(target)or F.scale(target)
 return V(normal.X*s,normal.Y,normal.Z*s)
end
function F.setPlot(plot,key)
 key=F.choice(key);local w=F.Widths[key]
 plot.Size=V(w,plot.Size.Y,w)
 plot:SetAttribute("RTS_FarmPlotSize68",key)
end
-- Oriented footprints with a one-stud work gap. Supports rotated, mixed-size fields.
function F.tooClose(a,as,b,bs,gap)
 if math.abs(a.Y-b.Y)>6 then return false end
 gap=gap or 1
 local ax,az=a.RightVector,a.LookVector;local bx,bz=b.RightVector,b.LookVector
 local d=b.Position-a.Position
 for _,axis in {ax,az,bx,bz}do
  local ar=(math.abs(axis:Dot(ax))*as.X+math.abs(axis:Dot(az))*as.Z)/2
  local br=(math.abs(axis:Dot(bx))*bs.X+math.abs(axis:Dot(bz))*bs.Z)/2
  if math.abs(d:Dot(axis))>=ar+br+gap-.01 then return false end
 end
 return true
end
function F.pick(folder,position)
 local best,score
 for _,plot in folder:GetChildren()do if plot:IsA("BasePart")then
  local q=plot.CFrame:PointToObjectSpace(position)
  local dx,dz=math.max(0,math.abs(q.X)-plot.Size.X/2),math.max(0,math.abs(q.Z)-plot.Size.Z/2)
  local edge=Vector2.new(dx,dz).Magnitude
  local rank=edge*100+Vector2.new(q.X,q.Z).Magnitude
  if edge<=2.5 and math.abs(q.Y)<=12 and(not score or rank<score)then best,score=plot,rank end
 end end
 return best
end
-- Called before server parenting: scale around the field, then keep its base on the same support.
function F.fit(model,plot)
 assert(F.validPlot(plot),"This Farm plot has an invalid size. Resize it in the Map Workshop.")
 local s=F.plotScale(plot);local root=model.PrimaryPart;assert(root,"Farm needs a primary field.")
 local bottom=root.CFrame*CFrame.new(0,-root.Size.Y/2,0)
 local half=root.Size.Y*s/2
 model:ScaleTo(s)
 model:PivotTo(bottom*CFrame.new(0,half,0))
 model:SetAttribute("RTS_FarmScale68",s)
 model:SetAttribute("RTS_FarmPlotSize68",F.plotKey(plot)or F.Default)
end
function F.scaleDetails(folder,base,scale)
 if scale==1 then return end
 for _,p in folder:GetDescendants()do if p:IsA("BasePart")then
  local localCF=base:ToObjectSpace(p.CFrame)
  p.Size*=scale;p.CFrame=base*CFrame.new(localCF.Position*scale)*localCF.Rotation
 end end
end
return F
