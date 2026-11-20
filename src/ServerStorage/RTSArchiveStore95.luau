-- Studio-only compact recovery storage. Engine-native RBXM, verified before geometry is released.
local A={Version=95,Progress={Running=false,Done=0,FreedInstances=0,Bytes=0,Errors={}}}
local S=game:GetService("ServerStorage")
local Native=game:GetService("SerializationService")
local Encoding=game:GetService("EncodingService")
local H=game:GetService("HttpService")
local CHUNK=48000
local function count(root)
 local stack={root};local n=0
 while #stack>0 do local x=table.remove(stack);n+=1
  for _,v in x:GetChildren()do stack[#stack+1]=v end
  if n%1500==0 then task.wait()end
 end
 return n
end
function A.isPacked(m)return m and m:FindFirstChild("RTSArchivePayload95")~=nil end
local function read(root)
 local p=assert(root:FindFirstChild("RTSArchivePayload95"),"Not a compact recovery snapshot")
 local parts={}
 for i=1,p:GetAttribute("Chunks95")do parts[i]=assert(p:FindFirstChild(string.format("%05d",i)),"Missing recovery data").Value end
 local bytes=Encoding:Base64Decode(buffer.fromstring(table.concat(parts)))
 assert(buffer.len(bytes)==p:GetAttribute("Bytes95"),"Recovery length mismatch")
 return bytes
end
function A.copy(root)
 if not A.isPacked(root)then return root:Clone()end
 local decoded=Native:DeserializeInstancesAsync(read(root))
 assert(#decoded==1,"Recovery must contain exactly one root")
 decoded[1].Name=root.Name
 return decoded[1]
end
local function export(root,bytes,index)
 local slug=(root.Name:gsub("[^%w_.-]","_")):sub(1,96)
 local filename=string.format("%04d_",index)..slug.."_"..H:GenerateGUID(false):sub(1,8)..".rbxm"
 local old=H.HttpEnabled
 local ok,result=pcall(function()
  H.HttpEnabled=true
  local response=H:RequestAsync({Url="http://127.0.0.1:37695/"..filename,Method="POST",Headers={["Content-Type"]="application/octet-stream"},Body=buffer.tostring(bytes)})
  assert(response.Success,"Local archive write failed")
  local receipt=H:JSONDecode(response.Body)
  assert(receipt.bytes==buffer.len(bytes),"Local archive length mismatch")
  local roundtrip=H:GetAsync("http://127.0.0.1:37695/"..filename)
  assert(roundtrip==buffer.tostring(bytes),"Local archive bytes differ")
  return receipt
 end)
 H.HttpEnabled=old
 assert(ok,result)
 return result
end
function A.pack(root,expected,index)
 assert(not game:GetService("RunService"):IsRunning(),"Compact recovery data only in Edit mode")
 assert(root:IsDescendantOf(S),"Only inactive ServerStorage snapshots may be packed")
 if A.isPacked(root)then return {AlreadyPacked=true,Count=0}end
 local bytes=Native:SerializeInstancesAsync({root})
 -- Verify engine decoding before changing any source instance.
 local restored=Native:DeserializeInstancesAsync(bytes)
 assert(#restored==1,"Could not verify recovery root")
 local recovered=count(restored[1])
 local wanted=expected or count(root)
 local classMatches=restored[1].ClassName==root.ClassName and restored[1].Name==root.Name
 for _,v in restored do v:Destroy()end
 assert(classMatches and recovered==wanted,"Recovery verification mismatch; source preserved")
 local receipt=index and export(root,bytes,index)or{file="Embedded recovery",sha256=""}
 local encoded=buffer.tostring(Encoding:Base64Encode(bytes))
 local payload=Instance.new("Folder");payload.Name="RTSArchivePayload95"
 payload:SetAttribute("Chunks95",math.ceil(#encoded/CHUNK));payload:SetAttribute("Bytes95",buffer.len(bytes))
 payload:SetAttribute("InstanceCount95",wanted);payload:SetAttribute("DiskFile95",receipt.file);payload:SetAttribute("SHA25695",receipt.sha256)
 for at=1,#encoded,CHUNK do
  local v=Instance.new("StringValue");v.Name=string.format("%05d",math.floor((at-1)/CHUNK)+1);v.Value=encoded:sub(at,at+CHUNK-1);v.Parent=payload
 end
 local original=root:GetChildren()
 payload.Parent=root
 -- Verify the persisted chunks can recover the same bytes, before removing geometry.
 local verify=read(root)
 if buffer.tostring(verify)~=buffer.tostring(bytes)then payload:Destroy();error("Packed recovery verification failed; source preserved")end
 local ground=root:IsA("Model")and root:FindFirstChild("Ground")
 if root:IsA("Model")then root.PrimaryPart=ground and ground:IsA("BasePart")and ground or nil end
 for _,v in original do
  if v~=ground then v:Destroy()end
  task.wait()
 end
 root:SetAttribute("RTS_PackedSnapshot95",true)
 root:SetAttribute("RTS_PackedInstanceCount95",wanted)
 return {Count=wanted,Bytes=buffer.len(bytes),File=receipt.file,SHA256=receipt.sha256}
end
function A.snapshot(source,parent,name)
 assert(not game:GetService("RunService"):IsRunning(),"Recovery snapshots are editor-only")
 local bytes=Native:SerializeInstancesAsync({source})
 local encoded=buffer.tostring(Encoding:Base64Encode(bytes))
 local proxy=Instance.new(source.ClassName);proxy.Name=name or source.Name
 for k,v in source:GetAttributes()do proxy:SetAttribute(k,v)end
 local ground=source:IsA("Model")and source:FindFirstChild("Ground")
 if ground then local g=ground:Clone();g.Parent=proxy;proxy.PrimaryPart=g end
 local payload=Instance.new("Folder");payload.Name="RTSArchivePayload95"
 payload:SetAttribute("Chunks95",math.ceil(#encoded/CHUNK));payload:SetAttribute("Bytes95",buffer.len(bytes))
 payload:SetAttribute("InstanceCount95",count(source));payload:SetAttribute("DiskFile95","Embedded recovery")
 for at=1,#encoded,CHUNK do
  local v=Instance.new("StringValue");v.Name=string.format("%05d",math.floor((at-1)/CHUNK)+1);v.Value=encoded:sub(at,at+CHUNK-1);v.Parent=payload
 end
 payload.Parent=proxy
 assert(buffer.tostring(read(proxy))==buffer.tostring(bytes),"Snapshot storage mismatch")
 proxy:SetAttribute("RTS_PackedSnapshot95",true);proxy.Parent=parent
 return proxy
end
function A.restore(root)
 local unpacked=A.copy(root)
 if not A.isPacked(root)then return unpacked end
 -- Return a separate recoverable copy. Never expand every archived version at once.
 return unpacked
end
function A.start(items)
 assert(not A.Progress.Running,"Compaction already running")
 local P={Running=true,Done=0,Total=#items,FreedInstances=0,Bytes=0,Errors={},At="",Receipts={}}
 A.Progress=P
 task.spawn(function()
  for i,item in items do
   P.At=item.Root:GetFullName()
   local ok,result=pcall(A.pack,item.Root,item.Count,i)
   if ok then
    P.Done+=1;P.FreedInstances+=result.Count or 0;P.Bytes+=result.Bytes or 0
    P.Receipts[#P.Receipts+1]={Path=P.At,Result=result}
   else P.Errors[#P.Errors+1]={Path=P.At,Error=tostring(result)}end
   task.wait()
  end
  P.Running=false;P.At="Complete"
 end)
 return P
end
return A
