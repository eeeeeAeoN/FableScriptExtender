-- BanditCampPath quest script (ported from NScript::CV_BanditCampPathScript)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

BanditCampPathState = BanditCampPathState or {
    MissionSucceeded            = false,
    OverheardBanditConversation = false,
}

function BanditCampPathState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_BanditCampPath"
    end
    return name
end

local function Acquire(quest, thing)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function HeroHasBanditOutfit(quest, hero)
    if not hero or hero:IsNull() then return false end
    return quest:IsObjectInThingsPossession("OBJECT_HERO_GLOVES_BANDITCAMP", hero)
       and quest:IsObjectInThingsPossession("OBJECT_HERO_HAT_BANDITCAMP", hero)
       and quest:IsObjectInThingsPossession("OBJECT_HERO_BOOTS_BANDITCAMP", hero)
       and quest:IsObjectInThingsPossession("OBJECT_HERO_SHIRT_BANDITCAMP", hero)
       and quest:IsObjectInThingsPossession("OBJECT_HERO_TROUSERS_BANDITCAMP", hero)
end

function Init(quest)
    BanditCampPathState.MissionSucceeded = false
end

function OnPersist(quest, context)
    local S = BanditCampPathState
    S.OverheardBanditConversation = quest:PersistTransferBool(
        context,
        "OverheardBanditConversation",
        S.OverheardBanditConversation
    )
end

function Main(quest)
    local S = BanditCampPathState
    quest:AddEntityBinding("BCP_Bandit", "BanditCampPath/Entities/BCP_Bandit")
    quest:FinalizeEntityBindings()

    while not quest:IsLevelLoaded("BanditCampPath_1") do
        if not quest:NewScriptFrame() then return end
    end

    local hero    = quest:GetHero()
    local hasHero = Acquire(quest, hero)

    quest:FadeScreenOut(0.5, 0.0)
    if not quest:NewScriptFrame() then
        if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
        return
    end

    quest:DeactivateQuest("Q_OakValeBanditRaid", 0)

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:SetSaveGameMarkerPos(hero:GetPos())
    end
    quest:AutoSaveCheckPoint()

    local bandits = quest:GetAllThingsWithScriptName("BCP_Bandit")
    local bandit1 = nil
    local bandit2 = nil
    if bandits then
        for _, b in ipairs(bandits) do
            if b and not b:IsNull() then
                local tag = b:GetDataString()
                if tag == "BCP_EavesDropBandit1" then
                    bandit1 = b
                elseif tag == "BCP_EavesDropBandit2" then
                    bandit2 = b
                end
            end
        end
    end

    if bandit1 and not bandit1:IsNull() and bandit1:IsAlive()
       and bandit2 and not bandit2:IsNull() and bandit2:IsAlive()
       and not S.OverheardBanditConversation then
        if hasHero and hero and not hero:IsNull() then
            hero:ReleaseControl()
            hasHero = false
        end

        local tActors = {}
        if hero    and not hero:IsNull()    then tActors.HERO = hero    end
        if bandit1 and not bandit1:IsNull() then tActors.BAN1 = bandit1 end
        if bandit2 and not bandit2:IsNull() then tActors.BAN2 = bandit2 end

        quest:PlayCutscene("CS_BANDITPATH_OVERHEARD", tActors, {}, {}, true)
        S.OverheardBanditConversation = true
    end

    if hasHero and hero and not hero:IsNull() then
        hero:ReleaseControl()
    end

    while not HeroHasBanditOutfit(quest, quest:GetHero()) do
        if not quest:NewScriptFrame() then return end
    end

    while quest:IsLevelLoaded("BanditCampPath_1") do
        if not quest:NewScriptFrame() then return end
    end

    quest:DeactivateQuestLater(S.GetQuestName(quest), 0)
end
