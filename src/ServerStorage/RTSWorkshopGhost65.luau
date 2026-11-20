-- Local, non-archivable object previews. Rebuild only when the asset options change.
local P={};P.__index=P
function P.new(editor)return setmetatable({E=editor},P)end
function P:clear()if self.Model then self.Model:Destroy();self.Model=nil end;self.Key=nil;self.Valid=nil end
function P:update(map,id,point,options,cf,valid)
 local def=self.E.Catalog.Tools[id]
 if not def or def.Paint or def.Category=="Gameplay"or options.FullPreview==false then self:clear();return end
 local o=self.E.prepareOptions(map,id,point,options)
 local key=table.concat({id,o.Biome or"",o.Scale or 1,o.Variant or 1,o.Height or 0,o.Length or 52,o.Style or"Wood",def.Revision or 1},":")
 if key~=self.Key then
  self:clear();local m=self.E.preview(id,o.Biome or self.E.biome(map),o);m.Name="IronvaleLocalPreview65";m.Archivable=false
  self.Colours={}
  for _,p in m:GetDescendants()do if p:IsA("BasePart")then
   self.Colours[p]=p.Color;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Transparency=math.max(p.Transparency,.52)
  end end
  self.Model=m;self.Key=key;m.Parent=workspace.CurrentCamera
 end
 self.Model:PivotTo(cf)
 if self.Valid~=valid then self.Valid=valid;for p,c in self.Colours do if p.Parent then p.Color=valid and c or c:Lerp(Color3.fromRGB(221,78,61),.75)end end end
end
function P:Destroy()self:clear()end
return P