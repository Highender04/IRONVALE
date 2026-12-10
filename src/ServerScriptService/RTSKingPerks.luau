-- Server-only royal perks. Choices use private match state; combat never trusts client modifiers.
local Service = {}
Service.__index = Service
local Rules=require(game.ReplicatedStorage.RTS.RTSCovenantRules)
local Range=require(game.ReplicatedStorage.RTS.RTSRangeRules)
local Pets=require(game.ReplicatedStorage.RTS.RTSPets)

function Service.new(options)
 local self=setmetatable({Options=options,Kings={},Chapels={},BuildingRecords={},PetSit={}},Service)
 local function indexKing(unit)
  if unit.Parent~=options.Units or unit:GetAttribute("RTS_UnitType")~="King" then return end
  local id=tonumber(unit:GetAttribute("RTS_OwnerUserId"))
  if id and id~=0 then self.Kings[id]=unit;self:setPetSit(id,nil)end -- a new King (new match): the pet follows again
 end
 options.Units.ChildAdded:Connect(function(unit)task.defer(indexKing,unit)end)
 options.Units.ChildRemoved:Connect(function(unit)
  local id=tonumber(unit:GetAttribute("RTS_OwnerUserId"))
  if id and self.Kings[id]==unit then self.Kings[id]=false end
 end)
 options.Buildings.ChildAdded:Connect(function(building)task.defer(function()self:indexBuilding(building)end)end)
 options.Buildings.ChildRemoved:Connect(function(building)self:unindexBuilding(building)end)
 for _,u in options.Units:GetChildren()do indexKing(u)end
 for _,b in options.Buildings:GetChildren()do self:indexBuilding(b)end
 return self
end
function Service:indexBuilding(building)
 if building.Parent~=self.Options.Buildings or self.BuildingRecords[building]or building:GetAttribute("RTS_BuildingType")~="Chapel"then return end
 local id=tonumber(building:GetAttribute("RTS_OwnerUserId"));if not id or id==0 then return end
 local record={Id=id,Complete=false};self.BuildingRecords[building]=record
 local function update()
  local complete=building.Parent==self.Options.Buildings and building:GetAttribute("RTS_UnderConstruction")~=true
  if complete~=record.Complete then
   self.Chapels[id]=math.max(0,(self.Chapels[id]or 0)+(complete and 1 or -1));record.Complete=complete
  end
  local owner=self.Options.Owner(building)
  -- Chapel extends the aura, never changes the locked lobby choice.
 end
 record.Connection=building:GetAttributeChangedSignal("RTS_UnderConstruction"):Connect(update)
 update()
end
function Service:unindexBuilding(building)
 local record=self.BuildingRecords[building];if not record then return end
 if record.Complete then self.Chapels[record.Id]=math.max(0,(self.Chapels[record.Id]or 0)-1)end
 record.Connection:Disconnect();self.BuildingRecords[building]=nil
end
function Service:king(owner,includeGarrison)
 local id=owner and owner.UserId;if not id or id==0 then return nil end
 local king=self.Kings[id]
 if king==nil then
  for _,u in self.Options.Units:GetChildren()do
   if u:GetAttribute("RTS_UnitType")=="King"and tonumber(u:GetAttribute("RTS_OwnerUserId"))==id then king=u;break end
  end
  self.Kings[id]=king or false
 end
 if not king or not king.Parent or(not includeGarrison and king:GetAttribute("RTS_Garrisoned")==true)or(tonumber(king:GetAttribute("RTS_Health"))or 0)<=0 then return nil end
 return king
end
function Service:radius(owner)
 return self.Options.Constants.King.AuraRadius+((self.Chapels[owner.UserId]or 0)>0 and(self.Options.Constants.Buildings.Chapel.KingAuraRadiusBonus or 0)or 0)
end
function Service:choices(owner)
 local result={}
 for slot=1,self.Options.Constants.King.MaxPerks do
  local id=self.Options.Get(owner,"RTS_KingPerk_"..slot)
  if self.Options.Constants.King.Perks[id]then result[#result+1]=id end
 end
 return result
end
function Service:slots()return 1 end
function Service:status(owner)
 return {Chosen=self:choices(owner),Slots=1,Locked=true,Alive=self:king(owner,true)~=nil,Active=self:king(owner)~=nil,Radius=self:radius(owner)}
end
function Service:choose()
 return false,"Perks are chosen in the lobby and locked for the entire match. Chapels extend the aura only."
end
function Service:nearKing(subject)
 if not subject or not subject.Parent or subject:GetAttribute("RTS_Garrisoned")==true or subject:GetAttribute("RTS_UnitType")=="King"then return false,nil end
 local owner=self.Options.Owner(subject);if not owner then return false,nil end
 local king=self:king(owner);if not king then return false,nil end
 if subject:IsA("Model") then
  if Range.inAttackRange(king,subject,self:radius(owner)) then return true,king end
 end
 return false,nil
end
function Service:modifier(subject,effect,context)
 if not subject or not subject.Parent then return 1 end
 local owner=self.Options.Owner(subject);if not owner then return 1 end
 local id=self.Options.Get(owner,"RTS_KingPerk_1")
 local near=Rules.auraApplies(self.Options.Constants,id,subject)and self:nearKing(subject)or false
 return Rules.modifier(self.Options.Constants,id,subject,effect,near,context)*self:petModifier(owner,effect,subject)
end
-- The owner's equipped pet (RTS_Pet, set by the server profile and only changeable in the lobby). Bots have none.
-- The pet follows the King or stays where it was told to; its perk only reaches subjects within Pets.Radius of it.
function Service:setPetSit(id,pos)
 self.PetSit[id]=pos
 local p=game:GetService("Players"):GetPlayerByUserId(id);if p then p:SetAttribute("RTS_PetSit",pos)end -- clients draw the pet there
end
function Service:petPosition(owner)
 local sit=self.PetSit[owner.UserId];if sit then return sit end
 local king=self:king(owner,true);return king and king:GetPivot().Position
end
function Service:petModifier(owner,effect,subject)
 local mult=typeof(owner)=="Instance"and owner:IsA("Player")and Pets.modifier(owner:GetAttribute("RTS_Pet"),effect)or 1
 if mult==1 or typeof(subject)~="Instance"or not subject.Parent then return 1 end
 local pos=self:petPosition(owner);if not pos then return 1 end
 local d=(subject:GetPivot().Position-pos)*Vector3.new(1,0,1)
 return d.Magnitude<=Pets.Radius and mult or 1
end
-- "Sit": the pet stays where the King stands now. "Follow": it goes back to the King. Matches only.
function Service:petCommand(owner,command)
 if not self.Options.Playing()or(command~="Sit"and command~="Follow")then return false end
 local king=command=="Sit"and self:king(owner,true)
 if command=="Sit"and not king then return false end
 self:setPetSit(owner.UserId,king and king:GetPivot().Position or nil)
 return true
end
function Service:buffed(unit)
 local owner=self.Options.Owner(unit);if not owner then return false end
 return Rules.auraApplies(self.Options.Constants,self.Options.Get(owner,"RTS_KingPerk_1"),unit)and self:nearKing(unit)or false
end
return Service
