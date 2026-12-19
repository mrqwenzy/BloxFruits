local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local CharacterTweener = {}

local Active = {} -- [Model] = Session
local Loop = nil

-- Session = {
--   RootPart, Humanoid, OriginalAnchored, Connections = {}, Motion = {...}|nil
-- }

local function Restore(Session)
    local RootPart = Session.RootPart
    if RootPart and RootPart.Parent then
        RootPart.AssemblyLinearVelocity = Vector3.zero
        RootPart.AssemblyAngularVelocity = Vector3.zero
        RootPart.Anchored = Session.OriginalAnchored
    end
end

local function StopLoopIfIdle()
    if Loop and next(Active) == nil then
        Loop:Disconnect()
        Loop = nil
    end
end

local function Release(Character, Session)
    if Active[Character] ~= Session then
        return
    end
    Active[Character] = nil

    for _, Conn in Session.Connections do
        Conn:Disconnect()
    end
    table.clear(Session.Connections)

    Restore(Session)
    StopLoopIfIdle()
end

-- Ends the current motion. Callback runs first; if it starts a new tween the
-- character stays frozen, otherwise the session is released.
local function Finish(Character, Completed)
    local Session = Active[Character]
    if not Session then
        return
    end

    local Motion = Session.Motion
    Session.Motion = nil

    if Motion and Motion.Callback then
        local Ok, Err = pcall(Motion.Callback, Completed)
        if not Ok then
            warn("[CharacterTweener] OnComplete error: " .. tostring(Err))
        end
    end

    if Session.Motion == nil then
        Release(Character, Session)
    end
end

local function Step()
    local Snapshot = {}
    for Character in pairs(Active) do
        table.insert(Snapshot, Character)
    end

    local Now = os.clock()

    for _, Character in Snapshot do
        local Session = Active[Character]
        local Motion = Session and Session.Motion
        if not Motion then
            continue
        end

        local RootPart = Session.RootPart
        if not RootPart.Parent or not Character.Parent then
            Finish(Character, false)
            continue
        end

        local Elapsed = Now - Motion.StartTime

        -- Linear speed: traveled = Speed * time (clamped)
        local Traveled = math.min(Motion.Speed * Elapsed, Motion.Distance)
        local Pos = Motion.StartPos + Motion.Direction * Traveled

        local Alpha = Motion.Duration > 0 and math.min(Elapsed / Motion.Duration, 1) or 1
        local Rot = Motion.NeedsRotation and Motion.StartRot:Lerp(Motion.FinalRot, Alpha) or Motion.StartRot

        RootPart.CFrame = CFrame.new(Pos) * Rot

        if Alpha >= 1 then
            RootPart.CFrame = CFrame.new(Motion.TargetPos) * Motion.FinalRot
            Finish(Character, true)
        end
    end
end

local function EnsureLoop()
    if not Loop then
        Loop = RunService.Heartbeat:Connect(Step)
    end
end

function CharacterTweener.Cancel(Character)
    if Character then
        Finish(Character, false)
    else
        local Snapshot = {}
        for Char in pairs(Active) do
            table.insert(Snapshot, Char)
        end
        for _, Char in Snapshot do
            Finish(Char, false)
        end
    end
end

function CharacterTweener.IsTweening(Character)
    if Character then
        return Active[Character] ~= nil
    end
    return next(Active) ~= nil
end

local function ResolveCharacter(Character)
    if Character and typeof(Character) == "Instance" and Character:IsA("Model") and Character.Parent then
        return Character
    end
    local LocalPlayer = Players.LocalPlayer
    if LocalPlayer and LocalPlayer.Character and LocalPlayer.Character.Parent then
        return LocalPlayer.Character
    end
    return nil
end

function CharacterTweener.Tween(A, B, C, D)
    -- Tween(Character, Target, Speed, Options?)
    -- Tween(Target, Speed, Options?)
    -- Options = {
    --   KeepRotation?: boolean,       -- true = ignore CFrame rotation
    --   OnComplete?: (boolean) -> (), -- true = finished, false = cancelled/interrupted
    -- }
    -- Returns duration in seconds (Distance / Speed), or nil on failure.

    local Character, Target, Speed, Options

    if typeof(A) == "Instance" and A:IsA("Model") then
        Character, Target, Speed, Options = A, B, C, D
    else
        Target, Speed, Options = A, B, C
    end

    Options = Options or {}
    Character = ResolveCharacter(Character)
    if not Character then
        warn("[CharacterTweener] No character found")
        return nil
    end

    local Humanoid = Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Character:FindFirstChild("HumanoidRootPart")
    if not Humanoid or not RootPart then
        warn("[CharacterTweener] Missing Humanoid or HumanoidRootPart")
        return nil
    end

    Speed = tonumber(Speed) or 50
    if Speed <= 0 then
        warn("[CharacterTweener] Speed must be > 0")
        return nil
    end

    local TargetPos, TargetRot
    if typeof(Target) == "CFrame" then
        TargetPos = Target.Position
        TargetRot = Target - Target.Position
    elseif typeof(Target) == "Vector3" then
        TargetPos = Target
    else
        warn("[CharacterTweener] Target must be CFrame or Vector3")
        return nil
    end

    local KeepRotation = Options.KeepRotation
    if KeepRotation == nil then
        KeepRotation = (TargetRot == nil)
    end

    -- Get or create the session. An existing session means the character is
    -- already frozen, so we just swap the motion (no unfreeze flicker).
    local Session = Active[Character]
    if Session and Session.RootPart ~= RootPart then
        Release(Character, Session) -- stale session (respawned root)
        Session = nil
    end

    if Session then
        local Old = Session.Motion
        Session.Motion = nil
        if Old and Old.Callback then
            pcall(Old.Callback, false)
        end
        -- Old callback may have started its own tween; if so, that one wins
        -- only until this call overrides it below (this call is the latest).
    else
        Session = {
            RootPart = RootPart,
            Humanoid = Humanoid,
            OriginalAnchored = RootPart.Anchored,
            Connections = {},
            Motion = nil,
        }
        Active[Character] = Session

        table.insert(
            Session.Connections,
            Humanoid.Died:Connect(function()
                Finish(Character, false)
            end)
        )
        table.insert(
            Session.Connections,
            Character.AncestryChanged:Connect(function()
                if not Character:IsDescendantOf(game) then
                    Finish(Character, false)
                end
            end)
        )
    end

    -- Freeze (only the root part)
    RootPart.Anchored = true
    RootPart.AssemblyLinearVelocity = Vector3.zero
    RootPart.AssemblyAngularVelocity = Vector3.zero

    local StartCFrame = RootPart.CFrame
    local StartPos = StartCFrame.Position
    local StartRot = StartCFrame - StartPos
    local FinalRot = KeepRotation and StartRot or (TargetRot or StartRot)

    local Offset = TargetPos - StartPos
    local Distance = Offset.Magnitude
    local Direction = Distance > 1e-6 and Offset / Distance or Vector3.zero

    local Duration
    if Distance > 1e-6 then
        Duration = Distance / Speed
    else
        -- Pure rotation: derive time from angle
        local Angle = math.acos(math.clamp(StartRot.LookVector:Dot(FinalRot.LookVector), -1, 1))
        Duration = (Angle * 4) / Speed
    end

    Session.Motion = {
        StartPos = StartPos,
        TargetPos = TargetPos,
        Direction = Direction,
        Distance = Distance,
        Speed = Speed,
        StartRot = StartRot,
        FinalRot = FinalRot,
        NeedsRotation = not KeepRotation,
        Duration = Duration,
        StartTime = os.clock(),
        Callback = Options.OnComplete,
    }

    EnsureLoop()
    return Duration
end

return CharacterTweener
