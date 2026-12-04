-- BountyHuntActivationChecker entity script (ported from NScript::CV_FishingCompetitionScript::CBountyHuntActivationChecker)

local function RemoveFishermen(quest)
    local org = quest:GetThingWithScriptName("FishCompOrganiser")
    if org and not org:IsNull() and org:IsAlive() then
        quest:RemoveThing(org, false, true)
    end

    local comps = quest:GetAllThingsWithScriptName("FishCompCompetitor")
    if comps then
        for _, c in ipairs(comps) do
            if c and not c:IsNull() and c:IsAlive() then
                quest:RemoveThing(c, false, true)
            end
        end
    end
end

local function RespawnFishermen(quest)
    local S = FishingCompetitionState
    local orgMkr = quest:GetThingWithScriptName("MK_FC_ORG")
    if orgMkr and not orgMkr:IsNull() then
        quest:CreateCreature("CREATURE_FISHERMAN", orgMkr:GetPos(), "FishCompOrganiser")
    end

    if not S.CompetitorsAttacked then
        local m1 = quest:GetThingWithScriptName("MK_FI_COMP1")
        local m2 = quest:GetThingWithScriptName("MK_FI_COMP2")
        if m1 and not m1:IsNull() then
            local f1 = quest:CreateCreature(
                "CREATURE_BOWERSTONE_SLUMS_VILLAGER_MALE_WAREHOUSE_WORKER",
                m1:GetPos(),
                "FishCompCompetitor"
            )
            if f1 and not f1:IsNull() then
                f1:SetDataString("1")
                quest:EntitySetAppearanceMorphSeed(f1, 9)
            end
        end
        if m2 and not m2:IsNull() then
            local f2 = quest:CreateCreature(
                "CREATURE_BOWERSTONE_SLUMS_VILLAGER_MALE_UNEMPLOYED",
                m2:GetPos(),
                "FishCompCompetitor"
            )
            if f2 and not f2:IsNull() then
                f2:SetDataString("2")
                quest:EntitySetAppearanceMorphSeed(f2, 36)
            end
        end
    end
end

function Main(quest, me)
    local S = FishingCompetitionState
    local sign = quest:GetThingWithScriptName("FishCompSign")

    if quest:IsQuestActive("Q_BountyHunt") then
        S.BountyHuntActive = true
        RemoveFishermen(quest)
        if not S.CompetitionWon and sign and not sign:IsNull() then
            quest:SetReadableObjectTextTag(sign, "TEXT_QST_B15_FISH_SIGN_INFO_BANDITS")
        end
    elseif S.BountyHuntActive then
        S.BountyHuntActive = false
        RespawnFishermen(quest)
        if not S.CompetitionWon then
            S.GenerateSignText(quest)
        end
    elseif not S.CompetitionWon then
        if not S.CompetitionRunning then
            if sign and not sign:IsNull() then
                quest:SetReadableObjectTextTag(sign, "TEXT_QST_B15_FISH_SIGN_INFO_RANAWAY")
            end
        elseif S.OrganiserRanAway then
            local orgMkr = quest:GetThingWithScriptName("MK_FC_ORG")
            if orgMkr and not orgMkr:IsNull() then
                quest:CreateCreature("CREATURE_FISHERMAN", orgMkr:GetPos(), "FishCompOrganiser")
            end
            S.GenerateSignText(quest)
            S.OrganiserRanAway = false
            S.CommentIRanAway  = true
        else
            S.GenerateCompetitionEntry()
            S.GenerateSignText(quest)
        end
    else
        S.GenerateSignText(quest)
    end

    if S.AttackCounter > 0 then
        local today = quest:GetDayCount()
        while S.AttackCounter > 0 and today > S.AttackDayCount do
            S.AttackDayCount = S.AttackDayCount + 1
            S.AttackCounter  = S.AttackCounter - 1
            S.HitCount       = S.HitCount - 1
        end
    end
end
