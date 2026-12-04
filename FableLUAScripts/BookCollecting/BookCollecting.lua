-- V_BookCollecting quest script ported from C++ (NScript::CV_BookCollectingScript)

local BOOKS_NUMBER_TOTAL = 40

local BOOK_DEF_NAMES = {
    [0]  = "OBJECT_BOOK_RAISE_AGREEABILITY",
    [1]  = "OBJECT_BOOK_STORY_08",
    [2]  = "OBJECT_BOOK_STORY_13",
    [3]  = "OBJECT_BOOK_GUILD_CREATURES",
    [4]  = "OBJECT_BOOK_STORY_14",
    [5]  = "OBJECT_BOOK_GUILD_NORTHERN_WASTE",
    [6]  = "OBJECT_BOOK_GUILD_CREATURES_02",
    [7]  = "OBJECT_BOOK_GUILD_MAXLEY",
    [8]  = "OBJECT_BOOK_GUILD_WHITE_BALVERINE",
    [9]  = "OBJECT_BOOK_GUILD_CREATURES_03",
    [10] = "OBJECT_BOOK_GUILD_OK1",
    [11] = "OBJECT_BOOK_GUILD_LOVE_STORY",
    [12] = "OBJECT_BOOK_GUILD_ARENA",
    [13] = "OBJECT_BOOK_GUILD_DRAGONS",
    [14] = "OBJECT_BOOK_GUILD_OTHER_LAND",
    [15] = "OBJECT_BOOK_GUILD_JACK1",
    [16] = "OBJECT_BOOK_STORY_02",
    [17] = "OBJECT_BOOK_RAISE_SEXINESS",
    [18] = "OBJECT_BOOK_STORY_12",
    [19] = "OBJECT_BOOK_GUILD_TWINBLADE",
    [20] = "OBJECT_BOOK_RAISE_SCARINESS",
    [21] = "OBJECT_BOOK_STORY_07",
    [22] = "OBJECT_BOOK_REDUCE_SCARINESS",
    [23] = "OBJECT_BOOK_REDUCE_SEXINESS",
    [24] = "OBJECT_BOOK_REDUCE_AGREEABILITY",
    [25] = "OBJECT_BOOK_STORY_15",
    [26] = "OBJECT_BOOK_STORY_03",
    [27] = "OBJECT_BOOK_STORY_10",
    [28] = "OBJECT_BOOK_STORY_04",
    [29] = "OBJECT_BOOK_STORY_06",
    [30] = "OBJECT_BOOK_STORY_16",
    [31] = "OBJECT_HAUNTED_DIARY_01",
    [32] = "OBJECT_BOOK_BLOODLINE",
    [33] = "OBJECT_BOOK_GUILD_WEAPONS",
    [34] = "OBJECT_BOOK_GUILD_SPELLS",
    [35] = "OBJECT_BOOK_GUILD_SEERS",
    [36] = "OBJECT_BOOK_STORY_05",
    [37] = "OBJECT_BOOK_STORY_01",
    [38] = "OBJECT_BOOK_GUILD_CREATURES_04",
    [39] = "OBJECT_BOOK_GUILD_HISTORY",
}

local BOOK_REACTIONS = {
    [2] = {
        boyMarker = "MK_BSAS_BOY",
        girlMarker = "MK_BSAS_GIRL",
        lines = {
            { speaker = "boy0",  dialogue = "NULL",                           anim = "CS_CONV_HAPPY2_INTO",               animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK02_REACTION_10", anim = "CS_CONV_HAPPY_BR1",                 animLoop = "CS_CONV_HAPPY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK02_REACTION_20", anim = "CS_CONV_HAPPY2_BR2",                animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK02_REACTION_30", anim = "CS_CONV_HAPPY_BR4",                 animLoop = "CS_CONV_HAPPY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK02_REACTION_40", anim = "CS_CONV_HAPPY2_BR1",                animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK02_REACTION_50", anim = "CS_CONV_ANGRY_BR2",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK02_REACTION_60", anim = "CS_CONV_ANGRY_BR1",                 animLoop = "CS_CONV_ANGRY_LOOP" },
        }
    },
    [12] = {
        boyMarker = "MK_BSAF_BOY",
        girlMarker = "MK_BSAF_GIRL",
        lines = {
            { speaker = "girl0", dialogue = "NULL",                           anim = "CS_CONV_HAPPY2_INTO",               animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK12_REACTION_10", anim = "CS_CONV_ANGRY_BR1",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK12_REACTION_20", anim = "CS_CONV_HAPPY2_BR1",                animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK12_REACTION_30", anim = "CS_CONV_ANGRY_BR2",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK12_REACTION_40", anim = "CS_CONV_HAPPY2_BR2",                animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK12_REACTION_50", anim = "CS_CONV_STROPPY_INTO",              animLoop = "CS_CONV_STROPPY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK12_REACTION_60", anim = "CS_CONV_HAPPY2_OUTOF",              animLoop = "CS_CONV_HAPPY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK12_REACTION_70", anim = "CS_CONV_STROPPY_BR2",               animLoop = "CS_CONV_STROPPY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK12_REACTION_80", anim = "CS_CONV_HAPPY_BR1",                 animLoop = "CS_CONV_HAPPY_LOOP" },
        }
    },
    [17] = {
        boyMarker = "MK_BSAF_BOY",
        girlMarker = "MK_BSAF_GIRL",
        lines = {
            { speaker = "girl0", dialogue = "NULL",                           anim = "CS_CONV_HAPPY2_INTO",               animLoop = "CS_CONV_HAPPY2_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK17_REACTION_10", anim = "CS_CONV_HAPPY_BR1",                 animLoop = "CS_CONV_HAPPY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK17_REACTION_20", anim = "CS_CONV_HAPPY2_OUTOF",              animLoop = "ST_IDLE_SUBTLE" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK17_REACTION_30", anim = "CS_CONV_HAPPY_BR1",                 animLoop = "CS_CONV_HAPPY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK17_REACTION_40", anim = "BOY_BORED_SHIMMY_01",               animLoop = "ST_IDLE_SUBTLE" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK17_REACTION_50", anim = "CS_CONV_HAPPY_BR3",                 animLoop = "CS_CONV_HAPPY_LOOP" },
        }
    },
    [20] = {
        boyMarker = "MK_BSAL_BOY",
        girlMarker = "MK_BSAL_GIRL",
        lines = {
            { speaker = "boy0",  dialogue = "NULL",                           anim = "BOY_PULLING_FACES_01",              animLoop = "NULL" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK20_REACTION_10", anim = "CS_CONV_ANGRY_BR4",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK20_REACTION_20", anim = "CS_CONV_ANGRY_BR3",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK20_REACTION_30", anim = "CS_CONV_ANGRY_BR1",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK20_REACTION_40", anim = "BOY_KICKING_OBJECT_ON_GROUND_01",   animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK20_REACTION_50", anim = "CS_CONV_STROPPY_INTO",              animLoop = "CS_CONV_STROPPY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK20_REACTION_60", anim = "CS_CONV_STROPPY_BR1",               animLoop = "CS_CONV_STROPPY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK20_REACTION_70", anim = "CS_CONV_ANGRY_BR2",                 animLoop = "CS_CONV_ANGRY_LOOP" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK20_REACTION_80", anim = "CS_CONV_STROPPY_BR2",               animLoop = "CS_CONV_STROPPY_LOOP" },
            { speaker = "boy0",  dialogue = "TEXT_QST_B16_BOOK20_REACTION_90", anim = "CS_CONV_ANGRY_BR4",                 animLoop = "CS_CONV_ANGRY_LOOP" },
        }
    },
    [24] = {
        boyMarker = "MK_BSAF_BOY",
        girlMarker = "MK_BSAF_GIRL",
        lines = {
            { speaker = "girl0", dialogue = "NULL",                           anim = "STANDARD_YAWN",                     animLoop = "NULL" },
            { speaker = "boy0",  dialogue = "NULL",                           anim = "CS_CHILD_FART",                     animLoop = "NULL" },
            { speaker = "girl0", dialogue = "NULL",                           anim = "ST_OPINION_RIDICULE_SNIGGER",       animLoop = "NULL" },
            { speaker = "boy0",  dialogue = "NULL",                           anim = "CS_CHILD_BURP",                     animLoop = "NULL" },
            { speaker = "girl0", dialogue = "NULL",                           anim = "ST_OPINION_RIDICULE_BELLY_LAUGH",   animLoop = "NULL" },
            { speaker = "boy0",  dialogue = "NULL",                           anim = "BOY_PICKING_NOSE_01",               animLoop = "NULL" },
            { speaker = "girl0", dialogue = "TEXT_QST_B16_BOOK24_REACTION_10", anim = "ST_POINT_AWAY_GET_OUT",            animLoop = "NULL" },
        }
    },
}

local function DoReactionConversation(quest, line, boy, girl)
    local speaker = quest:GetThingWithScriptName(line.speaker)
    local convoId = -1

    if line.dialogue ~= "NULL" and speaker and not speaker:IsNull() then
        convoId = quest:AddNewConversation(speaker, false, false)
        local hero = quest:GetHero()
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, line.dialogue, speaker, hero, false)
    end

    local actor = nil
    if line.speaker == "boy0" then
        actor = boy
    elseif line.speaker == "girl0" then
        actor = girl
    end

    if actor and not actor:IsNull() then
        if line.animLoop ~= "NULL" then
            actor:PlayAnimation_NonBlocking(line.anim, false, true, false)
            actor:PlayLoopingAnimation_NonBlocking(line.animLoop, -1, false, true)
        else
            actor:PlayAnimation_NonBlocking(line.anim, false, true, true)
        end

        while ((convoId ~= -1 and quest:IsConversationActive(convoId)) or actor:IsPerformingScriptTask())
              and not quest:GetStateBool("ReadingBook") do
            if not quest:NewScriptFrame() then
                if convoId ~= -1 then quest:RemoveConversation(convoId, false) end
                return false
            end
        end
    end

    if convoId ~= -1 then
        quest:RemoveConversation(convoId, false)
    end

    return true
end

local function RunBookReaction(quest, bookNumber)
    local reaction = BOOK_REACTIONS[bookNumber]
    if not reaction then return end

    local boy = quest:GetThingWithScriptName("boy0")
    local girl = quest:GetThingWithScriptName("girl0")
    local boyMarker = quest:GetThingWithScriptName(reaction.boyMarker)
    local girlMarker = quest:GetThingWithScriptName(reaction.girlMarker)

    local hasBoy = boy and not boy:IsNull()
    local hasGirl = girl and not girl:IsNull()

    if hasBoy then
        boy:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
        if boyMarker and not boyMarker:IsNull() then
            quest:EntityTeleportToThing(boy, boyMarker, false)
        end
        quest:SetIsPushableByHero(boy, false)
        boy:ClearAllActionsIncludingLoopingAnimations()
        boy:ClearCommands()
    end

    if hasGirl then
        girl:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
        if girlMarker and not girlMarker:IsNull() then
            quest:EntityTeleportToThing(girl, girlMarker, false)
        end
        quest:SetIsPushableByHero(girl, false)
        girl:ClearAllActionsIncludingLoopingAnimations()
        girl:ClearCommands()
    end

    for _, line in ipairs(reaction.lines) do
        if quest:GetStateBool("ReadingBook") then
            break
        end
        if not quest:NewScriptFrame() then
            break
        end
        if not DoReactionConversation(quest, line, boy, girl) then
            break
        end
    end

    if hasBoy then
        quest:SetIsPushableByHero(boy, true)
        boy:ClearAllActionsIncludingLoopingAnimations()
        boy:ClearCommands()
        boy:ReleaseControl()
    end

    if hasGirl then
        quest:SetIsPushableByHero(girl, true)
        girl:ClearAllActionsIncludingLoopingAnimations()
        girl:ClearCommands()
        girl:ReleaseControl()
    end
end

function WatchBookReaction(quest)
    while quest:NewScriptFrame() do
        local pending = quest:GetStateInt("PendingReactionBook")
        if pending ~= nil and pending >= 0 then
            quest:SetStateInt("PendingReactionBook", -1)
            RunBookReaction(quest, pending)
        end
    end
end

function Init(quest)
    quest:SetStateBool("ReadingBook", false)
    quest:SetStateInt("PendingReactionBook", -1)
    quest:SetStateBool("DoneIntro", false)
    quest:SetStateBool("HatRewarded", false)
    quest:SetStateBool("KeyRewarded", false)
    quest:SetStateInt("GossipState", 0)
    quest:SetStateBool("HasInformation", false)
    quest:SetStateInt("BooksDonated", 0)
    quest:SetStateInt("GoodBooksDonated", 0)
    quest:SetStateInt("LastBookRequested", -1)

    for i = 0, BOOKS_NUMBER_TOTAL - 1 do
        quest:SetStateBool("BookDonated_" .. i, false)
        quest:SetStateBool("BookOwned_" .. i, false)
        quest:SetStateString("BookDef_" .. i, BOOK_DEF_NAMES[i])
    end
end

function OnPersist(quest, context)
    local doneIntro = quest:GetStateBool("DoneIntro") or false
    quest:SetStateBool("DoneIntro", quest:PersistTransferBool(context, "DoneIntro", doneIntro))

    local hatRewarded = quest:GetStateBool("HatRewarded") or false
    quest:SetStateBool("HatRewarded", quest:PersistTransferBool(context, "HatRewarded", hatRewarded))

    local keyRewarded = quest:GetStateBool("KeyRewarded") or false
    quest:SetStateBool("KeyRewarded", quest:PersistTransferBool(context, "KeyRewarded", keyRewarded))

    local gossipState = quest:GetStateInt("GossipState") or 0
    quest:SetStateInt("GossipState", quest:PersistTransferInt(context, "GossipState", gossipState))

    local hasInfo = quest:GetStateBool("HasInformation") or false
    quest:SetStateBool("HasInformation", quest:PersistTransferBool(context, "HasInformation", hasInfo))

    local booksDonated = quest:GetStateInt("BooksDonated") or 0
    quest:SetStateInt("BooksDonated", quest:PersistTransferInt(context, "BooksDonated", booksDonated))

    local goodBooks = quest:GetStateInt("GoodBooksDonated") or 0
    quest:SetStateInt("GoodBooksDonated", quest:PersistTransferInt(context, "GoodBooksDonated", goodBooks))

    local lastBook = quest:GetStateInt("LastBookRequested") or -1
    quest:SetStateInt("LastBookRequested", quest:PersistTransferInt(context, "LastBookRequested", lastBook))

    for i = 0, BOOKS_NUMBER_TOTAL - 1 do
        local donated = quest:GetStateBool("BookDonated_" .. i) or false
        quest:SetStateBool("BookDonated_" .. i, quest:PersistTransferBool(context, "BookDonated_" .. i, donated))

        local owned = quest:GetStateBool("BookOwned_" .. i) or false
        quest:SetStateBool("BookOwned_" .. i, quest:PersistTransferBool(context, "BookOwned_" .. i, owned))
    end
end

function Main(quest)
    quest:AddEntityBinding("BS_Teacher", "BookCollecting/Entities/BS_Teacher")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("BowerstoneSlums") do
        if not quest:NewScriptFrame() then return end
    end

    quest:CreateThread("WatchBookReaction")

    while quest:NewScriptFrame() do
        -- Keep parent script alive so WatchBookReaction can serve BS_Teacher
    end
end
