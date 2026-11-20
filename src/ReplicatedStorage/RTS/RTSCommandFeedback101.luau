-- Local input acknowledgement and server receipts share the existing selection dock.
local F={};F.__index=F
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local tracked={Move=true,AttackMove=true,Attack=true,Stop=true,ClearQueue=true,QueueMove=true,QueueAttackMove=true,QueueAttack=true,NextMove=true,NextAttackMove=true,NextAttack=true,NextFollow=true}
local labels={Move="Move",AttackMove="Attack-move",Attack="Attack",Stop="Stop",ClearQueue="Clear queue",QueueMove="Queued move",QueueAttackMove="Queued attack-move",QueueAttack="Queued attack",NextMove="Next move",NextAttackMove="Next attack-move",NextAttack="Next attack",NextFollow="Next follow"}
function F.new(o)
 local self=setmetatable({O=o,Pending={},Samples={},Connections={}},F)
 local event=o.Events:WaitForChild("OrderAcknowledged")
 self.Connections[#self.Connections+1]=event.OnClientEvent:Connect(function(data)
  if typeof(data)~="table"then return end
  local p=self.Pending[data.RequestId];if not p then return end
  p.AckAt=os.clock();p.Accepted=data.Accepted==true;p.Unchanged=data.Unchanged
  p.AckMs=(p.AckAt-p.SentAt)*1000;p.ServerMs=math.max(0,((data.FinishedAt or 0)-(data.ReceivedAt or 0))*1000)
  local label=labels[p.Command]or p.Command
  if data.RequestId==self.Latest then
   self.Text=data.Accepted and((data.Unchanged and"Already ordered · "or label.." confirmed · ")..(data.Count or 0)..((data.Count or 0)==1 and" troop"or" troops"))
    or(data.Reason or"Order unavailable.")
   self.Until=os.clock()+1.5
   if not data.Accepted and self.Report then self.Report("INFO",self.Text)end
  end
  if not p.Motion or not p.Accepted or p.Unchanged then self:finish(data.RequestId)end
 end)
 self.Connections[#self.Connections+1]=Run.Heartbeat:Connect(function()
  if o.Active and not o.Active()then table.clear(self.Pending);self.Latest=nil;self.Text=nil;return end
  local now=os.clock()
  for id,p in self.Pending do
   if p.Motion and p.Accepted then
    for _,u in p.Units do if u.Parent and u:GetAttribute("RTS_MoveReceipt101")==id then
     local at=u:GetAttribute("RTS_MoveStartedAt101")
     if at and at>=p.ServerSentAt then p.MoveMs=(at-p.ServerSentAt)*1000;self:finish(id);break end
    end end
   end
   if self.Pending[id]and(now-p.SentAt>8 or p.AckAt and now-p.AckAt>3)then
    if not p.AckAt and id==self.Latest then self.Text="No server confirmation. Check the connection before retrying.";self.Until=now+2;if self.Report then self.Report("INFO",self.Text)end end
    self:finish(id)
   end
  end
 end)
 return self
end
function F:finish(id)
 local p=self.Pending[id];if not p then return end;self.Pending[id]=nil
 self.Samples[#self.Samples+1]={Command=p.Command,AckMs=p.AckMs,ServerMs=p.ServerMs,MoveMs=p.MoveMs,Accepted=p.Accepted,Unchanged=p.Unchanged}
 if #self.Samples>64 then table.remove(self.Samples,1)end
 if self.Gui and id==self.Latest then
  self.Gui:SetAttribute("RTS101_LastAckMs",p.AckMs);self.Gui:SetAttribute("RTS101_LastServerMs",p.ServerMs)
  if p.MoveMs then self.Gui:SetAttribute("RTS101_LastMoveMs",p.MoveMs)end
 end
end
function F:FireServer(command,objects,position,target,...)
 if not tracked[command]then return self.O.Command:FireServer(command,objects,position,target,...)end
 local id=Http:GenerateGUID(false);local units={}
 for _,u in objects or{}do if typeof(u)=="Instance"and #units<3 then units[#units+1]=u end end
 local total=0;for _ in self.Pending do total+=1 end
 if total>=24 then local oldest,at;for key,p in self.Pending do if not at or p.SentAt<at then oldest,at=key,p.SentAt end end;self:finish(oldest)end
 self.Latest=id
 self.Pending[id]={Command=command,Units=units,SentAt=os.clock(),ServerSentAt=workspace:GetServerTimeNow(),Motion=command=="Move"or command=="AttackMove"}
 self.Text=(labels[command]or command).." requested…";self.Until=os.clock()+1
 self.O.Command:FireServer(command,objects,position,target,id)
end
function F:status()if self.Text and os.clock()<(self.Until or 0)then return self.Text end end
function F:attach(gui,report)
 self.Gui=gui;self.Report=report
 self.Connections[#self.Connections+1]=gui.Destroying:Connect(function()self:destroy()end)
end
function F:destroy()
 for _,c in self.Connections do c:Disconnect()end;self.Connections={};table.clear(self.Pending)
end
return F
