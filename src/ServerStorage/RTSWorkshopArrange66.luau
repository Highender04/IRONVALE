-- Editor-only arrangement operations. Plans are validated completely before applying geometry changes.
local M={}
function M.new(B)
 local A={};local V=Vector3.new
 local function finite(n)return type(n)=="number"and n==n and math.abs(n)<1e7 end
 local function pose(o)return o:IsA("Model")and o:GetPivot()or o.CFrame end
 local function bounds(o)if o:IsA("Model")then return o:GetBoundingBox()end;return o.CFrame,o.Size end
 local function extents(cf,size)
  local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
   local p=cf:PointToWorldSpace(size*V(x,y,z)/2);lo=lo:Min(p);hi=hi:Max(p)
  end end end;return lo,hi
 end
 local function editable(m,objects)
  local roots=B.selection(m,objects);assert(#roots>0,"Select scenery or liquid layers first.");assert(#roots<=128,"Adjust at most 128 objects at once.")
  for _,o in roots do
   assert(o:IsA("Model")or o:IsA("BasePart"),"Select a complete scenery object.")
   assert(not o:GetAttribute("RTS_EditorLocked59"),"Unlock the selection before editing.")
   A.copyable(o)
  end;return roots
 end
 function A.copyable(o)
  local kind=o:GetAttribute("RTS_MapObjectType")
  assert(kind~="Castle"and kind~="PlayerSpawn"and kind~="FarmPlot"and not o:GetAttribute("RTS_FishingSpot")and not o:GetAttribute("RTS_Landing")and kind~="FishingSpot"and kind~="Landing",
   "Use Gameplay tools for player, Farm, fishing and landing markers.")
 end
 function A.info(m,objects)
  local roots=B.selection(m,objects);local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge);local count=0
  for _,o in roots do
   local cf,size=bounds(o);local a,b=extents(cf,size);lo=lo:Min(a);hi=hi:Max(b)
   if o:IsA("BasePart")then count+=1 end;for _,p in o:GetDescendants()do if p:IsA("BasePart")then count+=1 end end
  end
  if #roots==0 then return{Roots=roots,Count=0,Parts=0,Size=Vector3.zero,Center=Vector3.zero}end
  return{Roots=roots,Count=#roots,Parts=count,Size=hi-lo,Center=(hi+lo)/2,Min=lo,Max=hi}
 end
 local function plan(o,target,factor)
  local old=pose(o);local cf,size=bounds(o);local localCF=old:ToObjectSpace(cf)
  return{Object=o,Pose=target,Factor=factor or 1,Bounds=target*CFrame.new(localCF.Position*(factor or 1))*localCF.Rotation,Size=size*(factor or 1)}
 end
 local function apply(m,plans)
  for _,p in plans do
   for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
    assert(B.inside(m,p.Bounds:PointToWorldSpace(p.Size*V(x,y,z)/2),.05),"The complete selection must stay inside your map. Nothing was changed.")
   end end end
  end
  for _,p in plans do
   local o=p.Object
   if p.Factor~=1 then if o:IsA("Model")then o:ScaleTo(o:GetScale()*p.Factor)else o.Size*=p.Factor end end
   if o:IsA("Model")then o:PivotTo(p.Pose)else o.CFrame=p.Pose end
   o:SetAttribute("RTS_ManualHeight64",true)
  end
  B.touch(m);return #plans
 end
 function A.transform(m,objects,action,value,options)
  local roots=editable(m,objects);local info=A.info(m,roots);local group=not options or options.Pivot~="Individual";local plans={};local factor=1
  if action=="Move"then assert(typeof(value)=="Vector3"and finite(value.X)and finite(value.Y)and finite(value.Z),"Enter a valid move distance.")
  elseif action=="Rotate"then assert(finite(value),"Enter a valid angle.")
  elseif action=="Scale"then
   assert(finite(value)and value>0,"Enter a positive scale.")
   local minimum,maximum=.001,math.huge
   for _,o in roots do if o:IsA("Model")then minimum=math.max(minimum,.2/o:GetScale());maximum=math.min(maximum,4/o:GetScale())end end
   assert(minimum<=maximum,"Selection scales cannot be adjusted together.");factor=math.clamp(value,minimum,maximum)
  else error("Unsupported arrangement action.")end
  for _,o in roots do
   local current=pose(o);local target=current
   if action=="Move"then target=current+value
   elseif action=="Rotate"then
    local turn=CFrame.Angles(0,math.rad(value),0)
    target=group and(CFrame.new(info.Center)*turn*CFrame.new(-info.Center)*current)or(current*turn)
   elseif action=="Scale"then
    local pivot=group and V(info.Center.X,info.Min.Y,info.Center.Z)or nil
    if not group then local cf,size=bounds(o);local low=extents(cf,size);pivot=V(current.X,low.Y,current.Z)end
    target=CFrame.new(pivot+(current.Position-pivot)*factor)*current.Rotation
   end
   plans[#plans+1]=plan(o,target,factor)
  end;return apply(m,plans)
 end
 function A.align(m,objects,axis,anchor)
  assert(axis=="X"or axis=="Y"or axis=="Z","Choose an alignment axis.")
  assert(anchor=="Min"or anchor=="Center"or anchor=="Max","Choose an alignment edge.")
  local roots=editable(m,objects);assert(#roots>=2,"Select at least two objects to align.")
  local info=A.info(m,roots);local to=anchor=="Min"and info.Min[axis]or anchor=="Max"and info.Max[axis]or info.Center[axis];local plans={}
  for _,o in roots do
   local cf,size=bounds(o);local lo,hi=extents(cf,size);local from=anchor=="Min"and lo[axis]or anchor=="Max"and hi[axis]or(lo[axis]+hi[axis])/2
   local delta=axis=="X"and V(to-from,0,0)or axis=="Y"and V(0,to-from,0)or V(0,0,to-from)
   plans[#plans+1]=plan(o,pose(o)+delta,1)
  end;return apply(m,plans)
 end
 function A.distribute(m,objects,axis)
  assert(axis=="X"or axis=="Y"or axis=="Z","Choose a spacing axis.")
  local roots=editable(m,objects);assert(#roots>=3,"Select at least three objects to space evenly.")
  local entries={};local total=0
  for i,o in roots do local cf,size=bounds(o);local lo,hi=extents(cf,size);local width=hi[axis]-lo[axis]
   entries[#entries+1]={Object=o,Low=lo[axis],High=hi[axis],Center=(lo[axis]+hi[axis])/2,Width=width,Index=i};total+=width
  end
  table.sort(entries,function(a,b)if math.abs(a.Center-b.Center)<.0001 then return a.Index<b.Index end;return a.Center<b.Center end)
  local span=entries[#entries].High-entries[1].Low;local gap=(span-total)/(#entries-1)
  assert(gap>=-.001,"Spread the end objects farther apart first. Equal gaps must not force an overlap.")
  local cursor=entries[1].Low;local plans={}
  for _,e in entries do local d=cursor-e.Low;local offset=axis=="X"and V(d,0,0)or axis=="Y"and V(0,d,0)or V(0,0,d)
   plans[#plans+1]=plan(e.Object,pose(e.Object)+offset,1);cursor+=e.Width+math.max(0,gap)
  end;return apply(m,plans),gap
 end
 function A.label(m,objects,value)
  local roots=B.selection(m,objects);assert(#roots==1,"Select one object to give it a label.");assert(not roots[1]:GetAttribute("RTS_EditorLocked59"),"Unlock this object first.")
  value=tostring(value):gsub("[%c]"," "):gsub("^%s*(.-)%s*$","%1"):sub(1,48);assert(#value>0,"Enter a label.")
  -- Labels preserve system names, liquid layer keys and gameplay marker identity.
  roots[1]:SetAttribute("RTS_EditorLabel66",value);B.touch(m);return value
 end
 function A.set(m,objects,label)
  local roots=editable(m,objects);assert(#roots>=2,"Select two or more scenery objects to make a selection set.")
  label=tostring(label or"Selection set"):gsub("[%c]"," "):sub(1,40);if label:match("^%s*$")then label="Selection set"end
  local id=game.HttpService:GenerateGUID(false)
  for _,o in roots do o:SetAttribute("RTS_EditorSet66",id);o:SetAttribute("RTS_EditorSetName66",label)end
  B.touch(m);return #roots
 end
 function A.members(m,objects)
  local ids={};for _,o in B.selection(m,objects)do local id=o:GetAttribute("RTS_EditorSet66");if id then ids[id]=true end end
  assert(next(ids),"Select a member of a saved selection set.")
  local out={};for _,o in m:GetDescendants()do if ids[o:GetAttribute("RTS_EditorSet66")]and B.root(m,o)==o then out[#out+1]=o end end
  return out
 end
 function A.unset(m,objects)
  local roots=editable(m,objects)
  for _,o in roots do o:SetAttribute("RTS_EditorSet66",nil);o:SetAttribute("RTS_EditorSetName66",nil)end
  B.touch(m);return #roots
 end
 function A.remapSets(copies)
  local ids={};for _,o in copies do local id=o:GetAttribute("RTS_EditorSet66");if id then ids[id]=ids[id]or game.HttpService:GenerateGUID(false);o:SetAttribute("RTS_EditorSet66",ids[id])end end
 end
 function A.list(m,query,filter)
  query=string.lower(tostring(query or""));local out={}
  for _,o in m:GetDescendants()do
   if not o:GetAttribute("RTS_MapBuilderObject")or B.root(m,o)~=o or not(o:IsA("Model")or o:IsA("BasePart"))then continue end
   local kind=o:GetAttribute("RTS_MapObjectType");if kind=="Ground"or kind=="Border"or o:GetAttribute("RTS_EditorCell")then continue end
   local category=o:GetAttribute("RTS_LiquidLayer64")and"Liquids"or(kind=="Castle"or kind=="PlayerSpawn"or kind=="FarmPlot"or o:GetAttribute("RTS_FishingSpot")or o:GetAttribute("RTS_Landing"))and"Markers"or"Scenery"
   local label=o:GetAttribute("RTS_EditorLabel66")or o.Name;local set=o:GetAttribute("RTS_EditorSetName66")
   local hay=string.lower(label.." "..o.Name.." "..tostring(o:GetAttribute("RTS_EditorAsset57")or"").." "..tostring(set or""))
   if(filter==nil or filter=="All"or filter==category)and string.find(hay,query,1,true)then out[#out+1]={Object=o,Label=label,Category=category,Set=set,Locked=o:GetAttribute("RTS_EditorLocked59")==true,Order=#out+1}end
  end
  table.sort(out,function(a,b)local x,y=string.lower(a.Label),string.lower(b.Label);if x~=y then return x<y end;return a.Order<b.Order end)
  return out
 end
 return A
end
return M
