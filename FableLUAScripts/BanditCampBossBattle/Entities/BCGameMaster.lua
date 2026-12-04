-- BCGameMaster entity script (ported from NScript::CQ_BanditCampBossBattleScript::CBCGameMaster)

local GROUP_SELECT_NONE        = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local GivenPass = false

function Init(quest, me)
    GivenPass = false
end

function OnPersist(quest, me, context)
    GivenPass = quest:PersistTransferBool(context, "GivenPass", GivenPass)
end

local function HeroHasPassOrGate2(quest)
    if BanditCampBossBattleState.Gate2Open then return true end
    local hero = quest:GetHero()
    return hero ~= nil and not hero:IsNull()
        and quest:IsObjectInThingsPossession("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", hero)
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = BanditCampBossBattleState
    local C = BanditCampBossBattleConstants
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    if not GivenPass then
        GivenPass = true
        quest:GiveThingHeroRewardItem(me, "OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", "")
    end

    quest:SetThingHasInformation(me, false, true, false)

    if not S.PubGameChatted and not HeroHasPassOrGate2(quest) then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end

        while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
            if HeroHasPassOrGate2(quest) then
                me:ReleaseControl()
                quest:ClearThingHasInformation(me)
                while me:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
                return
            end
            if not me:IsAlive() or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        local tag = S.SpokenToSecondGuard
            and "TEXT_QST_009_GAMES_MASTER_INTRO_GUARD_SPOKEN"
            or  "TEXT_QST_009_GAMES_MASTER_INTRO_GUARD_NOT_SPOKEN"
        local ok = SpeakWait(quest, me, tag)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        me:ReleaseControl()
        if not ok then return end
        S.PubGameChatted = true
    end

    if HeroHasPassOrGate2(quest) then
        quest:ClearThingHasInformation(me)
        while me:IsAlive() do
            if not quest:NewScriptFrame() then return end
        end
        return
    end

    quest:ClearThingHasInformation(me)
    quest:SetPrizeTavernTable(false)

    while not quest:GetSpotTheAdditionBeaten() do
        if HeroHasPassOrGate2(quest) then
            quest:SetPrizeTavernTable(true)
            while me:IsAlive() do
                if not quest:NewScriptFrame() then return end
            end
            return
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    quest:SetPrizeTavernTable(true)
    quest:SetQuitTavernGame(true)

    while (quest:GetBestTimeGuessTheAddition() or 0.0) == 0.0 or quest:IsHeroInTavernGame() do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    SpeakWait(quest, me, "TEXT_QST_009_GAMES_MASTER_WON")
    quest:GiveHeroObject("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", -1, false)
    quest:RemoveItemFromContainer(me, "OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS")
    quest:GiveHeroExperience(C.EXPERIENCE_GRANT_MEDIUM)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    me:ReleaseControl()

    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
