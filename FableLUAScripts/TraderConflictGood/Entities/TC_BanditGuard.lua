-- TC_BanditGuard entity script (ported from NScript::CQ_TraderConflictGoodScript::CTC_BanditGuard)

local SCRIPT_AI_PRIORITY_MEDIUM = 3

local BANDIT_CLOTHES = {
    "OBJECT_HERO_SHIRT_BANDITCAMP",
    "OBJECT_HERO_TROUSERS_BANDITCAMP",
    "OBJECT_HERO_HAT_BANDITCAMP",
    "OBJECT_HERO_BOOTS_BANDITCAMP",
    "OBJECT_HERO_GLOVES_BANDITCAMP",
}

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

function Main(quest, me)
    local S = TraderConflictGoodState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    if quest:IsRegionLoaded("BanditCampEntrance") and S.FirstRegionDead then
        quest:RemoveThing(me, false, true)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    local hero = quest:GetHero()
    local wearingAll = true
    local wearingAny = false
    if hero and not hero:IsNull() then
        for _, item in ipairs(BANDIT_CLOTHES) do
            if quest:IsWearingClothingItem(hero, item) then
                wearingAny = true
            else
                wearingAll = false
            end
        end
    else
        wearingAll = false
    end

    if not S.CommentedOnBanditCostume and wearingAll then
        PlayConvLine(quest, me, "TEXT_QST_B11_BANDIT_ATTACK_WEARING_BANDIT_COSTUME_10")
        S.CommentedOnBanditCostume = true
    elseif not S.CommentedOnBanditCostume and wearingAny then
        PlayConvLine(quest, me, "TEXT_QST_B11_BANDIT_ATTACK_WEARING_PART_BANDIT_COSTUME_10")
        S.CommentedOnBanditCostume = true
    else
        local tag = (S.BanditSecurityLinesSaid == 0)
            and "TEXT_QST_B11_BANDIT_SECURITY_ATTACK_HERO_10"
            or "TEXT_QST_B11_BANDIT_SECURITY_ATTACK_HERO_20"
        PlayConvLine(quest, me, tag)
        if S.BanditSecurityLinesSaid >= 1 then
            S.BanditSecurityLinesSaid = 0
        else
            S.BanditSecurityLinesSaid = S.BanditSecurityLinesSaid + 1
        end
    end

    me:ReleaseControl()
    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
