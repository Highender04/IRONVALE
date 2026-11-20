-- Cached cave cutaways and small local scenery effects; no enemy state or per-part render loop.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local View={};View.__index=View
local function inside(zone,position)
 local p=zone.CFrame:PointToObjectSpace(position)
 return math.abs(p.X)<zone.Size.X/2 and math.abs(p.Z)<zone.Size.Z/2 and p.Y>-zone.Size.Y/2-1 and p.Y<zone.Size.Y/2+1
end
function View.new(options)
 local self=setmetatable({Options=options,Caves={},Ignored={},Foliage={},Sails={},Lava={},Map=nil},View)
 function self:bind(map)
  self:clear();self.Map=map
  if not map then return end
  for _,p in map:GetDescendants()do
   if p:IsA("BasePart")and p:GetAttribute("RTS_Lava63")then
    self.Lava[#self.Lava+1]={Part=p,Color=p.Color}
   elseif p:IsA("BasePart")and p:GetAttribute("RTS_CaveZone")then
    local record={Zone=p,Roof={}}
    for _,roof in p.Parent:GetDescendants()do if roof:IsA("BasePart")and roof:GetAttribute("RTS_CaveRoof")then table.insert(record.Roof,roof)end end
    table.insert(self.Caves,record)
   elseif p:IsA("BasePart")and p.Name=="WindSail"then table.insert(self.Sails,{Part=p,CF=p.CFrame})
   elseif p:IsA("BasePart")and p:GetAttribute("RTS_Foliage")then table.insert(self.Foliage,{Part=p,CF=p.CFrame})end
  end
 end
 self:bind(options.Map())
 task.spawn(function()
  while true do task.wait(.2)
   local map=options.Map();if map~=self.Map then self:bind(map)end
   if not map or not map.Parent then continue end
   local camera=workspace.CurrentCamera;local lavaBudget=0
   for _,record in self.Lava do local p=record.Part
    if p.Parent and camera and(p.Position-camera.CFrame.Position).Magnitude<160 and lavaBudget<24 then
     lavaBudget+=1;p.Color=record.Color:Lerp(Color3.fromRGB(255,151,48),.09+.07*math.sin(os.clock()*1.8+p.Position.X*.1+p.Position.Z*.1))
    end
   end
   local team=player:GetAttribute("RTS_TeamId")
   local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
   local points={}
   if root then table.insert(points,root.Position)end
   if player:GetAttribute("RTS_MatchPhase")=="Playing"then
    for _,u in options.Units:GetChildren()do
     if u:GetAttribute("RTS_TeamId")==team and u:GetAttribute("RTS_Garrisoned")~=true then local p=u.PrimaryPart;if p then table.insert(points,p.Position)end end
    end
   end
   self.Ignored={}
   for _,sail in self.Sails do if sail.Part.Parent then sail.Part.CFrame=sail.CF*CFrame.Angles(0,0,os.clock()*.18)end end
   for _,cave in self.Caves do
    local active=false
    for _,pos in points do if inside(cave.Zone,pos)then active=true;break end end
    for _,p in cave.Roof do if p.Parent then
     if active~=cave.Active then p.LocalTransparencyModifier=active and .96 or 0 end
     if active then table.insert(self.Ignored,p)end
    end end
    cave.Active=active
   end
   -- Only nearby crowns are faded. The camera keeps the player; formations remain visible.
   local camera=workspace.CurrentCamera;local faded=0
   for _,record in self.Foliage do local p=record.Part
    if p.Parent and root and camera then
     local near=(p.Position-root.Position).Magnitude<18
     if near~=record.Faded then p.LocalTransparencyModifier=near and .6 or 0;record.Faded=near end
    end
   end
  end
 end)
 return self
end
function View:ignoredRoofs()return self.Ignored end
function View:clear()
 for _,cave in self.Caves do for _,p in cave.Roof do if p.Parent then p.LocalTransparencyModifier=0 end end end
 for _,r in self.Foliage do if r.Part.Parent then r.Part.LocalTransparencyModifier=0 end end
 for _,r in self.Lava do if r.Part.Parent then r.Part.Color=r.Color end end
 self.Caves={};self.Foliage={};self.Ignored={};self.Sails={};self.Lava={}
end
return View