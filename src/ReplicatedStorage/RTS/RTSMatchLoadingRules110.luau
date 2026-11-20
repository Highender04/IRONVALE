-- Presentation follows confirmed queue/match state, never a guessed percentage or timer.
local Rules={}
local later={Voting=true,Countdown=true,Playing=true,Results=true}
function Rules.resolve(queue,match,readyVisible,arriving)
 queue=queue or{};match=match or{}
 if match.Participant and later[match.Phase]then return{Visible=false}end
 if match.Participant and match.Phase=="Ready"then
  if readyVisible then return{Visible=false}end
  return{Visible=true,Title="Match found",Stage=3,Mode=match.Mode,Detail="Opening the ready check…",ReturnAllowed=true,ReadyLeave=true}
 end
 local status=queue.Status
 if status=="Travelling"then
  if queue.Destination=="Lobby"then return{Visible=true,Title="Returning to the lobby",Stage=2,Detail="Connecting to the courtyard…",Returning=true}end
  return{Visible=true,Title="Match found",Stage=2,Mode=queue.Mode,Detail=queue.Stage=="SavingProgress"and"Securing your progress…"or"Joining your match server…"}
 end
 if status=="Arriving"or(queue.RoomServer and match.Phase=="Lobby")or(arriving and not status)then
  local detail="Gathering the commanders…"
  if queue.Expected and queue.Expected>0 then detail=string.format("%d / %d commanders arrived",queue.Arrived or 0,queue.Expected)end
  return{Visible=true,Title="Your match is waiting",Stage=3,Mode=queue.Mode,Detail=detail,ReturnAllowed=queue.CanReturn==true}
 end
 if status=="Assigned"or status=="Claimed"then
  return{Visible=true,Title=status=="Claimed"and"Confirming your match"or"Match found",Stage=1,Mode=queue.Mode,Detail="Preparing your place in the match…",CancelAllowed=queue.CanCancel==true}
 end
 return{Visible=false}
end
return Rules
