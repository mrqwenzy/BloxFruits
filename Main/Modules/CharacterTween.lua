-- CharacterTweener
-- Constant-speed character tweening.
-- Position is written in PostSimulation (after physics) so the engine can't
-- nudge the root off the path. PlatformStand suppresses Humanoid movement
-- forces during the tween and is restored afterward.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local CharacterTweener = {}

local Active = {} -- [Model] = Session
local Loop = nil
local Pending = {} -- finished this frame: { {Character, Completed}, ... }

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

    local Humanoid = Session.Humanoid
    if Humanoid and Humanoid.Parent then
        Humanoid.PlatformStand = Session.WasPlatformStand
    end

    local RootPart = Session.RootPart
    if RootPart and RootPart.Parent then
        RootPart.AssemblyLinearVelocity = Vector3.zero
        RootPart.AssemblyAngularVelocity = Vector3.zero
    end

    StopLoopIfIdle()
end

-- Ends the current motion. Callback runs first; if it starts a new tween the
-- session continues, otherwise it is released.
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
    local Now = os.clock()

    -- Pass 1: write positions. No table allocation, no structural changes to Active.
    for Character, Session in Active do
        local Motion = Session.Motion
        if not Motion then
            continue
        end

        local RootPart = Session.RootPart
        if not RootPart.Parent or not Character.Parent then
            table.insert(Pending, { Character, false })
            continue
        end

        local Alpha = Motion.Duration > 0 and math.min((Now - Motion.StartTime) / Motion.Duration, 1) or 1
        local Pos = Motion.StartPos:Lerp(Motion.TargetPos, Alpha)
        local Rot = Motion.NeedsRotation and Motion.StartRot:Lerp(Motion.FinalRot, Alpha) or Motion.StartRot

        RootPart.CFrame = CFrame.new(Pos) * Rot
        RootPart.AssemblyLinearVelocity = Vector3.zero
        RootPart.AssemblyAngularVelocity = Vector3.zero

        if Alpha >= 1 then
            table.insert(Pending, { Character, true })
        end
    end

    -- Pass 2: resolve finished/interrupted motions outside the iteration.
    for i = 1, #Pending do
        local Entry = Pending[i]
        Finish(Entry[1], Entry[2])
        Pending[i] = nil
    end
end

local function EnsureLoop()
    if not Loop then
        Loop = RunService.PostSimulation:Connect(Step)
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

    -- Get or create session (re-tweening just swaps the motion)
    local Session = Active[Character]
    if Session and Session.RootPart ~= RootPart then
        Release(Character, Session)
        Session = nil
    end

    if Session then
        local Old = Session.Motion
        Session.Motion = nil
        if Old and Old.Callback then
            pcall(Old.Callback, false)
        end
    else
        Session = {
            RootPart = RootPart,
            Humanoid = Humanoid,
            WasPlatformStand = Humanoid.PlatformStand,
            Connections = {},
            Motion = nil,
        }
        Active[Character] = Session

        -- Stop the Humanoid from applying its own movement forces during the tween
        Humanoid.PlatformStand = true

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

    local StartCFrame = RootPart.CFrame
    local StartPos = StartCFrame.Position
    local StartRot = StartCFrame - StartPos
    local FinalRot = KeepRotation and StartRot or (TargetRot or StartRot)

    local Offset = TargetPos - StartPos
    local Distance = Offset.Magnitude

    local Duration
    if Distance > 1e-6 then
        Duration = Distance / Speed
    else
        local Angle = math.acos(math.clamp(StartRot.LookVector:Dot(FinalRot.LookVector), -1, 1))
        Duration = (Angle * 4) / Speed
    end

    Session.Motion = {
        StartPos = StartPos,
        TargetPos = TargetPos,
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
