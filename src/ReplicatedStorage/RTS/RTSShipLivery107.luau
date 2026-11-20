local TC=require(script.Parent.RTSTeamColors) -- six-team colours (Swiftplay free-for-all)
-- Per-vessel material/texture liveries preserve the existing artist meshes and UV maps.
local L={}
L.Profiles={
 FishingBoat={Name='Weathered reed',Hull=Color3.fromRGB(172,150,112),Sail=Color3.fromRGB(166,188,155),Trim=Color3.fromRGB(129,149,113),Bars=1},
 Ferry={Name='Passenger oak',Hull=Color3.fromRGB(145,116,83),Sail=Color3.fromRGB(211,192,155),Trim=Color3.fromRGB(211,186,126),Bars=2},
 RiverScout={Name='Coastal teal',Hull=Color3.fromRGB(119,153,151),Sail=Color3.fromRGB(136,191,183),Trim=Color3.fromRGB(65,113,118),Bars=1},
 ArrowGalley={Name='Patrol ochre',Hull=Color3.fromRGB(180,151,102),Sail=Color3.fromRGB(224,198,134),Trim=Color3.fromRGB(141,102,53),Bars=2},
 FireBarge={Name='Gunboat rust',Hull=Color3.fromRGB(129,106,93),Sail=Color3.fromRGB(190,120,91),Trim=Color3.fromRGB(110,56,43),Bars=3},
 PatrolShip={Name='Ocean ivory',Hull=Color3.fromRGB(155,164,159),Sail=Color3.fromRGB(225,222,196),Trim=Color3.fromRGB(66,105,139),Bars=1},
 Destroyer={Name='Hunter slate',Hull=Color3.fromRGB(105,120,138),Sail=Color3.fromRGB(154,177,194),Trim=Color3.fromRGB(57,75,97),Bars=2},
 Cruiser={Name='Fleet burgundy',Hull=Color3.fromRGB(157,128,122),Sail=Color3.fromRGB(193,151,141),Trim=Color3.fromRGB(122,64,69),Bars=3},
 Battleship={Name='Iron and brass',Hull=Color3.fromRGB(113,116,122),Sail=Color3.fromRGB(186,176,139),Trim=Color3.fromRGB(111,96,55),Bars=4},
 AdmiralShip={Name='Admiralty gold',Hull=Color3.fromRGB(166,146,98),Sail=Color3.fromRGB(224,199,116),Trim=Color3.fromRGB(85,103,133),Bars=2,Admiral=true},
}
function L.apply(actor,kind,team)
 local profile=L.Profiles[kind];if not profile then return end
 local sails={}
 for _,j in actor:GetDescendants()do if j:IsA('Motor6D')and j.Part1 and j.Name:find('Artist98_Sail_',1,true)then sails[j.Part1]=true end end
 for _,p in actor:GetDescendants()do if p:IsA('BasePart')and p.Transparency<.98 then
  local color=sails[p]and profile.Sail or profile.Hull
  local skin=p:FindFirstChildWhichIsA('SurfaceAppearance')
  if skin then skin.Color=color;p.Color=Color3.new(1,1,1)else p.Color=p.Color:Lerp(color,.42)end
 end end
 local function patch(sail,name,size,cf,color)
  local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=sail.CFrame*cf;p.Color=color;p.Material=Enum.Material.Fabric
  p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Parent=actor
  local j=Instance.new('Motor6D');j.Name='Artist107_Livery';j.Part0=sail;j.Part1=p;j.C0=cf;j.Parent=sail
 end
 for sail in sails do
  local normalX=sail.Size.X<sail.Size.Z;local width=normalX and sail.Size.Z or sail.Size.X
  local depth=normalX and sail.Size.X or sail.Size.Z;local height=sail.Size.Y
  for _,face in {-1,1}do
   for i=1,profile.Bars do
    local y=(i-(profile.Bars+1)/2)*height*.13
    local cf=normalX and CFrame.new(face*(depth/2+.015),y,0)or CFrame.new(0,y,face*(depth/2+.015))
    patch(sail,'LiveryStripe107',normalX and Vector3.new(.018,height*.055,width*.48)or Vector3.new(width*.48,height*.055,.018),cf,profile.Trim)
   end
   -- A small team canton keeps player allegiance readable independently of vessel type.
   local teamColor=TC.pick(team,Color3.fromRGB(63,108,172),Color3.fromRGB(169,65,55))
   local cf=normalX and CFrame.new(face*(depth/2+.03),height*.23,-width*.14)or CFrame.new(-width*.14,height*.23,face*(depth/2+.03))
   patch(sail,'TeamCanton107',normalX and Vector3.new(.018,height*.12,width*.16)or Vector3.new(width*.16,height*.12,.018),cf,teamColor)
   if profile.Admiral then
    for i=-1,1 do
     local cf=normalX and CFrame.new(face*(depth/2+.04),height*.06+i*height*.11,0)or CFrame.new(0,height*.06+i*height*.11,face*(depth/2+.04))
     patch(sail,'AdmiralBraid107',normalX and Vector3.new(.02,height*.035,width*.65)or Vector3.new(width*.65,height*.035,.02),cf,Color3.fromRGB(239,211,131))
    end
   end
  end
 end
 actor:SetAttribute('RTS_ShipLivery107',profile.Name)
end
return L
