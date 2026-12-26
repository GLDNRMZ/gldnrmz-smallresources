if not Config.features.allItems or not Config.commands.allItems.enabled then return end

RegisterNetEvent('gldnrmz-smallresources:client:openAllItems', function(shopType)
    exports.ox_inventory:openInventory('shop', { type = shopType })
end)
