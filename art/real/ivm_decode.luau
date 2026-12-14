-- Rebuild a mesh packed by art/real/mesh2png.py from its uploaded image. Returns a MeshPart (texture applied).
local AS=game:GetService("AssetService")
return function(meshImageId:string, textureId:string?)
	local img=AS:CreateEditableImageAsync(Content.fromUri(meshImageId))
	local size=img.Size
	local px=img:ReadPixelsBuffer(Vector2.zero,size) -- RGBA bytes
	local n=size.X*size.Y
	local raw=buffer.create(n*3) -- drop alpha
	for i=0,n-1 do buffer.writeu8(raw,i*3,buffer.readu8(px,i*4));buffer.writeu8(raw,i*3+1,buffer.readu8(px,i*4+1));buffer.writeu8(raw,i*3+2,buffer.readu8(px,i*4+2)) end
	img:Destroy()
	assert(buffer.readstring(raw,0,4)=="IVM1","not an IVM1 mesh image")
	local nV,nI=buffer.readu32(raw,4),buffer.readu32(raw,8)
	local o=12
	local em=AS:CreateEditableMesh()
	local vid,uid=table.create(nV),table.create(nV)
	for k=0,nV-1 do
		local b=o+k*6
		vid[k+1]=em:AddVertex(Vector3.new(buffer.readu16(raw,b)/65535*256-128,buffer.readu16(raw,b+2)/65535*256-128,buffer.readu16(raw,b+4)/65535*256-128))
	end
	o+=nV*6
	for k=0,nV-1 do local b=o+k*4;uid[k+1]=em:AddUV(Vector2.new(buffer.readu16(raw,b)/65535,buffer.readu16(raw,b+2)/65535)) end
	o+=nV*4
	local wide=nV>=65536
	local function idx(j)return(wide and buffer.readu32(raw,o+j*4)or buffer.readu16(raw,o+j*2))+1 end
	for t=0,nI/3-1 do
		local a,b,c=idx(t*3),idx(t*3+1),idx(t*3+2)
		local f=em:AddTriangle(vid[a],vid[b],vid[c])
		em:SetFaceUVs(f,{uid[a],uid[b],uid[c]})
	end
	local mp=AS:CreateMeshPartAsync(Content.fromObject(em))
	if textureId then mp.TextureContent=Content.fromUri(textureId) end
	return mp,nV,nI//3
end
