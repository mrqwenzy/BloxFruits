-- CharacterTweener
-- Constant-speed character tweening module.
--  - Accepts CFrame or Vector3 target
--  - Speed in studs/sec, GUARANTEED constant (position = Start + Dir * Speed * elapsed)
--  - Auto-detects the local character
--  - Anchors the root part + zeroes velocity -> no flinging, no spinning
--  - Heartbeat-driven, time-based (frame hitches don't change the speed)
--  - Cleans up on death / removal / cancel / completion

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local CharacterTweener = {}

local ActiveTweens = {} -- [Model] = State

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
            Humanoid.EvaluateStateMachine = State.OriginalEvaluateStateMachine
        end)
    end

    if RootPart and RootPart.Parent then
        pcall(function()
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
    --   KeepRotation?: boolean,       -- true = only move position, ignore CFrame rotation
    --   OnComplete?: (boolean) -> (), -- called with true on finish, false on cancel
    -- }
    -- Movement is always constant speed (no easing), so Speed is exact.
    -- Returns the duration in seconds (Distance / Speed).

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
        TargetRotCFrame = Target - Target.Position
    elseif typeof(Target) == "Vector3" then
        TargetPos = Target
        TargetRotCFrame = nil
    else
        warn("[CharacterTweener] Target must be CFrame or Vector3")
        return nil
    end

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
        OriginalEvaluateStateMachine = Humanoid.EvaluateStateMachine,
        Connections = {},
        Connection = nil,
        Callback = Options.OnComplete,
    }
    ActiveTweens[Character] = State

    -- Freeze the character: anchored root = no physics at all
    RootPart.Anchored = true
    RootPart.AssemblyLinearVelocity = Vector3.zero
    RootPart.AssemblyAngularVelocity = Vector3.zero
    Humanoid.AutoRotate = false
    Humanoid.PlatformStand = true
    pcall(function()
        Humanoid.EvaluateStateMachine = false
    end)

    -- Duration is derived ONLY from distance and speed, so speed is exact.
    -- Rotation just follows the same progress. If there's no movement at all
    -- (pure rotation), fall back to a rotation-based duration.
    local Offset = TargetPos - StartPos
    local Distance = Offset.Magnitude
    local Direction = Distance > 1e-6 and Offset / Distance or Vector3.zero

    local Duration
    if Distance > 1e-6 then
        Duration = Distance / Speed
    else
        local Angle = math.acos(math.clamp(StartRotCFrame.LookVector:Dot(FinalRotCFrame.LookVector), -1, 1))
        Duration = (Angle * 4) / Speed
    end

    local NeedsRotation = not KeepRotation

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

    -- Nothing to do: finish immediately
    if Duration <= 0 then
        RootPart.CFrame = CFrame.new(TargetPos) * FinalRotCFrame
        Cleanup(Character, true)
        return 0
    end

    local StartTime = os.clock()

    State.Connection = RunService.Heartbeat:Connect(function()
        local Elapsed = os.clock() - StartTime

        -- Constant speed: traveled distance = Speed * time, clamped to the target
        local Traveled = math.min(Speed * Elapsed, Distance)
        local Pos = StartPos + Direction * Traveled

        local Alpha = math.clamp(Elapsed / Duration, 0, 1)
        local Rot = NeedsRotation and StartRotCFrame:Lerp(FinalRotCFrame, Alpha) or StartRotCFrame

        RootPart.CFrame = CFrame.new(Pos) * Rot

        if Alpha >= 1 then
            -- Land exactly on the target
            RootPart.CFrame = CFrame.new(TargetPos) * FinalRotCFrame
            Cleanup(Character, true)
        end
    end)

    return Duration
end

return CharacterTweener
