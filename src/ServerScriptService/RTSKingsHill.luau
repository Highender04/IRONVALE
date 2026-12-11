-- King's Hill (server): some matches get a gold circle between the castles. A player's King that stands in it alone
-- for Hill.Hold seconds wins one Pet Chest; the circle is then gone for the rest of the match.
-- Leaving the circle resets the timer; two Kings inside pause it. Bot Kings never count.
local Hill={}
Hill.__index=Hill
Hill.Chance=.35 -- share of matches that get a hill
Hill.Radius=14 -- studs
Hill.Hold=15 -- seconds
Hill.Tick=.25
Hill.Linger=5.5 -- seconds the circle stays after a win (cutscene)

function Hill.new(options)
 return setmetatable({Options=options,Model=nil},Hill)
end

-- Centre of all castles, dropped onto the map's ground. nil when there is nothing to stand on.
local function spot(map,castles)
 local sum,n=Vector3.zero,0
 for _,c in castles:GetChildren()do sum+=c:GetPivot().Position;n+=1 end
 if n<2 then return nil end
 local mid=sum/n
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map}
 local hit=workspace:Raycast(Vector3.new(mid.X,mid.Y+300,mid.Z),Vector3.new(0,-600,0),params)
 return hit and hit.Position
end

function Hill.inside(pos,centre)
 return((pos-centre)*Vector3.new(1,0,1)).Magnitude<=Hill.Radius
end

function Hill:build(map,centre)
 local model=Instance.new("Model");model.Name="RTSKingsHill"
 local disc=Instance.new("Part");disc.Name="Circle";disc.Shape=Enum.PartType.Cylinder
 disc.Size=Vector3.new(.3,Hill.Radius*2,Hill.Radius*2);disc.CFrame=CFrame.new(centre+Vector3.new(0,.2,0))*CFrame.Angles(0,0,math.pi/2)
 disc.Material=Enum.Material.Neon;disc.Color=Color3.fromRGB(255,196,64);disc.Transparency=.55
 disc.Anchored=true;disc.CanCollide=false;disc.CanQuery=false;disc.CanTouch=false;disc.CastShadow=false;disc.Parent=model
 local board=Instance.new("BillboardGui");board.Name="Label";board.Size=UDim2.fromOffset(220,54);board.StudsOffsetWorldSpace=Vector3.new(0,9,0)
 board.AlwaysOnTop=true;board.MaxDistance=600;board.Adornee=disc;board.Parent=disc
 local text=Instance.new("TextLabel");text.Name="Text";text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1
 text.Font=Enum.Font.LuckiestGuy;text.TextScaled=true;text.TextColor3=Color3.fromRGB(255,214,110);text.TextStrokeTransparency=.2
 text.Text="KING'S HILL\nHold 15s with your King: Pet Chest";text.Parent=board
 model:SetAttribute("RTS_HillAt",workspace:GetServerTimeNow()) -- clients play the entrance only for a fresh hill
 model.PrimaryPart=disc;model.Parent=map
 return model,text
end

-- force=true skips the dice roll (tests).
function Hill:start(map,participants,force)
 if self.Model then self.Model:Destroy();self.Model=nil end
 if not map or(not force and Random.new():NextNumber()>Hill.Chance)then return end
 local centre=spot(map,self.Options.Castles);if not centre then return end
 local model,label=self:build(map,centre);self.Model=model
 for _,p in participants do self.Options.Message(p,"A King's Hill appeared! Stand your King in the gold circle for 15 seconds to win a Pet Chest.")end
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
   model:SetAttribute("RTS_HillHolder",holder and holder.UserId or 0);model:SetAttribute("RTS_HillProgress",held/Hill.Hold)
   model:SetAttribute("RTS_HillContested",#inCircle>1) -- clients draw the circle from these three
   label.Text=#inCircle>1 and"KING'S HILL\nContested!"or holder and string.format("%s\n%d / %d",holder.DisplayName,math.min(held,Hill.Hold),Hill.Hold)
    or"KING'S HILL\nHold 15s with your King: Pet Chest"
   if holder and held>=Hill.Hold then
    local profiles=self.Options.Profiles()
    local got=profiles and profiles:addPetChest(holder)or 0
    model:SetAttribute("RTS_HillProgress",1)
    for _,p in participants do
     if p.Parent then self.Options.Remote:FireClient(p,"Won",{Centre=centre,Winner=p==holder,Name=holder.DisplayName,Chest=got>0})end
     self.Options.Message(p,p==holder and(got>0 and"You held the King's Hill: +1 Pet Chest! Open it in Pets."or"You held the King's Hill!")
      or(holder.DisplayName.." held the King's Hill."))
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
