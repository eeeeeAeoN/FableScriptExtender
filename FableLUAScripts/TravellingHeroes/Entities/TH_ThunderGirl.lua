-- TH_ThunderGirl.lua
-- Entity script for TH_ThunderGirl in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_ThunderGirl

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1
local EGP_ARENA                  = 900

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave > EGP_ARENA then
        quest:RemoveThing(me, false, true)
        return
    end

    quest:EntitySetAsUseMovementInActions(me, false)
    quest:SetIsPushableByHero(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return
        end
    end

    local thunder = quest:GetThingWithScriptName("TH_Thunder")
    local marker  = quest:GetThingWithScriptName("TH_ThunderGirlMarker2")
    if marker and not marker:IsNull() then
        quest:EntityTeleportToThing(me, marker, false)
    end
    if thunder and not thunder:IsNull() then
        quest:EntityForceToLookAtThing(me, thunder)
    end
    quest:SetLookForFiniteTime(me, false)

    while not quest:GetStateBool("ThunderSceneStarted") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:SetStateBool("ThunderKidsTalking", true)
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local hero = quest:GetHero()
            if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B14_THUNDER_GIRLCHAT", 2, false, true, false)
            end

            if thunder and not thunder:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, thunder, false)
            end
            quest:SetStateBool("ThunderKidsTalking", false)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    while not quest:GetStateBool("ThunderSceneDone") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end

    local exitMarker = quest:GetThingWithScriptName("MK_TH_EXIT")
    if exitMarker and not exitMarker:IsNull() then
        me:MoveToThing_NonBlocking(exitMarker, 1.0, ENTITY_MOVE_RUN)
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull()
            and quest:IsDistanceBetweenThingsOver(me, hero, 10.0)
            and not quest:IsCameraPosOnScreen(me:GetPos()) then
            break
        end
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
end
