-- This script will change squadrole for all players that are in your club
-- 1: Crucial
-- 2: Important
-- 3: Rotation
-- 4: Sporadic
-- 5: Prospect

local squadrole = 5 -- Prospect

-- Don't Touch anything below
require 'imports/career_mode/helpers'
require 'imports/other/helpers'

assert(IsInCM(), "Script must be executed in career mode")

local user_team_playerids = GetUserSeniorTeamPlayerIDs()

local contracts_to_update = 0
for playerid, _ in pairs(user_team_playerids) do
    contracts_to_update = contracts_to_update + 1
end

local updated_contracts = 0

-- Get Players Table
local players_table = LE.db:GetTable("players")
local current_record = players_table:GetFirstRecord()

local playerid = 0
while current_record > 0 do
    if updated_contracts >= contracts_to_update then
        break
    end

    playerid = players_table:GetRecordFieldValue(current_record, "playerid")
    if user_team_playerids[playerid] then
        SetSquadRole(playerid, squadrole)
        updated_contracts = updated_contracts + 1
    end

    current_record = players_table:GetNextValidRecord()
end

Log(string.format("Updated Roles: %d", updated_contracts))
LOGGER:LogInfo("Done")