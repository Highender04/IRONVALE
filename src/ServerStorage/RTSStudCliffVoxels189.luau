-- Edit-time (pass 189): voxelize faceted cliff unions / rock meshes in a saved map. Originals stay as invisible colliders.
local M={}
local SS=game.ServerStorage
local Vox=require(game.ReplicatedStorage.RTS.RTSVoxelize189)
local function rgb(r,g,b)return Color3.fromRGB(r,g,b)end
local MATCOL={Slate=rgb(150,150,152),Basalt=rgb(86,84,92),Sandstone=rgb(214,186,128),Rock=rgb(150,146,140),Granite=rgb(160,156,150),Snow=rgb(236,241,246),Ice=rgb(180,220,240),Grass=rgb(86,168,64)}
local function skip(p,map)
 if p.Parent==map or p.Name=="Ground" then return true end
 local a=p.Parent
 while a and a~=map do
  if a:GetAttribute("RTS_TreeArt73")or a:GetAttribute("RTS_StudArt189")or a:GetAttribute("RTS_MapObjectType")=="Castle"or a:GetAttribute("RTS_BuildingType")or a:GetAttribute("RTS_ObjectType")=="FarmSpot"or a.Name=="FarmSpots"or a.Name=="Markers"then return true end
  a=a.Parent
 end
end
function M.convert(map)
 if map:GetAttribute("RTS_StudVoxels189")then return {Skipped=true} end
 local list={}
 for _,p in map:GetDescendants()do
  local wedge=p:IsA("WedgePart")or p:IsA("CornerWedgePart")
  if (p:IsA("PartOperation")or p:IsA("MeshPart")or wedge)and p.Transparency<.95 and not skip(p,map)then
   local s=p.Size
   local walk=p:GetAttribute("RTS_WalkSurface")==true or p.Name:lower():find("ramp")or p.Parent.Name:lower():find("ramp")or p.Parent.Name:lower():find("slope")or p.Parent.Name:lower():find("bridge")
   if not walk and s.X*s.Y*s.Z>(wedge and 8 or 40) and math.max(s.X,s.Z)<400 and p.Material~=Enum.Material.Glass and p.Material~=Enum.Material.Neon then list[#list+1]=p end
  end
 end
 local oldParent=map.Parent
 map.Parent=workspace
 local made,done=0,0
 for i,p in list do
  local col=p.Color
  if p:IsA("MeshPart")and p.TextureID~=""then col=MATCOL[p.Material.Name]or col end
  if p:IsA("PartOperation")and not p.UsePartColor then col=MATCOL[p.Material.Name]or col end
  local f=p.Parent:FindFirstChild("StudVoxels189")or Instance.new("Folder");f.Name="StudVoxels189";f.Parent=p.Parent
  local ok,res=pcall(Vox.part,p,{Cells=8,MinCell=2.5,MaxCell=8,Studs=true,Parent=f,Color=col})
  if ok and #res>0 then
   p.Transparency=1;p:SetAttribute("RTS_StudVoxelSource189",true);made+=#res;done+=1
  end
  if i%25==0 then task.wait()end
 end
 map.Parent=oldParent
 map:SetAttribute("RTS_StudVoxels189",true)
 return {Shapes=done,Bricks=made,Candidates=#list}
end
return M
