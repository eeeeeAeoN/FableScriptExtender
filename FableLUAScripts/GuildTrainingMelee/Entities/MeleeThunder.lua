-- MeleeThunder.lua
-- Entity script for Thunder spectator in GuildTrainingMelee
-- Functional parity port of NScript::CQ_GuildTrainingMeleeScript::CMeleeThunder::Main (lines 469-603)

function Main(quest, me)
    quest:Log("MeleeThunder: Main() started.")

    -- If spawned during state 4
    if quest:GetStateInt("TutorialState") == 4 then
        while not me:AcquireControl(4) do
            if not quest:NewScriptFrame(me) then return end
        end
        while quest:GetStateInt("TutorialState") == 4 do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        me:ReleaseControl()
    end

    -- Wait until TutorialState reaches 6 (spawns in state 5 before CS_GUILD_MELEE_BATTLE)
    while quest:GetStateInt("TutorialState") < 6 do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- State 6: Sparring match spectator
    if quest:GetStateInt("TutorialState") == 6 then
        while not me:AcquireControl(4) do
            if not quest:NewScriptFrame(me) then return end
        end
        while quest:GetStateInt("TutorialState") == 6 do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
        me:ReleaseControl()
    end

    -- Wait until removed / thread terminates
    while quest:NewScriptFrame(me) do
        -- Idle loop
    end

    quest:Log("MeleeThunder: Main() finished.")
end
