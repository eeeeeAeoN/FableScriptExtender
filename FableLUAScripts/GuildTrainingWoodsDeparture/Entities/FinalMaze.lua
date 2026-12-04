-- FinalMaze.lua
-- Entity script for Maze in the Guild Woods Departure combat test (Q_GuildTrainingWoodsDeparture.c)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsDepartureScript::CFinalMaze

local HERO_ABILITY_LIGHTNING_SPELL = 11 -- 0x0B from EHeroAbility
local MUSIC_SET_CUTSCENE_GUILD_CEREMONY = 47 -- 0x2F from EMusicSetType
local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
    quest:Log("FinalMaze: Init() started.")

    -- Reset non-persistent state variables (Rule 6)
    quest:SetStateBool("FinalMazeNotFighting", true)
    quest:SetStateBool("FinalMazeNotBeaten", true)
    quest:SetStateInt("FinalMazeBeenHit", 0)

    quest:Log("FinalMaze: Init() completed.")
end

function Main(quest, me)
    quest:Log("FinalMaze: Main() started.")

    -- Rule 3: Cache hero outside loop to avoid memory leak
    local hero = quest:GetHero()

    -- Acquire script control of Maze
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAllowBossPhaseChanges(me, false)

    -- Play start cutscene (CS_GUILD_DEPARTURE_MAZE_START) with actors HERO and MAZE
    me:ReleaseControl()
    if hero then
        quest:PlayCutscene("CS_GUILD_DEPARTURE_MAZE_START", { HERO = hero, MAZE = me })
    end

    -- Enter Phase 0 (Melee Combat) with script control RELEASED so Boss AI blocks and fights
    quest:EntitySetInFaction(me, "FACTION_MONSTERS")
    local guiCounter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_MAZE", 7, 1.0)
    quest:DisplayQuestInfo(true)
    quest:EntitySetBossPhase(me, 0)
    if hero then
        quest:EntitySetAsDamageable(hero, false)
    end

    local beenHit = 0
    quest:UpdateQuestInfoCounter(guiCounter, beenHit, -1)

    local commentTimer = quest:RegisterTimer()
    quest:SetTimer(commentTimer, 0)
    local activeConvo = -1

    quest:EntityWillTeleportToArea(me, me:GetPos(), 5.0, 20.0)
    quest:CacheMusicSet(MUSIC_SET_CUTSCENE_GUILD_CEREMONY)

    -- =========================================================================
    -- Phase 0: Melee (Iron Longsword / Iron Katana)
    -- =========================================================================
    local notBeaten = true
    while notBeaten do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(commentTimer)
            me:ReleaseControl()
            return
        end

        local isHitMelee = me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_LONGSWORD") or me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_KATANA")
        if isHitMelee then
            beenHit = beenHit + 1
            if beenHit >= 7 then
                notBeaten = false
                quest:ModifyThingHealth(me, 1000.0, false)
            end
            quest:UpdateQuestInfoCounter(guiCounter, beenHit, -1)

            if quest:GetTimer(commentTimer) <= 0 and (activeConvo == -1 or not quest:IsConversationActive(activeConvo)) then
                activeConvo = quest:AddNewConversation(me, false, false)
                local line = (math.random(1, 2) == 1) and "TEXT_QST_028_MAZE_WOODS_DEPARTURE_ON_HIT" or "TEXT_QST_028_MAZE_WOODS_DEPARTURE_SPARRING"
                quest:AddLineToConversation(activeConvo, line, me, hero, false)
                quest:SetTimer(commentTimer, 5)
            end
        else
            -- Wrong weapon check: Bow
            local isHitBow = me:MsgIsHitByHeroWithWeapon("OBJECT_YEW_LONGBOW") or me:MsgIsHitByHeroWithWeapon("OBJECT_YEW_CROSSBOW")
            if isHitBow then
                if activeConvo == -1 or not quest:IsConversationActive(activeConvo) then
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_BAD_MELEE_BOW", me, hero, false)
                end
                quest:ModifyThingHealth(me, 1000.0, false)
            else
                -- Wrong weapon check: Lightning spell
                local isHitWill = me:MsgIsHitByHeroSpecialAbility(HERO_ABILITY_LIGHTNING_SPELL)
                if isHitWill then
                    if activeConvo == -1 or not quest:IsConversationActive(activeConvo) then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_BAD_MELEE_LIGHTNING", me, hero, false)
                    end
                    quest:ModifyThingHealth(me, 1000.0, false)
                end
            end
        end
    end

    -- Phase 0 beaten: Speech cutscene & transition to Phase 1
    quest:RemoveQuestInfoElement(guiCounter)
    quest:DisplayQuestInfo(false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(commentTimer)
            return
        end
    end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:Pause(0.5)
    if hero then
        quest:EntitySetAsDrawable(hero, false)
    end
    local camPoint = quest:GetThingWithScriptName("CAM_RC_MAZE")
    if camPoint then
        quest:CameraUseCameraPoint(camPoint, me, -1.0, 0, -1)
    else
        quest:CameraUseCameraPoint("CAM_RC_MAZE", me, -1.0, 0, -1)
    end
    if quest:GetHealth(me) > 0.0 and hero then
        me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_SKILL_FIRST", 0, false, true, false)
    end
    if hero then
        quest:EntitySetAsDrawable(hero, true)
    end
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    me:ReleaseControl()

    -- =========================================================================
    -- Phase 1: Archery (Yew Longbow / Yew Crossbow)
    -- =========================================================================
    quest:EntitySetBossPhase(me, 1)
    guiCounter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_MAZE", 7, 1.0)
    quest:DisplayQuestInfo(true)
    beenHit = 0
    quest:UpdateQuestInfoCounter(guiCounter, beenHit, -1)
    quest:EntityWillTeleportToArea(me, me:GetPos(), 5.0, 20.0)

    notBeaten = true
    while notBeaten do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(commentTimer)
            me:ReleaseControl()
            return
        end

        local isHitBow = me:MsgIsHitByHeroWithWeapon("OBJECT_YEW_LONGBOW") or me:MsgIsHitByHeroWithWeapon("OBJECT_YEW_CROSSBOW")
        if isHitBow then
            beenHit = beenHit + 1
            if beenHit >= 7 then
                notBeaten = false
                quest:ModifyThingHealth(me, 1000.0, false)
            end
            quest:UpdateQuestInfoCounter(guiCounter, beenHit, -1)

            if quest:GetTimer(commentTimer) <= 0 and (activeConvo == -1 or not quest:IsConversationActive(activeConvo)) then
                activeConvo = quest:AddNewConversation(me, false, false)
                local line = (math.random(1, 2) == 1) and "TEXT_QST_028_MAZE_WOODS_DEPARTURE_ON_HIT" or "TEXT_QST_028_MAZE_WOODS_DEPARTURE_SPARRING"
                quest:AddLineToConversation(activeConvo, line, me, hero, false)
                quest:SetTimer(commentTimer, 5)
            end
        else
            -- Wrong weapon check: Melee
            local isHitMelee = me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_LONGSWORD") or me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_KATANA")
            if isHitMelee then
                if activeConvo == -1 or not quest:IsConversationActive(activeConvo) then
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_BAD_BOW_MELEE", me, hero, false)
                end
                quest:ModifyThingHealth(me, 1000.0, false)
            else
                -- Wrong weapon check: Lightning spell
                local isHitWill = me:MsgIsHitByHeroSpecialAbility(HERO_ABILITY_LIGHTNING_SPELL)
                if isHitWill then
                    if activeConvo == -1 or not quest:IsConversationActive(activeConvo) then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_BAD_BOW_LIGHTNING", me, hero, false)
                    end
                    quest:ModifyThingHealth(me, 1000.0, false)
                end
            end
        end
    end

    -- Phase 1 beaten: Speech cutscene & transition to Phase 2
    quest:RemoveQuestInfoElement(guiCounter)
    quest:DisplayQuestInfo(false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(commentTimer)
            return
        end
    end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:Pause(0.5)
    if hero then
        quest:EntitySetAsDrawable(hero, false)
    end
    local camPoint2 = quest:GetThingWithScriptName("CAM_RC_MAZE")
    if camPoint2 then
        quest:CameraUseCameraPoint(camPoint2, me, -1.0, 0, -1)
    else
        quest:CameraUseCameraPoint("CAM_RC_MAZE", me, -1.0, 0, -1)
    end
    if quest:GetHealth(me) > 0.0 and hero then
        me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_LIGHTNING_FIRST", 0, false, true, false)
    end
    if hero then
        quest:EntitySetAsDrawable(hero, true)
    end
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    me:ReleaseControl()

    -- =========================================================================
    -- Phase 2: Will (Lightning Spell)
    -- =========================================================================
    quest:EntitySetBossPhase(me, 2)
    guiCounter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_MAZE", 7, 1.0)
    quest:DisplayQuestInfo(true)
    beenHit = 0
    quest:UpdateQuestInfoCounter(guiCounter, beenHit, -1)
    quest:EntityWillTeleportToArea(me, me:GetPos(), 5.0, 20.0)

    notBeaten = true
    while notBeaten do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(commentTimer)
            me:ReleaseControl()
            return
        end

        local isHitWill = me:MsgIsHitByHeroSpecialAbility(HERO_ABILITY_LIGHTNING_SPELL)
        if isHitWill then
            beenHit = beenHit + 1
            if beenHit >= 7 then
                notBeaten = false
                quest:ModifyThingHealth(me, 1000.0, false)
            end
            quest:UpdateQuestInfoCounter(guiCounter, beenHit, -1)

            if quest:GetTimer(commentTimer) <= 0 and (activeConvo == -1 or not quest:IsConversationActive(activeConvo)) then
                activeConvo = quest:AddNewConversation(me, false, false)
                local line = (math.random(1, 2) == 1) and "TEXT_QST_028_MAZE_WOODS_DEPARTURE_ON_HIT" or "TEXT_QST_028_MAZE_WOODS_DEPARTURE_SPARRING"
                quest:AddLineToConversation(activeConvo, line, me, hero, false)
                quest:SetTimer(commentTimer, 5)
            end
        else
            -- Wrong weapon check: Melee
            local isHitMelee = me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_LONGSWORD") or me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_KATANA")
            if isHitMelee then
                if activeConvo == -1 or not quest:IsConversationActive(activeConvo) then
                    activeConvo = quest:AddNewConversation(me, false, false)
                    quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_BAD_LIGHTNING_MELEE", me, hero, false)
                end
                quest:ModifyThingHealth(me, 1000.0, false)
            else
                -- Wrong weapon check: Bow
                local isHitBow = me:MsgIsHitByHeroWithWeapon("OBJECT_YEW_LONGBOW") or me:MsgIsHitByHeroWithWeapon("OBJECT_YEW_CROSSBOW")
                if isHitBow then
                    if activeConvo == -1 or not quest:IsConversationActive(activeConvo) then
                        activeConvo = quest:AddNewConversation(me, false, false)
                        quest:AddLineToConversation(activeConvo, "TEXT_QST_028_MAZE_WOODS_DEPARTURE_BAD_LIGHTNING_BOW", me, hero, false)
                    end
                    quest:ModifyThingHealth(me, 1000.0, false)
                end
            end
        end
    end

    -- =========================================================================
    -- Phase 2 beaten: Victory Cutscene & Mission Completion (lines 2378-2515)
    -- =========================================================================
    quest:RemoveQuestInfoElement(guiCounter)
    quest:DisplayQuestInfo(false)
    quest:DeregisterTimer(commentTimer)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end
    me:ClearCommands()
    quest:EntitySetInFaction(me, "FACTION_HERO")

    me:ReleaseControl()
    if hero then
        quest:PlayCutscene("CS_GUILD_DEPARTURE_MAZE_WIN", { HERO = hero, MAZE = me })
    end

    quest:SetStateBool("MissionSucceeded", true)
    quest:ModifyThingHealth(me, 1000.0, false)
    quest:RemoveThing(me, false, true)
    if hero then
        quest:EntitySetAsDamageable(hero, true)
    end

    quest:Log("FinalMaze: Main() completed successfully.")
end
