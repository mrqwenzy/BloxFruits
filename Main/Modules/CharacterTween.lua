-- CharacterTweener
-- Smooth character tweening module.
--  - Accepts CFrame or Vector3 target
--  - Speed in studs/sec
--  - Auto-detects the local character
--  - Anchors the root part + zeroes velocity -> no flinging, no spinning
--  - Heartbeat-driven interpolation -> smooth, no TweenService overhead
--  - Cleans up on death / removal / cancel / completion

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local CharacterTweener = {}

local ActiveTweens = {} -- [Model] = State

-- Easing helpers (alpha 0..1)
local Easings = {
    Linear = function(t)
        return t
    end,
    Quad = function(t)
        return t < 0.5 and 2 * t * t or 1 - (-2 * t + 2) ^ 2 / 2
    end,
    Cubic = function(t)
        return t < 0.5 and 4 * t * t * t or 1 - (-2 * t + 2) ^ 3 / 2
    end,
    Sine = function(t)
        return -(math.cos(math.pi * t) - 1) / 2
    end,
}

local function GetEasing(Style)
    if type(Style) == "function" then
        return Style
    end
    return Easings[Style or "Quad"] or Easings.Quad
end

local function Disconnect(State)
    if State.Connection then
        State.Connection:Disconnect()
        State.Connection = nil
    end
    for _, Conn in State.Connections do
        Conn:Disconnect()
    end
    table.clear(State.Connections)
end

local function Restore(State)
    local Humanoid = State.Humanoid
    local RootPart = State.RootPart

    if Humanoid and Humanoid.Parent then
        pcall(function()
            Humanoid.AutoRotate = State.OriginalAutoRotate
            Humanoid.PlatformStand = State.OriginalPlatformStand
        end)
    end

    if RootPart and RootPart.Parent then
        pcall(function()
            -- Kill any residual velocity so we don't fling on unanchor
            RootPart.AssemblyLinearVelocity = Vector3.zero
            RootPart.AssemblyAngularVelocity = Vector3.zero
            RootPart.Anchored = State.OriginalAnchored
        end)
    end
end

local function Cleanup(Character, Completed)
    local State = ActiveTweens[Character]
    if not State then
        return
    end
    ActiveTweens[Character] = nil

    Disconnect(State)
    Restore(State)

    if State.Callback then
        task.spawn(State.Callback, Completed)
    end
end

function CharacterTweener.Cancel(Character)
    if Character then
        Cleanup(Character, false)
    else
        local Snapshot = {}
        for Char in pairs(ActiveTweens) do
            table.insert(Snapshot, Char)
        end
        for _, Char in Snapshot do
            Cleanup(Char, false)
        end
    end
end

function CharacterTweener.IsTweening(Character)
    if Character then
        return ActiveTweens[Character] ~= nil
    end
    return next(ActiveTweens) ~= nil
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
    -- Signatures:
    --   Tween(Character, Target, Speed, Options?)
    --   Tween(Target, Speed, Options?)
    -- Options = {
    --   KeepRotation?: boolean,   -- true = only move position, ignore CFrame rotation
    --   EasingStyle?: string|fn,  -- "Linear" | "Quad" | "Cubic" | "Sine" | custom fn
    --   OnComplete?: (boolean) -> (), -- called with true on finish, false on cancel
    -- }

    local Character, Target, Speed, Options

    if typeof(A) == "Instance" and A:IsA("Model") then
        Character = A
        Target = B
        Speed = C
        Options = D
    else
        Target = A
        Speed = B
        Options = C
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

    local TargetPos, TargetRotCFrame
    if typeof(Target) == "CFrame" then
        TargetPos = Target.Position
        TargetRotCFrame = Target - Target.Position -- rotation-only CFrame
    elseif typeof(Target) == "Vector3" then
        TargetPos = Target
        TargetRotCFrame = nil
    else
        warn("[CharacterTweener] Target must be CFrame or Vector3")
        return nil
    end

    -- Vector3 -> keep rotation. CFrame -> respect rotation unless overridden.
    local KeepRotation = Options.KeepRotation
    if KeepRotation == nil then
        KeepRotation = (TargetRotCFrame == nil)
    end

    -- Cancel any existing tween on this character first
    Cleanup(Character, false)

    local StartCFrame = RootPart.CFrame
    local StartPos = StartCFrame.Position
    local StartRotCFrame = StartCFrame - StartPos

    local FinalRotCFrame = KeepRotation and StartRotCFrame or (TargetRotCFrame or StartRotCFrame)

    local State = {
        Humanoid = Humanoid,
        RootPart = RootPart,
        OriginalAnchored = RootPart.Anchored,
        OriginalAutoRotate = Humanoid.AutoRotate,
        OriginalPlatformStand = Humanoid.PlatformStand,
        Connections = {},
        Connection = nil,
        Callback = Options.OnComplete,
    }
    ActiveTweens[Character] = State

    -- Freeze the character: anchored root = no physics at all
    RootPart.Anchored = true
    Humanoid.AutoRotate = false
    Humanoid.PlatformStand = true
    pcall(function()
        Humanoid.EvaluateStateMachine = false
    end)

    -- Duration from speed (rotation folded in so turns don't snap)
    local Distance = (TargetPos - StartPos).Magnitude
    local Angle = math.acos(math.clamp(StartRotCFrame.LookVector:Dot(FinalRotCFrame.LookVector), -1, 1))
    local RotationDistance = Angle * 4
    local EffectiveDistance = math.max(Distance, RotationDistance)
    local Duration = math.max(EffectiveDistance / Speed, 0.05)

    local Easing = GetEasing(Options.EasingStyle)
    local StartTime = os.clock()

    table.insert(
        State.Connections,
        Humanoid.Died:Connect(function()
            Cleanup(Character, false)
        end)
    )
    table.insert(
        State.Connections,
        Character.AncestryChanged:Connect(function()
            if not Character:IsDescendantOf(game) then
                Cleanup(Character, false)
            end
        end)
    )
    table.insert(
        State.Connections,
        RootPart.AncestryChanged:Connect(function()
            if not RootPart:IsDescendantOf(game) then
                Cleanup(Character, false)
            end
        end)
    )

    -- Heartbeat-driven interpolation = smooth, per-frame, no TweenService overhead
    State.Connection = RunService.Heartbeat:Connect(function()
        local Elapsed = os.clock() - StartTime
        local Alpha = math.clamp(Elapsed / Duration, 0, 1)
        local Eased = Easing(Alpha)

        local Pos = StartPos:Lerp(TargetPos, Eased)
        local Rot = KeepRotation and StartRotCFrame or StartRotCFrame:Lerp(FinalRotCFrame, Eased)

        RootPart.CFrame = CFrame.new(Pos) * Rot

        if Alpha >= 1 then
            Cleanup(Character, true)
        end
    end)

    return Duration
end

return CharacterTweener
