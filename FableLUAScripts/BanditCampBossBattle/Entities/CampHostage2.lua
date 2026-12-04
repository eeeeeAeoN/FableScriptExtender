-- CampHostage2 entity script (ported from NScript::CQ_BanditCampBossBattleScript::CCampHostage2)

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local OPINION_REACTION_TYPE_FLEE = 34

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_NEUTRALS")
    quest:EntitySetOpinionReactionEnabled(me, OPINION_REACTION_TYPE_FLEE, false)
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = BanditCampBossBattleState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end
    if not Acquire(quest, me) then return end

    local helpTimer = quest:RegisterTimer()
    quest:SetTimer(helpTimer, 0)
    local helpLevel = 0

    while not S.HostagesRescued and not S.HostageKilled and me:IsAlive() do
        local hero = quest:GetHero()
        if quest:GetTimer(helpTimer) <= 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 8.0) then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            me:PlayAnimation("CS_DISAPPOINTED", false, false, false)

            local tag
            if helpLevel == 0 then
                tag = "TEXT_QST_009_HOSTAGE_SECOND_CRY_FIRST"
                helpLevel = 1
            else
                tag = "TEXT_QST_009_HOSTAGE_SECOND_CRY_SECOND"
                helpLevel = 0
            end

            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)
            quest:SetTimer(helpTimer, 8)
        end

        if not quest:NewScriptFrame() then break end
    end

    me:ReleaseControl()
    quest:DeregisterTimer(helpTimer)
end
