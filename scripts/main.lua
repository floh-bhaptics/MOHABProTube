-- MOHABProTube
-- UE4SS Lua mod for Medal of Honor: Above and Beyond (Unreal Engine VR)
-- Triggers ProTube (ForceTube) feedback via protube_wrapper.dll
--
-- Hooks and effect values come from Astienth's original mod
-- (https://github.com/Astienth/MedalOfHonorAAB_bHaptics_ProVolver).
-- The bHaptics part lives in the separate MOHABHaptics mod; ProTube is its own
-- mod so that people without ProTube devices never load the ProTube DLL.

local MOD_VERSION      = "1.0.0"  -- keep in sync with the release tag (v1.0.0)
local MOD_TAG          = "[MOHABProTube] "
local POLL_INTERVAL_MS = 2000     -- how often we look for the player / newly loaded blueprints
local DEBUG            = false    -- true: log player detection, hook registration and dropped effects

-- The game has no dual wielding and is mostly played with a rifle, so every
-- effect goes to all connected ProTube devices.
local CHANNEL   = 0               -- 0 = all devices
local INIT_MODE = "pistol"        -- "pistol" (InitPistol, as in Astien's mod) or "rifle" (InitRifle)

-- Effect values from Astien's mod (powers 0-255, durations in ms)
local KICK_POWER          = 255   -- normal weapons, mounted guns
local SHOT_KICK_POWER     = 255   -- scoped weapons
local SHOT_RUMBLE_POWER   = 255
local SHOT_DURATION_MS    = 400
local RUMBLE_POWER        = 125   -- reload, bolts, slides, magazines
local RUMBLE_DURATION_MS  = 100
local STARTUP_RUMBLE_POWER       = 125  -- short buzz once the guns are found, so you know the mod works
local STARTUP_RUMBLE_DURATION_MS = 150

local function Log(msg)
    print(MOD_TAG .. tostring(msg) .. "\n")
end

local function Debug(msg)
    if DEBUG then Log(msg) end
end

-- ─── State ────────────────────────────────────────────────────────────────────

local playerCharacter = nil     -- BP_VRPlayerCharacter_C instance, refreshed by the poll loop
local offhandScope    = false

-- ─── Load wrapper ─────────────────────────────────────────────────────────────

local ok, protube = pcall(require, "protube_wrapper")
if not ok then
    Log("ERROR: Could not load protube_wrapper.dll")
    Log(tostring(protube))
    return
end

local started, initErr = protube.init(INIT_MODE)
if not started then
    Log("ERROR: " .. tostring(initErr))
    return
end

-- The device scan runs in the background; buzz once when it's done.
LoopAsync(500, function()
    if not protube.is_ready() then return false end
    Log("ProTube initialised.")
    protube.rumble(STARTUP_RUMBLE_POWER, STARTUP_RUMBLE_DURATION_MS, CHANNEL)
    return true
end)

-- ─── Effects ──────────────────────────────────────────────────────────────────

local function Kick()
    protube.kick(KICK_POWER, CHANNEL)
end

local function Shot()
    protube.shot(SHOT_KICK_POWER, SHOT_RUMBLE_POWER, SHOT_DURATION_MS, CHANNEL)
end

local function Rumble()
    protube.rumble(RUMBLE_POWER, RUMBLE_DURATION_MS, CHANNEL)
end

-- ─── Hook callbacks ───────────────────────────────────────────────────────────

local function OnWeaponFired()          Kick() end
local function OnMountedGunFeedback()   Kick() end
local function OnWeaponAction()         Rumble() end   -- reload, bolts, slides, magazines

local function OnScopeOffhandAttach()   offhandScope = true end
local function OnScopeOffhandReleased() offhandScope = false end

local function OnScopedWeaponFired()
    -- As in the original mod: no extra effect while the second hand is on the scope
    if offhandScope then return end
    Shot()
end

-- ─── Hook list ────────────────────────────────────────────────────────────────
-- The hooks from Astien's mod that had ProTube effects. Paths exactly as in his mod.

local HOOKS = {
    { "/Game/R6/Core/Weapons/BP_WeaponBase.BP_WeaponBase_C:ProjectileFired",                                OnWeaponFired },
    { "/Game/R6/Core/Weapons/BP_WeaponBase.BP_WeaponBase_C:Reload",                                         OnWeaponAction },
    { "/Game/R6/Core/Weapons/BP_ScopedWeapon.BP_ScopedWeapon_C:Offhand_Attach",                             OnScopeOffhandAttach },
    { "/Game/R6/Core/Weapons/BP_ScopedWeapon.BP_ScopedWeapon_C:Offhand_Released",                           OnScopeOffhandReleased },
    { "/Game/R6/Core/Weapons/BP_ScopedWeapon.BP_ScopedWeapon_C:ProjectileFired",                            OnScopedWeaponFired },
    { "/Game/R6/Core/Weapons/MountedWeaponry/BP_MountedGun_Base.BP_MountedGun_Base_C:HapticFeedbackEvent",  OnMountedGunFeedback },
    { "/Game/R6/Weapons/BP_Weapon_Pistol_Slide.BP_Weapon_Pistol_Slide_C:OnRelease",                         OnWeaponAction },
    { "/Game/R6/Weapons/BP_Weapon_Rifle_Bolt.BP_Weapon_Rifle_Bolt_C:OnRelease",                             OnWeaponAction },
    { "/Game/R6/Weapons/BP_Weapon_Rifle_MagazineLoaded.BP_Weapon_Rifle_MagazineLoaded_C:PlayerPulledBolt",  OnWeaponAction },
    { "/Game/R6/Weapons/BP_Weapon_Rifle_MagazineLoaded.BP_Weapon_Rifle_MagazineLoaded_C:ReplenishAmmo",     OnWeaponAction },
    { "/Game/R6/Weapons/M1903_SniperRifle/BP_M1903_SniperRifle_Bolt.BP_M1903_SniperRifle_Bolt_C:OnRelease", OnWeaponAction },
}

-- ─── Deferred hook registration ───────────────────────────────────────────────
-- Same as in MOHABHaptics: nothing is hooked at startup. A poll loop waits until
-- the player character exists, then registers every hook whose blueprint class
-- is loaded. Classes that load later are picked up on a later pass. If a class
-- gets reloaded at a new address, its hooks are registered again.

local registered = {}   -- path -> { pre, post, classAddr }
local failed     = {}   -- path -> classAddr at the time registration failed
local lastDropped = 0

local function ClassPath(funcPath)
    return funcPath:match("^(.-):")
end

local function ObjectAddress(obj)
    local ran, addr = pcall(function() return obj:GetAddress() end)
    if ran and addr ~= nil then return addr end
    return 1   -- unknown: treat the class as unchanged
end

local function RegisterAvailableHooks()
    local added = 0
    for _, entry in ipairs(HOOKS) do
        local path, callback = entry[1], entry[2]
        local cls = StaticFindObject(ClassPath(path))
        if cls ~= nil and cls:IsValid() then
            local addr = ObjectAddress(cls)
            local reg = registered[path]
            if reg ~= nil and reg.classAddr ~= addr then
                Debug("Class reloaded, registering hook again: " .. path)
                registered[path] = nil
                reg = nil
            end
            if reg == nil and failed[path] ~= addr then
                local ran, pre, post = pcall(RegisterHook, path, callback)
                if ran then
                    registered[path] = { pre = pre, post = post, classAddr = addr }
                    failed[path] = nil
                    added = added + 1
                else
                    failed[path] = addr
                    Log("Hook failed: " .. path .. " (" .. tostring(pre) .. ")")
                end
            end
        end
    end
    if added > 0 then
        local total = 0
        for _ in pairs(registered) do total = total + 1 end
        Debug("Registered " .. added .. " new hooks (" .. total .. "/" .. #HOOKS .. " active).")
    end
end

local function UpdatePlayer()
    if playerCharacter ~= nil and playerCharacter:IsValid() then return true end

    local player = FindFirstOf("BP_VRPlayerCharacter_C")
    if player ~= nil and player:IsValid() then
        if playerCharacter == nil then Debug("Player character found.") end
        playerCharacter = player
        offhandScope = false
        return true
    end

    if playerCharacter ~= nil then Debug("Player character gone, waiting for the next one.") end
    playerCharacter = nil
    return false
end

local function PollTick()
    if UpdatePlayer() then
        RegisterAvailableHooks()
    end
    if DEBUG then
        local dropped = protube.dropped_count()
        if dropped ~= lastDropped then
            Debug("Effects dropped so far: " .. dropped)
            lastDropped = dropped
        end
    end
end

LoopAsync(POLL_INTERVAL_MS, function()
    ExecuteInGameThread(function()
        local ran, err = pcall(PollTick)
        if not ran then Log("Poll failed: " .. tostring(err)) end
    end)
    return false
end)

Log("Version " .. MOD_VERSION .. " loaded" .. (DEBUG and " (debug logging on)" or "") .. ", waiting for the player character...")
