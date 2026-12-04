-- IngredientOwner.lua
-- Entity script for IngredientOwner in BarrowFields
-- Port of NScript::CV_SickChildScript::CIngredientOwner

local HERO_ABILITY_HEAL_LIFE_SPELL  = 14
local GROUP_SELECT_NONE             = 0
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local CRIME_THEFT                   = 6
local OPINION_POST_DEED_TYPE_ALL    = 7
local INGREDIENT_OBJECT             = "OBJECT_MUSHROOM_BLUE_01"
local BOUGHT_MUSHROOM_MORALITY      = 0.02
local STOLE_MUSHROOM_MORALITY       = -0.02

local function speakMovie(quest, me, textKey)
    if quest:IsActiveThreadTerminating() then
        return false
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, GROUP_SELECT_NONE, false, true, false)
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return not quest:IsActiveThreadTerminating()
end

function Init(quest, me)
    quest:SetStateBool("IngredientOwner_BoughtSpecialStuff", false)
    quest:SetStateBool("IngredientOwner_StoleSpecialStuff", false)

    if not quest:GetStateBool("OwnerAlive") then
        quest:RemoveThing(me, false, true)
    end
end

function OnPersist(quest, me, context)
    local bought = quest:GetStateBool("IngredientOwner_BoughtSpecialStuff") or false
    bought = quest:PersistTransferBool(context, "BoughtSpecialStuff", bought)
    quest:SetStateBool("IngredientOwner_BoughtSpecialStuff", bought)

    local stole = quest:GetStateBool("IngredientOwner_StoleSpecialStuff") or false
    stole = quest:PersistTransferBool(context, "StoleSpecialStuff", stole)
    quest:SetStateBool("IngredientOwner_StoleSpecialStuff", stole)
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        quest:SetStateBool("OwnerAlive", false)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then return end
    end

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    local mySpecialStuff = quest:GetThingWithScriptName("Ingredient")

    if quest:GetStateBool("IngredientOwner_BoughtSpecialStuff") then
        if quest:IsActiveThreadTerminating() then
            me:ReleaseControl()
            return
        end
        if mySpecialStuff then
            quest:RemoveThing(mySpecialStuff, false, true)
        end
    else
        if quest:IsActiveThreadTerminating() then
            me:ReleaseControl()
            return
        end
        quest:SetThingHasInformation(me, false, true, false)
    end

    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)

    if quest:IsActiveThreadTerminating() then
        me:ReleaseControl()
        return
    end

    while true do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            if not quest:GetStateBool("IngredientOwner_BoughtSpecialStuff") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if (quest:GetHealth(me) or 0.0) > 0.0 then
                    local hero = quest:GetHero()
                    if hero then
                        me:Speak(hero, "TEXT_QST_B10_TRADER_INTRO", GROUP_SELECT_NONE, false, true, false)
                    end
                end

                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                local answer = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_B10_TRADER_BUY_MUSHROOM_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    "",
                    true
                )

                if answer < 0 or quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end

                if answer == 1 then
                    if (quest:GetHeroGold() or 0) >= 1500 then
                        if quest:IsActiveThreadTerminating() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            return
                        end

                        quest:GiveHeroObject(INGREDIENT_OBJECT, -1, false)
                        if mySpecialStuff then
                            quest:RemoveThing(mySpecialStuff, false, true)
                        end
                        quest:GiveHeroGold(-1500)
                        quest:EntityGiveGold(me, 1500)

                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            local hero = quest:GetHero()
                            if hero then
                                me:Speak(hero, "TEXT_QST_B10_TRADER_BOUGHT_MUSHROOM_10", GROUP_SELECT_NONE, false, true, false)
                            end
                        end

                        quest:SetStateBool("IngredientOwner_BoughtSpecialStuff", true)
                        quest:GiveHeroMorality(BOUGHT_MUSHROOM_MORALITY)
                        quest:ClearThingHasInformation(me)
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            local hero = quest:GetHero()
                            if hero then
                                me:Speak(hero, "TEXT_QST_B10_TRADER_NOT_ENOUGH_MONEY_10", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                else
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        local hero = quest:GetHero()
                        if hero then
                            me:Speak(hero, "TEXT_QST_B10_TRADER_NOT_BOUGHT_MUSHROOM_10", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                if quest:IsActiveThreadTerminating() then
                    me:ReleaseControl()
                    return
                end
            else
                if quest:GetStateBool("IngredientOwner_StoleSpecialStuff") then
                    if not speakMovie(quest, me, "TEXT_QST_B10_TRADER_POST_STOLE_MUSHROOM_10") then
                        me:ReleaseControl()
                        return
                    end
                else
                    if not speakMovie(quest, me, "TEXT_QST_B10_TRADER_POST_BOUGHT_MUSHROOM_10") then
                        me:ReleaseControl()
                        return
                    end
                end
            end
        end

        if not quest:GetStateBool("IngredientOwner_BoughtSpecialStuff")
            and mySpecialStuff and not quest:IsAlive(mySpecialStuff)
        then
            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if (quest:GetHealth(me) or 0.0) > 0.0 then
                local hero = quest:GetHero()
                if hero then
                    me:Speak(hero, "TEXT_QST_B10_TRADER_STOLE_MUSHROOM_10", GROUP_SELECT_NONE, false, true, false)
                end
            end

            quest:SetStateBool("IngredientOwner_BoughtSpecialStuff", true)
            quest:SetStateBool("IngredientOwner_StoleSpecialStuff", true)
            quest:GiveHeroMorality(STOLE_MUSHROOM_MORALITY)
            quest:ClearThingHasInformation(me)

            local village = quest:GetThingWithScriptName("VILLAGE_BARROWFIELDS")
            if village then
                quest:AddCrimeCommitted(village, CRIME_THEFT, OPINION_POST_DEED_TYPE_ALL)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end
        end

        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end
end
