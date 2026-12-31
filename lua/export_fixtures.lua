
-- Don't Touch anything below
MEMORY = require 'imports/core/memory'
require 'imports/other/helpers'
require 'imports/services/enums'
FCEDataManager = require 'imports/career_mode/FCEDataManager'

local data_mgr = FCEDataManager:new()

assert(IsInCM(), "Script must be executed in career mode")

local columns = {
    "competition",
    "compobjid",
    "hometeamid",
    "awayteamid",
    "hometeam",
    "homescore",
    "awayscore",
    "awayteam",
    "date",
    "time"
}

local valid_standings = data_mgr:GetValidStandings()
local valid_fixtures = data_mgr:GetValidFixtures()

local file_created_tracker = {}

local desktop_path = string.format("%s\\Desktop", os.getenv('USERPROFILE'))
CreateDirectories(string.format("%s\\FC27_FIXTURES", desktop_path))
local current_date = GetCurrentDate()

for i = 1, #valid_fixtures do
    local FixtureData = valid_fixtures[i]
    local compobjid = FixtureData["mCompObjId"]
    local compname = GetCompetitionNameByObjID(compobjid)
    
    local file_path = string.format("%s\\FC27_FIXTURES\\FIXTURES_%s_%02d_%02d_%04d.csv", desktop_path, compname, current_date.day, current_date.month, current_date.year)
    
    if not file_created_tracker[compobjid] then
        local file = io.open(file_path, "w+")
        io.output(file)
        io.write(table.concat(columns, ","))
        io.write("\n")
        io.close(file)
        file_created_tracker[compobjid] = true
    end

    local HomeStandingsData = data_mgr:GetStandingsByIndex(FixtureData["mHomeStandingId"])
    local AwayStandingsData = data_mgr:GetStandingsByIndex(FixtureData["mAwayStandingId"])
    
    local home_teamid = HomeStandingsData["mTeamId"]
    local away_teamid = AwayStandingsData["mTeamId"]
    
    local hometeam_name = GetTeamName(home_teamid)
    local awayteam_name = GetTeamName(away_teamid)
        
    local home_score = "TBD"
    local away_score = "TBD"
    
    if FixtureData["mGameCompletion"] then
        home_score = tostring(FixtureData["mHomeScore"])
        away_score = tostring(FixtureData["mAwayScore"])
    end
    
    local _date = FixtureData["mDate"]
    local _time = FixtureData["mTime"]
    
    local line = string.format( "%s,%d,%d,%d,%s,%s,%s,%s,%d,%d\n",  compname, compobjid, home_teamid, away_teamid, hometeam_name, home_score, away_score, awayteam_name, _date, _time)
    
    local afile = io.open(file_path, "a")
    io.output(afile)
    io.write(line)
    io.close(afile)
end