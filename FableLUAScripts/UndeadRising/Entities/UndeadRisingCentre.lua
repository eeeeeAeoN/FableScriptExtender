-- UndeadRisingCentre entity script (ported from NScript::CQ_UndeadRisingScript::CUndeadRisingCentre)

local VOICE_KEYS = {
    [0] = "TEXT_QST_049_VOICE_LIGHT_FIRST",
    [1] = "TEXT_QST_049_VOICE_LIGHT_SECOND",
}

function Main(quest, me)
    local S = UndeadRisingState
    local timer     = quest:RegisterTimer()
    local voiceLine = 0
    quest:SetTimer(timer, 0)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 3.0) then
            break
        end
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end

        hero = quest:GetHero()
        local cid = quest:AddNewConversation(me, false, false)
        if hero and not hero:IsNull() then
            quest:AddPersonToConversation(cid, hero)
        end

        if quest:GetTimer(timer) <= 0 then
            local tag = VOICE_KEYS[voiceLine] or "TEXT_QST_049_VOICE_LIGHT_THIRD"
            if hero and not hero:IsNull() then
                quest:AddLineToConversation(cid, tag, me, hero, false)
            end
            voiceLine = voiceLine + 1
            quest:SetTimer(timer, 10)
        end
    end

    S.HeroReachedCentre = true
    quest:MiniMapRemoveMarker(me)
    quest:DeregisterTimer(timer)

    while true do
        if not quest:NewScriptFrame() then return end
    end
end
