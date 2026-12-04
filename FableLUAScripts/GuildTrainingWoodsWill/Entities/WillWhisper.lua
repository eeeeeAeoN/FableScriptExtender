-- WillWhisper.lua
-- Entity script for Whisper during Guild Woods Will Training
-- Functional parity port of NScript::CQ_GuildTrainingWoodsWillScript::CWillWhisper (Q_GuildTrainingWoodsWill.c lines 918-1116)

function Main(quest, me)
    quest:Log("WillWhisper: Main() started.")

    -- Acquire script control (matches StartScriptingEntity with SCRIPT_AI_PRIORITY_HIGHEST)
    if not me:AcquireControl(4) then
        quest:Log("WillWhisper: Failed to acquire control or thread terminated.")
        return
    end

    -- Setup entity properties
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAllowBossPhaseChanges(me, false)

    -- Combat loop: watch for hits from Hero and play spell delivery animation when signaled
    while quest:GetStateBool("BanditsAlive") do
        if not quest:NewScriptFrame(me) then
            break
        end
        if not me:IsAlive() or me:IsUnconscious() then
            break
        end

        -- Check if hit by Hero (excluding Heal Life spell, lines 1012-1056)
        local wasHit = me:MsgIsHitByHero()
            or (me:MsgIsHitByAnySpecialAbilityFromHero() and not me:MsgIsHitByHealLifeFromHero())

        if wasHit then
            -- Re-affirm faction and pacify (lines 1061-1069)
            quest:EntitySetInFaction(me, "FACTION_HERO")
            me:SetFriendsWithEverythingFlag(true)
        end

        -- Check if quest requested Whisper to animate force spell (lines 1070-1090)
        if quest:GetStateBool("WhisperAnimate") then
            quest:SetStateBool("WhisperAnimate", false)
            me:PlayAnimation("WILL_CAST_FORCE_SPELL_DELIVER_LEVEL_1")
        end
    end

    -- Release script control when bandits are defeated (lines 1097-1115)
    me:ReleaseControl()
    quest:Log("WillWhisper: Main() finished.")
end
