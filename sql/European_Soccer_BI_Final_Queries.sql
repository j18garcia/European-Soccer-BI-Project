-- ===============================================================================
-- CAP2761C | EUROPEAN SOCCER BI - CONSOLIDATED T-SQL (TEAM REVIEW COPY)
-- ===============================================================================
-- Project: European Soccer BI | Database: EuropeanSoccerBI (Azure SQL Database)
-- Compiled and organized by: Jose Luis Garcia
-- Query contributors: Jose Luis Garcia (JL-Q01..Q04),
--                     Octavio Pedraza (O1..O4), Henry Regalado (H1..H4)
-- Additional objects: dbo.vw_TeamPerformance (Henry),
--                     dbo.usp_GetLeagueSeasonStats (Octavio)
--
-- Query: JL-Q01 - Historical Team Win Rate

-- Business Question:
-- Which teams achieved the highest overall win rates
-- across the five seasons in the selected leagues?

-- Business Objective:
-- Identify historically high-performing teams as a first
-- screening indicator for potential sponsorship opportunities.

;WITH TeamMatches AS (
    -- Home matches perspective
    SELECT
        l.league_name,
        t.team_id,
        t.team_long_name,
        s.season_name,
        1 AS matches_played,
        CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END AS win_flag,
        CASE WHEN m.home_team_goal = m.away_team_goal THEN 1 ELSE 0 END AS draw_flag,
        CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END AS loss_flag
    FROM dbo.[Match] m
    INNER JOIN dbo.Team t
        ON m.home_team_id = t.team_id
    INNER JOIN dbo.League l
        ON m.league_id = l.league_id
    INNER JOIN dbo.Season s
        ON m.season_id = s.season_id

    UNION ALL

    -- Away matches perspective
    SELECT
        l.league_name,
        t.team_id,
        t.team_long_name,
        s.season_name,
        1 AS matches_played,
        CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END AS win_flag,
        CASE WHEN m.away_team_goal = m.home_team_goal THEN 1 ELSE 0 END AS draw_flag,
        CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END AS loss_flag
    FROM dbo.[Match] m
    INNER JOIN dbo.Team t
        ON m.away_team_id = t.team_id
    INNER JOIN dbo.League l
        ON m.league_id = l.league_id
    INNER JOIN dbo.Season s
        ON m.season_id = s.season_id
)

SELECT
    league_name,
    team_long_name,
    COUNT(*) AS total_matches,
    SUM(win_flag) AS total_wins,
    SUM(draw_flag) AS total_draws,
    SUM(loss_flag) AS total_losses,
    CAST(SUM(win_flag) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS win_rate_pct
FROM TeamMatches
GROUP BY
    league_name,
    team_long_name
HAVING COUNT(DISTINCT season_name) >= 3
ORDER BY
    win_rate_pct DESC,
    total_wins DESC,
    team_long_name ASC;
GO

-- Query: JL-Q02 - Mid-Table Opportunities

-- Business Question:
-- Which mid-table teams performed above
-- their league averages?

-- Business Objective:
-- Identify competitive clubs outside the top four
-- for preliminary sponsorship screening.
;WITH MatchPoints AS (
SELECT
    m.league_id,
    m.season_id,
    m.home_team_id AS team_id,
    CASE
        WHEN m.home_team_goal > m.away_team_goal THEN 3
        WHEN m.home_team_goal = m.away_team_goal THEN 1
        ELSE 0
    END AS points
FROM dbo.[Match] m

UNION ALL

SELECT
    m.league_id,
    m.season_id,
    m.away_team_id AS team_id,
    CASE
        WHEN m.away_team_goal > m.home_team_goal THEN 3
        WHEN m.away_team_goal = m.home_team_goal THEN 1
        ELSE 0
    END AS points
FROM dbo.[Match] m
),
TeamSeasonStats AS (
    SELECT
        league_id,
        season_id,
        team_id,
        COUNT(*) AS matches_played,
        SUM(points) AS total_points,
        CAST(
            SUM(points) * 1.0 / COUNT(*)
            AS DECIMAL(5,2)
        ) AS points_per_match
    FROM MatchPoints
    GROUP BY
        league_id,
        season_id,
        team_id

),
RankedTeams AS (
    SELECT
        league_id,
        season_id,
        team_id,
        matches_played,
        total_points,
        points_per_match,
        RANK() OVER (
            PARTITION BY league_id, season_id
            ORDER BY total_points DESC
        ) AS league_rank
    FROM TeamSeasonStats
),

LeagueComparison AS (
    SELECT
        league_id,
        season_id,
        team_id,
        matches_played,
        total_points,
        points_per_match,
        league_rank,
        CAST(
            AVG(points_per_match) OVER (
                PARTITION BY league_id, season_id
            ) AS DECIMAL(5,2)
        ) AS league_avg_ppm
    FROM RankedTeams
)
-- JL-Q02 - Final Business Screening

SELECT
    l.league_name,
    s.season_name,
    t.team_long_name,
    lc.league_rank,
    lc.matches_played,
    lc.total_points,
    lc.points_per_match,
    lc.league_avg_ppm,
    CAST(
        lc.points_per_match - lc.league_avg_ppm
        AS DECIMAL(5,2)
    ) AS ppm_above_league_avg
FROM LeagueComparison lc
INNER JOIN dbo.Team t
    ON lc.team_id = t.team_id
INNER JOIN dbo.League l
    ON lc.league_id = l.league_id
INNER JOIN dbo.Season s
    ON lc.season_id = s.season_id
WHERE
    lc.points_per_match > lc.league_avg_ppm
    AND (
        (lc.league_id IN (1729, 21518)
            AND lc.league_rank BETWEEN 5 AND 10)
        OR
        (lc.league_id = 7809
            AND lc.league_rank BETWEEN 5 AND 9)
    )
ORDER BY
    l.league_name,
    s.season_name,
    lc.league_rank,
    t.team_long_name;
GO

-- Query: JL-Q03 - Performance Consistency
-- ============================================================

-- Business Question:
-- Which teams maintained the most consistent performance
-- across multiple seasons?

-- Business Objective:
-- Identify clubs with stable and competitive performance
-- across at least three seasons to support preliminary
-- sponsorship and advertising opportunity screening.

-- Analysis Criteria:
-- 1. Include England, Germany, and Spain.
-- 2. Analyze seasons from 2011/2012 to 2015/2016.
-- 3. Require participation in at least three seasons.
-- 4. Require average points per match of at least 1.50.
-- 5. Measure consistency using the difference between
--    the highest and lowest season PPM.
-- 6. A smaller PPM range indicates greater consistency.

;WITH MatchPoints AS (

    -- Step 1: Calculate points earned at home.
    SELECT
        league_id,
        season_id,
        home_team_id AS team_id,
        CASE
            WHEN home_team_goal > away_team_goal THEN 3
            WHEN home_team_goal = away_team_goal THEN 1
            ELSE 0
        END AS points
    FROM dbo.[Match]

    UNION ALL

    -- Step 2: Calculate points earned away.
    SELECT
        league_id,
        season_id,
        away_team_id AS team_id,
        CASE
            WHEN away_team_goal > home_team_goal THEN 3
            WHEN away_team_goal = home_team_goal THEN 1
            ELSE 0
        END AS points
    FROM dbo.[Match]
),
SeasonPerformance AS (

    -- Step 3: Calculate points per match for each
    -- team within each league and season.
    SELECT
        league_id,
        season_id,
        team_id,
        SUM(points) * 1.0 / COUNT(*) AS ppm
    FROM MatchPoints
    GROUP BY
        league_id,
        season_id,
        team_id
)

-- Step 4: Evaluate consistency across seasons.
SELECT
    l.league_name,
    t.team_long_name,
    COUNT(*) AS seasons_played,

    CAST(AVG(sp.ppm) AS DECIMAL(5,2))
        AS avg_points_per_match,

    CAST(MIN(sp.ppm) AS DECIMAL(5,2))
        AS lowest_season_ppm,

    CAST(MAX(sp.ppm) AS DECIMAL(5,2))
        AS highest_season_ppm,

    CAST(MAX(sp.ppm) - MIN(sp.ppm) AS DECIMAL(5,2))
        AS ppm_range

FROM SeasonPerformance sp

INNER JOIN dbo.Team t
    ON sp.team_id = t.team_id

INNER JOIN dbo.League l
    ON sp.league_id = l.league_id

GROUP BY
    l.league_name,
    t.team_long_name

HAVING
    COUNT(*) >= 3
    AND AVG(sp.ppm) >= 1.50

ORDER BY
    ppm_range ASC,
    avg_points_per_match DESC,
    t.team_long_name ASC;
GO

-- Query: JL-Q04 - Performance Improvement
-- ============================================================

-- Business Question:
-- Which teams showed the greatest improvement in performance
-- between the first and last seasons (2011/12 to 2015/16)?

-- Business Objective:
-- Identify clubs with improving sporting performance
-- as preliminary candidates for sponsorship evaluation.

-- Analysis Criteria:
-- 1. England, Germany, and Spain.
-- 2. Compare 2011/2012 against 2015/2016.
-- 3. Include teams with at least three seasons of data.
-- 4. Require participation in both comparison seasons.
-- 5. Rank teams by improvement in points per match.

;WITH MatchPoints AS (

    -- Step 1: Calculate home team points.
    SELECT
        league_id,
        season_id,
        home_team_id AS team_id,
        CASE
            WHEN home_team_goal > away_team_goal THEN 3
            WHEN home_team_goal = away_team_goal THEN 1
            ELSE 0
        END AS points
    FROM dbo.[Match]

    UNION ALL

    -- Step 2: Calculate away team points.
    SELECT
        league_id,
        season_id,
        away_team_id AS team_id,
        CASE
            WHEN away_team_goal > home_team_goal THEN 3
            WHEN away_team_goal = home_team_goal THEN 1
            ELSE 0
        END AS points
    FROM dbo.[Match]
),
SeasonPerformance AS (

    -- Step 3: Calculate PPM per team and season.
    SELECT
        league_id,
        season_id,
        team_id,
        SUM(points) * 1.0 / COUNT(*) AS ppm
    FROM MatchPoints
    GROUP BY
        league_id,
        season_id,
        team_id
),
TeamImprovement AS (

    -- Step 4: Compare first and last season PPM.
    SELECT
        league_id,
        team_id,
        COUNT(*) AS seasons_played,

        MAX(CASE WHEN season_id = 2011
            THEN ppm END) AS first_season_ppm,

        MAX(CASE WHEN season_id = 2015
            THEN ppm END) AS last_season_ppm

    FROM SeasonPerformance
    GROUP BY
        league_id,
        team_id
    HAVING
        COUNT(*) >= 3
)

-- Step 5: Calculate and rank improvement.
SELECT
    l.league_name,
    t.team_long_name,
    ti.seasons_played,

    CAST(ti.first_season_ppm AS DECIMAL(5,2))
        AS first_season_ppm,

    CAST(ti.last_season_ppm AS DECIMAL(5,2))
        AS last_season_ppm,

    CAST(
        ti.last_season_ppm - ti.first_season_ppm
        AS DECIMAL(5,2)
    ) AS ppm_improvement

FROM TeamImprovement ti

INNER JOIN dbo.Team t
    ON ti.team_id = t.team_id

INNER JOIN dbo.League l
    ON ti.league_id = l.league_id

WHERE
    ti.first_season_ppm IS NOT NULL
    AND ti.last_season_ppm IS NOT NULL

ORDER BY
    ppm_improvement DESC,
    t.team_long_name ASC;
GO

-- ===============================================================================
-- ANALYTICAL QUERY 05/12 | O1 | Octavio Pedraza
-- Question 1: How do total goals, average goals per match, and home-win percentage compare across the English Premier League, Spanish LIGA BBVA, and German 1. Bundesliga across the five seasons (2011/2012-2015/2016)?
SELECT 
    c.country_name,
    l.league_name,
    s.season_name,
    COUNT(*) AS total_matches,
    SUM(m.home_team_goal + m.away_team_goal) AS total_goals,
    CAST(AVG(CAST(m.home_team_goal + m.away_team_goal AS DECIMAL(5,2))) AS DECIMAL(5,2)) AS avg_goals_per_match,
    CAST(SUM(CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS home_win_pct
FROM dbo.[Match] m
INNER JOIN dbo.League l 
    ON m.league_id = l.league_id
INNER JOIN dbo.Country c 
    ON l.country_id = c.country_id
INNER JOIN dbo.Season s 
    ON m.season_id = s.season_id
GROUP BY 
    c.country_name,
    l.league_name,
    s.season_name
ORDER BY 
    l.league_name ASC,
    s.season_name ASC;
GO

-- ===============================================================================
-- Question 2: Which clubs with at least 50 home matches played between 2011/2012 and 2015/2016 achieved an average of more than 2.0 goals scored per home match, and which league do they belong to?
SELECT 
    t.team_long_name,
    l.league_name,
    COUNT(*) AS home_matches,
    SUM(m.home_team_goal) AS total_home_goals,
    CAST(AVG(CAST(m.home_team_goal AS DECIMAL(5,2))) AS DECIMAL(5,2)) AS avg_home_goals
FROM dbo.[Match] m
INNER JOIN dbo.Team t 
    ON m.home_team_id = t.team_id
INNER JOIN dbo.League l 
    ON m.league_id = l.league_id
INNER JOIN dbo.Season s 
    ON m.season_id = s.season_id
WHERE 
    s.season_name BETWEEN '2011/2012' AND '2015/2016'
GROUP BY 
    t.team_long_name,
    l.league_name
HAVING 
    COUNT(*) >= 50 
    AND AVG(CAST(m.home_team_goal AS DECIMAL(5,2))) > 2.0
ORDER BY 
    avg_home_goals DESC;
GO

-- ===============================================================================
-- Question 3: What is the final points ranking of the top 3 clubs in each league for the 2015/2016 season based on total points earned (3 for a win, 1 for a draw)?
WITH MatchPoints AS (
    SELECT 
        m.league_id,
        m.home_team_id AS team_id,
        CASE 
            WHEN m.home_team_goal > m.away_team_goal THEN 3
            WHEN m.home_team_goal = m.away_team_goal THEN 1
            ELSE 0 
        END AS points
    FROM dbo.[Match] m
    WHERE m.season_id = 2015

    UNION ALL

    SELECT 
        m.league_id,
        m.away_team_id AS team_id,
        CASE 
            WHEN m.away_team_goal > m.home_team_goal THEN 3
            WHEN m.away_team_goal = m.home_team_goal THEN 1
            ELSE 0 
        END AS points
    FROM dbo.[Match] m
    WHERE m.season_id = 2015
),
RankedTeams AS (
    SELECT 
        l.league_name,
        t.team_long_name,
        SUM(mp.points) AS total_points,
        RANK() OVER (
            PARTITION BY l.league_name 
            ORDER BY SUM(mp.points) DESC
        ) AS league_rank
    FROM MatchPoints mp
    INNER JOIN dbo.Team t 
        ON mp.team_id = t.team_id
    INNER JOIN dbo.League l 
        ON mp.league_id = l.league_id
    GROUP BY 
        l.league_name,
        t.team_long_name
)
SELECT 
    league_name,
    league_rank,
    team_long_name,
    total_points
FROM RankedTeams
WHERE league_rank <= 3
ORDER BY 
    league_name ASC,
    league_rank ASC;
GO

-- ===============================================================================
-- Question 4: Which clubs scored more total goals (home and away combined) across the 5 seasons than the overall average total goals scored by clubs across all three leagues?
WITH ClubGoals AS (
    SELECT 
        m.home_team_id AS team_id,
        m.league_id,
        m.home_team_goal AS goals
    FROM dbo.[Match] m

    UNION ALL

    SELECT 
        m.away_team_id AS team_id,
        m.league_id,
        m.away_team_goal AS goals
    FROM dbo.[Match] m
),
TeamTotals AS (
    SELECT 
        team_id,
        league_id,
        SUM(goals) AS total_goals
    FROM ClubGoals
    GROUP BY 
        team_id,
        league_id
)
SELECT 
    t.team_long_name,
    l.league_name,
    tt.total_goals
FROM TeamTotals tt
INNER JOIN dbo.Team t 
    ON tt.team_id = t.team_id
INNER JOIN dbo.League l 
    ON tt.league_id = l.league_id
WHERE 
    tt.total_goals > (
        SELECT AVG(CAST(total_goals AS DECIMAL(10,2))) 
        FROM TeamTotals
    )
ORDER BY 
    tt.total_goals DESC;
GO

-- ===============================================================================
-- ANALYTICAL QUERY 09/12 | H1 | Henry Regalado
--Which teams showed the strongest home-field advantage?
WITH HomePerformance AS (
    SELECT
        home_team_id,
        COUNT(*) AS home_matches,
        SUM(CASE
            WHEN home_team_goal > away_team_goal THEN 1
            ELSE 0
        END) AS home_wins
    FROM dbo.[Match]
    GROUP BY home_team_id
),

AwayPerformance AS (
    SELECT
        away_team_id,
        COUNT(*) AS away_matches,
        SUM(CASE
            WHEN away_team_goal > home_team_goal THEN 1
            ELSE 0
        END) AS away_wins
    FROM dbo.[Match]
    GROUP BY away_team_id
)

SELECT TOP 10
    t.team_long_name AS team_name,
    h.home_matches,
    h.home_wins,
    a.away_matches,
    a.away_wins,

    CAST(h.home_wins * 100.0 / h.home_matches --CONVERTING WIN RATE TO A PERCENTAGE HELPS ACCOUNT FOR DIFFERENT AMOUNT OF GAMES PLAYED
        AS DECIMAL(5,2)) AS home_win_pct,

    CAST(a.away_wins * 100.0 / a.away_matches
        AS DECIMAL(5,2)) AS away_win_pct,

    CAST(
        (h.home_wins * 100.0 / h.home_matches) -
        (a.away_wins * 100.0 / a.away_matches)
        AS DECIMAL(5,2)
    ) AS home_field_advantage

FROM HomePerformance h
INNER JOIN AwayPerformance a
    ON h.home_team_id = a.away_team_id
INNER JOIN dbo.Team t
    ON h.home_team_id = t.team_id
ORDER BY home_field_advantage DESC;
GO

-- ===============================================================================
-- H2 - Home vs Away Win Rates by League
-- Business question: How do home and away win rates compare across the three leagues?
-- Percentage calculations use 100.0 to avoid integer division.
-- Values are percentage points, not relative percentage changes.

WITH LeaguePerformance AS (
    SELECT
    L.league_name,
    count(*) AS Total_matches,
    sum(CASE 
        WHEN M.Home_Team_goal > M.away_team_goal then 1
        else 0
        end) AS Home_wins,
    SUM(CASE 
        WHEN M.away_team_goal > M.Home_Team_goal then 1
        else 0 end) AS away_wins,
    SUM(case 
        when m.Home_Team_goal = m.away_team_goal then 1
        else 0 end) AS draws
    
    FROM dbo.League as L 
    INNER JOIN dbo.[Match] as M 
    on l.league_id = m.league_id
    GROUP BY l.league_id, l.league_name

)

SELECT
league_name,
Total_matches,
Home_wins,
away_wins,
draws,
CAST(Home_wins * 100.0 /Total_matches AS decimal(5,2)) AS Home_Win_Pct,
CAST(away_wins * 100.0 /Total_matches as decimal(5,2)) as Away_Win_Pct,
CAST(draws * 100.0 / Total_matches AS decimal(5,2)) AS Draw_Pct,
CAST((Home_wins * 100.0 /Total_matches) -(away_wins * 100.0 /Total_matches) AS decimal(5,2)) AS home_field_advantage
from 
LeaguePerformance
ORDER BY home_field_advantage DESC;
GO

-- ===============================================================================
--H3 - Which teams showed the strongest defensive performance?
-- the golden glove is an award in the premier league presented to the goalie with the most amount of clean sheets, 0 goals conceded.
-- Meaning that clean sheets is an established indutry KPI. 

WITH TeamDefense AS (
    SELECT
        home_team_id AS team_id,
        away_team_goal AS goals_conceded
    FROM dbo.[Match]

    UNION ALL

    SELECT
        away_team_id AS team_id,
        home_team_goal AS goals_conceded
    FROM dbo.[Match]
),

DefensivePerformance AS (
    SELECT
        team_id,
        COUNT(*) AS total_matches,
        SUM(goals_conceded) AS total_goals_conceded,

        SUM(CASE
            WHEN goals_conceded = 0 THEN 1
            ELSE 0
        END) AS clean_sheets

    FROM TeamDefense
    WHERE goals_conceded IS NOT NULL
    GROUP BY team_id
)

SELECT TOP 10
    t.team_long_name AS team_name,
    d.total_matches,
    d.total_goals_conceded,
    d.clean_sheets,

    CAST(d.total_goals_conceded * 1.0 / d.total_matches
        AS DECIMAL(5,2)) AS avg_goals_conceded,

    CAST(d.clean_sheets * 100.0 / d.total_matches
        AS DECIMAL(5,2)) AS clean_sheet_pct

FROM DefensivePerformance AS d
INNER JOIN dbo.Team AS t
    ON d.team_id = t.team_id

WHERE d.total_matches >= 30

ORDER BY avg_goals_conceded ASC,
         clean_sheet_pct DESC;
GO

-- ===============================================================================
-- H4 - Business question: How did selected tactical snapshot indicators vary by league/season?

;WITH TeamMatches AS (
    SELECT m.league_id, m.season_id, m.match_date,
           m.home_team_id AS team_id,
           CAST(m.home_team_goal AS FLOAT) AS goals_for,
           CAST(m.away_team_goal AS FLOAT) AS goals_against
    FROM dbo.[Match] m
    WHERE m.league_id IN (1729,7809,21518)
    UNION ALL
    SELECT m.league_id, m.season_id, m.match_date,
           m.away_team_id AS team_id,
           CAST(m.away_team_goal AS FLOAT) AS goals_for,
           CAST(m.home_team_goal AS FLOAT) AS goals_against
    FROM dbo.[Match] m
    WHERE m.league_id IN (1729,7809,21518)
),
TeamSeason AS (
    SELECT league_id, season_id, team_id,
           MAX(match_date) AS last_match_date,
           COUNT(*) AS matches_played,
           AVG(goals_for) AS avg_goals_scored,
           AVG(goals_against) AS avg_goals_conceded
    FROM TeamMatches
    GROUP BY league_id, season_id, team_id
),
SnapshotCandidates AS (
    SELECT ts.league_id, ts.season_id, ts.team_id,
           ts.matches_played, ts.avg_goals_scored, ts.avg_goals_conceded,
           ta.buildUpPlaySpeed, ta.buildUpPlayPassing,
           ta.buildUpPlayDribbling, ta.chanceCreationPassing,
           ta.chanceCreationCrossing, ta.chanceCreationShooting,
           ta.defencePressure, ta.defenceAggression, ta.defenceTeamWidth,
           ROW_NUMBER() OVER (
               PARTITION BY ts.league_id, ts.season_id, ts.team_id
               ORDER BY ta.attribute_date DESC, ta.team_attributes_id DESC
           ) AS snapshot_rank
    FROM TeamSeason ts
    LEFT JOIN dbo.Team_Attributes ta
      ON ta.team_id = ts.team_id
     AND ta.attribute_date <= ts.last_match_date
),
SelectedSnapshot AS (
    SELECT * FROM SnapshotCandidates WHERE snapshot_rank = 1
)
SELECT l.league_name, s.season_name, s.end_year,
       COUNT(*) AS teams,
       COUNT(ss.buildUpPlaySpeed) AS teams_with_speed_snapshot,
       ROUND(AVG(CAST(ss.buildUpPlaySpeed AS FLOAT)),2) AS avg_build_up_speed,
       ROUND(AVG(CAST(ss.buildUpPlayPassing AS FLOAT)),2) AS avg_build_up_passing,
       ROUND(AVG(CAST(ss.buildUpPlayDribbling AS FLOAT)),2) AS avg_dribbling,
       ROUND(AVG(CAST(ss.chanceCreationPassing AS FLOAT)),2) AS avg_chance_passing,
       ROUND(AVG(CAST(ss.chanceCreationCrossing AS FLOAT)),2) AS avg_crossing,
       ROUND(AVG(CAST(ss.chanceCreationShooting AS FLOAT)),2) AS avg_shooting,
       ROUND(AVG(CAST(ss.defencePressure AS FLOAT)),2) AS avg_defensive_pressure,
       ROUND(AVG(CAST(ss.defenceAggression AS FLOAT)),2) AS avg_defensive_aggression,
       ROUND(AVG(CAST(ss.defenceTeamWidth AS FLOAT)),2) AS avg_defensive_width,
       ROUND(AVG(ss.avg_goals_scored),2) AS avg_goals_scored,
       ROUND(AVG(ss.avg_goals_conceded),2) AS avg_goals_conceded
FROM SelectedSnapshot ss
INNER JOIN dbo.League l ON ss.league_id = l.league_id
INNER JOIN dbo.Season s ON ss.season_id = s.season_id
GROUP BY l.league_name, s.season_name, s.end_year
ORDER BY s.end_year, l.league_name;
GO

-- ===============================================================================
-- DATABASE OBJECT 1/2 | SQL VIEW 
-- CREATE OR ALTER permits re-running the file on a database already containing it.
-- ===============================================================================
CREATE OR ALTER VIEW dbo.vw_TeamPerformance AS
SELECT
    t.team_id,
    t.team_long_name,
    COUNT(m.match_id) AS MatchesPlayed,

    SUM(CASE
        WHEN (t.team_id = m.home_team_id
            AND m.home_team_goal > m.away_team_goal)
          OR (t.team_id = m.away_team_id
            AND m.away_team_goal > m.home_team_goal)
        THEN 1 ELSE 0
    END) AS Wins,

    SUM(CASE
        WHEN (t.team_id = m.home_team_id
            AND m.home_team_goal < m.away_team_goal)
          OR (t.team_id = m.away_team_id
            AND m.away_team_goal < m.home_team_goal)
        THEN 1 ELSE 0
    END) AS Losses,

    SUM(CASE
        WHEN m.home_team_goal = m.away_team_goal
        THEN 1 ELSE 0
    END) AS Draws,

    CAST(
        100.0 * SUM(CASE
            WHEN (t.team_id = m.home_team_id
                AND m.home_team_goal > m.away_team_goal)
              OR (t.team_id = m.away_team_id
                AND m.away_team_goal > m.home_team_goal)
            THEN 1 ELSE 0
        END) / NULLIF(COUNT(m.match_id), 0)
        AS DECIMAL(5,2)
    ) AS WinPercentage

FROM dbo.Team t
LEFT JOIN dbo.[Match] m
    ON t.team_id = m.home_team_id
    OR t.team_id = m.away_team_id

GROUP BY
    t.team_id,
    t.team_long_name;
GO

-- ===============================================================================
-- DATABASE OBJECT 2/2 | STORED PROCEDURE 
-- ===============================================================================
-- Stored Procedure: dbo.usp_GetLeagueSeasonStats
-- Purpose: Returns seasonal offensive and home-win metrics for a specific league, or all leagues if no parameter is provided.

CREATE OR ALTER PROCEDURE dbo.usp_GetLeagueSeasonStats
    @LeagueName NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;

IF @LeagueName IS NULL OR LTRIM(RTRIM(@LeagueName)) = ''
BEGIN SELECT 
    c.country_name,
    l.league_name,
    s.season_name,
    COUNT(*) AS total_matches,
    SUM(m.home_team_goal + m.away_team_goal) AS total_goals,
    CAST(AVG(CAST(m.home_team_goal + m.away_team_goal AS DECIMAL(5,2))) AS DECIMAL(5,2)) AS avg_goals_per_match,
    CAST(SUM(CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS home_win_pct
FROM dbo.[Match] m
INNER JOIN dbo.League l 
    ON m.league_id = l.league_id
INNER JOIN dbo.Country c 
    ON l.country_id = c.country_id
INNER JOIN dbo.Season s 
    ON m.season_id = s.season_id
GROUP BY 
    c.country_name,
    l.league_name,
    s.season_name
ORDER BY 
    l.league_name ASC,
    s.season_name ASC;
    END

    ELSE 
    BEGIN
    IF EXISTS (SELECT 1 FROM dbo.League WHERE league_name = @LeagueName)
    BEGIN
    SELECT 
    c.country_name,
    l.league_name,
    s.season_name,
    COUNT(*) AS total_matches,
    SUM(m.home_team_goal + m.away_team_goal) AS total_goals,
    CAST(AVG(CAST(m.home_team_goal + m.away_team_goal AS DECIMAL(5,2))) AS DECIMAL(5,2)) AS avg_goals_per_match,
    CAST(SUM(CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS home_win_pct
FROM dbo.[Match] m
INNER JOIN dbo.League l 
    ON m.league_id = l.league_id
INNER JOIN dbo.Country c 
    ON l.country_id = c.country_id
INNER JOIN dbo.Season s 
    ON m.season_id = s.season_id
WHERE l.league_name = @LeagueName
GROUP BY 
    c.country_name,
    l.league_name,
    s.season_name
ORDER BY 
    l.league_name ASC,
    s.season_name ASC;

    END
    ELSE
    BEGIN
    SELECT 'League not found. Valid options: England Premier League, Spain LIGA BBVA, Germany 1. Bundesliga.' AS StatusMessage;
    END
    END
    END;
GO