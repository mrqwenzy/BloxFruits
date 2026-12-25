--!native
--!nocheck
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
    Aimbot = "Functions/Aimbot.lua",
}

local Modules = {}

for Name, Path in ModulePaths do
    print("Loading:", Name)

    if isfunctionhooked(request) or isfunctionhooked(loadstring) then
        game:Shutdown()
    end

    Library:Notify("Loading " .. Name, nil, 4590657391)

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
    Combat = Window:AddTab("Combat"),
    ["XMas"] = Window:AddTab("XMas 2026"),
    ["UI Settings"] = Window:AddTab("UI Settings"),
}

local AutoFarmGroupBox = Tabs.Main:AddLeftGroupbox("Autofarm")

local CombatTab = Tabs.Combat:AddLeftGroupbox("Bounty hunt")

local XMasLeft = Tabs.XMas:AddLeftGroupbox("Autofarm")
local AutoFarmSettingGroupBox = Tabs.Main:AddRightGroupbox("Setting")

-- autofarm
AutoFarmGroupBox:AddToggle("LevelAutofarm", {
    Text = "Autofarm [Level]",
    Tooltip = "Autofarm current best level quest", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = false, -- Default value (true / false)
    Disabled = true, -- Will disable the toggle (true / false)
    Visible = true, -- Will make the toggle invisible (true / false)
    Risky = false, -- Makes the text red (the color can be changed using Library.RiskColor) (Default value = false)

    Callback = function(Value)
        if Value then
        end
    end,
})

-- farm settings2

AutoFarmSettingGroupBox:AddDropdown("Weapon", {
    Values = { "Melee", "Sword" },
    Default = 1, -- number index of the value / string
    Multi = false, -- true / false, allows multiple choices to be selected

    Text = "A dropdown",
    Tooltip = "This is a tooltip", -- Information shown when you hover over the dropdown
    DisabledTooltip = "I am disabled!", -- Information shown when you hover over the dropdown while it's disabled

    Searchable = false, -- true / false, makes the dropdown searchable (great for a long list of values)

    Callback = function(Value) end,

    Disabled = false, -- Will disable the dropdown (true / false)
    Visible = true, -- Will make the dropdown invisible (true / false)
})

AutoFarmSettingGroupBox:AddToggle("FastAttack", {
    Text = "Fast attack",
    Tooltip = "Minimum delay between clicks", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = true, -- Default value (true / false)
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

--// COMBAT BOUNTY HUNT COMBO AIMBOT COMBO COMBO SETTINGS BOUNTY HUNT COMBAT PLAYER COMBAT COMAT PVP COMBAT

CombatTab:AddToggle("Aimbot", {
    Default = false,
    Text = "Aimbot",
    Callback = function(value)
        print("AIMBOT PIDOR " .. tostring(value))

        getgenv().setMouseRedirect(value)
        Modules.Aimbot(value)
    end,
})
--// XMAS SHIT 2026->2027 --// XMAS SHIT 2026->2027 --// XMAS SHIT 2026->2027--// XMAS SHIT 2026->2027--// XMAS SHIT 2026->2027

XMasLeft:AddToggle("GiftBoxesAutoFarm", {
    Text = "Farm giftboxes",
    Tooltip = "", -- Information shown when you hover over the toggle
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
XMasLeft:AddToggle("KillGiftboxEnemies", {
    Text = "Kill mobs",
    Tooltip = "Kill mobs spawned from giftboxes", -- Information shown when you hover over the toggle
    DisabledTooltip = "Not avaliable", -- Information shown when you hover over the toggle while it's disabled

    Default = true, -- Default value (true / false)
    Disabled = false, -- Will disable the toggle (true / false)
    Visible = true, -- Will make the toggle invisible (true / false)
    Risky = false, -- Makes the text red (the color can be changed using Library.RiskColor) (Default value = false)

    Callback = function(Value)
        if Value then
        end
    end,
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

--// fast attack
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

local function GetBaseName(FullName)
    local result = FullName:match("^(.-)%s*%[Lv%.%s*%d+%]") or FullName
    return result
end

local function GetMobSpawn(MobName, FromPos)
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

local EventState = {
    LastTween = 0,
    CurrentGiftBoxPosition = nil,
}

task.spawn(function()
    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Include
    RayParams:AddToFilter(workspace:FindFirstChild("Map"))

    local Connection

    local ChristmasGiftBoxes = workspace:WaitForChild("ChristmasGiftBoxes")

    local function GetClosestGiftBox(Position)
        local Closest = nil
        local ClosestPosition = nil
        local ClosestDistance = math.huge

        for _, GiftBox: Model in ChristmasGiftBoxes:GetChildren() do
            local _Pos = GiftBox.WorldPivot.Position
            local _Distance = (Position - _Pos).Magnitude

            if _Distance < ClosestDistance then
                Closest = GiftBox
                ClosestPosition = _Pos
                ClosestDistance = _Distance
            end
        end

        if not Closest then
            return
        end

        return Closest, ClosestPosition, ClosestDistance
    end
    local function GetWeapon(WeaponType: string): Tool?
        for _, Tool in Players.LocalPlayer.Backpack:GetChildren() do
            if Tool:IsA("Tool") and Tool:GetAttribute("WeaponType") == WeaponType then
                return Tool
            end
        end

        return nil
    end
    Connection = RunService.RenderStepped:Connect(function()
        if Library.Unloaded then
            Connection:Disconnect()
        end

        local Success, Error = xpcall(function()
            if Toggles.GiftBoxesAutoFarm.Value then
                local IsTaskStarted = true
                local _tick = tick()
                if _tick - EventState.LastTween > 0.5 then
                    EventState.LastTween = _tick
                    local Character = Players.LocalPlayer.Character
                    if Character then
                        local Humr = Character:FindFirstChild("HumanoidRootPart")
                        local Humanoid = Character:FindFirstChild("Humanoid") :: Humanoid
                        if Humr then
                            local GiftBox, GiftBoxPosition, GiftBoxDistance = GetClosestGiftBox(Humr.Position)

                            if GiftBox then
                                local Weapon = GetWeapon(Options.Weapon.Value)
                                if Weapon then
                                    Humanoid:EquipTool(Weapon)
                                end

                                local Mobs = Modules.GetClosestMobs({
                                    Multi = Toggles.MultiAttack.Value,
                                    Distance = 50,
                                })

                                if
                                    typeof(Mobs) == "Instance"
                                    or (not Mobs or #Mobs < 1)
                                    or not Toggles.KillGiftboxEnemies.Value
                                    or not EventState.CurrentGiftBoxPosition
                                then
                                    --// farm event box

                                    Modules.CharacterTween.Tween(GiftBoxPosition + Vector3.new(0, 20, 0), 200)
                                    EventState.CurrentGiftBoxPosition = GiftBoxPosition

                                    Modules.Hitter.RegisterAttack:FireServer(0.5, 1)
                                    Modules.Hitter.RegisterHit:FireServer(GiftBox:FindFirstChild("BoxBody", true))
                                else
                                    --// stay to kill mobs

                                    BringPart.Position = EventState.CurrentGiftBoxPosition
                                    local BringMobs = Modules.GetClosestMobs({
                                        Multi = Toggles.MultiAttack.Value,
                                        Distance = Options.BringRange.Value,
                                    })

                                    local CleanedMobList = {}
                                    for _i, VMob in BringMobs do
                                        if
                                            VMob.Model
                                            and (VMob.Model.WorldPivot.Position - EventState.CurrentGiftBoxPosition).Magnitude
                                                <= 50
                                        then
                                            table.insert(CleanedMobList, VMob)
                                        end
                                    end
                                    Modules.BringMobs(BringPart, CleanedMobList, Options.BringRange.Value)

                                    for i = 1, 5 do
                                        Modules.CharacterTween.Tween(
                                            EventState.CurrentGiftBoxPosition + Vector3.new(0, 25, 0),
                                            200
                                        )
                                        task.wait(0.1)
                                    end
                                end
                            end
                        end
                    end
                    --// evnet
                end
                if IsTaskStarted then
                    return
                end
            end
            --/ autofarm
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
