-- Client-only chain drawn from a Harbor Chain Post to RTS_ChainTo (set by RTSHarborChain).
-- Look only: links never collide, take queries or cast shadows.
local A={}
local IRON=Color3.fromRGB(58,58,64)
function A.update(model)
 local to=model:GetAttribute("RTS_ChainTo")
 local folder=model:FindFirstChild("HarborChainLinks")
 if typeof(to)~="Vector3"then if folder then folder:Destroy()end return end
 if folder and folder:GetAttribute("To")==to then return end
 if folder then folder:Destroy()end
 folder=Instance.new("Folder");folder.Name="HarborChainLinks";folder:SetAttribute("To",to)
 local from=model:GetPivot().Position+Vector3.new(0,1.5,0)
 local target=to+Vector3.new(0,1.5,0)
 local length=(target-from).Magnitude
 local count=math.clamp(math.floor(length/1.6),2,90)
 local sag=math.min(3,length*.06)
 local previous
 for i=0,count do
  local t=i/count
  local p=from:Lerp(target,t)-Vector3.new(0,math.sin(math.pi*t)*sag,0)
  if previous then
   local link=Instance.new("Part");link.Name="ChainLink"
   link.Anchored=true;link.CanCollide=false;link.CanQuery=false;link.CanTouch=false;link.CastShadow=false
   link.Material=Enum.Material.Metal;link.Color=IRON
   -- Alternate flat and upright links, like a real chain.
   link.Size=i%2==0 and Vector3.new(.45,1.1,(p-previous).Magnitude+.3)or Vector3.new(1.1,.45,(p-previous).Magnitude+.3)
   link.CFrame=CFrame.lookAt((previous+p)/2,p)
   link.Parent=folder
  end
  previous=p
 end
 folder.Parent=model
end
return A
