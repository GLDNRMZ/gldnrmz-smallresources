if not Config.features.cloneSkin or not Config.commands.cloneSkin.enabled then return end

local MENU = 'gldnrmz_cloneskin'
local OWN = '__own'

local open, cam, mine
local skins = {}
local wanted, worn, working

local function ped()
    return PlayerPedId()
end

local function face()
    if cam or IsPedInAnyVehicle(ped(), false) then return end
    local at = GetOffsetFromEntityInWorldCoords(ped(), 0.0, 2.1, 0.3)
    local p = GetEntityCoords(ped())
    cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', at.x, at.y, at.z, 0.0, 0.0, 0.0, 50.0, false, 2)
    PointCamAtCoord(cam, p.x, p.y, p.z + 0.2)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 400, true, false)
end

local function unface()
    if not cam then return end
    RenderScriptCams(false, true, 400, true, false)
    DestroyCam(cam, false)
    cam = nil
end

local function skinFor(key)
    if key == OWN then return mine end
    if skins[key] == nil then skins[key] = lib.callback.await('gldnrmz-smallresources:cloneskin:get', false, key) or false end
    return skins[key] or nil
end

-- Moving quickly through the list only wears the row you stop on
local function wear(key)
    wanted = key
    if working then return end
    working = true
    CreateThread(function()
        while wanted ~= worn do
            local key = wanted
            local skin = skinFor(key)
            if key == wanted then
                if skin then
                    local now = exports.nf_skin:setPedAppearance(ped(), skin)
                    if open then FreezeEntityPosition(now or ped(), true) end
                end
                worn = key
            end
        end
        working = false
    end)
end

local function finish()
    open = false
    unface()
    CreateThread(function()
        while working do Wait(50) end
        FreezeEntityPosition(ped(), false)
    end)
end

RegisterNetEvent('gldnrmz-smallresources:client:cloneSkinMenu', function(search, rows)
    if GetInvokingResource() or open or lib.getOpenMenu() or type(rows) ~= 'table' then return end
    open, skins = true, {}
    mine = exports.nf_skin:getPedAppearance(ped())
    wanted, worn = OWN, OWN

    local options = { { label = 'Your own look', description = 'What you were wearing', icon = 'user', args = { key = OWN } } }
    for i = 1, #rows do
        local row = rows[i]
        options[#options + 1] = { label = row.name, description = row.citizenid, icon = 'shirt', args = { key = row.citizenid, name = row.name } }
    end

    lib.registerMenu({
        id = MENU,
        title = search and ('Player looks: "%s"'):format(search) or 'Player looks',
        position = 'top-left',
        options = options,
        onSelected = function(_, _, args) if args and args.key then wear(args.key) end end,
        onClose = function()
            wear(OWN)
            finish()
        end,
    }, function(_, _, args)
        wear(args.key)
        finish()
        if args.key ~= OWN then
            lib.notify({ type = 'success', description = ("Wearing %s's look. Relog or pick Your own look to change back"):format(args.name) })
        end
    end)

    FreezeEntityPosition(ped(), true)
    face()
    lib.showMenu(MENU)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not open then return end
    lib.hideMenu(false)
    unface()
    if mine then exports.nf_skin:setPedAppearance(ped(), mine) end
    FreezeEntityPosition(ped(), false)
end)
