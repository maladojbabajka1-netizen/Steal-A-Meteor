local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local remotes = Instance.new("Folder")
remotes.Name = "MeteorRemotes"
remotes.Parent = ReplicatedStorage

local function makeRemote(className, name)
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local actionRemote = makeRemote("RemoteFunction", "Action")
local notifyRemote = makeRemote("RemoteEvent", "Notify")

local playerData = {}
local pendingSteals = {}

local function notify(player, message)
	if player and player.Parent == Players then
		notifyRemote:FireClient(player, message)
	end
end

local function getData(player)
	return playerData[player]
end

local function createLeaderstats(player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = player

	local cash = Instance.new("NumberValue")
	cash.Name = "Cash"
	cash.Value = Config.StartingCash
	cash.Parent = folder
end

local function syncCash(player)
	local data = getData(player)
	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	if data and cash then
		cash.Value = data.Cash
	end
end

local function getMeteor(data, meteorId)
	for _, meteor in ipairs(data.Meteors) do
		if meteor.Id == meteorId then
			return meteor
		end
	end
	return nil
end

local function findFreeSlot(data)
	for floor = 1, data.UnlockedFloors do
		for slot = 1, Config.SlotsPerFloor do
			local occupied = false
			for _, meteor in ipairs(data.Meteors) do
				if meteor.Floor == floor and meteor.Slot == slot then
					occupied = true
					break
				end
			end
			if not occupied then
				return floor, slot
			end
		end
	end
	return nil, nil
end

local function getMeteorIncome(meteor)
	return meteor.BaseIncome * meteor.Multiplier
end

local function removeMeteor(data, meteorId)
	for index, meteor in ipairs(data.Meteors) do
		if meteor.Id == meteorId then
			table.remove(data.Meteors, index)
			return meteor
		end
	end
	return nil
end

local function handleAction(player, action, payload)
	local data = getData(player)
	if not data or type(action) ~= "string" then
		return false, "Data not ready."
	end
	payload = type(payload) == "table" and payload or {}

	if action == "GetState" then
		return true, {
			Cash = data.Cash,
			SpeedLevel = data.SpeedLevel,
			UnlockedFloors = data.UnlockedFloors,
			Meteors = data.Meteors,
			SlotsPerFloor = Config.SlotsPerFloor,
			MaxFloors = Config.MaxFloors,
		}
	elseif action == "BuySpeed" then
		local cost = math.floor(Config.SpeedUpgradeBaseCost * (Config.SpeedUpgradeCostMultiplier ^ data.SpeedLevel))
		if data.Cash < cost then return false, "Not enough cash." end
		data.Cash -= cost
		data.SpeedLevel += 1
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = Config.StartingWalkSpeed + data.SpeedLevel * Config.WalkSpeedPerUpgrade
		end
		syncCash(player)
		return true, "Speed upgraded!"
	elseif action == "UnlockFloor" then
		local nextFloor = data.UnlockedFloors + 1
		if nextFloor > Config.MaxFloors then return false, "All floors are unlocked." end
		local cost = Config.FloorCosts[nextFloor]
		if data.Cash < cost then return false, "Not enough cash for this floor." end
		data.Cash -= cost
		data.UnlockedFloors = nextFloor
		syncCash(player)
		return true, "Floor " .. nextFloor .. " unlocked!"
	elseif action == "UpgradeMeteor" then
		local meteor = getMeteor(data, payload.MeteorId)
		if not meteor then return false, "Meteor not found." end
		local cost = math.floor(Config.MeteorUpgradeBaseCost * (Config.MeteorUpgradeCostMultiplier ^ meteor.UpgradeLevel))
		if data.Cash < cost then return false, "Not enough cash." end
		data.Cash -= cost
		meteor.UpgradeLevel += 1
		meteor.Multiplier = Config.MeteorStartingMultiplier + meteor.UpgradeLevel * Config.MeteorMultiplierPerUpgrade
		syncCash(player)
		return true, string.format("Meteor upgraded to %.1fx!", meteor.Multiplier)
	elseif action == "SellMeteor" then
		local meteor = getMeteor(data, payload.MeteorId)
		if not meteor then return false, "Meteor not found." end
		local sold = removeMeteor(data, meteor.Id)
		local payout = math.floor(sold.SellValue * sold.Multiplier)
		data.Cash += payout
		syncCash(player)
		return true, "Meteor sold for $" .. payout .. "."
	elseif action == "RequestSteal" then
		if Config.StealMeteorProductId == 0 then
			return false, "Stealing is not configured yet."
		end
		local targetUserId = tonumber(payload.TargetUserId)
		local meteorId = tostring(payload.MeteorId or "")
		local target = targetUserId and Players:GetPlayerByUserId(targetUserId)
		local targetData = target and getData(target)
		if not targetData or target == player then return false, "Invalid target." end
		local meteor = getMeteor(targetData, meteorId)
		if not meteor then return false, "That meteor is no longer available." end
		pendingSteals[player.UserId] = {
			TargetUserId = target.UserId,
			MeteorId = meteor.Id,
		}
		MarketplaceService:PromptProductPurchase(player, Config.StealMeteorProductId)
		return true, "Purchase prompt opened."
	end

	return false, "Unknown action."
end

actionRemote.OnServerInvoke = function(player, action, payload)
	local ok, success, result = pcall(handleAction, player, action, payload)
	if not ok then
		warn("Meteor action failed:", success)
		return false, "Something went wrong."
	end
	return success, result
end

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local buyer = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not buyer then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if receiptInfo.ProductId ~= Config.StealMeteorProductId or Config.StealMeteorProductId == 0 then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local pending = pendingSteals[buyer.UserId]
	if not pending then
		-- Do not charge a player and silently discard a valid purchase.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local target = Players:GetPlayerByUserId(pending.TargetUserId)
	local buyerData = getData(buyer)
	local targetData = target and getData(target)
	local meteor = targetData and getMeteor(targetData, pending.MeteorId)
	local floor, slot = buyerData and findFreeSlot(buyerData)

	if not buyerData or not targetData or not meteor or not floor then
		pendingSteals[buyer.UserId] = nil
		notify(buyer, "The steal could not be completed: the target meteor or a free slot is unavailable.")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local transferred = removeMeteor(targetData, pending.MeteorId)
	transferred.Floor = floor
	transferred.Slot = slot
	table.insert(buyerData.Meteors, transferred)
	pendingSteals[buyer.UserId] = nil
	notify(buyer, "Meteor stolen successfully!")
	notify(target, "One of your meteors was stolen.")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

Players.PlayerAdded:Connect(function(player)
	playerData[player] = {
		Cash = Config.StartingCash,
		SpeedLevel = 0,
		UnlockedFloors = 1,
		Meteors = {},
	}
	createLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.WalkSpeed = Config.StartingWalkSpeed + playerData[player].SpeedLevel * Config.WalkSpeedPerUpgrade
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerData[player] = nil
	pendingSteals[player.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(Config.IncomeTickSeconds)
		for player, data in pairs(playerData) do
			local income = 0
			for _, meteor in ipairs(data.Meteors) do
				income += getMeteorIncome(meteor)
			end
			if income > 0 then
				data.Cash += income
				syncCash(player)
			end
		end
	end
end)

-- Temporary server-only helper for testing the income/sell/upgrade loop.
-- Replace this with the real mining + delivery system in the next development pass.
_G.AddTestMeteor = function(player, rarityName, baseIncome, sellValue)
	local data = getData(player)
	if not data then return false end
	local floor, slot = findFreeSlot(data)
	if not floor then return false end
	local meteor = {
		Id = game:GetService("HttpService"):GenerateGUID(false),
		Name = rarityName or "Common Meteor",
		Rarity = rarityName or "Common",
		BaseIncome = tonumber(baseIncome) or 5,
		SellValue = tonumber(sellValue) or 25,
		UpgradeLevel = 0,
		Multiplier = Config.MeteorStartingMultiplier,
		Floor = floor,
		Slot = slot,
	}
	table.insert(data.Meteors, meteor)
	return true
end
