-- TC_BanditHostageKeeper entity script (ported from NScript::CQ_TraderConflictGoodScript::CTC_BanditHostageKeeper)

local SCRIPT_AI_PRIORITY_MEDIUM = 3

function Main(quest, me)
    local S = TraderConflictGoodState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    if quest:IsRegionLoaded("BanditCampEntrance")
       and (S.FirstRegionDead
            or (S.RescuedTraders and S.RescuedTraders["TRADERA"])
            or (S.EscapedTraders and S.EscapedTraders["TRADERA"])) then
        quest:RemoveThing(me, false, true)
        return
    end

    S.KilledKeepers = S.KilledKeepers or {}
    local regionName = quest:IsRegionLoaded("BanditCampEntrance") and "BanditCampEntrance"
        or (quest:IsRegionLoaded("BanditCampCentre") and "BanditCampCentre" or "Other")
    local homePos = me:GetHomePos() or me:GetPos()
    local keeperKey = homePos
        and (regionName .. "_" .. tostring(math.floor(homePos.x)) .. "_" .. tostring(math.floor(homePos.y)))
        or nil
    if keeperKey and S.KilledKeepers[keeperKey] then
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
            if keeperKey and (not me:IsAlive() or me:IsDead() or me:MsgIsKilledBy("")) then
                S.KilledKeepers[keeperKey] = true
            end
            return
        end
    end

    if math.random(0, 4) == 0 then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            local tag = (S.BanditSecurityLinesSaid == 0)
                and "TEXT_QST_B11_BANDIT_SECURITY_ATTACK_HERO_10"
                or "TEXT_QST_B11_BANDIT_SECURITY_ATTACK_HERO_20"
            quest:AddLineToConversation(cid, tag, me, hero, false)
        end
        if S.BanditSecurityLinesSaid >= 1 then
            S.BanditSecurityLinesSaid = 0
        else
            S.BanditSecurityLinesSaid = S.BanditSecurityLinesSaid + 1
        end
    end

    me:ReleaseControl()
    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end
    if keeperKey and (not me:IsAlive() or me:IsDead() or me:MsgIsKilledBy("")) then
        S.KilledKeepers[keeperKey] = true
    end
end
