-- This script will automatically extend the contracts of players in your team
-- 4 years by default

local new_contract_length = 4 -- 4 years

-- Don't Touch anything below
require 'imports/career_mode/helpers'
require 'imports/other/helpers'

FCEPlayerContractManager = require 'imports/career_mode/FCEPlayerContractManager'
assert(IsInCM(), "Script must be executed in career mode")

local cm_player_contract_mgr = FCEPlayerContractManager:new()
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
        cm_player_contract_mgr:SetContractLength(playerid, 12 * new_contract_length)
        players_table:SetRecordFieldValue(current_record, "contractvaliduntil", GetCurrentDate().year + new_contract_length)
        updated_contracts = updated_contracts + 1
    end

    current_record = players_table:GetNextValidRecord()
end

local failed_to_update = contracts_to_update - updated_contracts
    
if failed_to_update > 0 then
    Log(string.format("Failed to update %d contracts", failed_to_update))
end
    
Log(string.format("Updated Contracts: %d", updated_contracts))
LOGGER:LogInfo("Done")