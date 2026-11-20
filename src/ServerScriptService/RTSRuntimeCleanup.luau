-- Backups stay in the edit place. Runtime disposal is detached, depth-first and frame-budgeted.
local Cleanup={}
function Cleanup.prepare()
 local storage=game:GetService("ServerStorage");local roots={}
 for _,root in storage:GetChildren()do
  if root.Name=="RTSBackups"or root.Name:match("^Before_")then root.Parent=nil;roots[#roots+1]=root end
 end
 local metrics={Removed=0,Seconds=0,Pending=#roots};Cleanup.Last=metrics
 task.defer(function()
  local started=os.clock();local budget=0
  -- A bounded depth-first stack avoids retaining a breadth-first array of every backup instance.
  for _,root in roots do
   local stack={{Object=root,Children=root:GetChildren(),Index=1}}
   while #stack>0 do
    local frame=stack[#stack];local child=frame.Children[frame.Index]
    if child then
     frame.Index+=1;stack[#stack+1]={Object=child,Children=child:GetChildren(),Index=1}
    else
     frame.Object:Destroy();metrics.Removed+=1;stack[#stack]=nil
    end
    budget+=1
    if budget>=32 then budget=0;task.wait()end
   end
   metrics.Pending-=1
  end
  metrics.Seconds=os.clock()-started;metrics.Pending=0
 end)
 return metrics
end
return Cleanup