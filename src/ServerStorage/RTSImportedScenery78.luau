-- Editor-only curated Creator Store library. Stored geometry is the saved-map format.
local M={}
function M.apply(C)
 C.ImportedAssets78={}
 local H=game:GetService("HttpService")
 local library=script.Parent:WaitForChild("RTSWorkshopLibrary78")
 for _,r in ipairs(H:JSONDecode(library.Manifest.Value))do
  C.ImportedAssets78[r.Id]=true
  C.Tools[r.Id]={Id=r.Id,Name=r.Name,Category=r.Category,Width=r.Width,Depth=r.Depth,Height=r.Height,Paint=false,
   Description=r.Tags..". Creator Store: "..r.Creator.." · asset "..r.Asset..". "..(r.Solid and"Solid scenery; armies navigate around it."or"Decorative, nonblocking foliage.").." Original colours are preserved.",
   SourceAssetId=r.Asset,Creator=r.Creator}
  if not table.find(C.Order,r.Id)then table.insert(C.Order,r.Id)end
 end
 C.Version="10.2.78"
end
function M.make(id,biome,options)
 local template=script.Parent.RTSWorkshopLibrary78:FindFirstChild(id)
 if not template or not template:IsA("Model")then return nil end
 local m=template:Clone();m.Name=id
 local scale=math.clamp(tonumber(options and options.Scale)or 1,.25,3)
 if scale~=1 then m:ScaleTo(m:GetScale()*scale)end
 m:SetAttribute("RTS_Biome",biome or"Greenlands")
 m:SetAttribute("RTS_ImportedScenery78",true)
 return m
end
return M