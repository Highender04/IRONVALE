-- One planning token per troop. Stop/new orders invalidate a yielding plan immediately.
local P={}
function P.same(unit,request,owner,command,anchor,valid)
 return request~=nil and request.Owner==owner and request.Command==command
  and typeof(anchor)=="Vector3"and typeof(request.Anchor)=="Vector3"and(request.Anchor-anchor).Magnitude<.8
  and request.Formations[unit]==unit:GetAttribute("RTS_Formation")and valid(unit,request.Tokens[unit])
end
function P.begin(request,units,stop,prepare)
 for _,unit in ipairs(units)do
  local token=stop(unit,true);request.Tokens[unit]=token;request.Formations[unit]=unit:GetAttribute("RTS_Formation")
  prepare(unit,token)
 end
end
return P