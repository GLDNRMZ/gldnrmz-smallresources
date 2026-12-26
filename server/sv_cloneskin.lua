-- /cloneskin [player]: a menu of every character with a saved nf_skin look; moving through it puts each look on.
-- The search (server ID, citizen ID or part of a character name) narrows the list. Nothing is saved.
if not Config.features.cloneSkin or not Config.commands.cloneSkin.enabled then return end

local cmd = Config.commands.cloneSkin
local MAX_ROWS = 500

local function allowed(src)
    return IsPlayerAceAllowed(src, ('command.%s'):format(cmd.command))
end

local function notify(src, kind, text)
    TriggerClientEvent('ox_lib:notify', src, { type = kind, description = text })
end

local function fullName(charinfo)
    local info = type(charinfo) == 'string' and json.decode(charinfo) or charinfo or {}
    return ('%s %s'):format(info.firstname or '?', info.lastname or '?')
end

local ALL_SQL = [[
    SELECT p.citizenid, p.charinfo FROM players p
    JOIN playerskins s ON s.citizenid = p.citizenid AND s.active = 1
    ORDER BY p.last_updated DESC LIMIT ?
]]
local SEARCH_SQL = [[
    SELECT p.citizenid, p.charinfo FROM players p
    JOIN playerskins s ON s.citizenid = p.citizenid AND s.active = 1
    WHERE p.citizenid = ?
       OR CONCAT(JSON_UNQUOTE(JSON_EXTRACT(p.charinfo, '$.firstname')), ' ', JSON_UNQUOTE(JSON_EXTRACT(p.charinfo, '$.lastname'))) LIKE ?
    ORDER BY p.last_updated DESC LIMIT ?
]]

local function find(search)
    local id = search and tonumber(search)
    if id then
        local player = exports.qbx_core:GetPlayer(id)
        if player then return { { citizenid = player.PlayerData.citizenid, name = fullName(player.PlayerData.charinfo) } } end
    end
    local rows
    if search then
        rows = MySQL.query.await(SEARCH_SQL, { search, '%' .. search:gsub('[%%_\\]', '\\%0') .. '%', MAX_ROWS })
    else
        rows = MySQL.query.await(ALL_SQL, { MAX_ROWS })
    end
    rows = rows or {}
    for i = 1, #rows do rows[i] = { citizenid = rows[i].citizenid, name = fullName(rows[i].charinfo) } end
    return rows
end

local function skinOf(citizenid)
    local row = MySQL.single.await('SELECT model, skin FROM playerskins WHERE citizenid = ? AND active = 1 LIMIT 1', { citizenid })
    local skin = row and json.decode(row.skin)
    if type(skin) ~= 'table' then return nil end
    skin.model = skin.model or row.model
    return skin
end

lib.callback.register('gldnrmz-smallresources:cloneskin:get', function(source, citizenid)
    if not allowed(source) then return nil end
    if citizenid == nil then
        local me = exports.qbx_core:GetPlayer(source)
        citizenid = me and me.PlayerData.citizenid
    end
    if type(citizenid) ~= 'string' then return nil end
    return skinOf(citizenid)
end)

lib.addCommand(cmd.command, {
    help = "Browse saved player looks and wear one (optional search)",
    params = { { name = 'player', type = 'string', help = 'Server ID, citizen ID or part of a character name', optional = true } },
    restricted = cmd.restricted,
}, function(source, args, raw)
    local search = raw and raw:match('^%S+%s+(.-)%s*$') or args.player
    if search == '' then search = nil end
    local rows = find(search)
    if #rows == 0 then
        return notify(source, 'error', search and ('Nobody with a saved look matches "%s"'):format(search) or 'Nobody has a saved look yet')
    end
    TriggerClientEvent('gldnrmz-smallresources:client:cloneSkinMenu', source, search, rows)
end)
