-- Receipts confirm command validation, not arrival or combat success.
local R={};R.__index=R
local tracked={Move=true,AttackMove=true,Attack=true,Stop=true,ClearQueue=true,QueueMove=true,QueueAttackMove=true,QueueAttack=true,NextMove=true,NextAttackMove=true,NextAttack=true,NextFollow=true}
function R.new(o)
 local e=o.Event
 if not e then e=o.Events:FindFirstChild("OrderAcknowledged")or Instance.new("RemoteEvent");e.Name="OrderAcknowledged";e.Parent=o.Events end
 return setmetatable({Event=e},R)
end
function R:begin(player,id,command)
 if typeof(id)~="string"or #id>64 or not id:match("^[%w_%-]+$")or typeof(command)~="string"or not tracked[command]then return end
 return {Player=player,Id=id,Command=command,ReceivedAt=workspace:GetServerTimeNow()}
end
function R:reply(r,accepted,count,reason,duplicate)
 if not r or r.Replied then return end;r.Replied=true
 self.Event:FireClient(r.Player,{RequestId=r.Id,Command=r.Command,Accepted=accepted==true,Count=math.clamp(count or 0,0,1000),
  Reason=reason,Unchanged=duplicate==true,ReceivedAt=r.ReceivedAt,FinishedAt=workspace:GetServerTimeNow()})
end
return R
