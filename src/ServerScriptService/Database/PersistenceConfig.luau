--!strict

--[[
    PersistenceConfig
    -----------------
    SERVER-ONLY DataStore persistence configuration constants, lease and monotonic
    safety timings, request budget reserves, provisional payload diagnostics bounds,
    retry schedules, and Studio isolation flags. Validated eagerly at load time.
]]

local KIB = 1024
local MIB = 1024 * KIB

local ROBLOX_MAX_KEY_LENGTH = 50
local ROBLOX_MAX_BIND_TO_CLOSE_SECONDS = 30
local MAX_UINT64_DIGIT_LENGTH = 20

local PersistenceConfig = {}

-- Stable DataStore identity without a schema-version suffix; upgrades use migrations.
PersistenceConfig.STORE_NAME = "ShadowLife_PlayerSaves"
PersistenceConfig.PRODUCTION_SCOPE = "global"
PersistenceConfig.STUDIO_ISOLATED_SCOPE = "studio_dev"
PersistenceConfig.KEY_PREFIX = "sls_p_"
PersistenceConfig.MAX_DATASTORE_KEY_LENGTH = ROBLOX_MAX_KEY_LENGTH

-- Session lease, renewal, and monotonic local safety deadline (seconds).
PersistenceConfig.SESSION_LEASE_SECONDS = 300
PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS = 90
PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS = 240
PersistenceConfig.AUTOSAVE_INTERVAL_SECONDS = 150
PersistenceConfig.MAX_CLOCK_SKEW_SECONDS = 30

-- Bounded fast-rejoin lock-contention retry schedule (~8-10 seconds total).
PersistenceConfig.JOIN_CONTENTION_MAX_ATTEMPTS = 4
PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS = 2.5
PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS = 0.4

-- Background deferral reserves checked against StandardRead & StandardWrite budgets.
PersistenceConfig.BACKGROUND_STANDARD_READ_RESERVE = 10
PersistenceConfig.BACKGROUND_STANDARD_WRITE_RESERVE = 10

-- Provisional runtime uncompressed JSON preflight thresholds (never auto-trim history).
PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES = 2 * MIB
PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES = 3 * MIB
PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES = math.floor(3.75 * MIB)

-- Bounded exponential backoff, jitter, and verification retry parameters.
PersistenceConfig.MAX_WRITE_ATTEMPTS = 4
PersistenceConfig.RETRY_BASE_DELAY_SECONDS = 1
PersistenceConfig.RETRY_MAX_DELAY_SECONDS = 8
PersistenceConfig.RETRY_JITTER_SECONDS = 0.5
PersistenceConfig.VERIFICATION_READ_MAX_ATTEMPTS = 2
PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS = 0.5

-- Shutdown flush watchdog inside Roblox's 30-second BindToClose ceiling.
PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS = 20

-- Automatic Studio mock fallback stays off; automated tests inject MockDataStore.
PersistenceConfig.ALLOW_STUDIO_MOCK_FALLBACK = false

local function assertPositiveNumber(value: number, name: string)
    assert(
        typeof(value) == "number" and value == value and value > 0 and value < math.huge,
        name .. " must be a finite positive number."
    )
end

local function assertNonNegativeNumber(value: number, name: string)
    assert(
        typeof(value) == "number" and value == value and value >= 0 and value < math.huge,
        name .. " must be a finite non-negative number."
    )
end

local function assertIntegerRange(value: number, minVal: number, maxVal: number, name: string)
    assertPositiveNumber(value, name)
    assert(math.floor(value) == value, name .. " must be an integer.")
    assert(value >= minVal and value <= maxVal, name .. " is out of allowed bounds.")
end

local function validateConfiguration()
    assert(
        typeof(PersistenceConfig.STORE_NAME) == "string"
            and #PersistenceConfig.STORE_NAME > 0
            and #PersistenceConfig.STORE_NAME <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "STORE_NAME must be 1-50 characters."
    )
    assert(
        typeof(PersistenceConfig.PRODUCTION_SCOPE) == "string"
            and #PersistenceConfig.PRODUCTION_SCOPE > 0
            and #PersistenceConfig.PRODUCTION_SCOPE
                <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "PRODUCTION_SCOPE must be 1-50 characters."
    )
    assert(
        typeof(PersistenceConfig.STUDIO_ISOLATED_SCOPE) == "string"
            and #PersistenceConfig.STUDIO_ISOLATED_SCOPE > 0
            and #PersistenceConfig.STUDIO_ISOLATED_SCOPE
                <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "STUDIO_ISOLATED_SCOPE must be 1-50 characters."
    )
    assert(
        PersistenceConfig.STUDIO_ISOLATED_SCOPE ~= PersistenceConfig.PRODUCTION_SCOPE,
        "STUDIO_ISOLATED_SCOPE must remain distinct from PRODUCTION_SCOPE."
    )
    assert(
        typeof(PersistenceConfig.KEY_PREFIX) == "string"
            and #PersistenceConfig.KEY_PREFIX > 0
            and (#PersistenceConfig.KEY_PREFIX + MAX_UINT64_DIGIT_LENGTH)
                <= PersistenceConfig.MAX_DATASTORE_KEY_LENGTH,
        "KEY_PREFIX must leave enough room within 50 chars for 64-bit UserIds."
    )

    assertPositiveNumber(PersistenceConfig.SESSION_LEASE_SECONDS, "SESSION_LEASE_SECONDS")
    assertPositiveNumber(
        PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS,
        "SESSION_RENEWAL_INTERVAL_SECONDS"
    )
    assertPositiveNumber(
        PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS,
        "LOCAL_SAFETY_WINDOW_SECONDS"
    )
    assertPositiveNumber(PersistenceConfig.AUTOSAVE_INTERVAL_SECONDS, "AUTOSAVE_INTERVAL_SECONDS")

    assert(
        PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS < PersistenceConfig.SESSION_LEASE_SECONDS,
        "SESSION_RENEWAL_INTERVAL_SECONDS must be strictly less than SESSION_LEASE_SECONDS."
    )
    assert(
        PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS < PersistenceConfig.SESSION_LEASE_SECONDS,
        "LOCAL_SAFETY_WINDOW_SECONDS must be strictly less than SESSION_LEASE_SECONDS."
    )
    assert(
        PersistenceConfig.SESSION_RENEWAL_INTERVAL_SECONDS
            < PersistenceConfig.LOCAL_SAFETY_WINDOW_SECONDS,
        "SESSION_RENEWAL_INTERVAL_SECONDS must run before LOCAL_SAFETY_WINDOW_SECONDS."
    )
    assertNonNegativeNumber(PersistenceConfig.MAX_CLOCK_SKEW_SECONDS, "MAX_CLOCK_SKEW_SECONDS")
    assert(
        PersistenceConfig.MAX_CLOCK_SKEW_SECONDS <= 300,
        "MAX_CLOCK_SKEW_SECONDS must stay bounded at <= 300s."
    )

    assertIntegerRange(
        PersistenceConfig.JOIN_CONTENTION_MAX_ATTEMPTS,
        1,
        10,
        "JOIN_CONTENTION_MAX_ATTEMPTS"
    )
    assertPositiveNumber(
        PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS,
        "JOIN_CONTENTION_RETRY_DELAY_SECONDS"
    )
    assert(
        PersistenceConfig.JOIN_CONTENTION_RETRY_DELAY_SECONDS <= 15,
        "JOIN_CONTENTION_RETRY_DELAY_SECONDS must stay bounded."
    )
    assertNonNegativeNumber(
        PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS,
        "JOIN_CONTENTION_JITTER_SECONDS"
    )
    assert(
        PersistenceConfig.JOIN_CONTENTION_JITTER_SECONDS <= 5,
        "JOIN_CONTENTION_JITTER_SECONDS must stay bounded."
    )

    assertNonNegativeNumber(
        PersistenceConfig.BACKGROUND_STANDARD_READ_RESERVE,
        "BACKGROUND_STANDARD_READ_RESERVE"
    )
    assertNonNegativeNumber(
        PersistenceConfig.BACKGROUND_STANDARD_WRITE_RESERVE,
        "BACKGROUND_STANDARD_WRITE_RESERVE"
    )

    assertPositiveNumber(
        PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES,
        "PROVISIONAL_WARN_PAYLOAD_BYTES"
    )
    assertPositiveNumber(
        PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES,
        "PROVISIONAL_CRITICAL_PAYLOAD_BYTES"
    )
    assertPositiveNumber(
        PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES,
        "PROVISIONAL_HARD_PREFLIGHT_BYTES"
    )
    assert(
        PersistenceConfig.PROVISIONAL_WARN_PAYLOAD_BYTES
            < PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES,
        "PROVISIONAL_WARN_PAYLOAD_BYTES must be below PROVISIONAL_CRITICAL_PAYLOAD_BYTES."
    )
    assert(
        PersistenceConfig.PROVISIONAL_CRITICAL_PAYLOAD_BYTES
            < PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES,
        "PROVISIONAL_CRITICAL_PAYLOAD_BYTES must be below PROVISIONAL_HARD_PREFLIGHT_BYTES."
    )
    assert(
        PersistenceConfig.PROVISIONAL_HARD_PREFLIGHT_BYTES <= 4 * MIB,
        "PROVISIONAL_HARD_PREFLIGHT_BYTES must not exceed 4 MiB."
    )

    assertIntegerRange(PersistenceConfig.MAX_WRITE_ATTEMPTS, 1, 10, "MAX_WRITE_ATTEMPTS")
    assertPositiveNumber(PersistenceConfig.RETRY_BASE_DELAY_SECONDS, "RETRY_BASE_DELAY_SECONDS")
    assertPositiveNumber(PersistenceConfig.RETRY_MAX_DELAY_SECONDS, "RETRY_MAX_DELAY_SECONDS")
    assert(
        PersistenceConfig.RETRY_BASE_DELAY_SECONDS <= PersistenceConfig.RETRY_MAX_DELAY_SECONDS,
        "RETRY_BASE_DELAY_SECONDS must not exceed RETRY_MAX_DELAY_SECONDS."
    )
    assert(
        PersistenceConfig.RETRY_MAX_DELAY_SECONDS <= 30,
        "RETRY_MAX_DELAY_SECONDS must stay bounded at <= 30s."
    )
    assertNonNegativeNumber(PersistenceConfig.RETRY_JITTER_SECONDS, "RETRY_JITTER_SECONDS")
    assert(PersistenceConfig.RETRY_JITTER_SECONDS <= 5, "RETRY_JITTER_SECONDS must stay bounded.")

    assertIntegerRange(
        PersistenceConfig.VERIFICATION_READ_MAX_ATTEMPTS,
        1,
        5,
        "VERIFICATION_READ_MAX_ATTEMPTS"
    )
    assertPositiveNumber(
        PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS,
        "VERIFICATION_READ_DELAY_SECONDS"
    )
    assert(
        PersistenceConfig.VERIFICATION_READ_DELAY_SECONDS <= 5,
        "VERIFICATION_READ_DELAY_SECONDS must stay bounded."
    )

    assertPositiveNumber(
        PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS,
        "BIND_TO_CLOSE_WATCHDOG_SECONDS"
    )
    assert(
        PersistenceConfig.BIND_TO_CLOSE_WATCHDOG_SECONDS < ROBLOX_MAX_BIND_TO_CLOSE_SECONDS,
        "BIND_TO_CLOSE_WATCHDOG_SECONDS must be strictly under Roblox's 30s BindToClose limit."
    )
    assert(
        typeof(PersistenceConfig.ALLOW_STUDIO_MOCK_FALLBACK) == "boolean",
        "ALLOW_STUDIO_MOCK_FALLBACK must be a boolean."
    )
end

validateConfiguration()

return table.freeze(PersistenceConfig)
