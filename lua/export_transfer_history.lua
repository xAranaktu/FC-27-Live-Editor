-- This script will export current season transfer history to CSV.
-- The TRANSFER_HISTORY_DD_MM_YYYY.csv file will be created on Desktop.
-- The game resets transfer history at the beginning of every season, so you need to run the script at the end of every season.

require 'imports/career_mode/enums'
require 'imports/career_mode/helpers'
require 'imports/other/helpers'

-- Don't Touch
local columns = {
    "type",
    "date",
    "playerid",
    "exchangeplayerid",
    "teamfromid",
    "teamtoid",
    "playername",
    "exchangeplayername",
    "teamfromname",
    "teamtoname",
    "fee",
    "total_deal_value"
}

-- NegotiationsStorageDao* in TransferManager
local OFFSET_NEGOTIATIONS_STORAGE_DAO = 0x2CA8

local NEGOTIATION_STAGE_SUCCESS = 4

-- Finished negotiations. Every list is an intrusive eastl::list, "list" is the offset of its anchor in the storage.
-- Anchor: next at 0x0, prev at 0x8, count at 0x18
local LISTS = {
    { name = "AI transfers",    list = 0x28, type = "transfer", fee = 0x30 },
    { name = "AI loans",        list = 0x68, type = "loan" },
    { name = "User transfers",  list = 0xA8, type = "transfer", fee = 0x30, exchange_player = 0xF4, exchange_value = 0xF8 },
    { name = "User loans",      list = 0xE8, type = "loan" }
}

local function get_succeeded_negotiations(out, storage, info)
    -- next at 0x0
    -- prev at 0x8
    -- playerid at 0x10
    -- buying_team at 0x14
    -- selling_team at 0x18
    -- stage at 0x20
    -- date at 0x24

    local anchor = storage + info.list
    local count = MEMORY:ReadInt(anchor + 0x18)
    assert(count >= 0 and count < 100000, string.format("%s: invalid count (%d). Offsets are probably outdated", info.name, count))

    local succeeded = 0
    local current = MEMORY:ReadPointer(anchor)
    for _ = 1, count do
        assert(current ~= 0 and current ~= anchor, string.format("%s: list is shorter than expected. Offsets are probably outdated", info.name))

        if MEMORY:ReadChar(current + 0x20) == NEGOTIATION_STAGE_SUCCESS then
            local nego = {
                type = info.type,
                playerid = MEMORY:ReadInt(current + 0x10),
                buying_team = MEMORY:ReadInt(current + 0x14),
                selling_team = MEMORY:ReadInt(current + 0x18),
                date = MEMORY:ReadInt(current + 0x24),
                fee = 0,
                exchange_player = 0,
                exchange_value = 0
            }

            if info.fee then
                nego.fee = MEMORY:ReadInt(current + info.fee)
            end

            if info.exchange_player then
                local exchange_player = MEMORY:ReadInt(current + info.exchange_player)
                if exchange_player > 0 then
                    nego.exchange_player = exchange_player
                    nego.exchange_value = MEMORY:ReadInt(current + info.exchange_value)
                end
            end

            if nego.playerid > 0 and nego.buying_team > 0 and nego.selling_team > 0 then
                succeeded = succeeded + 1
                table.insert(out, nego)
            end
        end

        current = MEMORY:ReadPointer(current)
    end

    LOGGER:LogInfo(string.format("%s: %d", info.name, succeeded))
end

-- Quote values that would break the CSV
local function csv_value(v)
    v = tostring(v)
    if v:find('[,"\r\n]') then
        v = '"' .. v:gsub('"', '""') .. '"'
    end
    return v
end

assert(IsInCM(), "Script must be executed in career mode")

local transfer_mgr = GetManagerObjByTypeId(ENUM_FCEGameModesFCECareerModeTransferManager)
assert(transfer_mgr ~= 0, "Cant find FCEGameModesFCECareerModeTransferManager")

local storage = MEMORY:ReadMultilevelPointer(transfer_mgr, {OFFSET_NEGOTIATIONS_STORAGE_DAO, 0x8})
assert(storage ~= 0, "Cant find NegotiationsStorage")

local negotiations = {}
for i = 1, #LISTS do
    get_succeeded_negotiations(negotiations, storage, LISTS[i])
end

-- Oldest first
table.sort(negotiations, function(a, b)
    if a.date ~= b.date then return a.date < b.date end
    if a.playerid ~= b.playerid then return a.playerid < b.playerid end
    return a.buying_team < b.buying_team
end)

local current_date = GetCurrentDate()
local file_path = string.format("%s\\Desktop\\TRANSFER_HISTORY_%02d_%02d_%04d.csv", os.getenv('USERPROFILE'), current_date.day, current_date.month, current_date.year)

local file, err = io.open(file_path, "w")
assert(file, string.format("Can't create the file, close it if it's open in another program. %s", tostring(err)))

-- UTF-8 BOM, without it Excel breaks names with special characters
file:write("\239\187\191")
file:write(table.concat(columns, ","), "\n")

for _, nego in ipairs(negotiations) do
    local has_exchange = nego.exchange_player > 0

    local values = {
        type = nego.type,
        date = nego.date,
        playerid = nego.playerid,
        exchangeplayerid = has_exchange and nego.exchange_player or "",
        teamfromid = nego.selling_team,
        teamtoid = nego.buying_team,
        playername = GetPlayerName(nego.playerid),
        exchangeplayername = has_exchange and GetPlayerName(nego.exchange_player) or "",
        teamfromname = GetTeamName(nego.selling_team),
        teamtoname = GetTeamName(nego.buying_team),
        fee = nego.fee,
        total_deal_value = nego.fee + nego.exchange_value
    }

    local row = {}
    for i = 1, #columns do
        row[i] = csv_value(values[columns[i]])
    end
    file:write(table.concat(row, ","), "\n")
end

file:close()

LOGGER:LogInfo(string.format("Done. Exported %d entries to %s", #negotiations, file_path))
