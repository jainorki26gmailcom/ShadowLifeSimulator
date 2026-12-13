--!strict

--[[
    SupernaturalConstants
    ---------------------
    Separate ordered constants for Supernatural Ranks and Soul Core Classes.
    Rank and core class remain independent concepts.
]]

local Shared = script.Parent.Parent
local CharacterTypes = require(Shared.Types.CharacterTypes)

local SupernaturalConstants = {}

local DEFAULT_STARTING_RANK: CharacterTypes.SupernaturalRank = "Dormant"
SupernaturalConstants.DEFAULT_STARTING_RANK = DEFAULT_STARTING_RANK

local RANKS: { CharacterTypes.SupernaturalRank } = {
    "Dormant",
    "Awakened",
    "Ascended",
    "Transcendent",
    "Supreme",
    "Sacred",
    "Divine",
}
table.freeze(RANKS)
SupernaturalConstants.RANKS = RANKS

SupernaturalConstants.RANK_ORDER = table.freeze({
    Dormant = 1,
    Awakened = 2,
    Ascended = 3,
    Transcendent = 4,
    Supreme = 5,
    Sacred = 6,
    Divine = 7,
})

local SOUL_CORE_CLASSES: { CharacterTypes.SoulCoreClass } = {
    "Beast",
    "Monster",
    "Demon",
    "Devil",
    "Tyrant",
    "Terror",
    "Titan",
}
table.freeze(SOUL_CORE_CLASSES)
SupernaturalConstants.SOUL_CORE_CLASSES = SOUL_CORE_CLASSES

SupernaturalConstants.SOUL_CORE_CLASS_ORDER = table.freeze({
    Beast = 1,
    Monster = 2,
    Demon = 3,
    Devil = 4,
    Tyrant = 5,
    Terror = 6,
    Titan = 7,
})

return table.freeze(SupernaturalConstants)
