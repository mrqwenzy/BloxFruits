local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage:WaitForChild("Quests"))

local function GetCurrentQuest(Level: number)
    local BestQuest = nil
    local BestStageNum = nil
    local BestStageData = nil
    local BestReq = -math.huge

    for QuestKey, Stages in pairs(Quests) do
        if type(Stages) == "table" and type(Stages.MeetsRequirements) ~= "function" then
            for StageNum, Stage in ipairs(Stages) do
                if type(Stage) == "table" and type(Stage.MeetsRequirements) ~= "function" then
                    local Req = Stage.LevelReq or 0
                    if Req <= Level and Req > BestReq then
                        BestReq = Req
                        BestQuest = QuestKey -- PascalCase key, e.g. "JungleQuest"
                        BestStageNum = StageNum -- 1-based
                        BestStageData = Stage
                    end
                end
            end
        end
    end

    return BestQuest, BestStageNum, BestStageData
end

return GetCurrentQuest
