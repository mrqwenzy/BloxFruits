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
                local TargetLimb, HitData = coroutine.yield()
                RegisterAttackEvent:FireServer(0.4)
                task.wait()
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

-- Recursively unwrap ANY input shape into a flat list of Instances.
-- Handles:
--   Instance                        -> {instance}
--   {Model = npc}                   -> {npc}
--   {npc1, npc2}                    -> {npc1, npc2}
--   { {Model = npc1}, {Model = npc2} } -> {npc1, npc2}
--   { {Model = npc1}, npc2 }        -> {npc1, npc2}
--   {Model = {npc1, npc2}}          -> {npc1, npc2}
--   any nesting of the above
local function ExtractInstances(Target, Out, Depth)
    Depth = Depth or 0
    if Depth > 5 then
        return
    end

    if typeof(Target) == "Instance" then
        table.insert(Out, Target)
        return
    end

    if type(Target) ~= "table" then
        return
    end

    if Target.Model ~= nil then
        ExtractInstances(Target.Model, Out, Depth + 1)
    end

    for _, Sub in ipairs(Target) do
        ExtractInstances(Sub, Out, Depth + 1)
    end
end

local function ResolveModel(Part)
    return Part:FindFirstAncestorOfClass("Model") or Part
end

local function MakeEntry(Part, Model)
    return { Part = Part, Model = Model or ResolveModel(Part) }
end

local function AddTargetPart(Target, Parts, Seen)
    if typeof(Target) ~= "Instance" then
        return
    end

    if Target:IsA("BasePart") then
        if ValidLimbNames[Target.Name] and not Seen[Target] then
            Seen[Target] = true
            table.insert(Parts, MakeEntry(Target))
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
            table.insert(Parts, MakeEntry(Part, Target))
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

    local Instances = {}
    ExtractInstances(Target, Instances)

    local Parts, Seen = {}, {}
    for _, Inst in ipairs(Instances) do
        AddTargetPart(Inst, Parts, Seen)
    end

    if #Parts == 0 then
        return false, "No supported hit parts found on target."
    end

    local IsMulti = #Parts > 1
    Sending = true

    -- Single-target: preserve legacy behavior (per-part FireServer before the
    -- combined call). Multi-target: skip it and fire only the combined call,
    -- matching the Cobalt example exactly.
    if not IsMulti then
        for _, Entry in ipairs(Parts) do
            local Ok, Err = pcall(RegisterHitEvent.FireServer, RegisterHitEvent, Entry.Part)
            if not Ok then
                Sending = false
                return false, tostring(Err)
            end
        end
    end

    local PrimaryEntry = table.remove(Parts, 1)
    local PrimaryPart = PrimaryEntry.Part

    -- Wire format: { {Model, LimbPart}, {Model, LimbPart}, ... }
    local HitData = {}
    for _, Entry in ipairs(Parts) do
        table.insert(HitData, { Entry.Model, Entry.Part })
    end

    task.wait()

    local Resumed, ResumeError = coroutine.resume(HitThread, PrimaryPart, HitData)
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
