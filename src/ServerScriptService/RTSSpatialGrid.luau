-- Cached spatial index for combat/support queries. Models remain authoritative.
local Grid={}
Grid.__index=Grid
function Grid.new(folders)
 return setmetatable({Folders=folders,Cells={},CellSize=24,At=-math.huge},Grid)
end
function Grid:rebuild()
 local cells={};local size=self.CellSize
 for _,folder in ipairs(self.Folders) do
  for _,model in ipairs(folder:GetChildren()) do
   if model:IsA("Model") and (model:GetAttribute("RTS_Health") or 1)>0 and model:GetAttribute("RTS_Garrisoned")~=true then
    local pos=model:GetPivot().Position;local key=math.floor(pos.X/size)..":"..math.floor(pos.Z/size)
    cells[key]=cells[key] or {};table.insert(cells[key],model)
   end
  end
 end
 self.Cells=cells;self.At=os.clock()
end
function Grid:query(position,radius,kind)
 if not position then return {} end
 if os.clock()-self.At>0.15 then self:rebuild() end
 local result={};local size=self.CellSize;local padded=radius+4
 for x=math.floor((position.X-padded)/size),math.floor((position.X+padded)/size) do
  for z=math.floor((position.Z-padded)/size),math.floor((position.Z+padded)/size) do
   for _,m in ipairs(self.Cells[x..":"..z] or {}) do
    if m.Parent and (not kind or m:GetAttribute("RTS_ObjectType")==kind) then
     local p=m:GetPivot().Position;local dx,dz=p.X-position.X,p.Z-position.Z
     if dx*dx+dz*dz<=padded*padded then table.insert(result,m) end
    end
   end
  end
 end
 return result
end
return Grid
