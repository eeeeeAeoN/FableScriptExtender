-- EndGameJackOfBlades.lua
-- Entity script for EndGameJackOfBlades in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CEndGameJackOfBlades

local SCRIPT_AI_PRIORITY_HIGHEST = 5

local HERO_MARKERS = {
    [1] = "MK_FS1_HERO",
    [2] = "MK_FS2_HERO",
    [3] = "MK_FS3_HERO",
    [4] = "MK_FS4_HERO",
}

function Main(quest, me)
    local S = EndGameFocalSitesState
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:EntitySetAsDamageable(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local regionIdx = S.CurrentFocalSiteRegion
    local markerName = HERO_MARKERS[regionIdx] or "MK_FS4_HERO"
    local heroMarker = quest:GetThingWithScriptName(markerName)

    while true do
        local hero = quest:GetHero()
        local closeToJack   = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0)
        local closeToMarker = hero and not hero:IsNull() and heroMarker and not heroMarker:IsNull()
                              and quest:IsDistanceBetweenThingsUnder(heroMarker, hero, 5.0)
        if closeToJack or closeToMarker or EndGameFocalSitesState.HitByHero(me) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    S.JackReached = true

    local focalSite = quest:GetThingWithScriptName("EndGameFocalSite")
    if focalSite and not focalSite:IsNull() then
        local pos = focalSite:GetPos()
        quest:CreateObject("OBJECT_FOCAL_SITE_BASE_01", pos, "")
        quest:CreateObject("OBJECT_FOCAL_SITE_ACTIVE_01", pos, "EndGameActiveFocalSite")
    end

    S.JackLeaves = true
    -- Yield briefly so ally scripts observing JackLeaves release control before Jack runs cutscene
    if not quest:NewScriptFrame(me) then
        me:ReleaseControl()
        return
    end

    local hero = quest:GetHero()
    local hspName

    if regionIdx == 1 then
        local scythe = quest:GetThingWithScriptName("EndGameScythe")
        local actors = { HERO = hero, JACK = me }
        if scythe and not scythe:IsNull() and scythe:IsAlive() then
            actors.SCYTHE = scythe
        end
        me:ReleaseControl()
        if hero and not hero:IsNull() and quest:StartCutscene(actors, nil, nil, true) then
            quest:RunCutscene("CS_FOCALSITE_1", true, false)
            quest:FixMovieSequenceCamera(false)
            quest:FadeScreenOut(0.5, 0.0)
            quest:EndCutscene()
        end
        hspName = "EndGameSecondHSP"
    elseif regionIdx == 2 then
        quest:TransitionToTheme("ENVIRONMENT_EOW_04", 5.0)
        me:ReleaseControl()
        if hero and not hero:IsNull() and quest:StartCutscene({ HERO = hero, JACK = me }, nil, nil, true) then
            quest:RunCutscene("CS_FOCALSITE_2", true, false)
            quest:FixMovieSequenceCamera(false)
            quest:FadeScreenOut(0.5, 0.0)
            quest:EndCutscene()
        end
        hspName = "HobbeCave2HSP"
    elseif regionIdx == 3 then
        local radiusCheck = quest:GetThingWithScriptName("M_HC_HeroRadiusCheck")
        if radiusCheck and not radiusCheck:IsNull() then
            while true do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, radiusCheck, 4.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end
        quest:TransitionToTheme("ENVIRONMENT_EOW_04", 5.0)
        local thunder = quest:GetThingWithScriptName("EndGameThunder")
        local actors = { HERO = hero, JACK = me }
        if thunder and not thunder:IsNull() and thunder:IsAlive() then
            actors.THUNDER = thunder
        end
        me:ReleaseControl()
        if hero and not hero:IsNull() and quest:StartCutscene(actors, nil, nil, true) then
            quest:RunCutscene("CS_FOCALSITE_3", true, false)
            quest:FixMovieSequenceCamera(false)
            quest:FadeScreenOut(0.5, 0.0)
            quest:EndCutscene()
        end
        hspName = "BowerstoneJailHSP"
    else
        quest:TransitionToTheme("ENVIRONMENT_EOW_04", 5.0)
        local scarlet = quest:GetThingWithScriptName("EndGameScarletRobe")
        local actors = { HERO = hero, JACK = me }
        if scarlet and not scarlet:IsNull() and scarlet:IsAlive() then
            actors.MUM = scarlet
        end
        me:ReleaseControl()
        if hero and not hero:IsNull() and quest:StartCutscene(actors, nil, nil, true) then
            quest:RunCutscene("CS_FOCALSITE_4", true, false)
            quest:FixMovieSequenceCamera(false)
            quest:FadeScreenOut(0.5, 0.0)
            if scarlet and not scarlet:IsNull() and scarlet:IsAlive() then
                quest:RemoveThing(scarlet, false, true)
            end
            quest:EndCutscene()
        end
        hspName = "GuildTrainingHSP"
    end

    hero = quest:GetHero()
    local hsp = quest:GetThingWithScriptName(hspName)
    if hero and not hero:IsNull() and hsp and not hsp:IsNull() then
        quest:EntityTeleportToThing(hero, hsp, false)
    end

    S.EndCutScenePlayed = true
    local effect = quest:CreateEffectAtPos("NEWTELEPORTER2", me:GetPos(), 0.0, false, false)
    if effect and not effect:IsNull() then
        quest:MiniMapAddMarker(effect, "HUD_ORB_QUEST_CORE")
    end
    focalSite = quest:GetThingWithScriptName("EndGameFocalSite")
    if focalSite and not focalSite:IsNull() then
        quest:MiniMapRemoveMarker(focalSite)
    end
    S.TeleportPosition = me:GetPos()

    while quest:NewScriptFrame(me) do
    end
end
