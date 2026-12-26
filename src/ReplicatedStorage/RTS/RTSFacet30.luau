-- One flat triangle made of two wedge parts, for angular rock and peaks without uploading a mesh.
-- a, b, c are the corners of the visible upper face; the parts hang `thick` studs below it.
return function(parent,name,a,b,c,color,thick)
 local ab,ac,bc=b-a,c-a,c-b
 local abd,acd,bcd=ab:Dot(ab),ac:Dot(ac),bc:Dot(bc)
 if abd>acd and abd>bcd then a,c=c,a elseif acd>bcd and acd>abd then a,b=b,a end -- bc is the longest side
 ab,ac,bc=b-a,c-a,c-b
 local cross=ac:Cross(ab);if cross.Magnitude<.01 then return end
 local right=cross.Unit;local up=bc:Cross(right).Unit;local back=bc.Unit
 local high=math.abs(ab:Dot(up));thick=thick or 1.5
 local sink=(right.Y>0 and right or-right)*(-thick/2)
 for i=1,2 do
  local w=Instance.new("WedgePart");w.Name=name;w.Color=color;w.Material=Enum.Material.SmoothPlastic
  w.TopSurface=Enum.SurfaceType.Smooth;w.BottomSurface=Enum.SurfaceType.Smooth
  w.Anchored=true;w.CanCollide=false;w.CanQuery=false;w.CanTouch=false;w.CastShadow=false
  local side=i==1 and ab or ac
  w.Size=Vector3.new(thick,math.max(high,.05),math.max(math.abs(side:Dot(back)),.05))
  w.CFrame=CFrame.fromMatrix((a+(i==1 and b or c))/2+sink,i==1 and right or-right,up,i==1 and back or-back)
  w.Parent=parent
 end
end
