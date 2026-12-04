-- GuildSealWarning entity script for BanditToll (ported from NScript::CV_BanditTollScript::CGuildSealWarning)

function Init(quest, me)
end

function Main(quest, me)
    quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_011_GUILDSEAL_MESSAGE", "", true, true)
    quest:Pause(2.0)

    if not quest:GetStateBool("GivenQuestCard") then
        local activeQuest = quest:GetActiveQuestName()
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_BANDIT_TOLL", activeQuest, false)
        quest:SetStateBool("GivenQuestCard", true)
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BANDIT_TOLL_OBJECTIVE_01", "GreatwoodBanditToll", "")
    end

    quest:RemoveThing(me, false, true)
end
