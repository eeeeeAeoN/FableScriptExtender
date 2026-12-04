-- Prisoner.lua
-- Entity script for Prisoner in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CPrisoner

local ReleasedAndFollowing = false

function OnPersist(quest, me, context)
    ReleasedAndFollowing = quest:PersistTransferBool(context, "ReleasedAndFollowing", ReleasedAndFollowing)
end

function Init(quest, me)
    ReleasedAndFollowing = false
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
    end
    quest:EntitySetAsAllowedToFollowHero(me, false)
    quest:EntitySetOpinionReactionsEnabled(me, false)
end

function Main(quest, me)
    local S = PrisonEscapeRescueMotherState
    if not me:IsAlive() then return end

    local talkTimer = quest:RegisterTimer()
    quest:SetTimer(talkTimer, math.random(0, 89))

    if not ReleasedAndFollowing then
        local cellDoor = quest:GetNearestWithScriptName(me, "CellDoor")
        while not ReleasedAndFollowing do
            local hero = quest:GetHero()
            if quest:GetTimer(talkTimer) == 0 then
                local suffix = S.HeroEscapedCell and "RELEASE" or "IDLE"
                if S.MakePrisonerComment(quest, me, suffix) then
                    quest:SetTimer(talkTimer, 30)
                end
            end

            if cellDoor and not cellDoor:IsNull() and cellDoor:MsgIsUsedByHero() then
                while quest:IsConversationActive(S.ConversationIndex) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(talkTimer)
                        return
                    end
                end
                if hero and not hero:IsNull() then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_PRISONER_FREE", me, hero, false)
                end
                ReleasedAndFollowing = true
                break
            end

            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(talkTimer)
                return
            end
        end
    end

    local hero = quest:GetHero()
    quest:EntitySetAsAllowedToFollowHero(me, true)
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 3.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:SetThingPersistent(me, true)
    quest:EntitySetInFaction(me, "FACTION_PRISONER")

    while not quest:IsRegionLoaded("PrisonCourtyard") do
        hero = quest:GetHero()
        if quest:GetTimer(talkTimer) == 0 and S.MakePrisonerComment(quest, me, "COURTYARD") then
            quest:SetTimer(talkTimer, 30)
        end
        if hero and not hero:IsNull() and S.HitByHero(me) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_PRISONER_ON_HIT", me, hero, false)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end

    while true do
        hero = quest:GetHero()
        if quest:GetTimer(talkTimer) == 0 and S.MakePrisonerComment(quest, me, "GUARDS") then
            quest:SetTimer(talkTimer, 30)
        end
        if hero and not hero:IsNull() and S.HitByHero(me) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_055_PRISON_PRISONER_ON_HIT", me, hero, false)
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end
end
