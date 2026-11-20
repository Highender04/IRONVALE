-- Lift the visible grille into its lintel without altering authoritative collision.
local GateVisual={}
function GateVisual.attach(model)
 local door=model:FindFirstChild("GateDoor",true)
 if not door then return nil end
 local pivot=model:GetPivot()
 local top=pivot:PointToObjectSpace(door.Position).Y+door.Size.Y/2-0.05
 local record={Model=model,Parts={},Top=top,Lift=door.Size.Y+0.2,Amount=model:GetAttribute("RTS_GateOpen")==true and 1 or 0}
 for _,p in ipairs(model:GetDescendants())do
  if p:IsA("BasePart")and(p.Name=="GateBar"or p.Name=="GateCrossbar")then
   record.Parts[#record.Parts+1]={Part=p,Local=pivot:ToObjectSpace(p.CFrame),Size=p.Size,Transparency=p.Transparency}
   p.CanCollide=false
  end
 end
 return record
end
function GateVisual.render(record,dt,seconds)
 local m=record.Model
 local under=m:GetAttribute("RTS_UnderConstruction")==true
 local target=not under and m:GetAttribute("RTS_GateOpen")==true and 1 or 0
 local difference=target-record.Amount
 record.Amount+=math.sign(difference)*math.min(math.abs(difference),dt/math.max(0.1,seconds))
 local pivot=m:GetPivot()
 for _,piece in ipairs(record.Parts)do
  local p=piece.Part
  local movedY=piece.Local.Position.Y+record.Amount*record.Lift
  local bottom=movedY-piece.Size.Y/2
  local visibleHeight=math.clamp(record.Top-bottom,0,piece.Size.Y)
  p.Size=Vector3.new(piece.Size.X,math.max(0.05,visibleHeight),piece.Size.Z)
  p.CFrame=pivot*piece.Local*CFrame.new(0,record.Amount*record.Lift-(piece.Size.Y-visibleHeight)/2,0)
  p.Transparency=visibleHeight<0.06 and 1 or(under and math.max(0.48,piece.Transparency)or piece.Transparency)
  p.CanCollide=false
 end
end
return GateVisual
