local RunService = game:GetService("RunService")
local LerpPartConnections = {}
local function LerpPart(Part, TargetPart)
    if LerpPartConnections[Part] then
        LerpPartConnections[Part]:Disconnect()
        LerpPartConnections[Part] = nil
    end

    local Speed = 12
    local Connection

    Connection = RunService.Heartbeat:Connect(function(DeltaTime)
        if not Part.Parent or not TargetPart.Parent then
            Connection:Disconnect()
            LerpPartConnections[Part] = nil
            return
        end

        local Target = TargetPart.CFrame
        local Alpha = 1 - math.exp(-Speed * DeltaTime)

        Part.CFrame = Part.CFrame:Lerp(Target, Alpha)

        if (Part.Position - Target.Position).Magnitude < 0.05 then
            Part.CFrame = Target
            Connection:Disconnect()
            LerpPartConnections[Part] = nil
        end
    end)

    LerpPartConnections[Part] = Connection
end

local function BringMobs(MainTarget, Targets, BringDistance)
    local MainHumr = MainTarget.Model:FindFirstChild("HumanoidRootPart")

    if MainHumr and isnetworkowner(MainHumr) then
        for _, Target in Targets do
            if Target == MainTarget then
                --// skip self
                continue
            end

            local Humr = Target.Model:FindFirstChild("HumanoidRootPart")
            if Humr and isnetworkowner(Humr) then
                --// accepted
                if (Humr.Position - MainHumr.Position).Magnitude <= BringDistance then
                    LerpPart(Humr, MainHumr)
                end
            else
                warn("Not network onwer secondary")
            end
        end
    else
        warn("Not network onwer main")
    end
end
return { BringMobs = BringMobs }
