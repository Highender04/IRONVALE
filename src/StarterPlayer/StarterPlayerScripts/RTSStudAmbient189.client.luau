-- Pass 189 ambient motion for stud-voxel art (client only, cosmetic, anchored parts):
--  StudSway189="flag"   : cloth yaws about its pole (Hinge attachment)
--  StudSway189="banner" : hanging cloth swings about its top edge
--  StudSway189="tree"   : whole tree leans gently about its base (Hinge attachment)
--  StudFlicker189       : PointLight flicker for lamps and torches
-- Only parts near the camera move; honours RTS_ReducedMotion.
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local items={}            -- part -> {kind,phase,base,last}
local list={}
local lights={}
local function add(p)
 if items[p] or not p:IsA("BasePart") then return end
 local kind=p:GetAttribute("StudSway189");if not kind then return end
 local h=p:FindFirstChild("Hinge");if not h then return end
 local pos=p.Position
 local it={Part=p,Kind=kind,Phase=(pos.X*.37+pos.Z*.23)%6.283,Base=p.CFrame,Last=p.CFrame,Hinge=h}
 items[p]=it;list[#list+1]=it
end
local function addLight(l)
 if l:IsA("PointLight")and l:GetAttribute("StudFlicker189")then lights[#lights+1]={Light=l,Base=l.Brightness,Phase=math.random()*6.28}end
end
local function scan(x)
 if x:IsA("BasePart")then add(x)elseif x:IsA("PointLight")then addLight(x)end
end
for _,d in workspace:GetDescendants()do scan(d)end
workspace.DescendantAdded:Connect(scan)
workspace.DescendantRemoving:Connect(function(x)if items[x]then items[x]=nil end end)
local AMP={flag=math.rad(24),banner=math.rad(5),tree=math.rad(1.4)}
local SPEED={flag=3.1,banner=1.3,tree=.8}
local acc=0
Run.Heartbeat:Connect(function(dt)
 acc+=dt;if acc<1/30 then return end;local step=acc;acc=0
 local reduced=player:GetAttribute("RTS_ReducedMotion")==true
 local cam=workspace.CurrentCamera;if not cam then return end
 local cp=cam.CFrame.Position;local t=os.clock()
 local i=1
 while i<=#list do
  local it=list[i];local p=it.Part
  if not items[p]or not p.Parent then list[i]=list[#list];list[#list]=nil
  else
   i+=1
   -- something else moved the part (template reposition, rebuild): rebase
   if(p.CFrame.Position-it.Last.Position).Magnitude>.05 and(p.CFrame.Position-it.Base.Position).Magnitude>.05 then it.Base=p.CFrame end
   local near=(p.Position-cp).Magnitude<(it.Kind=="tree"and 170 or 260)
   if reduced or not near then
    if it.Last~=it.Base then p.CFrame=it.Base;it.Last=it.Base end
   else
    local k=it.Kind;local s=t*SPEED[k]+it.Phase
    local a=AMP[k]*(math.sin(s)+.35*math.sin(s*2.3+1.1))
    local h=it.Base*it.Hinge.CFrame
    local rot
    if k=="flag"then rot=CFrame.Angles(0,a,0)
    elseif k=="banner"then rot=CFrame.Angles(a,0,a*.4)
    else rot=CFrame.Angles(a,0,a*.6)end
    local hp=h.Position;local hr=it.Base.Rotation
    local cf=CFrame.new(hp)*hr*rot*hr:Inverse()*CFrame.new(-hp)*it.Base
    p.CFrame=cf;it.Last=cf
   end
  end
 end
 for _,l in lights do
  local L=l.Light
  if L.Parent then L.Brightness=reduced and l.Base or l.Base*(.86+.1*math.sin(t*9+l.Phase)+.06*math.sin(t*23+l.Phase*2))end
 end
end)
