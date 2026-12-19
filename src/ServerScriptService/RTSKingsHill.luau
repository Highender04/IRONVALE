-- Map events (server): some matches get a glowing circle between the castles. A player's King that stands in it alone
-- for the event's Hold seconds wins its reward; the circle is then gone for the rest of the match.
-- Leaving the circle resets the timer; two Kings inside pause it. Bot Kings never count.
-- Each event has its own Chance; at most one event per match. Clients read the look from the model's attributes.
local Hill={}
Hill.__index=Hill
Hill.Radius=14 -- studs
Hill.Tick=.25
Hill.Linger=5.5 -- seconds the circle stays after a win (cutscene)
Hill.Events={
 {Id="KingsHill",Name="King's Hill",Title="KING'S HILL",Chance=.15,Hold=15,Color=Color3.fromRGB(255,196,64),
  Reward="a Pet Chest",Gain="+1 PET CHEST  ·  open it in Pets",Give=function(profiles,p)return profiles:addPetChest(p,"Pet")>0 end},
 {Id="RoyalVault",Name="Royal Vault",Title="ROYAL VAULT",Chance=.15,Hold=25,Color=Color3.fromRGB(176,110,255),
  Reward="a Royal Pet Chest",Gain="+1 ROYAL PET CHEST  ·  open it in Pets",Give=function(profiles,p)return profiles:addPetChest(p,"Royal")>0 end},
 {Id="DragonsHoard",Name="Dragon's Hoard",Title="DRAGON'S HOARD",Chance=.15,Hold=20,Color=Color3.fromRGB(255,112,48),
  Reward="400 Royal Gold",Gain="+400 ROYAL GOLD",Give=function(profiles,p)return profiles:addGold(p,400)>0 end},
}
Hill.Chance=0 for _,e in Hill.Events do Hill.Chance+=e.Chance end -- share of matches with any event (.45)

function Hill.new(options)
 return setmetatable({Options=options,Model=nil},Hill)
end

-- Kings cannot stand on these map pieces (Water also covers lava); plain ground is often untagged.
-- Mountains are judged by height instead: some maps tag a flat, bridged island as Mountain.
local BLOCK={Water=true,Border=true,Castle=true}
Hill.MaxRise=6 -- studs the circle may sit above or below the castles' ground
local function kindOf(inst,map)
 while inst and inst~=map do local t=inst:GetAttribute("RTS_MapObjectType");if t then return t end;inst=inst.Parent end
end
-- Top surface at (x,z) and its map kind, skipping invisible volumes.
local function ground(map,params,x,z,top)
 local y=top
 for _=1,6 do
  local hit=workspace:Raycast(Vector3.new(x,y,z),Vector3.new(0,-(y-top+600),0),params)
  if not hit then return nil end
  if hit.Instance.Transparency<.98 then return hit.Position,kindOf(hit.Instance,map)end
  y=hit.Position.Y-.05
 end
end
-- The whole circle must be dry, roughly flat and near the castles' ground level (ref).
local function fits(map,params,c,top,ref)
 local p,kind=ground(map,params,c.X,c.Z,top);if not p or BLOCK[kind]or math.abs(p.Y-ref)>Hill.MaxRise then return nil end
 local lo,hi=p.Y,p.Y
 for i=0,11 do
  local a=i*math.pi/6
  for _,r in{Hill.Radius,Hill.Radius*.5}do
   local q,k=ground(map,params,c.X+math.cos(a)*r,c.Z+math.sin(a)*r,top)
   if not q or BLOCK[k]then return nil end
   lo,hi=math.min(lo,q.Y),math.max(hi,q.Y);if hi-lo>4 then return nil end
  end
 end
 return p
end
-- Spot near the middle of all castles: the true middle when it fits, else the fitting spot that is closest to
-- equally far from every castle (lava, rivers or cliffs in the middle).
-- shortcut: checks the circle itself, not a walking path to it; an island ringed by lava would still pass.
function Hill.spot(map,castles)
 local list={}
 for _,c in castles:GetChildren()do list[#list+1]=c:GetPivot().Position end
 if #list<2 then return nil end
 local mid=Vector3.zero;for _,p in list do mid+=p end;mid/=#list
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map}
 local top=mid.Y+300
 local ref,n=0,0
 for _,p in list do local g=ground(map,params,p.X,p.Z,top);if g then ref+=g.Y;n+=1 end end
 if n==0 then return nil end;ref/=n
 local best,bestScore
 local function try(x,z,from)
  local c=Vector3.new(x,0,z)
  local near,far=math.huge,0
  for _,p in list do local d=((p-c)*Vector3.new(1,0,1)).Magnitude;near=math.min(near,d);far=math.max(far,d)end
  local score=(far-near)+.25*from
  if bestScore and score>=bestScore then return end
  local p=fits(map,params,c,top,ref);if p then best,bestScore=p,score end
 end
 try(mid.X,mid.Z,0)
 if best then return best end
 for r=10,240,10 do
  local n=math.max(8,math.floor(r/6))
  for i=0,n-1 do local a=i*2*math.pi/n;try(mid.X+math.cos(a)*r,mid.Z+math.sin(a)*r,r)end
 end
 return best
end

function Hill.inside(pos,centre)
 return((pos-centre)*Vector3.new(1,0,1)).Magnitude<=Hill.Radius
end

local function hint(e)return string.format("Hold it %ds with your King: %s",e.Hold,e.Reward)end

function Hill:build(map,centre,e)
 local model=Instance.new("Model");model.Name="RTSKingsHill"
 local disc=Instance.new("Part");disc.Name="Circle";disc.Shape=Enum.PartType.Cylinder
 disc.Size=Vector3.new(.3,Hill.Radius*2,Hill.Radius*2);disc.CFrame=CFrame.new(centre+Vector3.new(0,.2,0))*CFrame.Angles(0,0,math.pi/2)
 disc.Material=Enum.Material.Neon;disc.Color=e.Color;disc.Transparency=.55
 disc.Anchored=true;disc.CanCollide=false;disc.CanQuery=false;disc.CanTouch=false;disc.CastShadow=false;disc.Parent=model
 local board=Instance.new("BillboardGui");board.Name="Label";board.Size=UDim2.fromOffset(220,54);board.StudsOffsetWorldSpace=Vector3.new(0,9,0)
 board.AlwaysOnTop=true;board.MaxDistance=600;board.Adornee=disc;board.Parent=disc
 local text=Instance.new("TextLabel");text.Name="Text";text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1
 text.Font=Enum.Font.LuckiestGuy;text.TextScaled=true;text.TextColor3=e.Color:Lerp(Color3.new(1,1,1),.35);text.TextStrokeTransparency=.2
 text.Text=e.Title.."\n"..hint(e);text.Parent=board
 model:SetAttribute("RTS_HillAt",workspace:GetServerTimeNow()) -- clients play the entrance only for a fresh hill
 model:SetAttribute("RTS_EventId",e.Id);model:SetAttribute("RTS_EventTitle",e.Title);model:SetAttribute("RTS_EventReward",e.Reward)
 model:SetAttribute("RTS_EventHold",e.Hold);model:SetAttribute("RTS_EventColor",e.Color)
 model.PrimaryPart=disc;model.Parent=map
 return model,text
end

-- Which event (or none) this match gets. force: true = the first event, or an event Id (tests).
function Hill.pick(force)
 if force then for _,e in Hill.Events do if force==true or force==e.Id then return e end end end
 local roll=Random.new():NextNumber()
 for _,e in Hill.Events do if roll<e.Chance then return e end;roll-=e.Chance end
end

function Hill:start(map,participants,force)
 if self.Model then self.Model:Destroy();self.Model=nil end
 local e=map and Hill.pick(force);if not e then return end
 local centre=Hill.spot(map,self.Options.Castles);if not centre then return end
 local model,label=self:build(map,centre,e);self.Model=model
 for _,p in participants do self.Options.Message(p,string.format("A %s appeared! Stand your King in the circle for %d seconds to win %s.",e.Name,e.Hold,e.Reward))end
 task.spawn(function()
  local holder,held=nil,0
  while model.Parent and self.Options.Playing()do
   local dt=task.wait(Hill.Tick)
   local inCircle={}
   for _,p in participants do
    local king=p.Parent and self.Options.Kings:king(p)
    if king and Hill.inside(king:GetPivot().Position,centre)then inCircle[#inCircle+1]=p end
   end
   if #inCircle==1 then
    if inCircle[1]~=holder then holder,held=inCircle[1],0 end
    held+=dt
   elseif #inCircle==0 then holder,held=nil,0 end -- two or more: contested, the timer waits
   model:SetAttribute("RTS_HillHolder",holder and holder.UserId or 0);model:SetAttribute("RTS_HillProgress",held/e.Hold)
   model:SetAttribute("RTS_HillContested",#inCircle>1) -- clients draw the circle from these three
   label.Text=#inCircle>1 and e.Title.."\nContested!"or holder and string.format("%s\n%d / %d",holder.DisplayName,math.min(held,e.Hold),e.Hold)
    or e.Title.."\n"..hint(e)
   if holder and held>=e.Hold then
    local profiles=self.Options.Profiles()
    local got=profiles~=nil and e.Give(profiles,holder)
    model:SetAttribute("RTS_HillProgress",1)
    for _,p in participants do
     if p.Parent then self.Options.Remote:FireClient(p,"Won",{Centre=centre,Winner=p==holder,Name=holder.DisplayName,Chest=got,
      Title=e.Title,Reward=e.Reward,Gain=e.Gain,Color=e.Color})end
     self.Options.Message(p,p==holder and(got and"You won the "..e.Name..": "..e.Reward.."!"or"You won the "..e.Name.."!")
      or(holder.DisplayName.." won the "..e.Name.."."))
    end
    task.wait(Hill.Linger) -- keep the circle while the chest cutscene plays
    break
   end
  end
  if model.Parent then model:Destroy()end
  if self.Model==model then self.Model=nil end
 end)
end

return Hill
