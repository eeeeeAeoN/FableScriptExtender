-- PreMeleeDummy.lua
-- Entity script for PreMeleeDummy (training dummy)
-- Functional parity port of NScript::CQ_GuildTrainingPreMeleeScript::CPreMeleeDummy (DECOMPILED-CODE/Q_GuildTrainingPreMelee.c)

function Init(quest, me)
    quest:Log("PreMeleeDummy: Init() started.")
    quest:Log("PreMeleeDummy: Init() completed.")
end

function Main(quest, me)
    quest:Log("PreMeleeDummy: Main() started.")

    -- Setup initial dummy flags (lines 4071-4072)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetTargetable(me, false)

    -- Wait until PreMeleeMode becomes 1 (Punching mode)
    while quest:GetStateInt("PreMeleeMode") ~= 1 do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- PreMeleeMode == 1: Fist training
    quest:EntitySetTargetable(me, true)
    while quest:GetStateInt("PreMeleeMode") == 1 do
        if not quest:NewScriptFrame(me) then
            return
        end

        if me:MsgIsHitByHero() then
            quest:EntityPlayObjectAnimation(me, "WOBBLE", false)
            quest:SetStateInt("DummyHits", quest:GetStateInt("DummyHits") + 1)
        end
    end

    -- If not transitioning to Stick mode (2), exit
    if quest:GetStateInt("PreMeleeMode") ~= 2 then
        return
    end

    -- PreMeleeMode == 2: Stick weapon training
    while quest:GetStateInt("PreMeleeMode") == 2 do
        if not quest:NewScriptFrame(me) then
            return
        end

        if me:MsgIsHitByHeroWithWeapon("OBJECT_HERO_STICK") then
            quest:SetStateInt("DummyHits", quest:GetStateInt("DummyHits") + 1)
            quest:EntityPlayObjectAnimation(me, "GET_HIT_SPIN", false)
        elseif me:MsgIsHitByHero() then
            quest:EntityPlayObjectAnimation(me, "WOBBLE", false)
        end
    end

    quest:Log("PreMeleeDummy: Main() completed.")
end
