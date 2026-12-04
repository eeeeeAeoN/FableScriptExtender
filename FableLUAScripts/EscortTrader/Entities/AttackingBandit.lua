-- AttackingBandit entity script (ported from NScript::CQR_EscortTraderScript::CAttackingBandit)

local SCRIPT_AI_PRIORITY_HIGH = 3

local screamed = false

function Init(quest, me)
    screamed = false
    quest:EntityAttachToScript(me, EscortTraderState.GetQuestName(quest))
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        EscortTraderState.BanditKillCount = EscortTraderState.BanditKillCount + 1
    end
end

function Main(quest, me)
    local S = EscortTraderState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    local trader = quest:GetThingWithScriptName("TraderToEscort")
    if trader and not trader:IsNull() and trader:IsAlive() then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetThingAsEnemyOfThing(me, hero)
        end
        quest:EntitySetThingAsEnemyOfThing(me, trader)
        me:FollowThing(trader, 1.0, true)

        if not screamed then
            while true do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
                    break
                end
                if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); return end
                if not quest:NewScriptFrame() then
                    if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
                    me:ReleaseControl()
                    return
                end
            end

            quest:PlaySoundOnThing(me, "SND_MAN_05_NONSPEECH_AMBUSHLAUGH_0" .. tostring(S.BanditSpawnCount))
            screamed = true
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                me:StopFollowingThing(hero)
            end
        end

        me:ReleaseControl()
        quest:GiveThingBestEnemyTarget(me, trader)

        while trader:IsAlive() do
            if not me:IsAlive() then OnPredicateFail(quest, me); return end
            if not quest:NewScriptFrame(me) then
                if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
                return
            end
        end
    else
        me:ReleaseControl()
    end

    if not me:IsAlive() then OnPredicateFail(quest, me) end
end
