--!strict

--[[
    SnapshotRedactor
    ----------------
    Pure server-side boundary mapper that builds explicitly whitelisted client
    DTOs field-by-field from runtime projection inputs. Never leaks baseAttributes,
    hiddenPotential, latentTraitSeeds, undiscovered traits, archived ancestor
    self-knowledge, or other characters' epistemic state.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = Shared:WaitForChild("Constants")
local Types = Shared:WaitForChild("Types")

local SchemaConstants = require(Constants:WaitForChild("SchemaConstants"))
local CharacterConstants = require(Constants:WaitForChild("CharacterConstants"))
local CharacterTypes = require(Types:WaitForChild("CharacterTypes"))
local FamilyAndChronicleTypes = require(Types:WaitForChild("FamilyAndChronicleTypes"))
local ReplicatedStateTypes = require(Types:WaitForChild("ReplicatedStateTypes"))

local ServerScriptService = script.Parent.Parent
local ServerTypes = ServerScriptService:WaitForChild("Types")
local ServerCharacterTypes = require(ServerTypes:WaitForChild("ServerCharacterTypes"))

local SnapshotRedactor = {}

local function projectAttributes(
    attrs: CharacterTypes.AttributeMap
): ReplicatedStateTypes.ClientAttributeMap
    return {
        Strength = attrs.Strength,
        Endurance = attrs.Endurance,
        Agility = attrs.Agility,
        Vitality = attrs.Vitality,
        Intelligence = attrs.Intelligence,
        Perception = attrs.Perception,
        Willpower = attrs.Willpower,
        Memory = attrs.Memory,
        Charisma = attrs.Charisma,
        Persuasion = attrs.Persuasion,
        Reputation = attrs.Reputation,
    }
end

local function projectBiologicalParentage(
    parentage: FamilyAndChronicleTypes.BiologicalParentage,
    characterKnowsParentage: boolean
): ReplicatedStateTypes.ClientBiologicalParentageView
    -- Fail closed whenever simulation ground truth is unreliable OR character lacks knowledge.
    -- Never infer character knowledge from nil parent IDs.
    local isGroundTruthKnown = not parentage.isParentageActuallyUnknown
    local isParentageKnown = isGroundTruthKnown and (characterKnowsParentage == true)

    if not isParentageKnown then
        return {
            motherId = nil,
            fatherId = nil,
            isParentageKnown = false,
        }
    end

    return {
        motherId = parentage.motherId,
        fatherId = parentage.fatherId,
        isParentageKnown = true,
    }
end

local function projectChronicleEntry(
    entry: FamilyAndChronicleTypes.ChronicleEntry
): ReplicatedStateTypes.ClientChronicleEntry
    local actorsCopy: { string } = {}
    for _, actorId in entry.actorIds do
        table.insert(actorsCopy, actorId)
    end
    return {
        id = entry.id,
        year = entry.year,
        scope = entry.scope,
        eventKey = entry.eventKey,
        summary = entry.summary,
        actorIds = actorsCopy,
    }
end

local function projectSupernatural(
    supernatural: CharacterTypes.SupernaturalProgression,
    knowsBiologicalLineage: boolean
): ReplicatedStateTypes.ClientSupernaturalView
    local aspectView: ReplicatedStateTypes.ClientAspectView? = nil
    if supernatural.aspect ~= nil then
        aspectView = {
            id = supernatural.aspect.id,
            templateId = supernatural.aspect.templateId,
        }
    end

    local bloodlineView: ReplicatedStateTypes.ClientBloodlineView? = nil
    if knowsBiologicalLineage == true and supernatural.bloodline ~= nil then
        bloodlineView = {
            id = supernatural.bloodline.id,
            templateId = supernatural.bloodline.templateId,
        }
    end

    local flawView: ReplicatedStateTypes.ClientFlawView? = nil
    if supernatural.flaw ~= nil then
        flawView = {
            id = supernatural.flaw.id,
            templateId = supernatural.flaw.templateId,
        }
    end

    local abilitiesView: { [string]: ReplicatedStateTypes.ClientAbilityView } = {}
    for abilityId, ability in supernatural.abilities do
        abilitiesView[abilityId] = {
            id = ability.id,
            templateId = ability.templateId,
        }
    end

    return {
        rank = supernatural.rank,
        coreClass = supernatural.coreClass,
        aspect = aspectView,
        bloodline = bloodlineView,
        flaw = flawView,
        abilities = abilitiesView,
    }
end

--- Projects runtime-derived effective character attributes, skills, discovered
--- traits, and lineage-redacted supernatural state into a ClientCharacterSnapshot.
function SnapshotRedactor.ToClientCharacterSnapshot(
    context: ServerCharacterTypes.CharacterRuntimeContext,
    knowsBiologicalLineage: boolean
): ReplicatedStateTypes.ClientCharacterSnapshot
    local character = context.character

    local skillsView: { [string]: ReplicatedStateTypes.ClientSkillView } = {}
    for skillId, skill in character.skills do
        skillsView[skillId] = {
            id = skill.id,
            templateId = skill.templateId,
            level = skill.level,
            progressToNextLevel = skill.progressToNextLevel,
        }
    end

    -- Undiscovered traits (both Dormant and Manifested) are strictly excluded.
    local traitsView: { [string]: ReplicatedStateTypes.ClientTraitView } = {}
    for traitId, trait in character.traits do
        if trait.discoveryState == CharacterConstants.DISCOVERY_STATES.Discovered then
            traitsView[traitId] = {
                id = trait.id,
                templateId = trait.templateId,
                origin = trait.origin,
                manifestationState = trait.manifestationState,
                acquiredYear = trait.acquiredYear,
            }
        end
    end

    return {
        id = character.id,
        fullName = character.fullName,
        birthYear = character.birthYear,
        currentAge = context.currentAge,
        effectiveAttributes = projectAttributes(context.effectiveAttributes),
        skills = skillsView,
        traits = traitsView,
        supernatural = projectSupernatural(character.supernatural, knowsBiologicalLineage),
    }
end

--- Projects household membership, multi-household social links, redacted own
--- parentage/lineage, and redacted archived ancestors for the viewing character.
function SnapshotRedactor.ToClientFamilyView(
    character: ServerCharacterTypes.ServerCharacterRecord,
    currentHousehold: ServerCharacterTypes.ServerHouseholdRecord,
    resolvedSocialLinks: { FamilyAndChronicleTypes.SocialFamilyLink },
    legacy: ServerCharacterTypes.ServerLegacyRecord,
    resolvedKnowledge: ServerCharacterTypes.DerivedKnowledgeInput
): ReplicatedStateTypes.ClientFamilyView
    local isOwnLineageKnown = resolvedKnowledge.knowsOwnBiologicalLineage == true
    local ownLineageId: string? = nil
    if isOwnLineageKnown then
        ownLineageId = character.biologicalLineageId
    end

    local socialLinksView: { ReplicatedStateTypes.ClientSocialLinkView } = {}
    local seenRelIds: { [string]: boolean } = {}
    for _, link in resolvedSocialLinks do
        if
            (link.subjectCharacterId == character.id or link.targetCharacterId == character.id)
            and not seenRelIds[link.relationshipId]
        then
            seenRelIds[link.relationshipId] = true
            table.insert(socialLinksView, {
                relationshipId = link.relationshipId,
                householdId = link.householdId,
                subjectCharacterId = link.subjectCharacterId,
                targetCharacterId = link.targetCharacterId,
                relationKind = link.relationKind,
                isAdoptive = link.isAdoptive,
                isLegalGuardian = link.isLegalGuardian,
                startYear = link.startYear,
                endYear = link.endYear,
            })
        end
    end

    local sortedAncestors: { FamilyAndChronicleTypes.AncestorArchiveEntry } = {}
    for _, ancestor in legacy.ancestorArchive do
        table.insert(sortedAncestors, ancestor)
    end
    table.sort(sortedAncestors, function(a, b)
        if a.birthYear ~= b.birthYear then
            return a.birthYear < b.birthYear
        end
        return a.characterId < b.characterId
    end)

    -- Concept B only: strictly consult the current living character's own
    -- `knownAncestors[ancestorId]` map (never `legacy.archivedCharacterSelfKnowledge`
    -- or another family member's knowledge). Absent entries fail closed to false.
    local knownAncestors = resolvedKnowledge.knownAncestors
    local ancestorsView: { ReplicatedStateTypes.ClientAncestorSummary } = {}
    for _, ancestor in sortedAncestors do
        local flags = if knownAncestors ~= nil then knownAncestors[ancestor.characterId] else nil
        local knowsAncParentage = flags ~= nil and flags.knowsBiologicalParentage == true
        local knowsAncLineage = flags ~= nil and flags.knowsBiologicalLineage == true

        local ancestorLineageId: string? = nil
        local inheritedBloodlineId: string? = nil
        if knowsAncLineage then
            ancestorLineageId = ancestor.biologicalLineageId
            inheritedBloodlineId = ancestor.inheritedBloodlineId
        end

        table.insert(ancestorsView, {
            characterId = ancestor.characterId,
            fullName = ancestor.fullName,
            birthYear = ancestor.birthYear,
            deathYear = ancestor.deathYear,
            legacyId = ancestor.legacyId,
            biologicalLineageId = ancestorLineageId,
            isBiologicalLineageKnown = knowsAncLineage,
            biologicalParentage = projectBiologicalParentage(
                ancestor.biologicalParentage,
                knowsAncParentage
            ),
            highestRank = ancestor.highestRank,
            inheritedBloodlineId = inheritedBloodlineId,
            notableSummary = ancestor.notableSummary,
        })
    end

    return {
        currentHouseholdId = currentHousehold.householdId,
        currentHouseholdName = currentHousehold.name,
        legacyId = character.legacyId,
        biologicalLineageId = ownLineageId,
        isBiologicalLineageKnown = isOwnLineageKnown,
        biologicalParentage = projectBiologicalParentage(
            character.biologicalParentage,
            resolvedKnowledge.knowsOwnBiologicalParentage
        ),
        socialLinks = socialLinksView,
        ancestors = ancestorsView,
    }
end

--- Projects personal and family chronicle views field-by-field.
function SnapshotRedactor.ToClientChronicleView(
    character: ServerCharacterTypes.ServerCharacterRecord,
    legacy: ServerCharacterTypes.ServerLegacyRecord
): ReplicatedStateTypes.ClientChronicleView
    local personalEntries: { ReplicatedStateTypes.ClientChronicleEntry } = {}
    for _, entry in character.personalChronicle.entries do
        table.insert(personalEntries, projectChronicleEntry(entry))
    end

    local familyEntries: { ReplicatedStateTypes.ClientChronicleEntry } = {}
    for _, entry in legacy.familyChronicle.entries do
        table.insert(familyEntries, projectChronicleEntry(entry))
    end

    return {
        personalChronicle = {
            characterId = character.personalChronicle.characterId,
            entries = personalEntries,
        },
        familyChronicle = {
            legacyId = legacy.familyChronicle.legacyId,
            entries = familyEntries,
        },
    }
end

--- Projects a complete ClientProjectionInput into an explicitly whitelisted
--- ClientSimulationSnapshot safe for server-to-client replication.
function SnapshotRedactor.ToClientSimulationSnapshot(
    input: ServerCharacterTypes.ClientProjectionInput
): ReplicatedStateTypes.ClientSimulationSnapshot
    return {
        schemaVersion = SchemaConstants.CURRENT_SCHEMA_VERSION,
        currentYear = input.currentYear,
        character = SnapshotRedactor.ToClientCharacterSnapshot(
            input.characterContext,
            input.resolvedKnowledge.knowsOwnBiologicalLineage
        ),
        family = SnapshotRedactor.ToClientFamilyView(
            input.characterContext.character,
            input.currentHousehold,
            input.resolvedSocialLinks,
            input.legacy,
            input.resolvedKnowledge
        ),
        chronicle = SnapshotRedactor.ToClientChronicleView(
            input.characterContext.character,
            input.legacy
        ),
    }
end

return table.freeze(SnapshotRedactor)
