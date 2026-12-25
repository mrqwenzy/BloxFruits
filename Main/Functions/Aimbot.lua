local Players = game:GetService("Players")

local LP = Players.LocalPlayer
local mouse = LP:GetMouse()

local MAX_DIST = 1000

local prev = getgenv().MouseRedirect
if prev and prev.active and prev.mouseOrigIndex then
    pcall(hookmetamethod, mouse, "__index", prev.mouseOrigIndex)
end

local state = {
    active = false,
    mouseOrigIndex = nil,
    mouseHookFn = nil,
}

getgenv().MouseRedirect = state

local function isAlive(character)
    if not character then
        return false
    end
    local hum = character:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

local function getTarget()
    local myChar = LP.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then
        return nil, nil
    end

    local myPos = myRoot.Position
    local bestPlayer, bestRoot, bestDist = nil, nil, MAX_DIST

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isAlive(p.Character) then
            local r = p.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local d = (r.Position - myPos).Magnitude
                if d < bestDist then
                    bestDist, bestPlayer, bestRoot = d, p, r
                end
            end
        end
    end

    return bestPlayer, bestRoot
end

local function onMouseIndex(self, key)
    if self ~= mouse or not state.active or checkcaller() then
        return state.mouseOrigIndex(self, key)
    end

    local player, root = getTarget()
    if not root then
        return state.mouseOrigIndex(self, key)
    end

    if key == "Hit" then
        local origin = state.mouseOrigIndex(self, "Origin")
        local originPos = origin and origin.Position or workspace.CurrentCamera.CFrame.Position
        return CFrame.new(originPos, root.Position)
    elseif key == "Target" then
        return player.Character
    elseif key == "UnitRay" then
        local origin = state.mouseOrigIndex(self, "Origin")
        local originPos = origin and origin.Position or workspace.CurrentCamera.CFrame.Position
        local dir = root.Position - originPos
        if dir.Magnitude < 1e-3 then
            return state.mouseOrigIndex(self, key)
        end
        return Ray.new(originPos, dir.Unit)
    elseif key == "X" or key == "Y" then
        local cam = workspace.CurrentCamera
        if cam then
            local screenPos, onScreen = cam:WorldToViewportPoint(root.Position)
            if onScreen then
                return key == "X" and math.floor(screenPos.X) or math.floor(screenPos.Y)
            end
        end
    end

    return state.mouseOrigIndex(self, key)
end

local function disconnect()
    if state.mouseOrigIndex and state.mouseHookFn then
        pcall(hookmetamethod, mouse, "__index", state.mouseOrigIndex)
        state.mouseOrigIndex = nil
        state.mouseHookFn = nil
    end
    state.active = false
end

local function connect()
    local ok, orig = pcall(hookmetamethod, mouse, "__index", onMouseIndex)
    if not ok then
        return false
    end
    state.mouseOrigIndex = orig
    state.mouseHookFn = onMouseIndex
    state.active = true
    return true
end

local function setMouseRedirect(enabled)
    enabled = not not enabled
    if enabled then
        if state.active then
            disconnect()
        end
        return connect()
    else
        disconnect()
        return false
    end
end

getgenv().setMouseRedirect = setMouseRedirect

return setMouseRedirect
