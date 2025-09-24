# Automatic Character Kill (CK) System

A FiveM resource that automatically removes inactive players from your server.

## Features

- **Framework Compatibility**: Works with both ESX and QB-Core frameworks
- **Automatic Detection**: Automatically detects which framework your server is using
- **Configurable Inactivity Period**: Set how many days of inactivity before a character is removed
- **Scheduled Checks**: Configurable automatic checks at regular intervals
- **Database Cleanup**: Removes player data from multiple database tables
- **Backup System**: Creates backups of player data before deletion
- **Restore Commands**: Server commands to restore deleted player data
- **Version Checker**: Automatically checks for script updates

## Installation

1. Download the latest release
2. Extract the folder to your server's resources directory
3. Add `ensure muhaddil_automaticCK` to your server.cfg
4. Run the SQL.sql file in your database to add the required column
5. Configure the script in config.lua to match your needs
6. Restart your server

## Configuration

Open `config.lua` to configure the script:

```lua
Config = {}

Config.FrameWork = 'auto' -- 'auto', 'esx' or 'qb'
Config.ESXVer = 'new' -- 'new' for esx legacy and 'old' for esx 1.2x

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
```

## How It Works

1. The script tracks the last login date for each player
2. At configurable intervals, it checks for players who haven't logged in for the specified number of days
3. Before deletion, it creates a backup of all player data (if enabled)
4. When inactive players are found, it automatically removes their data from all configured database tables
5. Console messages show which players were removed

## Server Commands

The script provides the following server console commands:

- `restoreBackup <filename>` - Restores a specific player backup
- `restoreAllBackups` - Restores all available player backups

## Requirements

- ESX or QB-Core framework
- MySQL database
- ox_lib
- mysql-async

## License

This project is licensed under the GNU General Public License v3.0