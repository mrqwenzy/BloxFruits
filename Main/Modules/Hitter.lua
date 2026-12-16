local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ValidLimbNames = {
    RightUpperArm = true,
    RightLowerArm = true,
    RightHand = true,
    RightUpperLeg = true,
    RightLowerLeg = true,
    RightFoot = true,
    LeftUpperArm = true,
    LeftLowerArm = true,
    LeftHand = true,
    LeftUpperLeg = true,
    LeftLowerLeg = true,
    LeftFoot = true,
    UpperTorso = true,
    LowerTorso = true,
    Torso = true,
    Head = true,
    ModelHitbox = true,
}

local LimbPriority = {
    "ModelHitbox",
    "Head",
    "UpperTorso",
    "Torso",
    "LowerTorso",
    "RightHand",
    "LeftHand",
    "RightUpperArm",
    "LeftUpperArm",
    "RightLowerArm",
    "LeftLowerArm",
    "RightUpperLeg",
    "LeftUpperLeg",
    "RightLowerLeg",
    "LeftLowerLeg",
    "RightFoot",
    "LeftFoot",
}

-- Use WaitForChild so init doesn't race the folder being replicated
local Net = ReplicatedStorage:WaitForChild("Modules", 10) and ReplicatedStorage.Modules:WaitForChild("Net", 10)

if not Net then
    warn("[Qwenzy] ReplicatedStorage.Modules.Net missing")
    return {
        SendHit = function()
            return false, "Net folder missing"
        end,
    }
end

local RegisterHitEvent = Net:WaitForChild("RE/RegisterHit", 10)
local RegisterAttackEvent = Net:WaitForChild("RE/RegisterAttack", 10)

if not RegisterHitEvent or not RegisterAttackEvent then
    warn("[Qwenzy] Hit remotes missing")
    return {
        SendHit = function()
            return false, "Remotes missing"
        end,
    }
end

local HitThread
local InitError
local Sending = false

local function Initialize()
    local Ok, Err = pcall(function()
        HitThread = coroutine.create(function()
            local Token = tostring(Players.LocalPlayer.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)

            while true do
                RegisterAttackEvent:FireServer(2, 1)
                task.wait()
                local TargetLimb, HitData = coroutine.yield()
                RegisterHitEvent:FireServer(TargetLimb, HitData, nil, Token)
            end
        end)

        local Started, StartError = coroutine.resume(HitThread)
        assert(Started, StartError)
    end)

    if not Ok then
        InitError = tostring(Err)
        warn("[Qwenzy] Init failed: " .. InitError)
    end
end

local function AddTargetPart(Target, Parts, Seen)
    if typeof(Target) ~= "Instance" then
        return
    end

    if Target:IsA("BasePart") then
        if ValidLimbNames[Target.Name] and not Seen[Target] then
            Seen[Target] = true
            table.insert(Parts, Target)
        end
        return
    end

    if not Target:IsA("Model") then
        return
    end

    for _, LimbName in ipairs(LimbPriority) do
        local Part = Target:FindFirstChild(LimbName, true)
        if Part and Part:IsA("BasePart") and not Seen[Part] then
            Seen[Part] = true
            table.insert(Parts, Part)
            return
        end
    end
end

local function SendHit(Target)
    if not RegisterHitEvent or not HitThread then
        return false, InitError or "Hitter is still initializing."
    end
    if coroutine.status(HitThread) ~= "suspended" then
        return false, "Hit registration thread is unavailable."
    end
    if Sending then
        return false, "Hit registration is busy."
    end

    local Parts, Seen = {}, {}

    -- ✅ FIX: handle dict {Model=...}, array of entries, or bare Instance
    if typeof(Target) == "table" then
        if Target.Model then
            AddTargetPart(Target.Model, Parts, Seen)
        else
            for _, Item in ipairs(Target) do
                if type(Item) == "table" and Item.Model then
                    AddTargetPart(Item.Model, Parts, Seen)
                else
                    AddTargetPart(Item, Parts, Seen)
                end
            end
        end
    else
        AddTargetPart(Target, Parts, Seen)
    end

    if #Parts == 0 then
        return false, "No supported hit parts found on target."
    end

    Sending = true
    for _, Part in ipairs(Parts) do
        local Ok, Err = pcall(RegisterHitEvent.FireServer, RegisterHitEvent, Part)
        if not Ok then
            Sending = false
            return false, tostring(Err)
        end
    end

    local PrimaryPart = table.remove(Parts, 1)
    task.wait()

    local Resumed, ResumeError = coroutine.resume(HitThread, PrimaryPart, Parts)
    Sending = false
    if not Resumed then
        warn("[Qwenzy] Hit registration failed: " .. tostring(ResumeError))
        return false, tostring(ResumeError)
    end
    return true
end

Initialize()

return {
    SendHit = SendHit,
    RegisterHit = RegisterHitEvent,
    RegisterAttack = RegisterAttackEvent,
}
