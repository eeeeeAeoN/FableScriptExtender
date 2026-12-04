-- AT_ConvoyMember entity script (ported from NScript::CQ_AmbushTradersScript::CAT_ConvoyMember)

local SCRIPT_AI_PRIORITY_MEDIUM  = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

function Init(quest, me)
    local S = AmbushTradersState
    local defName = me:GetDefName()
    if defName ~= "CREATURE_TRADER_01" then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetThingAsEnemyOfThing(me, hero)
            quest:EntitySetThingAsEnemyOfThing(hero, me)
        end
        for _, b in ipairs(S.AllBandits) do
            if b and not b:IsNull() and b:IsAlive() then
                quest:EntitySetThingAsEnemyOfThing(me, b)
                quest:EntitySetThingAsEnemyOfThing(b, me)
            end
        end
    else
        quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    end
end

local function CheckDeathCount(quest, me, defName)
    local killer = me:MsgWhoKilledMe()
    if killer and not killer:IsNull() and killer:GetName() == "SCRIPT_NAME_HERO" then
        AmbushTradersState.EntityCountDecrease(quest, defName)
    end
end

function Main(quest, me)
    local S = AmbushTradersState
    local defName = me:GetDefName()

    while not (quest:IsRegionLoaded("BowerstoneJail")
               or quest:IsRegionLoaded("DesertedFarm")
               or quest:IsRegionLoaded("GibbetWoods")) do
        if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end
        if not quest:NewScriptFrame() then return end
    end

    local prio = quest:IsRegionLoaded("BowerstoneJail") and SCRIPT_AI_PRIORITY_HIGHEST or SCRIPT_AI_PRIORITY_MEDIUM
    while not me:AcquireControl(prio) do
        if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end
        if not quest:NewScriptFrame() then return end
    end

    if quest:IsRegionLoaded("DesertedFarm") and me:GetDataString() == "WaitForTrigger" then
        while not S.ConvoyTrigger2 do
            if not me:IsAlive() then CheckDeathCount(quest, me, defName); me:ReleaseControl(); return end
            if not quest:NewScriptFrame() then me:ReleaseControl(); return end
        end
        me:SetDataString("Triggered")
    end

    local targetMarker = quest:GetThingWithScriptName("M_AT_ConvoyExitPoint")
    if targetMarker and not targetMarker:IsNull() then
        me:MoveToPosition(targetMarker:GetPos(), 1.0, ENTITY_MOVE_WALK)
    end

    while me:IsAlive() do
        if S.QuestFailed or S.QuestFinished then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() then CheckDeathCount(quest, me, defName); return end
                if not quest:NewScriptFrame() then return end
            end
            local exitMkr = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
            if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                    if not me:IsAlive() then CheckDeathCount(quest, me, defName); me:ReleaseControl(); return end
                    if not quest:NewScriptFrame() then me:ReleaseControl(); return end
                end
                me:ReleaseControl()
                me:FadeOutAndKillEntity(true, 1.0, true)
                return
            end
            me:ReleaseControl()
        end

        if targetMarker and not targetMarker:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, targetMarker, 5.0) then
            if quest:IsRegionLoaded("BowerstoneJail") then
                me:ReleaseControl()
                me:FadeOutAndKillEntity(true, 1.0, true)
                while not quest:IsRegionLoaded("DesertedFarm") do
                    if not quest:NewScriptFrame() then return end
                end
                return
            elseif quest:IsRegionLoaded("DesertedFarm") then
                table.insert(S.TeleportInfo, {
                    appearanceSeed = quest:EntityGetAppearanceSeed(me),
                    defName        = defName,
                    health         = quest:GetHealth(me),
                    scriptName     = "AT_ConvoyMember",
                    itemsCarried   = quest:GetItemDefNamesFromContainer(me) or {},
                })
                me:ReleaseControl()
                me:FadeOutAndKillEntity(true, 1.0, true)
                while not quest:IsRegionLoaded("GibbetWoods") do
                    if not quest:NewScriptFrame() then return end
                end
                return
            elseif quest:IsRegionLoaded("GibbetWoods") then
                if defName == "CREATURE_TRADER_01" and me:GetName() == "AT_ConvoyMember" and not S.AnyTraderEscaped then
                    S.AnyTraderEscaped = true
                end
                me:ReleaseControl()
                me:FadeOutAndKillEntity(true, 1.0, true)
                return
            end
        end

        if not quest:NewScriptFrame() then me:ReleaseControl(); return end
    end

    CheckDeathCount(quest, me, defName)
    me:ReleaseControl()
end
