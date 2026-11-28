local UI=require(script.Parent.IronvaleUI)
local C=require(script.Parent.Constants)
local Transport=require(script.Parent.RTSTransportRules)
local View={Ledger={}}
function View.new(o)
 local self={O=o};View.Current=self
 local preview=Instance.new("Folder");preview.Name="RTS_LandingPreview115";preview.Parent=workspace
 local connection=o.Remote.OnClientEvent:Connect(function(kind,data)
  if kind~="LandingPreview115"or typeof(data)~="table"then return end
  preview:ClearAllChildren();self.PreviewUntil=os.clock()+4;self.PreviewFerry=data.Ferry
  for i,p in data.Positions or{}do if i>24 then break end
   local marker=Instance.new("Part");marker.Name="LandingSlot";marker.Size=Vector3.new(2.2,.12,2.2);marker.Position=Vector3.new(p[1],p[2]+.12,p[3]);marker.Anchored=true;marker.CanCollide=false;marker.CanTouch=false;marker.CanQuery=false;marker.Material=Enum.Material.Neon;marker.Color=UI.C.Green;marker.Transparency=.3;marker.Parent=preview
  end
 end)
 o.Gui.Destroying:Once(function()connection:Disconnect();preview:Destroy()end)
 o.Remote.OnClientEvent:Connect(function(kind,data)if kind=="Ledger"and typeof(data)=="table"then View.Ledger=data end end)
 local panel=UI.make("Frame",o.Gui,{Name="TransportContext",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,106),Size=UDim2.fromOffset(270,154),BackgroundColor3=UI.C.Panel,BorderSizePixel=0,Visible=false,ZIndex=80});UI.panel(panel)
 local label=UI.text(panel,"TransportStatus","",13,{Position=UDim2.fromOffset(12,10),Size=UDim2.new(1,-24,0,66),ZIndex=81,TextYAlignment=Enum.TextYAlignment.Top})
 local board=UI.action(panel,"Board","Board selected foot troops",function()
  if self.Ferry then local ids={};for _,u in o.Selected()do ids[#ids+1]=u:GetAttribute("RTS_NetworkId")end;o.Remote:FireServer("Board",self.Ferry:GetAttribute("RTS_NetworkId"),ids)end
 end);board.Position=UDim2.fromOffset(8,122);board.Size=UDim2.new(1,-16,0,44);board.ZIndex=81
 local unload=UI.action(panel,"Unload","Disembark on shore",function()if self.Ferry then o.Remote:FireServer("Unload",self.Ferry:GetAttribute("RTS_NetworkId"))end end);unload.Position=UDim2.fromOffset(8,218);unload.Size=UDim2.new(1,-16,0,44);unload.ZIndex=81
 local landing=UI.action(panel,"PreviewLanding115","Preview safe landing",function()if self.Ferry then o.Remote:FireServer("PreviewUnload115",self.Ferry:GetAttribute("RTS_NetworkId"))end end);landing.Position=UDim2.fromOffset(8,170);landing.Size=UDim2.new(1,-16,0,44);landing.ZIndex=81
 task.spawn(function()while o.Gui.Parent do
  task.wait(.2);self.Ferry=nil;local boat
  for _,u in o.Selected()do if u.Parent then local k=u:GetAttribute("RTS_UnitType");if Transport.isTransport(C,k)then self.Ferry=u;break elseif C.Units[k]and C.Units[k].NavalClass then boat=u end end end
  panel.Visible=o.Playing()and(self.Ferry~=nil or boat~=nil)and game.Players.LocalPlayer:GetAttribute("RTS_OverlayOpen")~=true
  if not self.Ferry or self.Ferry:GetAttribute("RTS_NetworkId")~=self.PreviewFerry or os.clock()>(self.PreviewUntil or 0)or not o.Playing()then preview:ClearAllChildren()end
  if panel.Visible then
   local width=math.min(270,o.Gui.AbsoluteSize.X-24);panel.Size=UDim2.fromOffset(width,self.Ferry and 270 or 122)
   label.Size=UDim2.new(1,-24,0,self.Ferry and 108 or 104)
   label.Text=self.Ferry and(Transport.displayName(C,self.Ferry:GetAttribute("RTS_UnitType"),self.Ferry).." · "..(self.Ferry:GetAttribute("RTS_Passengers")or 0).." / "..tostring(self.Ferry:GetAttribute("RTS_TransportCapacity")or Transport.capacity(C,self.Ferry)).." aboard\nBoard or unload beside any clear shore. Passengers die if sunk."..(self.Ferry:GetAttribute("RTS_UnloadStatus")and("\n"..self.Ferry:GetAttribute("RTS_UnloadStatus"))or""))or((Transport.displayName(C,boat:GetAttribute("RTS_UnitType"),boat)).."\n"..(boat:GetAttribute("RTS_UnitType")=="FishingBoat"and(boat:GetAttribute("RTS_FishingStatus")or"Sail beside a fishing shoal.")or(C.Units[boat:GetAttribute("RTS_UnitType")].NavalClass=="Ocean"and"Ocean vessel · keep full hull clearance"or"Compact river vessel")).."\n"..(boat:GetAttribute("RTS_NavigationState")or"Standard move and attack orders"))
   board.Text=self.Ferry and Transport.definition(C,self.Ferry).SiegeTransport and "Board selected siege engines"or "Board selected foot troops"
   board.Visible=self.Ferry~=nil;unload.Visible=self.Ferry~=nil;landing.Visible=self.Ferry~=nil
  end
 end end)
 return self
end
function View.bank(view)
 local C=view.O.C;local ledger=View.Ledger;local t=workspace:GetServerTimeNow();local remote=View.Current and View.Current.O.Remote
 local function send(action,amount)if remote then remote:FireServer(action,view.Building:GetAttribute("RTS_NetworkId"),amount)end end
 view:row("Loan charter","Fixed 25% total interest. Repay within 4 minutes. Default reduces housing available for new recruitment by 25% for exactly 3 minutes; existing troops and paid queues remain. Destroying the Bank does not erase debt.",nil,136)
 if ledger.Loan then
  local l=ledger.Loan
  view:row("Owed "..l.Owed.."G · "..math.max(0,math.ceil(l.Due-t)).."s remaining","Principal "..l.Principal.."G + "..(l.Owed-l.Principal).."G total interest.",nil,72)
  view:row("Repay "..l.Owed.." gold","Consumes this loan in full. No partial repayment or recurring interest.",function()send("Repay")end,80,nil,view.O.Gold()<l.Owed and"need more gold"or nil)
 elseif(ledger.PenaltyUntil or 0)>t then view:row("Default penalty · "..math.ceil(ledger.PenaltyUntil-t).."s","Recruitment housing capacity is reduced by 25%. Borrowing is closed for the rest of this match.",nil,90)
 elseif ledger.Defaulted then view:row("Charter closed","Capacity restored. No more borrowing this match after a default.")
 elseif(ledger.Repaid or 0)>=C.Loans.SuccessfulLimit then view:row("Charter completed","Two loans have been repaid this match. Your next match starts with a clean ledger.")
 else
  for _,amount in C.Loans.Amounts do view:row("Borrow "..amount.."G · repay "..(amount*1.25).."G","Four-minute deadline. One outstanding loan; at most two successful loans per match.",function()send("Borrow",amount)end,88)end
 end
end
return View
