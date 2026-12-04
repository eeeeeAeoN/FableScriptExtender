-- PuzzleBlockSun.lua
-- Entity script for PuzzleBlockSun in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CPuzzleBlockSun

local function TurnIntoAMoonSign(quest, me, showEffect)
    local S = FireHeartState
    S.PreventRoundEnd = true

    if not S.RoundEnded then
        if S.Effect and not S.Effect:IsNull() and S.Effect:IsAlive() then
            quest:RemoveThing(S.Effect, false, true)
        end
        if showEffect then
            S.Effect = quest:CreateEffectAtPos(S.PadMoonFX, me:GetPos(), 0.0, false, false)
        end

        local moon = quest:CreateObject("OBJECT_LPDD_TILE_MOON_01", me:GetPos(), me:GetAngleXY(), "PuzzleBlockMoon")
        if moon and not moon:IsNull() then
            moon:SetDataString(me:GetDataString() or "")
        end

        FireHeartState.DecNumberOfSuns()

        if S.NumberOfSuns == 0 and not S.RoundBeginning then
            S.EvilRounds = S.EvilRounds + 1
            local fireheartMarker = quest:GetThingWithScriptName("MK_FH_FIREHEART")
            if fireheartMarker and not fireheartMarker:IsNull() then
                quest:CreateEffectAtPos("TILE_FRAME_MOON_COMPLETE", fireheartMarker:GetPos(), 0.0, false, false)
            end
            quest:Play2DSound("SND_MM_MINIGAME_COMPLETE")
            quest:Pause(0.2)
            S.RoundEnded = true
            S.ProphetsKilled[S.PuzzleRound] = true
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
            if not S.StartingPattern[padNumber] then
                TurnIntoAMoonSign(quest, me, false)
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
            quest:PlaySoundOnThing(me, "SND_COMBAT_MULITIPLIERLOCK_04")
            TurnIntoAMoonSign(quest, me, true)
        end
    end
end
