-- ArtifactThief.lua
-- Entity script for the Artifact Thief in Guild Woods (Q_GuildTrainingWoodsDeparture.c)
-- Functional parity port of NScript::CQ_GuildTrainingWoodsDepartureScript::CArtifactThief

local LAMP_COST = 50 -- GUI_LampCost from main.def line 2373 (pGlobalScriptDef.Object[144].NextResource)
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
    quest:Log("ArtifactThief: Init() started.")

    -- Add lamp to thief's container (line 3908)
    quest:AddItemToContainer(me, "OBJECT_HAND_LAMP")

    quest:Log("ArtifactThief: Init() completed.")
end

function Main(quest, me)
    quest:Log("ArtifactThief: Main() started.")

    -- Rule 3: Cache hero outside loop to avoid memory leak
    local hero = quest:GetHero()

    -- Acquire script control
    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    quest:EntitySetAsKillable(me, false, true)
    quest:SetThingHasInformation(me, false, true, false)

    local holdingArtifact = true
    local notAttacked = true
    local alreadyTalkedTo = false

    local callTimer = quest:RegisterTimer()
    quest:SetTimer(callTimer, 0)

    -- =========================================================================
    -- Interaction Loop: While thief holds the lamp
    -- =========================================================================
    while holdingArtifact do
        if not quest:NewScriptFrame(me) or not me:IsAlive() or me:IsUnconscious() then
            quest:DeregisterTimer(callTimer)
            me:ReleaseControl()
            return
        end

        if not notAttacked then
            break
        end

        -- Check proximity to hero (within 5.5 distance) to wave and call out (lines 2994-3062)
        if hero and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(callTimer) <= 0 then
            quest:EntitySetFacingAngleTowardsThing(me, hero)
            local convo = quest:AddNewConversation(me, false, false)
            if alreadyTalkedTo then
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_COMMENT_SECOND", me, hero, false)
            else
                me:PlayAnimation("ST_WAVE_SPECIAL_02")
                quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_COMMENT_FIRST", me, hero, false)
            end
            quest:SetTimer(callTimer, 10)
        end

        -- Check if attacked by hero (lines 3064-3105)
        local hitByHero = me:MsgIsHitByHero() or (me:MsgIsHitByAnySpecialAbilityFromHero() and not me:MsgIsHitByHeroSpecialAbility(HERO_ABILITY_HEAL_LIFE_SPELL))
        if hitByHero then
            notAttacked = false
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero then
                local hitLine = alreadyTalkedTo and "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_HIT" or "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_PRE_HIT"
                me:Speak(hero, hitLine, 0, false, true, false)
            end

            quest:GiveHeroObject("OBJECT_HAND_LAMP", 1, false)
            quest:RemoveItemFromContainer(me, "OBJECT_HAND_LAMP")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            quest:EntitySetAsKillable(me, true, true)
            local runMarker = quest:GetThingWithScriptName("ArtifactThiefRunMarker")
            if runMarker then
                me:MoveToPosition_NonBlocking(runMarker:GetPos(), 1.0, 1) -- Run
            end
            holdingArtifact = false
            break
        end

        -- Check if talked to by hero (lines 3311-3589)
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not alreadyTalkedTo then
                alreadyTalkedTo = true
                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_CHAT", 0, false, true, false)
                end

                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_QUESTION", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans < 0 then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    quest:DeregisterTimer(callTimer)
                    me:ReleaseControl()
                    return
                end

                if ans == 1 then
                    -- Hero chose YES
                    if quest:GetHeroGold() >= LAMP_COST then
                        if quest:GetHealth(me) > 0.0 and hero then
                            me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_QUESTION_YES", 0, false, true, false)
                        end
                        quest:GiveHeroObject("OBJECT_HAND_LAMP", 1, false)
                        quest:RemoveItemFromContainer(me, "OBJECT_HAND_LAMP")
                        quest:GiveHeroGold(-LAMP_COST)
                        quest:EntityGiveGold(me, LAMP_COST)
                        holdingArtifact = false

                        local runMarker = quest:GetThingWithScriptName("ArtifactThiefRunMarker")
                        if runMarker then
                            me:MoveToPosition_NonBlocking(runMarker:GetPos(), 1.0, 0) -- Walk/jog
                        end
                    else
                        -- Not enough gold
                        if quest:GetHealth(me) > 0.0 and hero then
                            me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_QUESTION_NO_GOLD", 0, false, true, false)
                        end
                    end
                else
                    -- Hero chose NO
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_QUESTION_NO", 0, false, true, false)
                    end
                end
            else
                -- Second or subsequent talk
                if quest:GetHealth(me) > 0.0 and hero then
                    me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_RETURN", 0, false, true, false)
                end

                local ans = quest:GiveHeroYesNoQuestion("TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_RETURN_QUESTION", "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "")
                if ans < 0 then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    quest:DeregisterTimer(callTimer)
                    me:ReleaseControl()
                    return
                end

                if ans == 1 then
                    -- Hero chose YES
                    if quest:GetHeroGold() >= LAMP_COST then
                        if quest:GetHealth(me) > 0.0 and hero then
                            me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_QUESTION_YES", 0, false, true, false)
                        end
                        quest:GiveHeroObject("OBJECT_HAND_LAMP", 1, false)
                        quest:RemoveItemFromContainer(me, "OBJECT_HAND_LAMP")
                        quest:GiveHeroGold(-LAMP_COST)
                        quest:EntityGiveGold(me, LAMP_COST)
                        holdingArtifact = false

                        local runMarker = quest:GetThingWithScriptName("ArtifactThiefRunMarker")
                        if runMarker then
                            me:MoveToPosition_NonBlocking(runMarker:GetPos(), 1.0, 0) -- Walk/jog
                        end
                    else
                        -- Not enough gold
                        if quest:GetHealth(me) > 0.0 and hero then
                            me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_QUESTION_NO_GOLD", 0, false, true, false)
                        end
                    end
                else
                    -- Hero chose NO
                    if quest:GetHealth(me) > 0.0 and hero then
                        me:Speak(hero, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_RETURN_QUESTION_NO", 0, false, true, false)
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    -- =========================================================================
    -- Flee Phase: Thief runs to marker, can be attacked while running
    -- =========================================================================
    while me:IsPerformingScriptTask() do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(callTimer)
            me:ReleaseControl()
            return
        end

        local hitWhileRunning = me:MsgIsHitByHero() or (me:MsgIsHitByAnySpecialAbilityFromHero() and not me:MsgIsHitByHeroSpecialAbility(HERO_ABILITY_HEAL_LIFE_SPELL))
        if hitWhileRunning and notAttacked then
            notAttacked = false
            local convo = quest:AddNewConversation(me, false, false)
            quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_WOODS_ARTIFACT_THIEF_ATTACK", me, hero, false)
            quest:EntitySetAsKillable(me, true, true)

            local runMarker = quest:GetThingWithScriptName("ArtifactThiefRunMarker")
            if runMarker then
                me:MoveToPosition_NonBlocking(runMarker:GetPos(), 1.0, 1) -- Run faster
            end
        end
    end

    -- Fade out and despawn upon reaching marker (line 2973)
    quest:FadeOutAndKillEntity(me, true, 1.0, true)
    quest:DeregisterTimer(callTimer)
    me:ReleaseControl()

    quest:Log("ArtifactThief: Main() finished.")
end
