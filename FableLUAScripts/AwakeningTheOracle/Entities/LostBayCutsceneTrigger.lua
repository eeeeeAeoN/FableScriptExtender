-- LostBayCutsceneTrigger.lua
-- Entity script for LostBayCutsceneTrigger in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CLostBayCutsceneTrigger

function Main(quest, me)
    local S = AwakeningTheOracleState
    if S.PlayedLostBayCS then
        quest:RemoveThing(me, false, true)
        return
    end

    quest:SetThingPersistent(me, true)
    quest:SetHeroAge(quest:GetHeroAge() + 1.0)
    AwakeningTheOracleState.PlayCutscene(quest, "CS_LOSTBAY_INTRO", true)
    S.PlayedLostBayCS = true

    quest:Pause(10.0)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(hero, false, false)
        quest:AddLineToConversation(cid, "TEXT_QST_B03_BRIAR_LOSTBAY_MESSAGE", hero, hero, false)
        while not quest:IsConversationActive(cid) do
            if not quest:NewScriptFrame(me) then break end
        end
    end

    quest:RemoveThing(me, false, true)
end
