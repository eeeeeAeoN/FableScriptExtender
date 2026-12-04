-- FisticuffsClubRing entity script (ported from NScript::CV_FisticuffsClubScript::CFisticuffsClubRing)

local REGION_BOWERSTONE = 1
local REGION_OAKVALE    = 2
local REGION_BANDITCAMP = 3
local REGION_KNOTHOLE   = 4

local FC_OUTSIDE_RING_RANGE       = 12.5
local FC_RING_TIMEOUT             = 10
local FC_RING_RADIUS              = 5.5
local FC_INSIDE_RING_MSG_DELAY    = 12

local function SetRelevantRegion(quest, me)
    local S = FisticuffsClubState
    local data = me:GetDataString()
    local hero = quest:GetHero()

    if data == "BowerstoneSlums" then
        S.RelevantRegion = REGION_BOWERSTONE
        S.Village = quest:GetNearestWithDefName(hero, "VILLAGE_BOWERSTONE_SLUMS")
    elseif data == "KnotholeGlade" then
        S.RelevantRegion = REGION_KNOTHOLE
        S.Village = quest:GetNearestWithDefName(hero, "VILLAGE_KNOTHOLE_GLADE")
    elseif data == "Oakvale" then
        S.RelevantRegion = REGION_OAKVALE
        S.Village = quest:GetNearestWithDefName(hero, "VILLAGE_OAKVALE")
    elseif data == "BanditCamp" then
        S.RelevantRegion = REGION_BANDITCAMP
        S.Village = quest:GetNearestWithDefName(hero, "VILLAGE_BANDIT_CAMP_RESIDENTIAL")
    else
        S.RelevantRegion = REGION_KNOTHOLE
    end
end

function OnPredicateFail(quest, me)
    FisticuffsClubState.InitialiseVariables(quest)
end

function Main(quest, me)
    local S = FisticuffsClubState
    SetRelevantRegion(quest, me)
    S.InitialiseVariables(quest)

    local ringTimeOut     = quest:RegisterTimer()
    local insideRingTimer = quest:RegisterTimer()
    local ringTimeOutID   = 0

    while me:IsAlive() do
        local hero = quest:GetHero()
        if quest:IsDistanceBetweenThingsUnder(me, hero, FC_RING_RADIUS) then
            S.HeroInsideRing = true
            if quest:GetTimer(ringTimeOut) ~= 0 then
                quest:RemoveQuestInfoElement(ringTimeOutID)
                quest:SetTimer(ringTimeOut, 0)
            end
            if S.FisticuffsActive and not S.HeroInFisticuffsClub and not S.HeroPaidEntryFee
               and not S.EverybodyAttack and quest:GetTimer(insideRingTimer) < 1 then
                local nearest = quest:GetNearestWithScriptName(me, "FisticuffsMember")
                if nearest and not nearest:IsNull() and nearest:IsAlive() then
                    local cid = quest:AddNewConversation(nearest, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, S.GetQuestText("INTERRUPT_FIGHT_10"), nearest, hero, false)
                end
                quest:SetTimer(insideRingTimer, FC_INSIDE_RING_MSG_DELAY)
            end
        else
            if S.HeroInFisticuffsClub and S.HeroInsideRing then
                local tyler = quest:GetThingWithScriptName("Tyler")
                if tyler and not tyler:IsNull() and tyler:IsAlive() then
                    local cid = quest:AddNewConversation(tyler, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, S.GetQuestText("STEP_OUTSIDE_RING_10"), tyler, hero, false)
                end
                quest:SetTimer(ringTimeOut, FC_RING_TIMEOUT)
                ringTimeOutID = quest:AddQuestInfoTimer(ringTimeOut, "HUD_CLOCK_ICON", 1.0)
            end
            S.HeroInsideRing = false
        end

        if S.HeroInFisticuffsClub then
            if (S.RoundStarted or S.TylerInFight) and quest:IsDistanceBetweenThingsOver(me, hero, FC_RING_RADIUS) then
                S.BooNumber = S.BooNumber + 0.06666667
                if quest:GetTimer(ringTimeOut) == 0
                   or quest:IsDistanceBetweenThingsOver(me, hero, FC_OUTSIDE_RING_RANGE) then
                    S.LostWhileOutside = true
                    S.TimeOut = true
                    quest:RemoveQuestInfoElement(ringTimeOutID)
                end
            else
                S.CheerNumber = S.CheerNumber + (S.TylerInFight and 0.06666667 or 0.033333335)
            end
        else
            if S.FighterOneInRing and S.FighterTwoInRing then
                S.CheerNumber = S.CheerNumber + 0.013333334
            elseif S.FighterOneInRing then
                S.CheerNumber = S.CheerNumber + 0.006666667
            end
        end

        if S.CheerNumber > 12.0 then S.CheerNumber = 12.0 elseif S.CheerNumber < 0.0 then S.CheerNumber = 0.0 end
        if S.BooNumber > 12.0   then S.BooNumber   = 12.0 elseif S.BooNumber < 0.0   then S.BooNumber   = 0.0 end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(ringTimeOut)
    quest:DeregisterTimer(insideRingTimer)
    OnPredicateFail(quest, me)
end
