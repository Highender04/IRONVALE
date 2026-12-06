-- Pass 213: Brainrot Borgo building skins. Each model is the building's own stud art (same shape, team cloth intact)
-- with its brainrot character (tools/skins/brainrot_chars.lua) as a big mascot on the roof; the Castle gets a full-body
-- Tung Tung Tung Sahur with his bat. Saved as ReplicatedStorage.RTS.StudSkins190.StudVoxel_BrainrotBorgo<Kind>.
-- RTSSkinView189.swapBuilding lines it up with the real art by its shared mesh. Front = -Z of the library art.
-- Run in Studio (Edit): B=require(<this>); B.Chars=require(<brainrot_chars>); print(B.buildAll())  -- owner saves to keep it.
local B={}
local rgb=Color3.fromRGB
B.Source={Castle={"RTSArtistLibrary95","StudVoxel_Castle"},House={"RTSArtistLibrary98","StudVoxel_Cottage"}}
B.Kinds={"Castle","House","Barracks","Farm","Watchtower","ArcheryRange","Stable","Blacksmith","Market","Chapel","Keep","Outpost","Well"}
-- mascot size (x footprint width) and how far it sinks into the roof (x its size)
B.Size={Castle=.3,Watchtower=.75,Well=.6,Farm=.42,Outpost=.6,Chapel=.5,Keep=.5}
local V=Vector3.new

function B.buildKind(kind)
 local Ch=assert(B.Chars,"set B.Chars first")
 local src=B.Source[kind]or{"RTSArtistLibrary98","StudVoxel_"..kind}
 local lib=game.ServerStorage:FindFirstChild(src[1]);local art=lib and lib:FindFirstChild(src[2])
 assert(art,kind..": no library art "..src[1].."."..src[2])
 local out=art:Clone();out.Name="StudVoxel_BrainrotBorgo"..kind
 for _,d in out:GetDescendants()do if d:IsA("LuaSourceContainer")then d:Destroy()end end
 local cf,box=out:GetBoundingBox()
 local frame=CFrame.new(cf.Position) -- library art is axis aligned
 local W=math.min(box.X,box.Z)
 local s=W*(B.Size[kind]or .46)
 local name=Ch.Buildings[kind]
 local function put(at,pname,k,size,pos,col,mat,rot)
  local p=Ch.part(k,size*s,at*CFrame.new(pos.X*s,pos.Y*s,-pos.Z*s)*(rot or CFrame.identity),col,mat)
  p.Name="Brainrot_"..pname;p.Parent=out;return p
 end
 local head
 if kind=="Castle"then -- Tung Tung Tung Sahur stands in the courtyard: log body, stick arms and legs, bat raised
  local floor=-box.Y/2+box.Y*.12
  head=frame*CFrame.new(0,floor+s*2.15,box.Z*.05)
  for _,x in {-1,1}do
   put(head,"Leg"..x,"cyl",V(.14,1.0,.14),V(x*.18,-1.62,0),rgb(170,124,80),Enum.Material.Wood)
   put(head,"Arm"..x,"cyl",V(.12,.8,.12),V(x*.5,-.15,.05),rgb(170,124,80),Enum.Material.Wood,CFrame.Angles(0,0,math.rad(x*(x>0 and -120 or 30))))
  end
  put(head,"Bat","cyl",V(.2,1.3,.2),V(.95,.55,.08),rgb(210,170,120),Enum.Material.Wood,CFrame.Angles(0,0,math.rad(-25)))
 else
  head=frame*CFrame.new(0,box.Y/2+s*.18,0)
 end
 Ch.draw(name,function(pname,k,size,pos,col,mat,rot)put(head,pname,k,size,pos,col,mat,rot)end)
 -- wings / tutu / katana sit on the mascot itself (it has no torso here); feet and hands are skipped
 Ch.extras(name,function(key,pname,k,size,pos,col,mat,rot)
  local dy=({Torso=-.25,Pelvis=-.42})[key];if not dy then return end
  put(head*CFrame.new(0,dy*s,0),pname,k,size,pos,col,mat,rot)
 end)
 return out
end
function B.buildAll()
 local skins=game.ReplicatedStorage.RTS:FindFirstChild("StudSkins190");assert(skins,"ReplicatedStorage.RTS.StudSkins190 not found")
 local built,failed=0,{}
 for _,kind in B.Kinds do
  local ok,m=pcall(B.buildKind,kind)
  if ok then local old=skins:FindFirstChild(m.Name);if old then old:Destroy()end;m.Parent=skins;built+=1 else failed[#failed+1]=kind..": "..tostring(m)end
 end
 return string.format("built %d building models%s",built,#failed>0 and(" | failed: "..table.concat(failed,"; "))or"")
end
return B
