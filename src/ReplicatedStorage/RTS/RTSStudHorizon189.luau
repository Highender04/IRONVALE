-- Pass 189 (client): stud-voxel finish for the generated horizon / connected landscape.
-- Faceted cliff and ridge meshes become stepped brick columns, distant pines become stud pines,
-- the near countryside planes get studs. Cosmetic only: these parts never take part in gameplay queries.
local S={}
local Vox=require(script.Parent:WaitForChild("RTSVoxelize189"))
local Art=script.Parent:WaitForChild("StudArt189")
local V3=Vector3.new
local STUD="rbxassetid://127926056423174"
local near={["Surrounding terrain"]=true,["Continuing land"]=true,["Outer countryside"]=true,["West coastal land"]=true,["East coastal land"]=true,["Unbroken countryside underlay"]=true}
-- green land and hills: flat colour to match the voxel battlefield (visual audit fix 1), darker and
-- less saturated so it never reads as glowing lime and the playable field stays the brightest ground
local function grassy(p)
 local c=p.Color;if not(c.G>c.R*1.12 and c.G>c.B*1.12)then return false end
 -- the battlefield's voxel grass hue, a step darker (desaturating read as washed-out grey-green)
 p.Material=Enum.Material.SmoothPlastic;p.Color=c:Lerp(Color3.fromRGB(64,100,48),.85);return true
end
local function tree(model)
 local parts={}
 for _,p in model:GetDescendants()do if p:IsA("BasePart")and p.Transparency<1 then parts[#parts+1]=p end end
 if #parts==0 then return end
 local mn,mx=V3(math.huge,math.huge,math.huge),V3(-math.huge,-math.huge,-math.huge)
 for _,p in parts do local a,b=Vox.aabb(p);mn=mn:Min(a);mx=mx:Max(b)end
 local src=Art:FindFirstChild("Tree_Pine");if not src then return end
 local t=src:Clone()
 for _,d in t:GetDescendants()do if d:IsA("BasePart")then d.Anchored=true;d.CanCollide=false;d.CanQuery=false;d.CanTouch=false;d.CastShadow=false end end
 local _,sz=t:GetBoundingBox();t:ScaleTo(t:GetScale()*(mx.Y-mn.Y)/sz.Y)
 local cf;cf,sz=t:GetBoundingBox()
 local bottom=t:GetPivot():PointToObjectSpace(cf.Position-V3(0,sz.Y/2,0))
 local c=(mn+mx)/2
 t:PivotTo(CFrame.new(c.X,mn.Y,c.Z)*CFrame.Angles(0,(c.X*.7+c.Z*.3)%6.28,0)*CFrame.new(-bottom))
 for _,p in parts do p.Transparency=1 end
 t.Parent=model
end
function S.apply(root)
 if not root or root:GetAttribute("RTS_StudHorizon189")then return end
 root:SetAttribute("RTS_StudHorizon189",true)
 local all=root:GetDescendants()
 local trees={}
 for i,p in all do
  if i%60==0 then task.wait()end
  if not root.Parent then return end
  if p:IsA("Model")and(p.Name=="Pine tree"or p.Name:find("Pine"))then trees[#trees+1]=p
  elseif p:IsA("BasePart")and p.Transparency<.95 and not(p:FindFirstAncestorWhichIsA("Model")and(p:FindFirstAncestorWhichIsA("Model").Name:find("Pine")or p:FindFirstAncestorWhichIsA("Model").Name:find("ree")))then
   if p:IsA("MeshPart")or p:IsA("PartOperation")or p:IsA("WedgePart")then
    local ok,made=pcall(Vox.part,p,{Cells=10,MinCell=4,MaxCell=28,Studs=false,Shadows=false,Parent=p.Parent})
    if ok and #made>0 then p.Transparency=1;for _,m in made do if m:IsA("BasePart")then grassy(m)end end end
   elseif p:IsA("Part")then
    -- the near countryside keeps its biome material (grass, sand, snow or ground)
    local material=p.Material;p.Reflectance=0
    if not grassy(p)then p.Material=near[p.Name]and material or Enum.Material.SmoothPlastic end
    if near[p.Name]and not p:FindFirstChild("Studs189")then
     if false then local t=Instance.new("Texture");t.Name="Studs189";t.Face=Enum.NormalId.Top;t.Texture=STUD;t.StudsPerTileU=16;t.StudsPerTileV=16;t.Parent=p end
    end
   end
  end
 end
 for i,m in trees do if m.Parent then tree(m)end;if i%20==0 then task.wait()end end
end
return S
