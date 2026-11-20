-- Draw only selected owned orders; route points come from the authoritative navigator.
local View={};View.__index=View
local Http=game:GetService("HttpService")
local function decode(s)local ok,t=pcall(Http.JSONDecode,Http,s or"[]");return ok and typeof(t)=="table"and t or{}end
local function vec(t)return Vector3.new(t[1],t[2],t[3])end
function View.new(o)
 local f=Instance.new("Folder");f.Name="RTSSelectedOrderPaths";f.Parent=workspace
 local self=setmetatable({O=o,Folder=f,Parts={},Cache=setmetatable({},{__mode="k"})},View)
 task.spawn(function()while o.Gui.Parent do task.wait(.12);self:update()end;f:Destroy()end)
 return self
end
function View:part(index)
 local p=self.Parts[index];if p then return p end
 p=Instance.new("Part");p.Name="OrderRoute";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Material=Enum.Material.Neon;p.Transparency=.2;p.Parent=self.Folder;self.Parts[index]=p;return p
end
function View:ground(pos)
 local map=self.O.Map();if not map then return pos end
 if self.Map~=map then
  self.Map=map;local parts={};local g=map:FindFirstChild("Ground");if g then parts[1]=g end
  for _,p in ipairs(map:GetDescendants())do if p:IsA("BasePart")and(p:GetAttribute("RTS_BridgeWalkable")or p:GetAttribute("RTS_WalkSurface"))then parts[#parts+1]=p end end
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=parts;self.Ray=ray
 end
 local hit=workspace:Raycast(pos+Vector3.new(0,6,0),Vector3.new(0,-16,0),self.Ray)
 return hit and hit.Position+Vector3.new(0,.3,0)or pos
end
function View:update()
 local used=0
 local function segment(a,b,color,width)
  local delta=b-a;if delta.Magnitude<.15 or used>=256 then return end
  used+=1;local p=self:part(used);p.Transparency=.22;p.Color=color;p.Size=Vector3.new(width or .2,.12,delta.Magnitude);p.CFrame=CFrame.lookAt((a+b)/2,b)
 end
 local function marker(pos,color,queued)
  pos=self:ground(pos);local r=queued and 1.2 or 1.9
  segment(pos+Vector3.new(-r,0,-r),pos+Vector3.new(r,0,r),color,.25)
  segment(pos+Vector3.new(r,0,-r),pos+Vector3.new(-r,0,r),color,.25)

 end
 if self.O.Playing()and self.O.Player:GetAttribute("RTS_QOLShowPaths")~=false then
  local groups={};local routes=0
  for _,u in ipairs(self.O.Selected())do
   if u.Parent and u:GetAttribute("RTS_OwnerUserId")==self.O.Player.UserId and u:GetAttribute("RTS_Garrisoned")~=true then
    local raw=u:GetAttribute("RTS_MoveRoute");local queueRaw=u:GetAttribute("RTS_QueuedDestinations")
    local c=self.Cache[u]
    if not c or c.Raw~=raw or c.QueueRaw~=queueRaw then c={Raw=raw,QueueRaw=queueRaw,Points=decode(raw),Queue=decode(queueRaw)};self.Cache[u]=c end
    local index=u:GetAttribute("RTS_RouteIndex")or 1
    local destination=u:GetAttribute("RTS_OrderDestination")
    local key=destination and(math.floor(destination.X/10)..":"..math.floor(destination.Z/10))or tostring(u)
    if not groups[key]and routes<8 then
     groups[key]=true;routes+=1
     local from=self:ground(u:GetPivot().Position)
     for i=index,#c.Points do local to=self:ground(vec(c.Points[i]));segment(from,to,Color3.fromRGB(202,192,128));from=to end
     if destination then marker(destination,Color3.fromRGB(236,212,131),false)end
     -- Unplanned future destinations are markers, never fake straight routes through obstacles.
     for _,p in ipairs(c.Queue)do marker(vec(p),Color3.fromRGB(131,180,183),true)end
    end
   end
  end
 end
 for i=used+1,#self.Parts do self.Parts[i].Transparency=1 end
end
return View
