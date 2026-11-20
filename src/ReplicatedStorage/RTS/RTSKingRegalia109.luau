-- Reuse the licensed Quaternius King's actual crown on the existing KayKit actor.
local K={}
local function bounds(part,frame)
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
 for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do
  local p=frame:PointToObjectSpace(part.CFrame*Vector3.new(x*part.Size.X/2,y*part.Size.Y/2,z*part.Size.Z/2));lo=lo:Min(p);hi=hi:Max(p)
 end end end
 return(lo+hi)/2,hi-lo,lo,hi
end
function K.apply(model,actor)
 if not actor or not model.PrimaryPart then return false end
 local head,bone
 for _,p in actor:GetDescendants()do
  if p:IsA("Bone")and(p.Name:match("__(.+)$")or p.Name)=="head"then bone=bone or p end
  if p:IsA("BasePart")then
   local name=p:GetAttribute("Artist97_Part")or p.Name
   if name:find("_Helmet",1,true)then p.Transparency=1;p:SetAttribute("RTS_ArtistOpacity93",1)end
   if name:find("_Head",1,true)and p.Transparency<.95 then head=head or p end
  end
 end
 if model:FindFirstChild("KingCrown109")then return true end
 local ss=game:FindFirstChild("ServerStorage");local lib=ss and ss:FindFirstChild("RTSArtistLibrary93");local source=lib and lib:FindFirstChild("King")
 local mesh=source and source:FindFirstChild("King_Head4",true)
 if not mesh or not bone or not head then return false end
 local crown=Instance.new("Model");crown.Name="KingCrown109"
 local part=mesh:Clone();part.Name="RoyalCrown";part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.Anchored=false;part.Massless=true;part.CastShadow=true
 for key in part:GetAttributes()do part:SetAttribute(key,nil)end
 for _,d in part:GetDescendants()do if not d:IsA("Bone")then d:Destroy()end end
 part.CFrame=(source.PrimaryPart.CFrame:ToObjectSpace(mesh.CFrame)).Rotation;part.Parent=crown;crown.PrimaryPart=part
 local frame=model.PrimaryPart.CFrame
 local headCenter,headSize,_,headTop=bounds(head,frame)
 local _,size=bounds(part,CFrame.identity)
 local width=math.clamp(math.max(headSize.X,headSize.Z)*1.10,.95,1.22)
 crown:ScaleTo(crown:GetScale()*width/math.max(size.X,size.Z,.01))
 local center,_,low=bounds(part,CFrame.identity)
 crown:PivotTo(frame*CFrame.new(headCenter.X-center.X,headTop.Y-low.Y-.10,headCenter.Z-center.Z)*crown:GetPivot())
 part.Color=Color3.fromRGB(220,174,66);part.Material=Enum.Material.Metal;part.MaterialVariant="";part.Reflectance=.04
 if part:IsA("MeshPart")then part.TextureID=""end
 part:SetAttribute("RTS_ArtistOpacity93",0);part:SetAttribute("Artist97_RigidBone","head");part:SetAttribute("Artist97_RigidOffset",bone.WorldCFrame:ToObjectSpace(part.CFrame))
 local joint=Instance.new("Motor6D");joint.Name="Artist97_RoyalCrown";joint.Part0=model.PrimaryPart;joint.Part1=part;joint.C0=model.PrimaryPart.CFrame:ToObjectSpace(part.CFrame);joint.Parent=part
 crown.Parent=model
 model:SetAttribute("RTS_KingRegalia109",true)
 return true
end
return K
