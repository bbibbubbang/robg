local js = require("js")
local window = js.global
local document = window.document

-- 1. Base Globals and Utility
local MockAPI = {}

warn = function(...) print("WARN:", ...) end

task = {
    spawn = function(f, ...)
        local co = coroutine.create(f)
        local args = {...}
        window:setTimeout(function()
            coroutine.resume(co, table.unpack(args))
        end, 0)
    end,
    wait = function(sec)
        local co = coroutine.running()
        window:setTimeout(function()
            coroutine.resume(co)
        end, (sec or 0) * 1000)
        coroutine.yield()
    end,
    delay = function(sec, f)
        window:setTimeout(function()
            f()
        end, sec * 1000)
    end
}

-- 2. Data Types
UDim = {}
UDim.__index = UDim
function UDim.new(scale, offset)
    local self = setmetatable({}, UDim)
    self.Scale = scale or 0
    self.Offset = offset or 0
    return self
end

UDim2 = {}
UDim2.__index = UDim2
function UDim2.new(xScale, xOffset, yScale, yOffset)
    local self = setmetatable({}, UDim2)
    self.X = UDim.new(xScale, xOffset)
    self.Y = UDim.new(yScale, yOffset)
    return self
end

Color3 = {}
Color3.__index = Color3
function Color3.fromRGB(r, g, b)
    local self = setmetatable({}, Color3)
    self.r = r / 255
    self.g = g / 255
    self.b = b / 255
    self.css = "rgb("..r..","..g..","..b..")"
    return self
end

TweenInfo = {}
TweenInfo.__index = TweenInfo
function TweenInfo.new(time, easingStyle, easingDirection)
    local self = setmetatable({}, TweenInfo)
    self.Time = time or 1
    self.EasingStyle = easingStyle
    self.EasingDirection = easingDirection
    return self
end

Enum = {
    Font = { SourceSansBold = 1, FredokaOne = 2 },
    EasingStyle = { Quad = 1, Bounce = 2, Sine = 3 },
    EasingDirection = { Out = 1 },
    AutomaticSize = { Y = 1 },
    SortOrder = { LayoutOrder = 1 },
    UserInputType = { MouseButton1 = 1, Touch = 2 }
}

-- 3. Signal Event System
local Signal = {}
Signal.__index = Signal
function Signal.new()
    local self = setmetatable({}, Signal)
    self._listeners = {}
    return self
end
function Signal:Connect(f)
    table.insert(self._listeners, f)
    return {
        Disconnect = function()
            for i, v in ipairs(self._listeners) do
                if v == f then table.remove(self._listeners, i); break end
            end
        end
    }
end
function Signal:Fire(...)
    for _, f in ipairs(self._listeners) do
        f(...)
    end
end

-- 4. Mock Instance Base
local InstanceBase = {}
InstanceBase.__index = InstanceBase
function InstanceBase:IsA(className)
    return self.ClassName == className
end
function InstanceBase:WaitForChild(name, timeout)
    return self:FindFirstChild(name)
end
function InstanceBase:FindFirstChild(name)
    for _, child in ipairs(self:GetChildren()) do
        if child.Name == name then return child end
    end
    return nil
end
function InstanceBase:GetChildren()
    return self._children or {}
end
function InstanceBase:Destroy()
    if self.dom then self.dom:remove() end
    if self.Parent then
        for i, child in ipairs(self.Parent._children) do
            if child == self then table.remove(self.Parent._children, i); break end
        end
    end
end


local function applyBaseInstance(obj, className)
    local internal = {}
    internal.ClassName = className
    internal.Name = className
    internal._children = {}
    internal.Changed = Signal.new()
    internal.dom = obj.dom

    for k, v in pairs(obj) do
        internal[k] = v
    end

    local proxy = {}
    local mt = {
        __index = function(t, k)
            if internal[k] ~= nil then return internal[k] end
            if InstanceBase[k] ~= nil then
                if type(InstanceBase[k]) == "function" then
                    return function(self, ...) return InstanceBase[k](internal, ...) end
                end
                return InstanceBase[k]
            end
            return nil
        end,
        __newindex = function(t, k, v)
            internal[k] = v
            if k == "Parent" then
                if v then
                    if not v._children then v._children = {} end
                    table.insert(v._children, proxy)
                    if internal.dom and v.dom then
                        v.dom:appendChild(internal.dom)
                        if internal.ClassName == "UIListLayout" then
                            v.dom.style.display = "flex"
                            v.dom.style.flexDirection = "column"
                            v.dom.style.gap = "5px"
                        end
                    end
                end
            elseif k == "Value" then
                if internal.Changed then internal.Changed:Fire(v) end
            elseif internal.dom then
                -- UI Syncing logic
                if k == "Size" and internal:IsA("UIAspectRatioConstraint") == false then
                    local w = ""
                    local h = ""
                    if v.X.Scale > 0 then w = (v.X.Scale * 100) .. "%" end
                    if v.X.Offset ~= 0 or w == "" then
                        if w ~= "" then w = "calc(" .. w .. " + " .. v.X.Offset .. "px)" else w = v.X.Offset .. "px" end
                    end
                    if v.Y.Scale > 0 then h = (v.Y.Scale * 100) .. "%" end
                    if v.Y.Offset ~= 0 or h == "" then
                        if h ~= "" then h = "calc(" .. h .. " + " .. v.Y.Offset .. "px)" else h = v.Y.Offset .. "px" end
                    end
                    internal.dom.style.width = w
                    internal.dom.style.height = h
                elseif k == "Position" then
                    local x = ""
                    local y = ""
                    if v.X.Scale > 0 then x = (v.X.Scale * 100) .. "%" end
                    if v.X.Offset ~= 0 or x == "" then
                        if x ~= "" then x = "calc(" .. x .. " + " .. v.X.Offset .. "px)" else x = v.X.Offset .. "px" end
                    end
                    if v.Y.Scale > 0 then y = (v.Y.Scale * 100) .. "%" end
                    if v.Y.Offset ~= 0 or y == "" then
                        if y ~= "" then y = "calc(" .. y .. " + " .. v.Y.Offset .. "px)" else y = v.Y.Offset .. "px" end
                    end
                    internal.dom.style.left = x
                    internal.dom.style.top = y
                elseif k == "BackgroundColor3" then
                    internal.dom.style.backgroundColor = v.css
                elseif k == "Text" then
                    internal.dom.innerHTML = string.gsub(v, "
", "<br>")
                elseif k == "TextColor3" then
                    internal.dom.style.color = v.css
                elseif k == "BackgroundTransparency" then
                    if v == 1 then
                        internal.dom.style.backgroundColor = "transparent"
                        internal.dom.style.border = "none"
                    end
                end
            end
        end
    }
    setmetatable(proxy, mt)

    -- if it has signal properties, we should bind proxy to them or update internal
    if internal.MouseButton1Click then
        internal.dom.onclick = function() internal.MouseButton1Click:Fire() end
        internal.dom.onmousedown = function(e)
            internal.InputBegan:Fire({UserInputType = Enum.UserInputType.MouseButton1, Position = {X = e.clientX, Y = e.clientY}})
        end
        internal.dom.onmouseup = function(e)
            internal.InputEnded:Fire({UserInputType = Enum.UserInputType.MouseButton1})
        end
        internal.dom.ontouchstart = function(e)
            local touch = e.touches[0]
            internal.InputBegan:Fire({UserInputType = Enum.UserInputType.Touch, Position = {X = touch.clientX, Y = touch.clientY}})
        end
        internal.dom.ontouchend = function(e)
            internal.InputEnded:Fire({UserInputType = Enum.UserInputType.Touch})
        end
    end

    return proxy
end


-- 5. Instance Factory
Instance = {}
function Instance.new(className)
    local obj = {}

    if className == "ScreenGui" then
        obj.dom = document:createElement("div")
        obj.dom.id = "ScreenGui"
        obj.dom.style.position = "relative"
        obj.dom.style.width = "100vw"
        obj.dom.style.height = "100vh"
        obj.dom.style.overflow = "hidden"
        obj.dom.style.userSelect = "none"
        obj.dom.style.fontFamily = "sans-serif"
        document.body:appendChild(obj.dom)
    elseif className == "Frame" then
        obj.dom = document:createElement("div")
        obj.dom.style.position = "absolute"
        obj.dom.style.boxSizing = "border-box"
    elseif className == "ScrollingFrame" then
        obj.dom = document:createElement("div")
        obj.dom.style.position = "absolute"
        obj.dom.style.overflowY = "auto"
        obj.dom.style.boxSizing = "border-box"
    elseif className == "TextLabel" then
        obj.dom = document:createElement("div")
        obj.dom.style.position = "absolute"
        obj.dom.style.display = "flex"
        obj.dom.style.alignItems = "center"
        obj.dom.style.justifyContent = "center"
        obj.dom.style.textAlign = "center"
        obj.dom.style.boxSizing = "border-box"
    elseif className == "TextButton" then
        obj.dom = document:createElement("button")
        obj.dom.style.position = "relative"
        obj.dom.style.display = "flex"
        obj.dom.style.alignItems = "center"
        obj.dom.style.justifyContent = "center"
        obj.dom.style.textAlign = "center"
        obj.dom.style.cursor = "pointer"
        obj.dom.style.boxSizing = "border-box"
        obj.dom.style.border = "1px solid #ccc"

        obj.MouseButton1Click = Signal.new()
        obj.InputBegan = Signal.new()
        obj.InputEnded = Signal.new()


    elseif className == "Folder" then
        -- Logical container
    elseif className == "IntValue" then
        obj.Value = 0
    elseif className == "RemoteEvent" then
        obj.OnServerEvent = Signal.new()
        obj.FireServer = function(self, ...)
            -- Simulating network
            local args = {...}
            task.spawn(function()
                self.OnServerEvent:Fire(game:GetService("Players").LocalPlayer, table.unpack(args))
            end)
        end
    elseif className == "UIListLayout" then
        -- Will rely on simple flex/absolute logic or just CSS styling for scrolling frames
        -- We can hook into parent to make it a flex container
        obj.dom = document:createElement("span")
        obj.dom.style.display = "none"
    elseif className == "UIPadding" then
        obj.dom = document:createElement("span")
        obj.dom.style.display = "none"
    elseif className == "UICorner" then
        obj.dom = document:createElement("span")
        obj.dom.style.display = "none"
    elseif className == "UIAspectRatioConstraint" then
        obj.dom = document:createElement("span")
        obj.dom.style.display = "none"
    elseif className == "ModuleScript" then
        -- Logical container
    end

    return applyBaseInstance(obj, className)
end

-- 6. Game Services Mock
local mockServices = {}

-- Players
local mockPlayers = applyBaseInstance({}, "Players")
mockPlayers.PlayerAdded = Signal.new()
local localPlayer = applyBaseInstance({}, "Player")
mockPlayers.LocalPlayer = localPlayer
function mockPlayers:GetPlayers() return {localPlayer} end
local playerGui = applyBaseInstance({}, "PlayerGui")
playerGui.Name = "PlayerGui"
playerGui.Parent = localPlayer
mockServices.Players = mockPlayers

-- ReplicatedStorage
local replicatedStorage = applyBaseInstance({}, "ReplicatedStorage")
local sharedFolder = applyBaseInstance({}, "Folder")
sharedFolder.Name = "Shared"
sharedFolder.Parent = replicatedStorage
local glModule = applyBaseInstance({}, "ModuleScript")
glModule.Name = "GameLogic"
glModule.Parent = sharedFolder

mockServices.ReplicatedStorage = replicatedStorage

-- TweenService
local tweenService = applyBaseInstance({}, "TweenService")
function tweenService:Create(instance, tweenInfo, goals)
    return {
        Play = function()
            -- simple CSS transition mock
            if instance.dom then
                instance.dom.style.transition = "all " .. tweenInfo.Time .. "s"
                for k, v in pairs(goals) do
                    instance[k] = v
                end
                window:setTimeout(function()
                    instance.dom.style.transition = ""
                end, tweenInfo.Time * 1000)
            else
                for k, v in pairs(goals) do
                    instance[k] = v
                end
            end
        end,
        Completed = Signal.new()
    }
end
mockServices.TweenService = tweenService

-- RunService
local runService = applyBaseInstance({}, "RunService")
mockServices.RunService = runService

-- UserInputService
local userInputService = applyBaseInstance({}, "UserInputService")
mockServices.UserInputService = userInputService

game = {
    GetService = function(self, serviceName)
        return mockServices[serviceName]
    end
}

-- return MockAPI
