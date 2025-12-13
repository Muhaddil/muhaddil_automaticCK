Config = {}

Config.FrameWork = 'auto' -- 'auto', 'esx' or 'qb'
Config.ESXVer = 'new' -- 'new' for esx legacy and 'old' for esx 1.2x

Config.EnableAutomaticCK = true -- Enables the automatic character wipe system (it will still add the login date_time)

Config.AutomaticCKTrigger = 90 -- Player has to not join the server for this ammount of days for the automatic CK to work on its player
Config.CheckAutomatically = 120  -- Checks automatically every X minutes if there is a player that needs a CK.

Config.DebugMode = false -- Enables the DebugMode (extra prints)
Config.AutoVersionChecker = true -- Checks automatically for a new version of the script

Config.EnableBackups = true -- Enable automatic backups before performing a CK
Config.DeleteBackupsAfterDays = 30 -- Deletes backups older than X days (set to false to disable deletion)
Config.DeleteBackupsAfterRestoring = true -- Deletes the backup after restoring it

-- Tables to clean when performing a CK
Config.Tables = { -- Example ESX tables, change them to your needs
    { table = 'addon_account_data', identifiercolumn = 'owner' },
    { table = 'owned_vehicles', identifiercolumn = 'owner' },
    { table = 'billing', identifiercolumn = 'identifier' },
    { table = 'addon_inventory_items', identifiercolumn = 'owner' },
    { table = 'user_licenses', identifiercolumn = 'owner' },
    { table = 'users', identifiercolumn = 'identifier' },
    { table = 'datastore_data', identifiercolumn = 'owner' },
    { table = 'player_outfits', identifiercolumn = 'citizenid' },
}