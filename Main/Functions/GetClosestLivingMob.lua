local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function FindClosestLiveMob(MobName: string, FromPos: Vector3?): Model?
    local Character = Players.LocalPlayer and Players.LocalPlayer.Character
    local Origin = FromPos or (Character and Character:GetPivot().Position)
    if not Origin then
        return nil
    end

    local ClosestMob: Model? = nil
    local ClosestDist = math.huge

    local function Consider(Inst: Instance)
        if not Inst:IsA("Model") or Inst.Name ~= MobName then
            return
        end
        local Humanoid = Inst:FindFirstChildOfClass("Humanoid")
        if not Humanoid or Humanoid.Health <= 0 then
            return
        end -- skip dead
        local Dist = (Inst:GetPivot().Position - Origin).Magnitude
        if Dist < ClosestDist then
            ClosestDist = Dist
            ClosestMob = Inst
        end
    end

    if workspace.Enemies then
        for _, Child in workspace.Enemies:GetChildren() do
            Consider(Child)
        end
    end
    -- also direct children of ReplicatedStorage (your original fallback)
    for _, Child in ReplicatedStorage:GetChildren() do
        Consider(Child)
    end

    return ClosestMob
end

return FindClosestLiveMob
