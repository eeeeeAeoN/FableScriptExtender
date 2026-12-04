-- OrchardFarmRaidGood.lua
-- Port of NScript::CQ_OrchardFarmRaidGoodScript

Quest = nil

local QUEST_NAME = "Q_OrchardFarmRaidGood"
local MAIN_QUEST_NAME = "Q_OrchardFarmRaid"

-- Constants from main.def / CScriptDef
local OFGoodNakedBoastCost        = 80
local OFGoodNakedBoastReward      = 160
local OFGoodNoDamageBoastCost     = 100
local OFGoodNoDamageBoastReward   = 400
local OFGoodNoWeaponsBoastCost    = 100
local OFGoodNoWeaponsBoastReward  = 300
local OFG_NoCratesStolenBoastCost = 80
local OFG_NoCratesStolenBoastReward = 180
local OFG_NoGuardsDieBoastCost    = 100
local OFG_NoGuardsDieBoastReward  = 250

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    -- Add Good boasts matching C++ CQ_OrchardFarmRaidGoodScript::Init
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED", 1, OFGoodNakedBoastCost, OFGoodNakedBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE", 3, OFGoodNoDamageBoastCost, OFGoodNoDamageBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS", 6, OFGoodNoWeaponsBoastCost, OFGoodNoWeaponsBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOCRATESSTOLEN", 17, OFG_NoCratesStolenBoastCost, OFG_NoCratesStolenBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_PROTECTGUARDS", 19, OFG_NoGuardsDieBoastCost, OFG_NoGuardsDieBoastReward, false, "", 0)

    -- Activate the shared engine quest
    Quest:ActivateQuest(MAIN_QUEST_NAME)
end

function Main(questObject)
    Quest = questObject
    -- Intentionally empty in C++ CQ_OrchardFarmRaidGoodScript::Main
end
