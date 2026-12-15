local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ValidLimbNames = {
	RightUpperArm = true,
	RightLowerArm = true,
	RightHand = true,
	RightUpperLeg = true,
	RightLowerLeg = true,
	RightFoot = true,
	LeftUpperArm = true,
	LeftLowerArm = true,
	LeftHand = true,
	LeftUpperLeg = true,
	LeftLowerLeg = true,
	LeftFoot = true,
	UpperTorso = true,
	LowerTorso = true,
	Torso = true,
	Head = true,
	ModelHitbox = true,
}

local LimbPriority = {
	"ModelHitbox",
	"Head",
	"UpperTorso",
	"Torso",
	"LowerTorso",
	"RightHand",
	"LeftHand",
	"RightUpperArm",
	"LeftUpperArm",
	"RightLowerArm",
	"LeftLowerArm",
	"RightUpperLeg",
	"LeftUpperLeg",
	"RightLowerLeg",
	"LeftLowerLeg",
	"RightFoot",
	"LeftFoot",
}

local RegisterHitEvent
local HitThread
local InitError
local Sending = false

local function Initialize()
	local Ok, Err = pcall(function()
		local Net = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Net"))
		RegisterHitEvent = Net:RemoteEvent("RegisterHit", true)
		assert(RegisterHitEvent and type(RegisterHitEvent.FireServer) == "function", "RegisterHit remote unavailable")

		HitThread = coroutine.create(function()
			local Token = tostring(Players.LocalPlayer.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)

			RegisterHitEvent:FireServer(Token)

			while true do
				local TargetLimb, HitData = coroutine.yield()
				RegisterHitEvent:FireServer(TargetLimb, HitData, nil, Token)
			end
		end)

		local Started, StartError = coroutine.resume(HitThread)
		assert(Started, StartError)
	end)

	if not Ok then
		InitError = tostring(Err)
		warn("[Qwenzy] Hitter initialization failed: " .. InitError)
	end
end

task.defer(Initialize)

local function AddTargetPart(Target, Parts, Seen)
	if typeof(Target) ~= "Instance" then
		return
	end

	if Target:IsA("BasePart") then
		if ValidLimbNames[Target.Name] and not Seen[Target] then
			Seen[Target] = true
			table.insert(Parts, Target)
		end
		return
	end

	if not Target:IsA("Model") then
		return
	end

	for _, LimbName in ipairs(LimbPriority) do
		local Part = Target:FindFirstChild(LimbName, true)
		if Part and Part:IsA("BasePart") and not Seen[Part] then
			Seen[Part] = true
			table.insert(Parts, Part)
			return
		end
	end
end




local function SendHit(Target)
	if not RegisterHitEvent or not HitThread then
		return false, InitError or "Hitter is still initializing."
	end
	if coroutine.status(HitThread) ~= "suspended" then
		return false, "Hit registration thread is unavailable."
	end
	if Sending then
		return false, "Hit registration is busy."
	end

	local Parts = {}
	local Seen = {}
	if typeof(Target) == "table" then
		for _, Item in ipairs(Target) do
			AddTargetPart(type(Item) == "table" and Item.Model or Item, Parts, Seen)
		end
	else
		AddTargetPart(Target, Parts, Seen)
	end

	if #Parts == 0 then
		return false, "No supported hit parts found on target."
	end

	Sending = true
	for _, Part in ipairs(Parts) do
		local Ok, Err = pcall(RegisterHitEvent.FireServer, RegisterHitEvent, Part)
		if not Ok then
			Sending = false
			return false, tostring(Err)
		end
	end

	local PrimaryPart = table.remove(Parts, 1)
	task.wait()

	local Resumed, ResumeError = coroutine.resume(HitThread, PrimaryPart, Parts)
	Sending = false
	if not Resumed then
		warn("[Qwenzy] Hit registration failed: " .. tostring(ResumeError))
		return false, tostring(ResumeError)
	end
	return true
end

return {
	SendHit = SendHit,
}
