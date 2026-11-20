-- Compact semantic effects are carried by the existing visibility-filtered world stream.
local S={}
function S.emit(folder,id,phase,pos,def,duration)
 local p=Instance.new("Part");p.Name="Spell_"..id.."_"..phase
 p.Size=Vector3.new(.1,.1,.1);p.CFrame=CFrame.new(pos);p.Transparency=1
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p:SetAttribute("RTS_Spell119",id);p:SetAttribute("RTS_SpellPhase119",phase)
 p:SetAttribute("RTS_SpellCue",id..phase)
 p:SetAttribute("RTS_SpellStart119",workspace:GetServerTimeNow());p:SetAttribute("RTS_SpellEnd119",workspace:GetServerTimeNow()+duration)
 p:SetAttribute("RTS_SpellRadius119",def.Radius);p.Parent=folder
 game:GetService("Debris"):AddItem(p,duration);return p
end
return S