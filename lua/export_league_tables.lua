-- Don't Touch anything below
-- Helpers for derived stats

local function GetGamesPlayed(s)
    return s.mHomeWins + s.mHomeDraws + s.mHomeLosses + s.mAwayWins + s.mAwayDraws + s.mAwayLosses
end

local function GetWins(s)
    return s.mHomeWins + s.mAwayWins
end

local function GetDraws(s)
    return s.mHomeDraws + s.mAwayDraws
end

local function GetLosses(s)
    return s.mHomeLosses + s.mAwayLosses
end

local function GetGoalsFor(s)
    return s.mHomeGoalsFor + s.mAwayGoalsFor
end

local function GetGoalsAgainst(s)
    return s.mHomeGoalsAgainst + s.mAwayGoalsAgainst
end

local function GetGoalDiff(s)
    return GetGoalsFor(s) - GetGoalsAgainst(s)
end

local function CompareStandings(a, b)
    if a.mCompObjId ~= b.mCompObjId then
        return a.mCompObjId < b.mCompObjId
    end

    if a.mPoints ~= b.mPoints then
        return a.mPoints > b.mPoints
    end

    local a_played, b_played = GetGamesPlayed(a), GetGamesPlayed(b)
    if a_played ~= b_played then
        return a_played < b_played
    end

    local a_gd, b_gd = GetGoalDiff(a), GetGoalDiff(b)
    if a_gd ~= b_gd then
        return a_gd > b_gd
    end

    local a_wins, b_wins = GetWins(a), GetWins(b)
    if a_wins ~= b_wins then
        return a_wins > b_wins
    end

    return a.mTeamId < b.mTeamId
end

MEMORY = require 'imports/core/memory'
require 'imports/other/helpers'
require 'imports/services/enums'
FCEDataManager = require 'imports/career_mode/FCEDataManager'

local data_mgr = FCEDataManager:new()

assert(IsInCM(), "Script must be executed in career mode")

local columns = {
    "teamid",
    "team",
    "played",
    "wins",
    "draws",
    "losses",
    "goalsfor",
    "goalsagainst",
    "goaldiff",
    "points"
}

local valid_standings = data_mgr:GetValidStandings()
table.sort(valid_standings, CompareStandings)
local file_created_tracker = {}

local desktop_path = string.format("%s\\Desktop", os.getenv('USERPROFILE'))
CreateDirectories(string.format("%s\\FC27_LEAGUE_TABLES", desktop_path))

local current_date = GetCurrentDate()

for i = 1, #valid_standings do
    local StandingsData = valid_standings[i]
   
    local CompObject = data_mgr:GetCompObject(StandingsData.mCompObjId)
    local STAGE_CompObject = data_mgr:GetCompObjectWithType(CompObject, 4)
    local COMPETITION_CompObject = data_mgr:GetCompObjectWithType(CompObject, 3)

    if COMPETITION_CompObject.mId and STAGE_CompObject.mDisplayName == "FCE_League_Stage" then
        local compobjid = COMPETITION_CompObject.mId
        local compname = GetCompetitionNameByObjID(compobjid)

        local file_path = string.format("%s\\FC27_LEAGUE_TABLES\\LEAGUE_TABLE_%s_%02d_%02d_%04d.csv", desktop_path, compname, current_date.day, current_date.month, current_date.year)
    
        if not file_created_tracker[compobjid] then
            local file = io.open(file_path, "w+")
            io.output(file)
            io.write(table.concat(columns, ","))
            io.write("\n")
            io.close(file)
            file_created_tracker[compobjid] = true
        end
        local teamid = StandingsData.mTeamId
        local team_name = GetTeamName(teamid)
        local played = GetGamesPlayed(StandingsData)
        local wins = GetWins(StandingsData)
        local draws = GetDraws(StandingsData)
        local losses = GetLosses(StandingsData)
        local goals_for = GetGoalsFor(StandingsData)
        local goals_against = GetGoalsAgainst(StandingsData)
        local goal_diff = GetGoalDiff(StandingsData)
        local points = StandingsData.mPoints

        local line = string.format( "%d,%s,%d,%d,%d,%d,%d,%d,%d,%d\n", teamid, team_name, played, wins, draws, losses, goals_for, goals_against, goal_diff, points)
        local afile = io.open(file_path, "a")

        io.output(afile)
        io.write(line)
        io.close(afile)
    end
end