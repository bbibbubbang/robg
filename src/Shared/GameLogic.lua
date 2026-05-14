-- [ReplicatedStorage/Shared/GameLogic]
-- Core business logic for the Meow Snack Factory tycoon game.

local GameLogic = {}

-- Shop item definitions
GameLogic.ShopItems = {
	{
		Id = "AutoFeeder",
		Name = "자동 배식기",
		Description = "초당 생산량 +1",
		BaseCost = 15,
		Type = "CPS",
		Value = 1
	},
	{
		Id = "KneadingWorker",
		Name = "꾹꾹이 알바생",
		Description = "클릭 파워 +2",
		BaseCost = 100,
		Type = "ClickPower",
		Value = 2
	},
	{
		Id = "TunaPacker",
		Name = "참치캔 포장기",
		Description = "초당 생산량 +15",
		BaseCost = 500,
		Type = "CPS",
		Value = 15
	},
	{
		Id = "ChuruCloner",
		Name = "츄르 복제 마법진",
		Description = "초당 생산량 +100",
		BaseCost = 2000,
		Type = "CPS",
		Value = 100
	}
}

-- Calculate the cost of an item based on its level
-- Formula: Cost = BaseCost * 1.6 ^ Level
function GameLogic.CalculateCost(baseCost, level)
	return math.floor(baseCost * math.pow(1.6, level))
end

-- Get item configuration by ID
function GameLogic.GetItemById(itemId)
	for _, item in ipairs(GameLogic.ShopItems) do
		if item.Id == itemId then
			return item
		end
	end
	return nil
end

return GameLogic
