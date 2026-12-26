-- /allitems [search]: opens a free ox_inventory shop holding every registered item (or those matching
-- the search), so admins can browse every item and its image and take what they need.
if not Config.features.allItems or not Config.commands.allItems.enabled then return end
if GetResourceState('ox_inventory') == 'missing' then return end

local cmd = Config.commands.allItems
local LABEL = 'All Items'

--- Shop types are registered without a location, so ox_inventory gives the openShop hook no shop type,
--- only the label: every shop this file makes has a label starting with LABEL.
local function isOurShop(label)
    return type(label) == 'string' and label:sub(1, #LABEL) == LABEL
end

local function allowed(src)
    return IsPlayerAceAllowed(src, ('command.%s'):format(cmd.command))
end

CreateThread(function()
    while GetResourceState('ox_inventory') ~= 'started' do Wait(500) end
    -- Nobody but a permitted admin gets into the shop, even by opening it from a client executor.
    -- Buying needs the shop open first, so this one check covers taking items too.
    exports.ox_inventory:registerHook('openShop', function(payload)
        if isOurShop(payload.label) and not allowed(payload.source) then return false end
    end)
end)

lib.addCommand(cmd.command, {
    help = 'Open a free shop with every inventory item (optional search)',
    params = { { name = 'search', type = 'string', help = 'Only items whose name or label contains this', optional = true } },
    restricted = cmd.restricted,
}, function(source, args)
    local search = args.search and args.search:lower()
    local list = {}

    for name, item in pairs(exports.ox_inventory:Items()) do
        local label = item.label or name
        if not search or name:lower():find(search, 1, true) or label:lower():find(search, 1, true) then
            list[#list + 1] = { name = name, label = label }
        end
    end

    if #list == 0 then
        return TriggerClientEvent('ox_lib:notify', source, { type = 'error', description = ('No items match "%s"'):format(args.search) })
    end

    table.sort(list, function(a, b) return a.label:lower() < b.label:lower() end)

    local inventory = {}
    for i = 1, #list do inventory[i] = { name = list[i].name, price = 0 } end

    -- One shop per admin, re-registered each time so the search can change.
    local shopType = ('gldnrmz_allitems_%d'):format(source)
    exports.ox_inventory:RegisterShop(shopType, {
        name = search and ('%s: "%s" (%d)'):format(LABEL, args.search, #list) or ('%s (%d)'):format(LABEL, #list),
        inventory = inventory,
    })

    TriggerClientEvent('gldnrmz-smallresources:client:openAllItems', source, shopType)
end)
