-- Disables vehicle-mounted weapons. Only runs while you're in a vehicle that has weapons.
-- Vehicles in Config.noVehWeapons.allowVehicles (e.g. the fire truck) keep their weapons.

if not Utils.enabled('noVehWeapons') then return end

-- model hashes can come back signed or unsigned, so compare them unsigned
local allowed = {}
for _, model in ipairs(Config.noVehWeapons and Config.noVehWeapons.allowVehicles or {}) do
    allowed[GetHashKey(model) & 0xFFFFFFFF] = true
end
local currentVehicle

---@param vehicle number|false
local function onVehicle(vehicle)
    currentVehicle = vehicle
    if not vehicle or not DoesVehicleHaveWeapons(vehicle) then return end
    local allow = allowed[GetEntityModel(vehicle) & 0xFFFFFFFF] or false

    CreateThread(function()
        while currentVehicle == vehicle do
            local ped = cache.ped
            local hasWeapon, weaponHash = GetCurrentPedVehicleWeapon(ped)
            if hasWeapon and weaponHash ~= 0 then
                -- the disable sticks to the vehicle, so an allowed vehicle's weapons are switched back on
                DisableVehicleWeapon(not allow, weaponHash, vehicle, ped)
            end
            Wait(0)
        end
    end)
end

lib.onCache('vehicle', onVehicle)
if cache.vehicle then onVehicle(cache.vehicle) end
