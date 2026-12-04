-- SecretBook.lua
-- Entity script for SecretBook in Q_PrisonWardenGame
-- Ported from NScript::CQ_PrisonWardenGameScript::CSecretBook

local TYPE_BY_DATA = {
    RED   = 0,
    GREEN = 1,
    BLUE  = 2,
}

local OPEN_MODELS = {
    [0] = "OBJECT_BOOK_OPEN_01",
    [1] = "OBJECT_BOOK_OPEN_04",
    [2] = "OBJECT_BOOK_OPEN_02",
}

local MASTER_BOOK_FLAGS = {
    [0] = "BooksPreviouslyOpened1",
    [1] = "BooksPreviouslyOpened2",
    [2] = "BooksPreviouslyOpened3",
}

local BookType = 0

function Init(quest, me)
    BookType = TYPE_BY_DATA[me:GetDataString()] or 0
    me:SetDataString("NULL")
end

function Main(quest, me)
    local S = PrisonWardenGameState
    if not me:IsAlive() then return end

    local flagName = MASTER_BOOK_FLAGS[BookType]
    if quest:GetMasterGameState(flagName) then
        local openDef = OPEN_MODELS[BookType] or OPEN_MODELS[0]
        local newBook = quest:CreateObject(openDef, me:GetPos(), "")
        if newBook and not newBook:IsNull() then
            quest:EntitySetFacingAngle(newBook, me:GetAngleXY() + 0.25, true)
        end
        quest:RemoveThing(me, false, true)
        return
    end

    local pos = me:GetPos()
    quest:CreateEffectAtPos("SPARKLES_SMALL", { x = pos.x, y = pos.y, z = pos.z + 0.1 }, 0.0, false, false)

    while true do
        if me:MsgIsUsedByHero() then
            if S.HeroHasSecretDiaryKey then
                quest:SetMasterGameState(flagName, true)
                S.SecretDiaryOpened = true
                S.BookOpened        = BookType
                S.SThingBookOpened  = me
                while me:IsAlive() and quest:NewScriptFrame(me) do end
                return
            else
                quest:DisplayGameInfo("TEXT_QST_055_DIARY_LOCKED")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
