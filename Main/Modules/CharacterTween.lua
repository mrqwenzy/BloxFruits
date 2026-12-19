-- CharacterTweener
-- High-quality character movement tweening module.
--  - Accepts CFrame or Vector3 target
--  - Speed in studs/sec (rotation folded in)
--  - Auto-detects the local character when none is passed
--  - Cancels conflicting tweens, restores humanoid state, disconnects on
--    death / destruction / root removal / completion

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local CharacterTweener = {}

local ActiveStates = {} -- [Model] = { Tween, Connections, Humanoid, RootPart, OriginalAutoRotate, OriginalPlatformStand }

local function DisconnectAll(Connections)
    for _, Connection in Connections do
        Connection:Disconnect()
    end
    table.clear(Connections)
end

local function Cleanup(Character)
    local State = ActiveStates[Character]
    if not State then
        return
    end

    ActiveStates[Character] = nil

    if State.Tween then
        pcall(function()
            State.Tween:Cancel()
        end)
    end

    DisconnectAll(State.Connections)

    local Humanoid = State.Humanoid
    if Humanoid and Humanoid.Parent then
        Humanoid.AutoRotate = State.OriginalAutoRotate
        Humanoid.PlatformStand = State.OriginalPlatformStand
    end
end

function CharacterTweener.Cancel(Character)
    if Character then
        Cleanup(Character)
    else
        for Char in pairs(ActiveStates) do
            Cleanup(Char)
        end
    end
end

function CharacterTweener.IsTweening(Character)
    if Character then
        return ActiveStates[Character] ~= nil
    end
    return next(ActiveStates) ~= nil
end

local function ResolveCharacter(Character)
    if Character and typeof(Character) == "Instance" and Character:IsA("Model") and Character.Parent then
        return Character
    end
    local LocalPlayer = Players.LocalPlayer
    if LocalPlayer then
        local Char = LocalPlayer.Character
        if Char and Char.Parent then
            return Char
        end
    end
    return nil
end

function CharacterTweener.Tween(A, B, C, D)
    -- Supports:
    --   Tween(Character, Target, Speed, EasingStyle?)
    --   Tween(Target, Speed, EasingStyle?)
    local Character, Target, Speed, EasingStyle

    if typeof(A) == "Instance" and A:IsA("Model") then
        Character = A
        Target = B
        Speed = C
        EasingStyle = D
    else
        Target = A
        Speed = B
        EasingStyle = C
    end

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

    local TargetCFrame
    if typeof(Target) == "CFrame" then
        TargetCFrame = Target
    elseif typeof(Target) == "Vector3" then
        local Current = RootPart.CFrame
        TargetCFrame = CFrame.new(Target) * (Current - Current.Position)
    else
        warn("[CharacterTweener] Target must be CFrame or Vector3")
        return nil
    end

    -- Kill any conflicting tween first
    Cleanup(Character)

    Speed = Speed or 50
    if Speed <= 0 then
        warn("[CharacterTweener] Speed must be > 0")
        return nil
    end

    -- Time from speed. Rotation is folded in so rotation-only tweens still look smooth.
    local CurrentCFrame = RootPart.CFrame
    local PositionDistance = (TargetCFrame.Position - CurrentCFrame.Position).Magnitude
    local Angle = math.acos(math.clamp(CurrentCFrame.LookVector:Dot(TargetCFrame.LookVector), -1, 1))
    local RotationDistance = Angle * 4 -- 1 radian ≈ 4 studs
    local EffectiveDistance = math.max(PositionDistance, RotationDistance)
    local Time = math.max(EffectiveDistance / Speed, 0.05)

    local State = {
        Tween = nil,
        Connections = {},
        Humanoid = Humanoid,
        RootPart = RootPart,
        OriginalAutoRotate = Humanoid.AutoRotate,
        OriginalPlatformStand = Humanoid.PlatformStand,
    }
    ActiveStates[Character] = State

    Humanoid.AutoRotate = false
    Humanoid.PlatformStand = true

    local TweenInfo = TweenInfo.new(Time, EasingStyle or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
    local Tween = TweenService:Create(RootPart, TweenInfo, { CFrame = TargetCFrame })
    State.Tween = Tween

    table.insert(
        State.Connections,
        Humanoid.Died:Connect(function()
            Cleanup(Character)
        end)
    )

    table.insert(
        State.Connections,
        Character.AncestryChanged:Connect(function()
            if not Character:IsDescendantOf(game) then
                Cleanup(Character)
            end
        end)
    )

    table.insert(
        State.Connections,
        RootPart.AncestryChanged:Connect(function()
            if not RootPart:IsDescendantOf(game) then
                Cleanup(Character)
            end
        end)
    )

    table.insert(
        State.Connections,
        Tween.Completed:Connect(function()
            if ActiveStates[Character] == State then
                Cleanup(Character)
            end
        end)
    )

    Tween:Play()

    return Tween, Time
end

return CharacterTweener
