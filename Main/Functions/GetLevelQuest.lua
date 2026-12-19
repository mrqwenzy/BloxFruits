local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Quests = require(ReplicatedStorage:WaitForChild("Quests"))

-- A boss stage is one whose Task has a single entry with a count of 1.
-- Also honors explicit Stage.Boss / Stage.IsBoss flags if present.
local function IsBossStage(Stage: any): boolean
    if type(Stage) ~= "table" then
        return false
    end
    if Stage.Boss == true or Stage.IsBoss == true then
        return true
    end

    local Task = Stage.Task
    if type(Task) ~= "table" then
        return false
    end

    local Entries = 0
    local FirstCount = nil
    for _, Count in pairs(Task) do
        Entries += 1
        if Entries == 1 then
            FirstCount = tonumber(Count)
        else
            return false -- multiple mob entries => not a boss stage
        end
    end

    return Entries == 1 and FirstCount == 1
end

-- Returns:
--   QuestKey   (string, PascalCase key e.g. "JungleQuest")
--   StageNum   (number, 1-based index of the stage)
--   StageData  (table, the raw stage entry)
--   MobName    (string, task key e.g. "Monkey")
--   Count      (number, how many to kill)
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

    if not BestStageData then
        return nil, nil, nil, nil, nil
    end

    -- First task entry becomes the primary mob
    local MobName, Count = nil, nil
    if type(BestStageData.Task) == "table" then
        for Name, C in pairs(BestStageData.Task) do
            MobName = Name
            Count = tonumber(C) or C
            break
        end
    end

    return BestQuest, BestStageNum, BestStageData, MobName, Count
end

-- local QuestKey, StageNum, StageData, MobName, Count = GetCurrentQuest(15)

return GetCurrentQuest
