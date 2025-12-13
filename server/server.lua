local ESXVer = Config.ESXVer
local FrameWork = nil

if Config.FrameWork == "auto" then
    if GetResourceState('es_extended') == 'started' then
        if ESXVer == 'new' then
            ESX = exports['es_extended']:getSharedObject()
            FrameWork = 'esx'
        else
            ESX = nil
            while ESX == nil do
                TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
                Citizen.Wait(0)
            end
        end
    elseif GetResourceState('qb-core') == 'started' then
        QBCore = exports['qb-core']:GetCoreObject()
        FrameWork = 'qb'
    end
elseif Config.FrameWork == "esx" and GetResourceState('es_extended') == 'started' then
    if ESXVer == 'new' then
        ESX = exports['es_extended']:getSharedObject()
        FrameWork = 'esx'
    else
        ESX = nil
        while ESX == nil do
            TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
            Citizen.Wait(0)
        end
    end
elseif Config.FrameWork == "qb" and GetResourceState('qb-core') == 'started' then
    QBCore = exports['qb-core']:GetCoreObject()
    FrameWork = 'qb'
else
    print('===NO SUPPORTED FRAMEWORK FOUND===')
end

function DebugPrint(...)
    if Config.DebugMode then
        print(...)
    end
end

if not Config.EnableAutomaticCK then
    print('[AutomaticCK] Disabled by config.')
end

if FrameWork == "esx" then
    AddEventHandler('esx:playerLoaded', function(playerId, xPlayer, isNew)
        UpdateLastLogin(xPlayer.identifier)
        DebugPrint('Player loaded: ' .. xPlayer.identifier)
    end)

    AddEventHandler('esx:playerLogout', function(playerId)
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            UpdateLastLogin(xPlayer.identifier)
            DebugPrint('Player logged out: ' .. xPlayer.identifier)
        end
    end)
elseif FrameWork == "qb" then
    -- Handled in client.lua
end

RegisterNetEvent('muhaddil_automaticCK:playerLoggedIn', function(identifier)
    UpdateLastLogin(identifier)
end)

function UpdateLastLogin(identifier)
    local currentDate = os.date("%Y-%m-%d %H:%M:%S")
    MySQL.Async.execute('UPDATE users SET last_login = @last_login WHERE identifier = @identifier', {
        ['@last_login'] = currentDate,
        ['@identifier'] = identifier
    }, function(rowsChanged)
        if rowsChanged > 0 then
            DebugPrint('Last login updated for player: ' .. identifier)
        end
    end)
end

local function savePlayerBackup(identifier, data)
    if not Config.EnableBackups then return end

    data.backup_date = os.date("%Y-%m-%d %H:%M:%S")

    local jsonData = json.encode(data, { indent = true })
    local fileName = ("deleted_player_%s.json"):format(identifier:gsub(":", "_"))
    SaveResourceFile(GetCurrentResourceName(), "backups/" .. fileName, jsonData, -1)
    DebugPrint(("Backup saved: %s"):format(fileName))
end

local function convertTimestamp(value)
    if type(value) == "number" and value > 1000000000000 then
        return os.date("%Y-%m-%d %H:%M:%S", math.floor(value / 1000))
    end
    return value
end

function restoreFromJSON(fileName)
    local filePath = "backups/" .. fileName
    local file = LoadResourceFile(GetCurrentResourceName(), filePath)
    if not file then
        print("No backup found with that name: " .. fileName)
        return
    end

    local data = json.decode(file)
    if not data or not data.tables then return end

    for tableName, rows in pairs(data.tables) do
        for _, row in ipairs(rows) do
            local keys, values, placeholders = {}, {}, {}
            for k, v in pairs(row) do
                table.insert(keys, "`" .. k .. "`")
                table.insert(placeholders, "@" .. k)
                values["@" .. k] = convertTimestamp(v)
            end

            local updateParts = {}
            for _, k in ipairs(keys) do
                table.insert(updateParts, k .. "=VALUES(" .. k .. ")")
            end
            local updateString = table.concat(updateParts, ", ")

            local sql = string.format(
                "INSERT INTO `%s` (%s) VALUES (%s) ON DUPLICATE KEY UPDATE %s",
                tableName,
                table.concat(keys, ", "),
                table.concat(placeholders, ", "),
                updateString
            )


            MySQL.Async.execute(sql, values, function(rowsChanged)
                if rowsChanged > 0 then
                    DebugPrint(("Restored row in %s"):format(tableName))
                end
            end)
        end
    end

    local fullPath = GetResourcePath(GetCurrentResourceName()) .. "/" .. filePath
    if Config.DeleteBackupsAfterRestoring then
        local fullPath = GetResourcePath(GetCurrentResourceName()) .. "/" .. filePath
        if os.remove(fullPath) then
            print("^2[BACKUP] Backup restaurado y eliminado: " .. fileName .. "^0")
        else
            print("^1[BACKUP] Backup restaurado pero no se pudo eliminar: " .. fileName .. "^0")
        end
    else
        print("^2[BACKUP] Backup restaurado: " .. fileName .. "^0")
    end
end

function restoreAllBackups()
    local files = GetResourceMetadata(GetCurrentResourceName(), "backups", 0)
    local backupFiles = io.popen('ls "' .. GetResourcePath(GetCurrentResourceName()) .. '/backups"'):lines()

    for file in backupFiles do
        if string.match(file, "^deleted_player_.*%.json$") then
            print("Restoring backup: " .. file)
            restoreFromJSON(file)
        end
    end
end

local function parseBackupDate(dateString)
    if not dateString or #dateString < 19 then
        return 0
    end

    return os.time({
        year  = tonumber(dateString:sub(1, 4)) or 1970,
        month = tonumber(dateString:sub(6, 7)) or 1,
        day   = tonumber(dateString:sub(9, 10)) or 1,
        hour  = tonumber(dateString:sub(12, 13)) or 0,
        min   = tonumber(dateString:sub(15, 16)) or 0,
        sec   = tonumber(dateString:sub(18, 19)) or 0,
    })
end

local function cleanOldBackups()
    if not Config.DeleteBackupsAfterDays or Config.DeleteBackupsAfterDays == false then return end

    local limitSeconds = Config.DeleteBackupsAfterDays * 24 * 60 * 60
    local currentTime = os.time()
    local backupFiles = io.popen('ls "' .. GetResourcePath(GetCurrentResourceName()) .. '/backups"'):lines()

    for file in backupFiles do
        if string.match(file, "^deleted_player_.*%.json$") then
            local fullPath = GetResourcePath(GetCurrentResourceName()) .. "/backups/" .. file
            local content = LoadResourceFile(GetCurrentResourceName(), "backups/" .. file)

            if content then
                local data = json.decode(content)
                if data and data.backup_date then
                    local backupTime = parseBackupDate(data.backup_date)
                    if backupTime > 0 and currentTime - backupTime > limitSeconds then
                        os.remove(fullPath)
                        print("Deleted old backup: " .. file)
                    end
                end
            end
        end
    end
end

function doCharacterKill(identifier)
    if not Config.EnableAutomaticCK then return end

    local backupData = { identifier = identifier, tables = {} }
    local tablesProcessed = 0
    local totalTables = #Config.Tables

    for _, data in ipairs(Config.Tables) do
        local sqlSelect = string.format('SELECT * FROM `%s` WHERE `%s`=@identifier', data.table, data.identifiercolumn)
        local sqlDelete = string.format('DELETE FROM `%s` WHERE `%s`=@identifier', data.table, data.identifiercolumn)
        local params = { ['@identifier'] = identifier }

        MySQL.Async.fetchAll(sqlSelect, params, function(rows)
            if rows and #rows > 0 then
                backupData.tables[data.table] = rows
            else
                backupData.tables[data.table] = {}
            end

            MySQL.Async.execute(sqlDelete, params, function(rowsChanged)
                if rowsChanged > 0 then
                    DebugPrint(('Deleted data from %s for identifier: %s'):format(data.table, identifier))
                end
            end)

            tablesProcessed = tablesProcessed + 1
            if tablesProcessed == totalTables then
                savePlayerBackup(identifier, backupData)
            end
        end)
    end
end

function checkInactivePlayers()
    if not Config.EnableAutomaticCK then return end

    local inactivityDateTime = GetInactivityDateTime()
    print("Checking players inactive since: " .. inactivityDateTime)

    local inactiveUsers = GetInactiveUsers(inactivityDateTime)
    print("• Found " .. #inactiveUsers .. " inactive users")

    for _, user in ipairs(inactiveUsers) do
        print("  + Performing CK for player: " .. user.identifier)
        doCharacterKill(user.identifier)
    end
end

function GetInactiveUsers(inactivityDateTime)
    local users = MySQL.query.await(
        'SELECT `identifier`, `last_login` FROM `users` WHERE `last_login` <= ?',
        { inactivityDateTime }
    )

    for _, user in ipairs(users) do
        local lastLoginDate = os.date("%Y-%m-%d %H:%M:%S", math.floor(user.last_login / 1000))
        DebugPrint(string.format("Inactive user found: %s, last login: %s", user.identifier, lastLoginDate))
    end

    return users
end

function GetInactivityDateTime()
    local currentTimestamp = os.time()
    local inactivityTimestamp = currentTimestamp - (Config.AutomaticCKTrigger * 24 * 60 * 60)
    return os.date("%Y-%m-%d %H:%M:%S", inactivityTimestamp)
end

AddEventHandler('onResourceStart', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then return end
    if not Config.EnableAutomaticCK then return end
    
    MySQL.ready(function()
        Wait(1000)
        print('=== AUTOMATIC CK TRIGGERED ON RESOURCE START ===')
        checkInactivePlayers()
        cleanOldBackups()
    end)
end)

local function getCronExpression(intervalInMinutes)
    if intervalInMinutes < 1 then
        error('The interval must be a positive value.')
    elseif intervalInMinutes <= 59 then
        return string.format("*/%d * * * *", intervalInMinutes)
    else
        local hours = math.floor(intervalInMinutes / 60)
        local minutes = intervalInMinutes % 60

        if minutes == 0 then
            return string.format("0 */%d * * *", hours)
        else
            return string.format("%d */%d * * *", minutes, hours)
        end
    end
end

if Config.EnableAutomaticCK then
    local cronExpression = getCronExpression(Config.CheckAutomatically)
    DebugPrint('Cron expression: ' .. cronExpression)

    lib.cron.new(cronExpression, function()
        print('=== AUTOMATIC CK TRIGGERED ===')
        checkInactivePlayers()
        cleanOldBackups()
    end)
end

RegisterCommand("restoreBackup", function(source, args, rawCommand)
    if source ~= 0 then
        print("^1Este comando solo puede ejecutarse desde la consola del servidor.^0")
        return
    end

    local fileName = args[1]
    if not fileName then
        print("^1Uso: restoreBackup <nombre_del_backup.json>^0")
        return
    end

    restoreFromJSON(fileName)
end, true)

RegisterCommand("restoreAllBackups", function(source, args, rawCommand)
    if source ~= 0 then
        print("^1Este comando solo puede ejecutarse desde la consola del servidor.^0")
        return
    end

    print("Restaurando TODOS los backups disponibles...")
    restoreAllBackups()
end, true)
