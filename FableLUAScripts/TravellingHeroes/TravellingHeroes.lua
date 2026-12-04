-- TravellingHeroes.lua
-- Main quest script for V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript

Quest = nil

local QUEST_NAME = "V_TravellingHeroes"
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local TH_THUNDER_CONV = {
    { speaker = "TH_ThunderGirl", dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_10",  actor = "Girl",    anim = "CS_JUMP_CHEER",                                delay = 0.0 },
    { speaker = "TH_ThunderBoy",  dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_20",  actor = "Thunder", anim = "CS_FLEX_MUSCLES",                              delay = 1.0 },
    { speaker = "TH_ThunderGirl", dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_30",  actor = "Boy",     anim = "SCRIPT_CHEER_1",                               delay = 0.0 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_40",  actor = "Thunder", anim = "CS_SAD_04",                                    delay = 2.0 },
    { speaker = "TH_ThunderGirl", dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_50",  actor = "Girl",    anim = "STANDARD_POINT",                               delay = 0.0 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_60",  actor = "Girl",    anim = "ST_LISTENING",                                 delay = 1.0 },
    { speaker = "TH_ThunderBoy",  dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_70",  actor = "Boy",     anim = "ST_OPINION_NEUTRAL_POINT_AT",                  delay = 1.5 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_80",  actor = "Girl",    anim = "BOY_BORED_SHIMMY_01",                          delay = 1.0 },
    { speaker = "TH_ThunderBoy",  dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_90",  actor = "Boy",     anim = "BOY_KICKING_OBJECT_ON_GROUND_01",              delay = 0.0 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_100", actor = "Thunder", anim = "CS_SWAGGER",                                   delay = 0.0 },
    { speaker = "TH_ThunderBoy",  dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_110", actor = "BOY",     anim = "HAVE_HAIR_RUFFLED",                            delay = 0.0 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_120", actor = "Thunder", anim = "CS_NOD",                                       delay = 0.0 },
    { speaker = "TH_ThunderGirl", dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_130", actor = "GIRL",    anim = "ST_OPINION_DISAPPROVAL_POINTING_AWAY_GET_OUT", delay = 0.0 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_140", actor = "Thunder", anim = "CS_HANDS_BEHIND_BACK",                         delay = 0.0 },
    { speaker = "TH_ThunderBoy",  dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_150", actor = "BOY",     anim = "ST_OPINION_NEUTRAL_POINT_AT",                  delay = 3.0 },
    { speaker = "TH_ThunderGirl", dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_160", actor = "GIRL",    anim = "ST_OPINION_RIDICULE_SNIGGER",                  delay = 0.0 },
    { speaker = "TH_Thunder",     dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_170", actor = "Thunder", anim = "CS_CONV_THUNDER_BR2",                          delay = 0.0 },
    { speaker = "TH_ThunderBoy",  dialogue = "TEXT_QST_B14_THUNDER_KIDCHAT_180", actor = "BOY",     anim = "BOY_GAZING_AT_SKY_01",                         delay = 0.0 },
}

local function doConversation(quest, entry)
    local speaker = quest:GetThingWithScriptName(entry.speaker)
    if not speaker or speaker:IsNull() then
        return
    end

    local hero = quest:GetHero()
    local convoId = quest:AddNewConversation(speaker, false, false)
    if hero and not hero:IsNull() then
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, entry.dialogue, speaker, hero, false)
    end

    if entry.actor ~= "NULL" then
        local targetName = nil
        local actorLower = string.lower(entry.actor)
        if actorLower == "thunder" or actorLower == "whisper" then
            targetName = "TH_Thunder"
        elseif actorLower == "boy" then
            targetName = "TH_ThunderBoy"
        elseif actorLower == "girl" then
            targetName = "TH_ThunderGirl"
        end

        if targetName then
            local target = quest:GetThingWithScriptName(targetName)
            if target and not target:IsNull() then
                if not quest:Pause(entry.delay) then
                    quest:RemoveConversation(convoId, false)
                    return
                end
                if not quest:GetStateBool("ThunderSceneStarted") then
                    if target:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) then
                        target:PlayAnimation_NonBlocking(entry.anim, false, true, false, true, false, false, false)
                    end
                end
            end
        end
    end

    while quest:IsConversationActive(convoId)
        and not quest:GetStateBool("ThunderSceneStarted")
        and not quest:GetStateBool("ThunderKidsTalking") do
        if not quest:NewScriptFrame() then
            quest:RemoveConversation(convoId, false)
            return
        end
    end

    quest:RemoveConversation(convoId, false)
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("ThunderKidsTalking", false)
    Quest:SetStateBool("ThunderSceneStarted", false)
    Quest:SetStateBool("ThunderSceneDone", false)
    Quest:SetStateBool("WhisperCutscenePlayed", false)
    Quest:SetStateBool("MazeCutsceneDone", false)
    Quest:SetStateBool("SnowTrollSceneDone", false)
end

function OnPersist(questObject, context)
    Quest = questObject

    local keys = {
        "WhisperCutscenePlayed",
        "ThunderSceneStarted",
        "ThunderSceneDone",
        "MazeCutsceneDone",
        "SnowTrollSceneDone",
    }
    for _, key in ipairs(keys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("TH_ThunderBoy",             "TravellingHeroes/Entities/TH_ThunderBoy")
    Quest:AddEntityBinding("TH_ThunderGirl",            "TravellingHeroes/Entities/TH_ThunderGirl")
    Quest:AddEntityBinding("TH_Maze",                   "TravellingHeroes/Entities/TH_Maze")
    Quest:AddEntityBinding("TH_Thunder",                "TravellingHeroes/Entities/TH_Thunder")
    Quest:AddEntityBinding("TH_Whisper",                "TravellingHeroes/Entities/TH_Whisper")
    Quest:AddEntityBinding("TH_SnowTroll",              "TravellingHeroes/Entities/TH_SnowTroll")
    Quest:AddEntityBinding("TH_Trigger_Bowerstone",     "TravellingHeroes/Entities/TH_Trigger_Bowerstone")
    Quest:AddEntityBinding("TH_Trigger_Guild_Maze",     "TravellingHeroes/Entities/TH_Trigger_Guild_Maze")
    Quest:AddEntityBinding("TH_Trigger_Guild_Rose",     "TravellingHeroes/Entities/TH_Trigger_Guild_Rose")
    Quest:AddEntityBinding("TH_Trigger_Oakvale",        "TravellingHeroes/Entities/TH_Trigger_Oakvale")
    Quest:AddEntityBinding("TH_Trigger_Oakvale_Gossip", "TravellingHeroes/Entities/TH_Trigger_Oakvale_Gossip")
    Quest:AddEntityBinding("TH_MagicBarrier",           "TravellingHeroes/Entities/TH_MagicBarrier")
    Quest:AddEntityBinding("TH_Trigger_NorthernWastes", "TravellingHeroes/Entities/TH_Trigger_NorthernWastes")
    Quest:FinalizeEntityBindings()

    Quest:SetCreatureGeneratorsEnabled("LostBay", false)

    if Quest:NewScriptFrame() and Quest:NewScriptFrame() then
        if Quest:IsRegionLoaded("LostBay") and Quest:GetStateBool("SnowTrollSceneDone") then
            local troll = Quest:GetThingWithScriptName("TH_SnowTroll")
            if not troll or troll:IsNull() or not troll:IsAlive() then
                Quest:SetCreatureGeneratorsEnabled("LostBay", true)
                local hero = Quest:GetHero()
                if hero and not hero:IsNull() then
                    local ent = Quest:GetNearestWithDefName(hero, "REGION_ENTRANCE_POINT")
                    local ext = Quest:GetNearestWithDefName(hero, "REGION_EXIT_POINT")
                    if ent and not ent:IsNull() then Quest:SetRegionEntranceAsActive(ent, true) end
                    if ext and not ext:IsNull() then Quest:SetRegionExitAsActive(ext, true) end
                end
            end
        end
    end
end

function ThunderChatter(questObject)
    Quest = questObject
    local convIndex = 1

    while not Quest:GetStateBool("ThunderSceneStarted") do
        if not Quest:NewScriptFrame() then
            return
        end

        while Quest:GetStateBool("ThunderKidsTalking") do
            if not Quest:NewScriptFrame() then
                return
            end
        end

        doConversation(Quest, TH_THUNDER_CONV[convIndex])
        convIndex = convIndex + 1
        if convIndex > #TH_THUNDER_CONV then
            convIndex = 1
        end
    end
end
