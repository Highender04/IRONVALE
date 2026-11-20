local A={Running=false,Rows={},Processed=0,At=""}
function A.start()
 if A.Running then return end;A.Running=true
 task.spawn(function()
 local roots={}
 for _,service in {game.ServerStorage,game.ReplicatedStorage,workspace}do
  for _,x in service:GetChildren()do
   if service==game.ServerStorage and x.Name=="RTSBackups"then
    for _,v in x:GetChildren()do roots[#roots+1]=v end
   elseif not x:IsA("LuaSourceContainer")then roots[#roots+1]=x end
  end
 end
 for _,root in roots do
  A.At=root:GetFullName();local row={Path=A.At,Count=0,Parts=0,Poses=0,Keyframes=0,Scripts=0};local stack={root}
  while #stack>0 do
   local x=table.remove(stack)
   row.Count+=1;A.Processed+=1
   if x:IsA("BasePart")then row.Parts+=1 elseif x:IsA("Pose")then row.Poses+=1 elseif x:IsA("Keyframe")then row.Keyframes+=1 elseif x:IsA("LuaSourceContainer")then row.Scripts+=1 end
   for _,child in x:GetChildren()do stack[#stack+1]=child end
   if A.Processed%2000==0 then task.wait()end
  end
  A.Rows[#A.Rows+1]=row;task.wait()
 end
 table.sort(A.Rows,function(a,b)return a.Count>b.Count end)
 A.Running=false;A.At="Complete"
 end)
end
return A
