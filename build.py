import sys
import os

def read_file(filepath):
    with open(filepath, "r", encoding="utf-8") as f:
        return f.read()

def main():
    mock_api_lua = read_file("src/Web/MockAPI.lua")
    game_logic_lua = read_file("src/Shared/GameLogic.lua")
    game_server_lua = read_file("src/Server/GameServer.server.lua")
    main_ui_lua = read_file("src/Client/MainUI.client.lua")

    html_template = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
    <title>냥냥 츄르 공장 (Meow Snack Factory)</title>
    <style>
        body {{
            margin: 0;
            padding: 0;
            overflow: hidden;
            background-color: #f0f0f0;
        }}
    </style>
    <!-- Include Fengari Web for Lua execution in browser -->
    <script src="https://cdn.jsdelivr.net/npm/fengari-web/dist/fengari-web.js"></script>
</head>
<body>

    <script type="application/lua">
        -- 1. Load Mock API
{mock_api_lua}

        -- 2. Mock `require` and inject GameLogic
        local _original_require = require
        local _game_logic = nil
        function require(mod)
            if type(mod) == "table" and mod.ClassName == "ModuleScript" and mod.Name == "GameLogic" then
                if not _game_logic then
                    -- Execute the game logic
                    local f = function()
{game_logic_lua}
                    end
                    _game_logic = f()
                end
                return _game_logic
            end
            return _original_require(mod)
        end

        -- Make sure we inject globals
        _G.game = game
        _G.Instance = Instance
        _G.Enum = Enum
        _G.Color3 = Color3
        _G.UDim = UDim
        _G.UDim2 = UDim2
        _G.TweenInfo = TweenInfo
        _G.task = task
        _G.warn = warn

        -- 3. Run Server Logic
        print("Starting Game Server...")
        task.spawn(function()
{game_server_lua}
        end)

        -- Simulate delay so server has time to init (like real roblox)
        --task.wait(0.1)

        -- 4. Run Client Logic
        print("Starting Client UI...")
        task.spawn(function()
{main_ui_lua}
        end)
    </script>
</body>
</html>
"""

    with open("index.html", "w", encoding="utf-8") as f:
        f.write(html_template)

    print("index.html generated successfully!")

if __name__ == "__main__":
    main()
