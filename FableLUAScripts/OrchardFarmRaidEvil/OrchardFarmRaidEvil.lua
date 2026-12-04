-- OrchardFarmRaidEvil.lua
-- Port of NScript::CQ_OrchardFarmRaidEvilScript

Quest = nil

local QUEST_NAME = "Q_OrchardFarmRaidEvil"
local MAIN_QUEST_NAME = "Q_OrchardFarmRaid"

-- Constants from main.def / CScriptDef
local OFEvilNakedBoastCost            = 80
local OFEvilNakedBoastReward          = 160
local OFEvilNoDamageBoastCost         = 100
local OFEvilNoDamageBoastReward       = 400
local OFEvilNoWeaponsBoastCost        = 100
local OFEvilNoWeaponsBoastReward      = 300
local OFE_NoHealthPotionBoastCost     = 80
local OFE_NoHealthPotionBoastReward   = 160
local OFE_NoBanditsDieBoastCost       = 100
local OFE_NoBanditsDieBoastReward     = 275

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    -- Add Evil boasts matching C++ CQ_OrchardFarmRaidEvilScript::Init
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED", 1, OFEvilNakedBoastCost, OFEvilNakedBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE", 3, OFEvilNoDamageBoastCost, OFEvilNoDamageBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS", 6, OFEvilNoWeaponsBoastCost, OFEvilNoWeaponsBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_USENOHEALTHPOTIONS", 8, OFE_NoHealthPotionBoastCost, OFE_NoHealthPotionBoastReward, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_PROTECTBANDITS", 18, OFE_NoBanditsDieBoastCost, OFE_NoBanditsDieBoastReward, true, "", 0)

    -- Activate the shared engine quest
    Quest:ActivateQuest(MAIN_QUEST_NAME)
end

function Main(questObject)
    Quest = questObject
    -- Intentionally empty in C++ CQ_OrchardFarmRaidEvilScript::Main
end
