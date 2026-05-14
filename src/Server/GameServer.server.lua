-- [ServerScriptService/GameServer]
-- Server logic for the Meow Snack Factory tycoon game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Ensure Shared folder exists or wait for it
local Shared = ReplicatedStorage:WaitForChild("Shared", 5) or ReplicatedStorage:FindFirstChild("Shared")
if not Shared then
    -- For standalone script testing outside full Rojo structure
    Shared = Instance.new("Folder")
    Shared.Name = "Shared"
    Shared.Parent = ReplicatedStorage
    warn("Created 'Shared' folder in ReplicatedStorage for fallback.")
end

local GameLogicModule = Shared:WaitForChild("GameLogic", 5)
local GameLogic = nil
if GameLogicModule and GameLogicModule:IsA("ModuleScript") then
	GameLogic = require(GameLogicModule)
else
    warn("GameLogic module not found. Server logic might fail.")
end

-- Create RemoteEvents
local EventsFolder = ReplicatedStorage:FindFirstChild("Events")
if not EventsFolder then
	EventsFolder = Instance.new("Folder")
	EventsFolder.Name = "Events"
	EventsFolder.Parent = ReplicatedStorage
end

local ClickEvent = EventsFolder:FindFirstChild("ClickEvent")
if not ClickEvent then
	ClickEvent = Instance.new("RemoteEvent")
	ClickEvent.Name = "ClickEvent"
	ClickEvent.Parent = EventsFolder
end

local BuyEvent = EventsFolder:FindFirstChild("BuyEvent")
if not BuyEvent then
	BuyEvent = Instance.new("RemoteEvent")
	BuyEvent.Name = "BuyEvent"
	BuyEvent.Parent = EventsFolder
end

-- Initialize player data
local function OnPlayerAdded(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local churu = Instance.new("IntValue")
	churu.Name = "Churu"
	churu.Value = 0
	churu.Parent = leaderstats

	-- Hidden values
	local hiddenStats = Instance.new("Folder")
	hiddenStats.Name = "HiddenStats"
	hiddenStats.Parent = player

	local clickPower = Instance.new("IntValue")
	clickPower.Name = "ClickPower"
	clickPower.Value = 1
	clickPower.Parent = hiddenStats

	local cps = Instance.new("IntValue")
	cps.Name = "CPS"
	cps.Value = 0
	cps.Parent = hiddenStats

	local itemLevels = Instance.new("Folder")
	itemLevels.Name = "ItemLevels"
	itemLevels.Parent = hiddenStats

	-- Initialize item levels to 0
	if GameLogic then
		for _, item in ipairs(GameLogic.ShopItems) do
			local levelVal = Instance.new("IntValue")
			levelVal.Name = item.Id
			levelVal.Value = 0
			levelVal.Parent = itemLevels
		end
	end
end

Players.PlayerAdded:Connect(OnPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
    OnPlayerAdded(player)
end

-- Handle manual clicking
ClickEvent.OnServerEvent:Connect(function(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	local hiddenStats = player:FindFirstChild("HiddenStats")

	if leaderstats and hiddenStats then
		local churu = leaderstats:FindFirstChild("Churu")
		local clickPower = hiddenStats:FindFirstChild("ClickPower")

		if churu and clickPower then
			churu.Value = churu.Value + clickPower.Value
		end
	end
end)

-- Handle purchasing items
BuyEvent.OnServerEvent:Connect(function(player, itemId)
	if not GameLogic then return end

	local itemConfig = GameLogic.GetItemById(itemId)
	if not itemConfig then return end

	local leaderstats = player:FindFirstChild("leaderstats")
	local hiddenStats = player:FindFirstChild("HiddenStats")

	if leaderstats and hiddenStats then
		local churu = leaderstats:FindFirstChild("Churu")
		local itemLevels = hiddenStats:FindFirstChild("ItemLevels")

		if churu and itemLevels then
			local levelVal = itemLevels:FindFirstChild(itemId)
			if levelVal then
				local currentLevel = levelVal.Value
				local cost = GameLogic.CalculateCost(itemConfig.BaseCost, currentLevel)

				if churu.Value >= cost then
					-- Deduct cost and increase level
					churu.Value = churu.Value - cost
					levelVal.Value = currentLevel + 1

					-- Apply stat increases
					if itemConfig.Type == "CPS" then
						local cps = hiddenStats:FindFirstChild("CPS")
						if cps then
							cps.Value = cps.Value + itemConfig.Value
						end
					elseif itemConfig.Type == "ClickPower" then
						local clickPower = hiddenStats:FindFirstChild("ClickPower")
						if clickPower then
							clickPower.Value = clickPower.Value + itemConfig.Value
						end
					end
				end
			end
		end
	end
end)

-- 1-second interval loop for CPS
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local leaderstats = player:FindFirstChild("leaderstats")
			local hiddenStats = player:FindFirstChild("HiddenStats")

			if leaderstats and hiddenStats then
				local churu = leaderstats:FindFirstChild("Churu")
				local cps = hiddenStats:FindFirstChild("CPS")

				if churu and cps and cps.Value > 0 then
					churu.Value = churu.Value + cps.Value
				end
			end
		end
	end
end)
