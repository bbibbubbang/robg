-- [StarterPlayer/StarterPlayerScripts/MainUI] or [StarterGui/MainUI]
-- Client UI logic and dynamic generation for the Meow Snack Factory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Ensure Shared folder exists or wait for it
local Shared = ReplicatedStorage:WaitForChild("Shared", 5)
local GameLogicModule = Shared and Shared:WaitForChild("GameLogic", 5)
local GameLogic = nil
if GameLogicModule and GameLogicModule:IsA("ModuleScript") then
	GameLogic = require(GameLogicModule)
else
    warn("GameLogic module not found on client.")
end

local EventsFolder = ReplicatedStorage:WaitForChild("Events", 5)
local ClickEvent = EventsFolder and EventsFolder:WaitForChild("ClickEvent", 5)
local BuyEvent = EventsFolder and EventsFolder:WaitForChild("BuyEvent", 5)

-- ==========================================
-- UI GENERATION
-- ==========================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MeowSnackFactoryUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = playerGui

-- TOP HALF (Play Area) 50%
local TopFrame = Instance.new("Frame")
TopFrame.Name = "TopFrame"
TopFrame.Size = UDim2.new(1, 0, 0.5, 0)
TopFrame.Position = UDim2.new(0, 0, 0, 0)
TopFrame.BackgroundColor3 = Color3.fromRGB(255, 230, 230)
TopFrame.Parent = ScreenGui

local StatsLabel = Instance.new("TextLabel")
StatsLabel.Name = "StatsLabel"
StatsLabel.Size = UDim2.new(1, 0, 0.2, 0)
StatsLabel.Position = UDim2.new(0, 0, 0, 0)
StatsLabel.BackgroundTransparency = 1
StatsLabel.TextScaled = true
StatsLabel.Font = Enum.Font.FredokaOne
StatsLabel.TextColor3 = Color3.fromRGB(100, 50, 50)
StatsLabel.Text = "Churu: 0 | CPS: 0"
StatsLabel.Parent = TopFrame

local CatButton = Instance.new("TextButton")
CatButton.Name = "CatButton"
CatButton.Size = UDim2.new(0.6, 0, 0.6, 0)
CatButton.Position = UDim2.new(0.2, 0, 0.3, 0)
CatButton.BackgroundTransparency = 1
CatButton.TextScaled = true
CatButton.Text = "🐱"
CatButton.Parent = TopFrame
-- Constrain button to maintain aspect ratio
local UIAspectRatioConstraint = Instance.new("UIAspectRatioConstraint")
UIAspectRatioConstraint.Parent = CatButton

-- BOTTOM HALF (Shop Area) 50%
local BottomFrame = Instance.new("Frame")
BottomFrame.Name = "BottomFrame"
BottomFrame.Size = UDim2.new(1, 0, 0.5, 0)
BottomFrame.Position = UDim2.new(0, 0, 0.5, 0)
BottomFrame.BackgroundColor3 = Color3.fromRGB(240, 240, 240)
BottomFrame.Parent = ScreenGui

local ShopTitle = Instance.new("TextLabel")
ShopTitle.Name = "ShopTitle"
ShopTitle.Size = UDim2.new(1, 0, 0.15, 0)
ShopTitle.Position = UDim2.new(0, 0, 0, 0)
ShopTitle.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
ShopTitle.TextScaled = true
ShopTitle.Font = Enum.Font.FredokaOne
ShopTitle.TextColor3 = Color3.fromRGB(50, 50, 50)
ShopTitle.Text = "업그레이드 상점"
ShopTitle.Parent = BottomFrame

local ScrollingFrame = Instance.new("ScrollingFrame")
ScrollingFrame.Name = "ScrollingFrame"
ScrollingFrame.Size = UDim2.new(1, 0, 0.85, 0)
ScrollingFrame.Position = UDim2.new(0, 0, 0.15, 0)
ScrollingFrame.BackgroundTransparency = 1
ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0) -- Auto updated
ScrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollingFrame.ScrollBarThickness = 8
ScrollingFrame.Parent = BottomFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Parent = ScrollingFrame
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.Padding = UDim.new(0, 5)

-- Create Shop Items
local ShopButtons = {}
if GameLogic then
	for i, item in ipairs(GameLogic.ShopItems) do
		local ItemButton = Instance.new("TextButton")
		ItemButton.Name = item.Id
		ItemButton.Size = UDim2.new(1, -16, 0, 80)
		ItemButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		ItemButton.Font = Enum.Font.SourceSansBold
		ItemButton.TextScaled = true
		ItemButton.TextColor3 = Color3.fromRGB(0, 0, 0)
		ItemButton.LayoutOrder = i
		ItemButton.Parent = ScrollingFrame

		-- Use a UIPadding to make text look better
		local UIPadding = Instance.new("UIPadding")
		UIPadding.PaddingLeft = UDim.new(0, 10)
		UIPadding.PaddingRight = UDim.new(0, 10)
		UIPadding.Parent = ItemButton

		local UICorner = Instance.new("UICorner")
		UICorner.CornerRadius = UDim.new(0, 8)
		UICorner.Parent = ItemButton

		ShopButtons[item.Id] = ItemButton

		-- Initial Text
		ItemButton.Text = string.format("%s\n%s\n비용: %d Churu", item.Name, item.Description, item.BaseCost)

		-- Buy logic
		ItemButton.MouseButton1Click:Connect(function()
			if BuyEvent then
				BuyEvent:FireServer(item.Id)
			end
			-- We don't have enough money check here instantly without server state,
			-- but we could do local prediction. Instead we rely on leaderstats updates.
			-- Let's check local leaderstats for visual red flash feedback.
			local leaderstats = player:FindFirstChild("leaderstats")
			local hiddenStats = player:FindFirstChild("HiddenStats")
			if leaderstats and hiddenStats then
				local churu = leaderstats:FindFirstChild("Churu")
				local itemLevels = hiddenStats:FindFirstChild("ItemLevels")
				if churu and itemLevels then
					local levelVal = itemLevels:FindFirstChild(item.Id)
					if levelVal then
						local cost = GameLogic.CalculateCost(item.BaseCost, levelVal.Value)
						if churu.Value < cost then
							-- Flash red
							local originalColor = ItemButton.BackgroundColor3
							ItemButton.BackgroundColor3 = Color3.fromRGB(255, 100, 100)
							task.delay(0.2, function()
								ItemButton.BackgroundColor3 = originalColor
							end)
						end
					end
				end
			end
		end)
	end
end

-- ==========================================
-- LOGIC & ANIMATION
-- ==========================================

-- Tween info for Cat Button
local tweenInfoIn = TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local tweenInfoOut = TweenInfo.new(0.2, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)

local catOriginalSize = CatButton.Size
local catShrinkSize = UDim2.new(catOriginalSize.X.Scale * 0.9, 0, catOriginalSize.Y.Scale * 0.9, 0)

-- Function to create damage text
local function createDamageText(x, y, amount)
	local dmgText = Instance.new("TextLabel")
	dmgText.Text = "+" .. tostring(amount)
	dmgText.Font = Enum.Font.FredokaOne
	dmgText.TextSize = 30
	dmgText.TextColor3 = Color3.fromRGB(255, 200, 50)
	dmgText.TextStrokeTransparency = 0
	dmgText.TextStrokeColor3 = Color3.fromRGB(100, 50, 0)
	dmgText.BackgroundTransparency = 1
	dmgText.Size = UDim2.new(0, 100, 0, 50)
	dmgText.Position = UDim2.new(0, x - 50, 0, y - 25)
	dmgText.Parent = ScreenGui

	-- Animate up and fade out
	local targetPos = UDim2.new(0, x - 50, 0, y - 100)
	local tween = TweenService:Create(dmgText, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = targetPos,
		TextTransparency = 1,
		TextStrokeTransparency = 1
	})

	tween:Play()
	tween.Completed:Connect(function()
		dmgText:Destroy()
	end)
end

CatButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		-- Shrink animation
		TweenService:Create(CatButton, tweenInfoIn, {Size = catShrinkSize}):Play()

		-- Fire Server
		if ClickEvent then
			ClickEvent:FireServer()
		end

		-- Get click power for text
		local clickPowerVal = 1
		local hiddenStats = player:FindFirstChild("HiddenStats")
		if hiddenStats then
			local cp = hiddenStats:FindFirstChild("ClickPower")
			if cp then clickPowerVal = cp.Value end
		end

		-- Create +X text
		local inputPos = input.Position
		createDamageText(inputPos.X, inputPos.Y, clickPowerVal)
	end
end)

CatButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		-- Bounce back animation
		TweenService:Create(CatButton, tweenInfoOut, {Size = catOriginalSize}):Play()
	end
end)

-- Update UI Loop
local function updateUI()
	local leaderstats = player:FindFirstChild("leaderstats")
	local hiddenStats = player:FindFirstChild("HiddenStats")

	if leaderstats and hiddenStats then
		local churu = leaderstats:FindFirstChild("Churu")
		local cps = hiddenStats:FindFirstChild("CPS")

		if churu and cps then
			StatsLabel.Text = string.format("Churu: %d | CPS: %d", churu.Value, cps.Value)
		end

		-- Update Shop Buttons
		local itemLevels = hiddenStats:FindFirstChild("ItemLevels")
		if itemLevels and GameLogic then
			for _, item in ipairs(GameLogic.ShopItems) do
				local levelVal = itemLevels:FindFirstChild(item.Id)
				local button = ShopButtons[item.Id]
				if levelVal and button then
					local currentLevel = levelVal.Value
					local cost = GameLogic.CalculateCost(item.BaseCost, currentLevel)
					button.Text = string.format("%s (Lv.%d)\n%s\n비용: %d Churu", item.Name, currentLevel, item.Description, cost)
				end
			end
		end
	end
end

-- Hook up updates
local leaderstats = player:WaitForChild("leaderstats", 5)
if leaderstats then
	local churu = leaderstats:WaitForChild("Churu", 5)
	if churu then
		churu.Changed:Connect(updateUI)
	end
end

local hiddenStats = player:WaitForChild("HiddenStats", 5)
if hiddenStats then
	local cps = hiddenStats:WaitForChild("CPS", 5)
	if cps then
		cps.Changed:Connect(updateUI)
	end

	local itemLevels = hiddenStats:WaitForChild("ItemLevels", 5)
	if itemLevels and GameLogic then
		for _, item in ipairs(GameLogic.ShopItems) do
			local levelVal = itemLevels:WaitForChild(item.Id, 5)
			if levelVal then
				levelVal.Changed:Connect(updateUI)
			end
		end
	end
end

-- Initial update
updateUI()
