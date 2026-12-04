-- BRIAR_ROSE_IMPOSTER.lua
-- Entity script for BRIAR_ROSE_IMPOSTER in Q_HeroSoulsBriar
-- Ported from NScript::CQ_HeroSoulsBriarScript::CBRIAR_ROSE_IMPOSTER

local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Main(quest, me)
    local S = HeroSoulsBriarState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    if S.ImposterTauntTimer then quest:SetTimer(S.ImposterTauntTimer, 0) end
    if S.ImposterHereTimer  then quest:SetTimer(S.ImposterHereTimer, 4) end

    while me:IsAlive() do
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        local hero = quest:GetHero()
        if hitByHero and S.ImposterTauntTimer and quest:GetTimer(S.ImposterTauntTimer) == 0 then
            local cid = quest:AddNewConversation(me, false, false)
            if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
            quest:AddLineToConversation(cid, "TEXT_QST_B04_BRIAR_COPY_TAUNT", me, hero, false)
            quest:SetTimer(S.ImposterTauntTimer, 15)
            if S.ImposterHereTimer then quest:SetTimer(S.ImposterHereTimer, 4) end
        end

        if S.ImposterHereTimer and quest:GetTimer(S.ImposterHereTimer) == 0
           and S.ImposterTauntTimer and quest:GetTimer(S.ImposterTauntTimer) > 7
           and hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, 13.0) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_B04_BRIAR_COPY_HERE", me, hero, false)
            quest:SetTimer(S.ImposterHereTimer, 15)
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
