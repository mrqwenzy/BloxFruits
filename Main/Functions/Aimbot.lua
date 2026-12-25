local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer
local mouse = LP:GetMouse()

local MAX_DIST = 1000
local UPDATE_HZ = 60

local prev = getgenv().MouseRedirect
if prev and prev.active and prev.mouseOrigIndex then
    pcall(function()
        hookmetamethod(mouse, "__index", prev.mouseOrigIndex)
    end)
    if prev.camRef and prev.camOrigIndex then
        pcall(function()
            hookmetamethod(prev.camRef, "__index", prev.camOrigIndex)
        end)
    end
end

local state = {
    active = false,
    mouseOrigIndex = nil,
    camOrigIndex = nil,
    camRef = nil,
    mouseHookFn = nil,
    camHookFn = nil,
    heartbeat = nil,
    cache = { player = nil, root = nil, valid = false },
}

getgenv().MouseRedirect = state

local function getCamera()
    return workspace.CurrentCamera
end

local function getMyRoot()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function isAlive(character)
    if not character then
        return false
    end
    local hum = character:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

local function refreshCache()
    local myRoot = getMyRoot()
    if not myRoot then
        state.cache.player = nil
        state.cache.root = nil
        state.cache.valid = false
        return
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

    state.cache.player = bestPlayer
    state.cache.root = bestRoot
    state.cache.valid = bestRoot ~= nil
end

local function getTarget()
    if state.cache.valid and state.cache.root and state.cache.root.Parent then
        return state.cache.player, state.cache.root
    end
    refreshCache()
    if state.cache.valid then
        return state.cache.player, state.cache.root
    end
    return nil, nil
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
        local originPos = origin and origin.Position or getCamera().CFrame.Position
        return CFrame.new(originPos, root.Position)
    elseif key == "Target" then
        return player.Character
    elseif key == "UnitRay" then
        local origin = state.mouseOrigIndex(self, "Origin")
        local originPos = origin and origin.Position or getCamera().CFrame.Position
        local dir = root.Position - originPos
        if dir.Magnitude < 1e-3 then
            return state.mouseOrigIndex(self, key)
        end
        return Ray.new(originPos, dir.Unit)
    elseif key == "X" or key == "Y" then
        local cam = getCamera()
        if cam then
            local screenPos, onScreen = cam:WorldToViewportPoint(root.Position)
            if onScreen then
                return key == "X" and math.floor(screenPos.X) or math.floor(screenPos.Y)
            end
        end
    end

    return state.mouseOrigIndex(self, key)
end

local function onCamIndex(self, key)
    if self ~= state.camRef or not state.active or checkcaller() then
        return state.camOrigIndex(self, key)
    end

    if key == "CFrame" then
        local real = state.camOrigIndex(self, key)
        local _, root = getTarget()
        if root then
            local pos = real.Position
            if (root.Position - pos).Magnitude >= 1e-3 then
                return CFrame.new(pos, root.Position)
            end
        end
        return real
    end

    return state.camOrigIndex(self, key)
end

local function disconnect()
    if state.heartbeat then
        state.heartbeat:Disconnect()
        state.heartbeat = nil
    end
    if state.mouseOrigIndex and state.mouseHookFn then
        hookmetamethod(mouse, "__index", state.mouseOrigIndex)
        state.mouseOrigIndex = nil
        state.mouseHookFn = nil
    end
    if state.camRef and state.camOrigIndex and state.camHookFn then
        hookmetamethod(state.camRef, "__index", state.camOrigIndex)
        state.camOrigIndex = nil
        state.camHookFn = nil
        state.camRef = nil
    end
    state.active = false
    state.cache.valid = false
    state.cache.player = nil
    state.cache.root = nil
end

local function connect()
    state.mouseOrigIndex = hookmetamethod(mouse, "__index", onMouseIndex)
    state.mouseHookFn = onMouseIndex

    local cam = getCamera()
    if cam then
        state.camRef = cam
        state.camOrigIndex = hookmetamethod(cam, "__index", onCamIndex)
        state.camHookFn = onCamIndex
    end

    refreshCache()

    local accum = 0
    local step = 1 / UPDATE_HZ
    state.heartbeat = RunService.Heartbeat:Connect(function(dt)
        accum = accum + dt
        if accum >= step then
            accum = 0
            refreshCache()
        end
    end)

    state.active = true
end

local function setMouseRedirect(enabled)
    enabled = not not enabled
    if enabled then
        if state.active then
            disconnect()
        end
        connect()
    else
        disconnect()
    end
    return state.active
end

return setMouseRedirect
