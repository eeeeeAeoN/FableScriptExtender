-- PuzzleBlockMoon.lua
-- Entity script for PuzzleBlockMoon in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CPuzzleBlockMoon

local function TurnIntoASunSign(quest, me, showEffect)
    local S = FireHeartState
    S.PreventRoundEnd = true

    if not S.RoundEnded then
        if S.Effect and not S.Effect:IsNull() and S.Effect:IsAlive() then
            quest:RemoveThing(S.Effect, false, true)
        end
        if showEffect then
            S.Effect = quest:CreateEffectAtPos(S.PadSunFX, me:GetPos(), 0.0, false, false)
        end

        local sun = quest:CreateObject("OBJECT_LPDD_TILE_SUN_01", me:GetPos(), me:GetAngleXY(), "PuzzleBlockSun")
        if sun and not sun:IsNull() then
            sun:SetDataString(me:GetDataString() or "")
        end

        FireHeartState.IncNumberOfSuns()

        if S.NumberOfSuns == S.NumberOfPads and not S.RoundBeginning then
            S.GoodRounds = S.GoodRounds + 1
            local fireheartMarker = quest:GetThingWithScriptName("MK_FH_FIREHEART")
            if fireheartMarker and not fireheartMarker:IsNull() then
                quest:CreateEffectAtPos("TILE_FRAME_SUN_COMPLETE", fireheartMarker:GetPos(), 0.0, false, false)
            end
            quest:Play2DSound("SND_MM_MINIGAME_COMPLETE")
            quest:Pause(0.2)
            S.RoundEnded = true
            S.ProphetsReleased[S.PuzzleRound] = true
        end

        quest:RemoveThing(me, false, true)
    end

    S.PreventRoundEnd = false
end

function Main(quest, me)
    local S = FireHeartState
    while (me:GetDataString() or "NULL") == "NULL" do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local padNumber = tonumber(me:GetDataString()) or 0

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, S.PadRadius * 1.5) then
            break
        end
        if S.MissionSucceeded or not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        local hero = quest:GetHero()
        if S.ResetBlocks then
            if S.StartingPattern[padNumber] then
                TurnIntoASunSign(quest, me, false)
            end
            S.NumBlocksReset = S.NumBlocksReset + 1
            while S.ResetBlocks do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            while true do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(me, hero, S.PadRadius * 1.5) then
                    break
                end
                if S.MissionSucceeded or not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        elseif hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(me, hero, S.PadRadius)
               and not S.RoundEnded and not S.RoundBeginning then
            quest:PlaySoundOnThing(me, "SND_COMBAT_MULITIPLIERLOCK_02")
            TurnIntoASunSign(quest, me, true)
        end
    end
end
