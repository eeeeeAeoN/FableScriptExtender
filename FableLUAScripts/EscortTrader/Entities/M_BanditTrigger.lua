-- M_BanditTrigger entity script (ported from NScript::CQR_EscortTraderScript::CM_BanditTrigger)

local banditTriggered = false

function OnPersist(quest, me, context)
    banditTriggered = quest:PersistTransferBool(context, "BanditTriggered", banditTriggered)
end

function Main(quest, me)
    local S = EscortTraderState
    local C = EscortTraderConstants
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end
    if not S.TraderFollowing or banditTriggered then return end

    local spawnName = me:GetDataString()
    local spawnMkr  = quest:GetThingWithScriptName(spawnName)
    if not spawnMkr or spawnMkr:IsNull() then return end
    local spawnPos  = spawnMkr:GetPos()

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 5.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    while true do
        while quest:IsCameraPosOnScreen(spawnPos) do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end

        local waitTimer = quest:RegisterTimer()
        quest:SetTimer(waitTimer, 3)
        while quest:IsCameraPosOnScreen(spawnPos) and quest:GetTimer(waitTimer) > 0 do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                quest:DeregisterTimer(waitTimer)
                return
            end
        end
        quest:DeregisterTimer(waitTimer)

        if not quest:IsCameraPosOnScreen(spawnPos) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local pool = C.EscortTraderSpawnedBanditType
    local banditDef = pool[math.random(1, #pool)]
    S.BanditSpawnCount = S.BanditSpawnCount + 1
    local bandit = quest:CreateCreature(banditDef, spawnPos, "AttackingBandit")

    local itemDef = spawnMkr:GetDataString()
    if bandit and not bandit:IsNull() and itemDef and itemDef ~= "" and itemDef ~= "NULL" then
        quest:AddItemToContainer(bandit, itemDef)
    end

    banditTriggered = true
    quest:RemoveThing(me, false, true)
end
