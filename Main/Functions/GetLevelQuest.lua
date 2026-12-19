local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Quests = require(ReplicatedStorage:WaitForChild("Quests"))

local function IsBossStage(Stage: any): boolean
    if type(Stage) ~= "table" or type(Stage.Task) ~= "table" then
        return false
    end
    for _, Count in pairs(Stage.Task) do
        if Count == 1 then
            return true
        end
    end
    return false
end

local function GetCurrentQuest(Level: number)
    local BestQuest = nil
    local BestStageNum = nil
    local BestStageData = nil
    local BestReq = -math.huge

    for QuestKey, Stages in pairs(Quests) do
        if type(Stages) == "table" and type(Stages.MeetsRequirements) ~= "function" then
            for StageNum, Stage in ipairs(Stages) do
                if
                    type(Stage) == "table"
                    and type(Stage.MeetsRequirements) ~= "function"
                    and not IsBossStage(Stage)
                then
                    local Req = Stage.LevelReq or 0
                    if Req <= Level and Req > BestReq then
                        BestReq = Req
                        BestQuest = QuestKey
                        BestStageNum = StageNum
                        BestStageData = Stage
                    end
                end
            end
        end
    end

    return BestQuest, BestStageNum, BestStageData
end

return GetCurrentQuest
