local GameLogic = dofile("src/Shared/GameLogic.lua")

print("Testing GameLogic Module...")

-- Test GetItemById
local item = GameLogic.GetItemById("AutoFeeder")
assert(item ~= nil, "AutoFeeder item should be found")
assert(item.BaseCost == 15, "AutoFeeder base cost should be 15")

local invalidItem = GameLogic.GetItemById("NonExistent")
assert(invalidItem == nil, "Non-existent item should return nil")

-- Test CalculateCost
-- Formula: Cost = BaseCost * 1.6 ^ Level
-- Level 0: 15 * 1.6^0 = 15
local cost0 = GameLogic.CalculateCost(15, 0)
assert(cost0 == 15, "Cost at level 0 should be base cost: expected 15, got " .. tostring(cost0))

-- Level 1: 15 * 1.6^1 = 24
local cost1 = GameLogic.CalculateCost(15, 1)
assert(cost1 == 24, "Cost at level 1: expected 24, got " .. tostring(cost1))

-- Level 2: 15 * 1.6^2 = 15 * 2.56 = 38.4 -> floor -> 38
local cost2 = GameLogic.CalculateCost(15, 2)
assert(cost2 == 38, "Cost at level 2: expected 38, got " .. tostring(cost2))

print("All tests passed!")
