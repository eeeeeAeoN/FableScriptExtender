-- BeggarAndChild.lua
-- Main quest script for V_BeggarAndChild
-- Port of NScript::CV_BeggarAndChildScript

Quest = nil

local QUEST_NAME = "V_BeggarAndChild"

-- Constants from main.def
local BC_EVIL_MORALITY_LOSS  = -0.01
local BC_GOOD_MORALITY_GAIN  = 0.01

local function showExpressionTutorial(quest)
    local msgKey = quest:IsXbox() and "TEXT_QST_015_TUTORIAL_EXPRESSIONS" or "TEXT_QST_015_TUTORIAL_EXPRESSIONS_PC"
    quest:DisplayGameInfo(msgKey)
    while not quest:MsgIsGameInfoClickedPast() do
        if not quest:NewScriptFrame() then return false end
    end
    quest:SetStateBool("ExpressionTutorialShown", true)
    return true
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("BeggarHit", false)
    Quest:SetStateBool("BeggarLeft", false)
    Quest:SetStateBool("BullyLeft", false)
    Quest:SetStateBool("BullyHit", false)
    Quest:SetStateBool("TaughtBelch", false)
    Quest:SetStateBool("TaughtSneer", false)
    Quest:SetStateBool("TaughtThanks", false)
    Quest:SetStateBool("TaughtBattleCry", false)
    Quest:SetStateBool("BullyHasTaunted", false)
    Quest:SetStateBool("BelchedAtBully", false)
    Quest:SetStateBool("QuestCardGiven", false)
    Quest:SetStateBool("ExpressionTutorialShown", false)

    Quest:SetStateInt("BelchedAtBeggar", 0)

    local tauntTimer = Quest:RegisterTimer()
    local beggarReplyTimer = Quest:RegisterTimer()
    Quest:SetTimer(tauntTimer, 5)
    Quest:SetTimer(beggarReplyTimer, 5)
    Quest:SetStateInt("TauntTimer", tauntTimer)
    Quest:SetStateInt("BeggarReplyTimer", beggarReplyTimer)
end

function OnPersist(questObject, context)
    Quest = questObject

    local boolKeys = {
        "BeggarHit",
        "BeggarLeft",
        "BullyLeft",
        "BullyHit",
        "TaughtBelch",
        "TaughtSneer",
        "TaughtThanks",
        "TaughtBattleCry",
        "BullyHasTaunted",
        "BelchedAtBully",
        "QuestCardGiven",
    }
    for _, key in ipairs(boolKeys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end

    local belchedAtBeggar = Quest:GetStateInt("BelchedAtBeggar") or 0
    belchedAtBeggar = Quest:PersistTransferInt(context, "BelchedAtBeggar", belchedAtBeggar)
    Quest:SetStateInt("BelchedAtBeggar", belchedAtBeggar)
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("LookoutPointBeggar", "BeggarAndChild/Entities/LookoutPointBeggar")
    Quest:AddEntityBinding("BeggarBully",        "BeggarAndChild/Entities/BeggarBully")
    Quest:FinalizeEntityBindings()

    while not Quest:GetStateBool("BeggarHit")
        and not Quest:GetStateBool("BullyHit")
        and not Quest:GetStateBool("BeggarLeft")
        and not Quest:GetStateBool("BullyLeft") do
        if not Quest:NewScriptFrame() then return end
    end

    local bully  = Quest:GetThingWithScriptName("BeggarBully")
    local beggar = Quest:GetThingWithScriptName("LookoutPointBeggar")
    local hero   = Quest:GetHero()

    local actors = {}
    if hero   and not hero:IsNull()   then actors.HERO   = hero end
    if bully  and not bully:IsNull()  then actors.BULLY  = bully end
    if beggar and not beggar:IsNull() then actors.BEGGAR = beggar end

    if Quest:StartCutscene(actors, nil, true) then
        Quest:RunCutscene("CS_BANDB_SETUP", true, false)

        if Quest:GetStateBool("BeggarHit") then
            Quest:RunCutscene("CS_BANDB_BEGGARHIT", true, false)

            if not Quest:GetStateBool("TaughtBelch") and not Quest:GetStateBool("TaughtBattleCry") then
                Quest:RunCutscene("CS_BANDB_BELCH_TEACH", true, false)
                if not Quest:GetStateBool("ExpressionTutorialShown") then
                    if not showExpressionTutorial(Quest) then
                        Quest:EndCutscene()
                        return
                    end
                end
                Quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_BELCH_DUMMY", 2, 10)
            end

            if not Quest:GetStateBool("TaughtSneer") then
                Quest:RunCutscene("CS_BANDB_SNEER_TEACH", true, false)
                if not Quest:GetStateBool("ExpressionTutorialShown") then
                    if not showExpressionTutorial(Quest) then
                        Quest:EndCutscene()
                        return
                    end
                end
                Quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_SNEER_DUMMY", 3, 10)
            end

            Quest:RunCutscene("CS_BANDB_BEGGARLEAVES_2", true, false)
            Quest:GiveHeroMorality(BC_EVIL_MORALITY_LOSS)
        elseif Quest:GetStateBool("BullyHit") then
            Quest:RunCutscene("CS_BANDB_BULLYHIT", true, false)

            if not Quest:GetStateBool("TaughtBelch") and not Quest:GetStateBool("TaughtBattleCry") then
                Quest:RunCutscene("CS_BANDB_BATTLE_TEACH", true, false)
                if not Quest:GetStateBool("ExpressionTutorialShown") then
                    if not showExpressionTutorial(Quest) then
                        Quest:EndCutscene()
                        return
                    end
                end
                Quest:SetPreferredQuickAccessItem("OBJECT_EXPRESSION_FART_DUMMY", 3, 10)
            end

            if not Quest:GetStateBool("TaughtThanks") then
                Quest:RunCutscene("CS_BANDB_THANKS_TEACH", true, false)
            end

            Quest:RunCutscene("CS_BANDB_BULLYLEAVES_2", true, false)
            Quest:GiveHeroMorality(BC_GOOD_MORALITY_GAIN)
        elseif Quest:GetStateBool("BeggarLeft") then
            Quest:RunCutscene("CS_BANDB_BEGGARLEAVES_1", true, false)

            if not Quest:GetStateBool("TaughtSneer") then
                Quest:RunCutscene("CS_BANDB_SNEER_TEACH", true, false)
                if not Quest:GetStateBool("ExpressionTutorialShown") then
                    if not showExpressionTutorial(Quest) then
                        Quest:EndCutscene()
                        return
                    end
                end
            end

            Quest:RunCutscene("CS_BANDB_BEGGARLEAVES_2", true, false)
            Quest:GiveHeroMorality(BC_EVIL_MORALITY_LOSS)
        elseif Quest:GetStateBool("BullyLeft") then
            if Quest:GetStateBool("BelchedAtBully") then
                Quest:RunCutscene("CS_BANDB_BULLYLEAVES_BELCH", true, false)
            else
                Quest:RunCutscene("CS_BANDB_BULLYLEAVES_CRY", true, false)
            end
            Quest:RunCutscene("CS_BANDB_BULLYLEAVES_1", true, false)
            if not Quest:NewScriptFrame() or not Quest:NewScriptFrame() then
                Quest:EndCutscene()
                return
            end
            Quest:RunCutscene("CS_BANDB_BULLYLEAVES_2", true, false)
            Quest:GiveHeroMorality(BC_GOOD_MORALITY_GAIN)
        end

        Quest:EndCutscene()
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end
