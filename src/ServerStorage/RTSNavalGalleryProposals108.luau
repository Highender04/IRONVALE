-- Editor-only extension of the existing model gallery. Copies are never installed as gameplay assets.
local P={}
local V,C=Vector3.new,CFrame.new
local function part(parent,name,size,cf,color)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Parent=parent;return p
end
local function label(parent,text,at,width,large)
 local p=part(parent,'Label',V(large and 6 or 3.5,.08,width),C(at)*CFrame.Angles(0,math.pi/2,0),Color3.fromRGB(29,37,39))
 local gui=Instance.new('SurfaceGui');gui.Face=Enum.NormalId.Top;gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;gui.PixelsPerStud=24;gui.LightInfluence=0;gui.Parent=p
 local t=Instance.new('TextLabel');t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.Text=text;t.TextColor3=large and Color3.fromRGB(225,195,127)or Color3.fromRGB(232,236,230);t.Font=Enum.Font.BuilderSansBold;t.TextSize=large and 48 or 27;t.TextWrapped=true;t.Parent=gui
end
local function bounds(m)
 local lo,hi=V(math.huge,math.huge,math.huge),V(-math.huge,-math.huge,-math.huge)
 for _,p in m:GetDescendants()do if p:IsA('BasePart')and p.Transparency<.98 then
  for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=p.CFrame*V(x*p.Size.X/2,y*p.Size.Y/2,z*p.Size.Z/2);lo=V(math.min(lo.X,q.X),math.min(lo.Y,q.Y),math.min(lo.Z,q.Z));hi=V(math.max(hi.X,q.X),math.max(hi.Y,q.Y),math.max(hi.Z,q.Z))end end end
 end end
 return (lo+hi)/2,hi-lo,lo,hi
end
function P.append(state,only)
 local store=game.ServerStorage:FindFirstChild('RTSNavalModelProposals108')
 if not store or not state.Open then return 0 end
 local root=workspace.CurrentCamera:FindFirstChild('IRONVALE_ModelGallery94');if not root or root:FindFirstChild('NavalProposals108')then return 0 end
 if only and only~='Units'and only~='All'and not only:find('Proposal108:',1,true)then return 0 end
 local minX,maxZ,y=0,-24000,300
 local first=true
 for _,e in state.Entries or{}do if e.Tile and e.Kind=='Unit'and e.Model then local _,_,lo,hi=bounds(e.Tile)
  if first then minX,maxZ,y=lo.X,hi.Z,e.Tile.DisplayTile.Position.Y;first=false else minX=math.min(minX,lo.X);maxZ=math.max(maxZ,hi.Z)end
 end end
 local folder=Instance.new('Folder');folder.Name='NavalProposals108';folder.Archivable=false;folder.Parent=root
 local start=maxZ+24
 label(folder,'NAVAL DESIGN PROPOSALS · AWAITING APPROVAL',V(minX+90,y+.18,start),180,true)
 local x,z,rowDepth,col,count=0,start+18,0,0,0
 local models=store:GetChildren();table.sort(models,function(a,b)return(a:GetAttribute('RTS_ProposalOrder108')or 99)<(b:GetAttribute('RTS_ProposalOrder108')or 99)end)
 for _,source in models do if source:IsA('Model')then
  local id=source:GetAttribute('RTS_ProposalFor108')or source.Name;local key='Proposal108:'..id
  if not only or only=='Units'or only=='All'or only==key then
   local m=source:Clone();m.Archivable=false
   for _,p in m:GetDescendants()do if p:IsA('BasePart')then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=p.Transparency<.98 end end
   local center,size,lo=bounds(m);local w,d=math.max(24,size.X+10),math.max(23,size.Z+12)
   if col>=6 then z=z+rowDepth+7;x=0;col=0;rowDepth=0 end
   local tileCenter=V(minX+x+w/2,y,z+d/2)
   m:PivotTo(C(tileCenter.X-center.X,y+.18-lo.Y,tileCenter.Z-center.Z)*m:GetPivot())
   local tile=Instance.new('Model');tile.Name='Proposal · '..id;tile.Archivable=false;tile.Parent=folder
   part(tile,'DisplayTile',V(w,.18,d),C(tileCenter),col%2==0 and Color3.fromRGB(77,87,84)or Color3.fromRGB(90,99,94))
   m.Name=source:GetAttribute('RTS_ProposalName108')or id;m.Parent=tile
   label(tile,m.Name..' · PROPOSAL',tileCenter+V(0,.17,d/2-2.3),w-1,false)
   local e={Key=key,Kind='Unit',Id='Proposal_'..id,Name=m.Name..' · proposal',Section='Units · naval proposals',Group='Naval proposals',Level=1,Model=m,Tile=tile,Size=size,Proposal108=true}
   table.insert(state.Entries,e);count+=1;x+=w+4;col+=1;rowDepth=math.max(rowDepth,d)
  end
 end end
 return count
end
function P.attach(G)
 if G.NavalProposals108Attached then return G end;G.NavalProposals108Attached=true
 local build,state,animate,focus,setAnimation=G.Build,G.State,G.AnimatePreview,G.Focus,G.SetAnimation
 local selected,pause
 G.Build=function(onProgress,onDone,team,only)
  selected=nil;pause=false
  return build(onProgress,function(count,total,failures)
   local n=P.append(state(),only)
   if onDone then onDone(count+n,total+n,failures)end
  end,team,only)
 end
 G.State=function()
  local s=state();local n=0;for _,e in s.Entries or{}do if e.Proposal108 and e.Model then n+=1 end end
  if s.Count then s.Count+=n end;s.NavalProposalCount108=n;return s
 end
 G.Focus=function(key)selected=type(key)=='string'and key:find('Proposal108:',1,true)~=nil;return focus(key)end
 G.SetAnimation=function(action)pause=action=='Pause';return setAnimation(action)end
 local fishCache=setmetatable({},{__mode='k'})
 G.AnimatePreview=function(dt)
  if not selected then animate(dt)end
  local s=state();if not s.Open or s.Building or pause then return end
  for _,e in s.Entries or{}do if e.Proposal108 and e.Model and e.Model:GetAttribute('RTS_ProposalFishing108')then
   local m=e.Model;local record=fishCache[m]
   if not record then local group=m:FindFirstChild('FishingShoal107');if group then record={Fish=group:GetChildren()};table.sort(record.Fish,function(a,b)return a.Name<b.Name end);fishCache[m]=record end end
   if record then require(game.ReplicatedStorage.RTS.RTSFishingView107).pose(record,m.PrimaryPart.CFrame*C(0,.2,0),V(8,.1,8),workspace:GetServerTimeNow(),0)end
  end end
 end
 return G
end
return P
