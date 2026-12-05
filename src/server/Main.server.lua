-- CATCH A METEOR: server-authoritative playable prototype
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local MarketplaceService=game:GetService("MarketplaceService")
local DataStoreService=game:GetService("DataStoreService")
local PathfindingService=game:GetService("PathfindingService")
local HttpService=game:GetService("HttpService")
local RunService=game:GetService("RunService")
local Config=require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Store=DataStoreService:GetDataStore("CatchAMeteor_v1")
local remotes=RS:FindFirstChild("MeteorRemotes") or Instance.new("Folder"); remotes.Name="MeteorRemotes"; remotes.Parent=RS
local function remote(class,name) local v=remotes:FindFirstChild(name) or Instance.new(class); v.Name=name; v.Parent=remotes; return v end
local Action=remote("RemoteFunction","Action"); local Notify=remote("RemoteEvent","Notify"); local State=remote("RemoteEvent","State")
local world=workspace:FindFirstChild("MeteorWorld") or Instance.new("Folder"); world.Name="MeteorWorld"; world.Parent=workspace
local bases=world:FindFirstChild("Bases") or Instance.new("Folder"); bases.Name="Bases"; bases.Parent=world
local rocks=world:FindFirstChild("WorldMeteors") or Instance.new("Folder"); rocks.Name="WorldMeteors"; rocks.Parent=world
local monsters=world:FindFirstChild("Monsters") or Instance.new("Folder"); monsters.Name="Monsters"; monsters.Parent=world
local dataByPlayer,baseByPlayer,pendingSteals={}, {}, {}
local BIOMES={
 {Name="Green Valley",Color=Color3.fromRGB(82,170,82),Material=Enum.Material.Grass,Rarity="Common",Income=5,Sell=25,X=0,Monster="Valley Beast"},
 {Name="Scorched Desert",Color=Color3.fromRGB(208,132,58),Material=Enum.Material.Sand,Rarity="Rare",Income=35,Sell=180,X=650,Monster="Ash Stalker"},
 {Name="Frozen Peaks",Color=Color3.fromRGB(130,205,235),Material=Enum.Material.Ice,Rarity="Epic",Income=250,Sell=1400,X=1300,Monster="Frost Howler"},
 {Name="Cosmic Wasteland",Color=Color3.fromRGB(116,75,170),Material=Enum.Material.Slate,Rarity="Legendary",Income=1800,Sell=12000,X=1950,Monster="Void Hunter"}
}
local function part(parent,name,size,cf,color,material)
 local p=Instance.new("Part"); p.Name=name; p.Size=size; p.CFrame=cf; p.Anchored=true; p.Color=color or Color3.new(1,1,1); p.Material=material or Enum.Material.SmoothPlastic
 p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth; p.Parent=parent; return p
end
local function tag(obj,text)
 local g=Instance.new("BillboardGui"); g.Size=UDim2.fromOffset(220,48); g.StudsOffset=Vector3.new(0,4,0); g.AlwaysOnTop=true; g.Parent=obj
 local t=Instance.new("TextLabel"); t.Size=UDim2.fromScale(1,1); t.BackgroundTransparency=1; t.Text=text; t.TextScaled=true; t.Font=Enum.Font.GothamBold; t.TextColor3=Color3.new(1,1,1); t.TextStrokeTransparency=.2; t.Parent=g
end
local function prompt(obj,action,subject,hold)
 local p=Instance.new("ProximityPrompt"); p.ActionText=action; p.ObjectText=subject; p.HoldDuration=hold or .4; p.MaxActivationDistance=12; p.RequiresLineOfSight=false; p.Parent=obj; return p
end
local function tell(p,msg) if p and p.Parent==Players then Notify:FireClient(p,msg) end end
local function findMeteor(d,id) for i,m in ipairs(d.Meteors) do if m.Id==id then return m,i end end end
local function freeSlot(d)
 for f=1,d.Floors do for s=1,Config.SlotsPerFloor do
  local used=false; for _,m in ipairs(d.Meteors) do if m.Floor==f and m.Slot==s then used=true; break end end
  if not used then return f,s end
 end end
end
local function income(m) return math.floor(m.BaseIncome*m.Multiplier) end
local function sync(p)
 local d=dataByPlayer[p]; if not d then return end
 local stats=p:FindFirstChild("leaderstats"); local cash=stats and stats:FindFirstChild("Cash"); if cash then cash.Value=d.Cash end
 State:FireClient(p,{Cash=d.Cash,SpeedLevel=d.SpeedLevel,Floors=d.Floors,Carrying=d.Carrying~=nil})
end
local function refreshBase(owner)
 local model=baseByPlayer[owner]; local d=dataByPlayer[owner]; if not model or not d then return end
 for _,obj in ipairs(model:GetChildren()) do if obj:GetAttribute("Generated") then obj:Destroy() end end
 for floor=1,d.Floors do
  local deck=part(model,"FloorDeck_"..floor,Vector3.new(62,1,62),CFrame.new(model:GetAttribute("OriginX"),2+(floor-1)*17,model:GetAttribute("OriginZ")),Color3.fromRGB(55,65,82),Enum.Material.Metal)
  deck:SetAttribute("Generated",true)
  for slot=1,Config.SlotsPerFloor do
   local x=(slot-1)%4*13-19; local z=math.floor((slot-1)/4)*15-7; local y=4+(floor-1)*17
   local pad=part(model,"Slot_"..floor.."_"..slot,Vector3.new(9,1,9),CFrame.new(model:GetAttribute("OriginX")+x,y,model:GetAttribute("OriginZ")+z),Color3.fromRGB(45,55,72),Enum.Material.Metal); pad:SetAttribute("Generated",true)
   local m; for _,candidate in ipairs(d.Meteors) do if candidate.Floor==floor and candidate.Slot==slot then m=candidate; break end end
   if m then
    local c=m.Color or {.25,.8,1}
    local orb=part(model,m.Name,Vector3.new(4,4,4),pad.CFrame+Vector3.new(0,3,0),Color3.new(c[1],c[2],c[3]),Enum.Material.Neon)
    orb.Shape=Enum.PartType.Ball; orb:SetAttribute("Generated",true); tag(orb,m.Name.."  "..string.format("%.1fx",m.Multiplier))
    if owner==nil then continue end
    local up=prompt(orb,"Upgrade","Meteor")
    up.Triggered:Connect(function(p)
     if p~=owner then return end
     local cost=math.floor(Config.MeteorUpgradeBaseCost*Config.MeteorUpgradeCostMultiplier^m.Level)
     if d.Cash<cost then tell(owner,"Not enough cash."); return end
     d.Cash-=cost; m.Level+=1; m.Multiplier=1+m.Level*.1; sync(owner); refreshBase(owner); tell(owner,"Upgraded to "..string.format("%.1fx",m.Multiplier))
    end)
    local sell=prompt(orb,"Sell","Meteor")
    sell.Triggered:Connect(function(p)
     if p~=owner then return end
     local _,idx=findMeteor(d,m.Id); if not idx then return end
     local payout=math.floor(m.SellValue*m.Multiplier); table.remove(d.Meteors,idx); d.Cash+=payout
     sync(owner); refreshBase(owner); tell(owner,"Sold for $"..payout)
    end)
    local steal=prompt(orb,"Steal (39 Robux)",""..owner.DisplayName.."'s "..m.Name,1)
    steal.Triggered:Connect(function(p)
     if p==owner then return end
     local vd=dataByPlayer[p]; local f=vd and freeSlot(vd)
     if not f then tell(p,"Unlock a floor or free a slot first."); return end
     if Config.StealMeteorProductId==0 then tell(p,"Stealing is disabled until the Developer Product ID is configured."); return end
     pendingSteals[p.UserId]={TargetUserId=owner.UserId,MeteorId=m.Id}
     MarketplaceService:PromptProductPurchase(p,Config.StealMeteorProductId)
    end)
   else tag(pad,"Empty slot") end
  end
 end
 local nextFloor=d.Floors+1
 if nextFloor<=Config.MaxFloors then
  local unlock=part(model,"FloorUnlock",Vector3.new(12,2,12),CFrame.new(model:GetAttribute("OriginX"),4+d.Floors*17,model:GetAttribute("OriginZ")),Color3.fromRGB(255,195,55),Enum.Material.Neon)
  unlock:SetAttribute("Generated",true); tag(unlock,"Unlock floor "..nextFloor)
  prompt(unlock,"Unlock ($"..Config.FloorCosts[nextFloor]..")","Floor "..nextFloor).Triggered:Connect(function(p)
   if p~=owner or d.Floors~=nextFloor-1 then return end
   local cost=Config.FloorCosts[nextFloor]; if d.Cash<cost then tell(owner,"You need $"..cost); return end
   d.Cash-=cost; d.Floors=nextFloor; sync(owner); refreshBase(owner); tell(owner,"Floor "..nextFloor.." unlocked!")
  end)
 end
end
local function makeBase(p,index)
 local x=-250+index*85; local z=260; local model=Instance.new("Model"); model.Name=p.Name.."_Base"; model:SetAttribute("OriginX",x); model:SetAttribute("OriginZ",z); model.Parent=bases
 part(model,"Foundation",Vector3.new(66,2,66),CFrame.new(x,0,z),Color3.fromRGB(35,42,58),Enum.Material.Concrete)
 local sign=part(model,"OwnerSign",Vector3.new(16,7,1),CFrame.new(x,8,z-31),Color3.fromRGB(30,35,50),Enum.Material.SmoothPlastic); tag(sign,p.DisplayName.."'s Base")
 local spawn=part(model,"BaseSpawn",Vector3.new(8,1,8),CFrame.new(x,2,z+25),Color3.fromRGB(70,200,130),Enum.Material.Neon); spawn.Transparency=.35
 baseByPlayer[p]=model; p:SetAttribute("BaseX",x)
 part(world,"BaseWalkway_"..p.UserId,Vector3.new(12,1,270),CFrame.new(x,-.5,165),Color3.fromRGB(70,80,95),Enum.Material.Concrete)
 if math.abs(x)>6 then part(world,"BaseConnector_"..p.UserId,Vector3.new(math.abs(x),1,12),CFrame.new(x/2,-.5,30),Color3.fromRGB(70,80,95),Enum.Material.Concrete) end
 refreshBase(p)
end
local function buildWorld()
 if world:GetAttribute("Built") then return end; world:SetAttribute("Built",true)
 part(world,"StartingRunway",Vector3.new(180,2,70),CFrame.new(0,-2,0),Color3.fromRGB(65,75,85),Enum.Material.Concrete)
 local gate=part(world,"ReturnLine",Vector3.new(8,14,80),CFrame.new(100,5,0),Color3.fromRGB(255,220,70),Enum.Material.Neon); gate.Transparency=.4; tag(gate,"SAFE ZONE - RETURN METEORS")
 for _,b in ipairs(BIOMES) do
  local ground=part(world,b.Name.."_Ground",Vector3.new(560,2,150),CFrame.new(b.X+380,-2,0),b.Color,b.Material); tag(ground,b.Name)
  for n=1,6 do local r=part(world,b.Name.."_Rock",Vector3.new(math.random(12,28),math.random(12,32),math.random(12,28)),CFrame.new(b.X+math.random(100,620),math.random(5,14),math.random(-55,55)),b.Color:Lerp(Color3.new(0,0,0),.25),Enum.Material.Rock); r.Shape=Enum.PartType.Ball end
 end
end
local function spawnMonster(b,position,target)
 local model=Instance.new("Model"); model.Name=b.Monster; model.Parent=monsters
 local root=part(model,"HumanoidRootPart",Vector3.new(4,6,4),CFrame.new(position+Vector3.new(0,3,0)),Color3.fromRGB(65,25,35),Enum.Material.Slate)
 local head=part(model,"Head",Vector3.new(4,3,4),root.CFrame*CFrame.new(0,4,0),Color3.fromRGB(150,45,55),Enum.Material.Neon)
 local weld=Instance.new("WeldConstraint"); weld.Part0=root; weld.Part1=head; weld.Parent=root
 model.PrimaryPart=root
 task.spawn(function()
  local last=os.clock()
  while model.Parent and target.Parent==Players do
   local d=dataByPlayer[target]; local char=target.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart")
   if not d or not d.Carrying or not hrp then break end
   local offset=hrp.Position-root.Position; local flat=Vector3.new(offset.X,0,offset.Z)
   if flat.Magnitude<7 then
    d.Carrying=nil; tell(target,"The monster caught you! Your carried meteor was lost."); State:FireClient(target,{Carrying=false}); break
   end
   local now=os.clock(); local step=math.min(flat.Magnitude,16*(now-last)); last=now
   if flat.Magnitude>0 then
    local nextPos=root.Position+flat.Unit*step
    model:PivotTo(CFrame.lookAt(nextPos,Vector3.new(hrp.Position.X,nextPos.Y,hrp.Position.Z)))
   end
   task.wait(.08)
  end
  if model.Parent then model:Destroy() end
 end)
end
local spawnMeteor
local function collectMeteor(p,orb,b,pos)
 local d=dataByPlayer[p]; local char=p.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart")
 if not d or d.Carrying or not orb.Parent or orb:GetAttribute("Mined") or not hrp or (hrp.Position-orb.Position).Magnitude>14 then return end
 orb:SetAttribute("Mined",true)
 d.Carrying={Name=b.Rarity.." Meteor",Rarity=b.Rarity,BaseIncome=b.Income,SellValue=b.Sell,Multiplier=1,Level=0,Color={.25,.8,1}}
 orb:Destroy(); tell(p,"Meteor collected! Escape the monster and return to the yellow line."); State:FireClient(p,{Carrying=true}); spawnMonster(b,pos,p)
 task.delay(35,function() if rocks.Parent then spawnMeteor(b,pos) end end)
end
spawnMeteor=function(b,pos)
 local orb=part(rocks,b.Rarity.."Meteor",Vector3.new(5,5,5),CFrame.new(pos),Color3.fromRGB(90,220,255),Enum.Material.Neon)
 orb.Shape=Enum.PartType.Ball; orb:SetAttribute("BiomeIndex",table.find(BIOMES,b)); tag(orb,b.Rarity.." Meteor")
 prompt(orb,"Mine",b.Rarity.." Meteor",1.5).Triggered:Connect(function(p) collectMeteor(p,orb,b,pos) end)
end
local function givePickaxe(p)
 local backpack=p:WaitForChild("Backpack")
 for _,container in ipairs({backpack,p.Character}) do if container then local old=container:FindFirstChild("Meteor Pickaxe"); if old then old:Destroy() end end end
 local tool=Instance.new("Tool"); tool.Name="Meteor Pickaxe"; tool.RequiresHandle=true; tool.CanBeDropped=false
 local handle=Instance.new("Part"); handle.Name="Handle"; handle.Size=Vector3.new(1,4,1); handle.Color=Color3.fromRGB(95,105,125); handle.Material=Enum.Material.Metal; handle.Parent=tool
 tool.Activated:Connect(function()
  local char=p.Character; local hrp=char and char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
  local nearest,dist
  for _,orb in ipairs(rocks:GetChildren()) do
   if orb:IsA("BasePart") and not orb:GetAttribute("Mined") then
    local distance=(hrp.Position-orb.Position).Magnitude
    if distance<=12 and (not dist or distance<dist) then nearest=orb; dist=distance end
   end
  end
  if nearest then local index=nearest:GetAttribute("BiomeIndex"); local biome=index and BIOMES[index]; if biome then collectMeteor(p,nearest,biome,nearest.Position) end end
 end)
 tool.Parent=backpack
end
local function setupPlayer(p)
 local saved; local ok,result=pcall(function() return Store:GetAsync("u_"..p.UserId) end); if ok and type(result)=="table" then saved=result end
 dataByPlayer[p]={Cash=saved and tonumber(saved.Cash) or 0,SpeedLevel=saved and tonumber(saved.SpeedLevel) or 0,Floors=saved and math.clamp(tonumber(saved.Floors) or 1,1,4) or 1,Meteors=saved and type(saved.Meteors)=="table" and saved.Meteors or {},Carrying=nil}
 local stats=Instance.new("Folder"); stats.Name="leaderstats"; stats.Parent=p
 local cash=Instance.new("NumberValue"); cash.Name="Cash"; cash.Parent=stats
 makeBase(p,#Players:GetPlayers())
 givePickaxe(p)
 p.CharacterAdded:Connect(function(char)
  givePickaxe(p)
  local hum=char:WaitForChild("Humanoid"); hum.WalkSpeed=Config.StartingWalkSpeed+dataByPlayer[p].SpeedLevel*Config.WalkSpeedPerUpgrade
  local hrp=char:WaitForChild("HumanoidRootPart"); local b=baseByPlayer[p]; if b then hrp.CFrame=CFrame.new(b:GetAttribute("OriginX"),5,b:GetAttribute("OriginZ")+25) end
  if dataByPlayer[p].Carrying then dataByPlayer[p].Carrying=nil; tell(p,"Your carried meteor was lost when you respawned.") end
 end)
 sync(p); refreshBase(p)
end
local function save(p)
 local d=dataByPlayer[p]; if not d then return end
 local payload={Cash=d.Cash,SpeedLevel=d.SpeedLevel,Floors=d.Floors,Meteors=d.Meteors}
 local ok,err=pcall(function() Store:SetAsync("u_"..p.UserId,payload) end); if not ok then warn("Save failed",p.UserId,err) end
end
Action.OnServerInvoke=function(p,action,payload)
 local d=dataByPlayer[p]; if not d then return false,"Data is loading." end
 payload=type(payload)=="table" and payload or {}
 if action=="GetState" then return true,{Cash=d.Cash,SpeedLevel=d.SpeedLevel,Floors=d.Floors,Carrying=d.Carrying~=nil} end
 if action=="BuySpeed" then
  local cost=math.floor(Config.SpeedUpgradeBaseCost*Config.SpeedUpgradeCostMultiplier^d.SpeedLevel)
  if d.Cash<cost then return false,"Not enough cash." end
  d.Cash-=cost; d.SpeedLevel+=1; local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
  if h then h.WalkSpeed=Config.StartingWalkSpeed+d.SpeedLevel*Config.WalkSpeedPerUpgrade end
  sync(p); return true,"Speed upgraded!"
 end
 if action=="RequestSteal" then
  if Config.StealMeteorProductId==0 then return false,"Configure the 39 Robux Developer Product ID first." end
  local target=Players:GetPlayerByUserId(tonumber(payload.TargetUserId) or -1)
  local meteor=target and dataByPlayer[target] and findMeteor(dataByPlayer[target],tostring(payload.MeteorId or ""))
  if not target or target==p or not meteor then return false,"Meteor unavailable." end
  if not freeSlot(d) then return false,"Your base has no free slot." end
  pendingSteals[p.UserId]={TargetUserId=target.UserId,MeteorId=meteor.Id}
  MarketplaceService:PromptProductPurchase(p,Config.StealMeteorProductId); return true,"Purchase prompt opened."
 end
 return false,"Unknown action."
end
MarketplaceService.ProcessReceipt=function(receipt)
 local buyer=Players:GetPlayerByUserId(receipt.PlayerId); if not buyer then return Enum.ProductPurchaseDecision.NotProcessedYet end
 if receipt.ProductId~=Config.StealMeteorProductId or Config.StealMeteorProductId==0 then return Enum.ProductPurchaseDecision.PurchaseGranted end
 local pending=pendingSteals[buyer.UserId]; if not pending then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local target=Players:GetPlayerByUserId(pending.TargetUserId); local bd=dataByPlayer[buyer]; local td=target and dataByPlayer[target]
 local m=td and findMeteor(td,pending.MeteorId); local f,s=bd and freeSlot(bd)
 if not m or not f then return Enum.ProductPurchaseDecision.NotProcessedYet end
 local _,idx=findMeteor(td,pending.MeteorId); local moved=table.remove(td.Meteors,idx); moved.Floor=f; moved.Slot=s; table.insert(bd.Meteors,moved)
 pendingSteals[buyer.UserId]=nil; sync(buyer); sync(target); refreshBase(buyer); refreshBase(target)
 tell(buyer,"Meteor stolen!"); tell(target,"One of your meteors was stolen."); return Enum.ProductPurchaseDecision.PurchaseGranted
end
buildWorld()
for _,b in ipairs(BIOMES) do for n=1,5 do spawnMeteor(b,Vector3.new(b.X+math.random(150,570),3,math.random(-45,45))) end end
Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(p) save(p); dataByPlayer[p]=nil; baseByPlayer[p]=nil; pendingSteals[p.UserId]=nil end)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(setupPlayer,p) end
RunService.Heartbeat:Connect(function()
 for p,d in pairs(dataByPlayer) do
  if d.Carrying and p.Character then
   local hrp=p.Character:FindFirstChild("HumanoidRootPart")
   if hrp and hrp.Position.X<110 then
    local f,s=freeSlot(d)
    if f then
     local m=d.Carrying; d.Carrying=nil; m.Id=HttpService:GenerateGUID(false); m.Floor=f; m.Slot=s; table.insert(d.Meteors,m)
     tell(p,"Delivered! "..m.Name.." earns $"..income(m).."/second."); sync(p); refreshBase(p)
    else tell(p,"Base full! Unlock a floor or sell a meteor.") end
   end
  end
 end
end)
task.spawn(function() while true do task.wait(Config.IncomeTickSeconds); for p,d in pairs(dataByPlayer) do local total=0; for _,m in ipairs(d.Meteors) do total+=income(m) end; d.Cash+=total; sync(p) end end end)
task.spawn(function() while true do task.wait(60); for p in pairs(dataByPlayer) do save(p) end end end)
game:BindToClose(function() for p in pairs(dataByPlayer) do save(p) end end)
