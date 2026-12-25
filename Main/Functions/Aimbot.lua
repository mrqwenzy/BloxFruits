local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local mouse = LP:GetMouse()

local MAX_DIST = 1000

getgenv().MouseRedirect = getgenv().MouseRedirect or {
    active = false,
    origIndex = nil,
    hookFn = nil,
}

local state = getgenv().MouseRedirect

local function closest()
    local myChar = LP.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then
        return
    end

    local myPos = myRoot.Position
    local bestPlayer, bestRoot, bestDist = nil, nil, MAX_DIST

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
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
    if self == mouse and state.active and not checkcaller() then
        local player, root = closest()
        if root then
            if key == "Hit" then
                return CFrame.new(mouse.Origin.Position, root.Position)
            elseif key == "Target" then
                return player.Character
            elseif key == "UnitRay" then
                local origin = mouse.Origin.Position
                return Ray.new(origin, (root.Position - origin).Unit)
            elseif key == "X" or key == "Y" then
                local cam = workspace.CurrentCamera
                local screenPos, onScreen = cam:WorldToViewportPoint(root.Position)
                if onScreen then
                    if key == "X" then
                        return math.floor(screenPos.X)
                    else
                        return math.floor(screenPos.Y)
                    end
                end
            end
        end
    end
    return state.origIndex(self, key)
end

local function disconnect()
    if state.active and state.origIndex then
        hookmetamethod(mouse, "__index", state.origIndex)
        state.active = false
        state.origIndex = nil
        state.hookFn = nil
    end
end

local function connect()
    state.origIndex = hookmetamethod(mouse, "__index", onMouseIndex)
    state.hookFn = onMouseIndex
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
end

getgenv().setMouseRedirect = setMouseRedirect

return setMouseRedirect
