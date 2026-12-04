-- SwordOfStrength entity script (ported from NScript::CV_SwordInTheStoneScript::CSwordOfStrength)

function Init(quest, me)
    quest:SetThingAsUsable(me, true)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function Main(quest, me)
    local S = SwordInTheStoneState

    quest:EntitySetAsOpinionSourceByString(me, "OPINION_SOURCE_SWORD_IN_THE_STONE")
    S.CrowdSwordPullActive      = false
    S.CrowdMemberPullingCurrent = nil

    while me:IsAlive() do
        if me:MsgIsUsedByHero() and not S.SwordCutscene then
            if not S.CrowdAttemptingToPullSword then
                S.SwordCutscene = true
            else
                local crowd = quest:GetAllThingsWithScriptName("SwordCrowd")
                local chosen = nil
                if crowd and #crowd > 0 then
                    for _, member in ipairs(crowd) do
                        if member and not member:IsNull() and member:IsAlive()
                           and (not S.CrowdMemberPullingCurrent or not member:IsEqualTo(S.CrowdMemberPullingCurrent)) then
                            chosen = member
                            break
                        end
                    end
                    if not chosen and crowd[1] and not crowd[1]:IsNull() and crowd[1]:IsAlive() then
                        chosen = crowd[1]
                    end
                end

                local hero = quest:GetHero()
                if chosen and hero and not hero:IsNull() then
                    local cid = quest:AddNewConversation(chosen, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_062_WAIT", chosen, hero, false)
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end
