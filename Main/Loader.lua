--!native

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local repo = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/main/"

local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ShowToggleFrameInKeybinds = true -- Make toggle keybinds work inside the keybinds UI (aka adds a toggle to the UI). Good for mobile users (Default value = true)
Library.ShowCustomCursor = false -- Toggles the Linoria cursor globaly (Default value = true)
Library.NotifySide = "Left" -- Changes the side of the notifications globaly (Left, Right) (Default value = Left)

local Window = Library:CreateWindow({
    -- Set Center to true if you want the menu to appear in the center
    -- Set AutoShow to true if you want the menu to appear when it is created
    -- Set Resizable to true if you want to have in-game resizable Window
    -- Set ShowCustomCursor to false if you don't want to use the Linoria cursor
    -- Set UnlockMouseWhileOpen to false if you don't want to unlock the mouse when the UI is toggled
    -- NotifySide = Changes the side of the notifications (Left, Right) (Default value = Left)
    -- Position and Size are also valid options here
    -- but you do not need to define them unless you are changing them :)

    Title = "Qwenzy hub",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = false,
    UnlockMouseWhileOpen = true,
    NotifySide = "Left",
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

--// Variables
print("Loading modules")

local Base = "https://raw.githubusercontent.com/mrqwenzy/BloxFruits/main/Main/"

local ModulePaths = {
    Hitter = "Modules/Hitter.lua",
    CharacterTween = "Modules/CharacterTween.lua",
    GetClosestMobs = "Functions/GetClosestMobs.lua",
    GetClosestLivingMob = "Functions/GetClosestLivingMob.lua",
    GetLevelQuest = "Functions/GetLevelQuest.lua",
    BringMobs = "Functions/BringMobs.lua",
}

local Modules = {}

for Name, Path in ModulePaths do
    print("Loading:", Name)

    local Response = request({
        Url = Base .. Path,
        Method = "GET",
    })

    assert(Response.StatusCode == 200, Name .. ": HTTP " .. Response.StatusCode .. " - " .. tostring(Response.Body))

    local Compile = loadstring(Response.Body)
    assert(Compile, Name .. ": " .. tostring(Response.Body))

    Modules[Name] = Compile()
end

print("Modules loaded successfully")

--// UI
local Tabs = {
    -- Creates a new tab titled Main
    Main = Window:AddTab("Main"),
    ["UI Settings"] = Window:AddTab("UI Settings"),
}

local AutoFarmGroupBox = Tabs.Main:AddLeftGroupbox("Autofarm")
local AutoFarmSettingGroupBox = Tabs.Main:AddRightGroupbox("Setting")

-- autofarm
AutoFarmGroupBox:AddToggle("LevelAutofarm", {
    Text = "Autofarm [Level]",
    Tooltip = "Autofarm current best level quest", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = false, -- Default value (true / false)
    Disabled = false, -- Will disable the toggle (true / false)
    Visible = true, -- Will make the toggle invisible (true / false)
    Risky = false, -- Makes the text red (the color can be changed using Library.RiskColor) (Default value = false)

    Callback = function(Value)
        if Value then
        end
    end,
})

-- farm settings2
AutoFarmSettingGroupBox:AddToggle("FastAttack", {
    Text = "Fast attack",
    Tooltip = "Minimum delay between clicks", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = false, -- Default value (true / false)
    Disabled = false, -- Will disable the toggle (true / false)
    Visible = true, -- Will make the toggle invisible (true / false)
    Risky = false, -- Makes the text red (the color can be changed using Library.RiskColor) (Default value = false)

    Callback = function(Value) end,
})

AutoFarmSettingGroupBox:AddSlider("FastAttackDelay", {
    Text = "Attack delay",
    Default = 0.2,
    Min = 0.175,
    Max = 1,
    Rounding = 3,
    Compact = false,

    Callback = function(Value) end,

    Tooltip = "Delay between clicks", -- Information shown when you hover over the slider
    DisabledTooltip = "I am disabled!", -- Information shown when you hover over the slider while it's disabled

    Disabled = false, -- Will disable the slider (true / false)
    Visible = true, -- Will make the slider invisible (true / false)
})

AutoFarmSettingGroupBox:AddToggle("MultiAttack", {
    Text = "Multi attack",
    Tooltip = "Attack all enemies instead of one", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = true, -- Default value (true / false)
    Disabled = false, -- Will disable the toggle (true / false)
    Visible = true, -- Will make the toggle invisible (true / false)
    Risky = false, -- Makes the text red (the color can be changed using Library.RiskColor) (Default value = false)

    Callback = function(Value) end,
})

AutoFarmSettingGroupBox:AddToggle("BringMobs", {
    Text = "Bring mobs",
    Tooltip = "Bring near mobs, great for multi attack", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = false, -- Default value (true / false)
    Disabled = false, -- Will disable the toggle (true / false)
    Visible = true, -- Will make the toggle invisible (true / false)
    Risky = false, -- Makes the text red (the color can be changed using Library.RiskColor) (Default value = false)

    Callback = function(Value) end,
})

AutoFarmSettingGroupBox:AddSlider("BringRange", {
    Text = "Bring range",
    Default = 350,
    Min = 150,
    Max = 400,
    Rounding = 1,
    Compact = false,

    Callback = function(Value) end,

    Tooltip = "Range for bringing mobs", -- Information shown when you hover over the slider
    DisabledTooltip = "I am disabled!", -- Information shown when you hover over the slider while it's disabled

    Disabled = false, -- Will disable the slider (true / false)
    Visible = true, -- Will make the slider invisible (true / false)
})

-- print(HttpService:JSONEncode(Toggles))
-- print(HttpService:JSONEncode(Options))

--// Connectionss

-- Autoattack=

local BringPart = Instance.new("Part")
BringPart.BrickColor = BrickColor.Green()
BringPart.Shape = Enum.PartType.Ball
BringPart.CFrame = CFrame.new(1, 1, 1)
BringPart.CanCollide = false
BringPart.Anchored = true
BringPart.Parent = workspace.Terrain

local RayParams = RaycastParams.new()
RayParams.FilterType = Enum.RaycastFilterType.Include
RayParams:AddToFilter(workspace:FindFirstChild("Map"))

task.spawn(function()
    print("Task started")

    while true do
        if Library.Unloaded then
            warn("Library unloaded")
            BringPart:Destroy()
            break
        end

        task.wait(Options.FastAttackDelay.Value)

        local Success, Error = xpcall(function()
            if Toggles.FastAttack.Value then
                local Mobs = Modules.GetClosestMobs({
                    Multi = Toggles.MultiAttack.Value,
                    Distance = 100,
                })

                Modules.Hitter.SendHit(Mobs)
            else
            end
        end, debug.traceback)

        if not Success then
            warn("LOOP ERROR:", Error)
        end
    end
end)

local Enemies = workspace.Enemies

local function GetBaseName(FullName: string): string
    local result = FullName:match("^(.-)%s*%[Lv%.%s*%d+%]") or FullName
    return result
end
local function GetMobSpawn(MobName: string, FromPos: Vector3?): (Vector3?, Vector3?)
    local Character = Players.LocalPlayer and Players.LocalPlayer.Character
    local Origin = FromPos or (Character and Character:GetPivot().Position)
    if not Origin then
        return nil, nil
    end

    local WorldOrigin = workspace:FindFirstChild("_WorldOrigin")
    local EnemySpawns = WorldOrigin and WorldOrigin:FindFirstChild("EnemySpawns")
    if not EnemySpawns then
        return nil, nil
    end

    local Positions = {}
    local ClosestPos: Vector3? = nil
    local ClosestDist = math.huge
    print(MobName)

    for _, Entry in EnemySpawns:GetChildren() do
        if string.find(Entry.Name:lower(), MobName:lower()) then
            local Pos
            if Entry:IsA("BasePart") then
                Pos = Entry.Position
            elseif Entry:IsA("Model") then
                Pos = Entry:GetPivot().Position
            elseif Entry:IsA("Attachment") then
                Pos = Entry.WorldPosition
            end

            if Pos then
                warn("faken found shit 123 pos")
                table.insert(Positions, Pos)
                local Dist = (Pos - Origin).Magnitude
                if Dist < ClosestDist then
                    ClosestDist = Dist
                    ClosestPos = Pos
                end
            end
        end
    end

    local RandomPos: Vector3? = nil
    if #Positions > 0 then
        RandomPos = Positions[math.random(1, #Positions)]
    end

    return ClosestPos, RandomPos
end

local LastQuest = 0
task.spawn(function()
    print("Task 2 started")

    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Include
    RayParams:AddToFilter(workspace:FindFirstChild("Map"))

    local Connection

    Connection = RunService.RenderStepped:Connect(function()
        if Library.Unloaded then
            Connection:Disconnect()
        end

        local Success, Error = xpcall(function()
            if Toggles.LevelAutofarm.Value then
                local Character = Players.LocalPlayer.Character
                if Character then
                    local Humr = Character:FindFirstChild("HumanoidRootPart")
                    if Humr then
                        local Level = Players.LocalPlayer.Data.Level and Players.LocalPlayer.Data.Level.Value
                        if Players.LocalPlayer.Data.Level then
                            local QuestKey, StageNum, StageData, MobName, Count = Modules.GetLevelQuest(Level)

                            if QuestKey and StageNum then
                                print(MobName, Count)
                                if tick() - LastQuest > 1 then
                                    local Event = game:GetService("ReplicatedStorage").Remotes.CommF_
                                    Event:InvokeServer("StartQuest", QuestKey, StageNum)
                                    LastQuest = tick()
                                end
                                local Mob = Modules.GetClosestLivingMob(MobName)
                                if Mob then
                                    local TargetPos = Mob:GetPivot().Position + Vector3.new(0, 20, 0)
                                    Modules.CharacterTween.Tween(TargetPos, 200)

                                    if Toggles.BringMobs.Value then
                                        local RaycastOrigin = Mob:GetPivot().Position
                                        local Params = RaycastParams.new()
                                        Params.FilterType = Enum.RaycastFilterType.Include
                                        Params:AddToFilter(workspace:FindFirstChild("Map"))
                                        local GroundRay =
                                            workspace:Raycast(RaycastOrigin, Vector3.new(0, -50, 0), Params)

                                        if GroundRay then
                                            BringPart.Position = GroundRay.Position
                                        else
                                            BringPart.Position = RaycastOrigin
                                        end

                                        local BringMobs = Modules.GetClosestMobs({
                                            Multi = Toggles.MultiAttack.Value,
                                            Distance = Options.BringRange.Value,
                                        })
                                        local CleanedMobList = {}
                                        for _i, VMob in BringMobs do
                                            if VMob.Model and VMob.Model.Name == Mob.Name then
                                                table.insert(CleanedMobList, VMob)
                                            end
                                        end

                                        Modules.BringMobs(BringPart, CleanedMobList, Options.BringRange.Value)
                                    end
                                else
                                    local MobSpawnPos1, MobSpawnPos2 = GetMobSpawn(MobName, Humr.Position)
                                    if MobSpawnPos2 then
                                        Modules.CharacterTween.Tween(MobSpawnPos2, 200)
                                        print("found shit")
                                    elseif MobSpawnPos1 then
                                        print("backup pos")
                                        Modules.CharacterTween.Tween(MobSpawnPos1, 200)
                                    else
                                        warn("no mobs spawn shi")
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end, debug.traceback)

        if not Success then
            warn("LOOP ERROR:", Error)
        end
    end)
end)
--// End
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")

MenuGroup:AddToggle("KeybindMenuOpen", {
    Default = Library.KeybindFrame.Visible,
    Text = "Open Keybind Menu",
    Callback = function(value)
        Library.KeybindFrame.Visible = value
    end,
})

MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind")
    :AddKeyPicker("MenuKeybind", { Default = "RightControl", NoUI = true, Text = "Menu keybind" })
MenuGroup:AddButton("Unload", function()
    Library:Unload()
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })

ThemeManager:SetFolder("!QwenzyHub")
SaveManager:SetFolder("!QwenzyHub/BloxFruits")

SaveManager:BuildConfigSection(Tabs["UI Settings"])

ThemeManager:ApplyToTab(Tabs["UI Settings"])

SaveManager:LoadAutoloadConfig()
