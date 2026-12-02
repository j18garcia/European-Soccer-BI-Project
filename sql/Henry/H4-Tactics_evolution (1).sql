


--How has tactical performance evolved between the three leagues?

WITH TeamMatches AS (--convert matches into two team's performance using CTE
    SELECT
        m.league_id,
        m.season_id,
        m.match_date,
        m.home_team_id AS team_id,
        CAST(m.home_team_goal AS float) AS goals_for,
        CAST(m.away_team_goal AS float) AS goals_against
    FROM dbo.[Match] m
    WHERE m.league_id IN (1729, 7809, 21518)

    UNION ALL--preserves all records including duplicate records

    SELECT
        m.league_id,
        m.season_id,
        m.match_date,
        m.away_team_id AS team_id,
        CAST(m.away_team_goal AS float) AS goals_for,
        CAST(m.home_team_goal AS float) AS goals_against
    FROM dbo.[Match] m
    WHERE m.league_id IN (1729, 7809, 21518)
),
TeamMatchDates AS (
    -- Identify distinct team and match-date combinations without removing matches.
    SELECT DISTINCT team_id, match_date
    FROM TeamMatches
),
RankedAttributes AS (
    -- Rank eligible tactical records from newest to oldest for each team and date.
    SELECT
        tmd.team_id,
        tmd.match_date,
        ta.buildUpPlaySpeed,
        ta.buildUpPlayPassing,
        ta.buildUpPlayDribbling,
        ta.chanceCreationPassing,
        ta.chanceCreationCrossing,
        ta.chanceCreationShooting,
        ta.defencePressure,
        ta.defenceAggression,
        ta.defenceTeamWidth,
        ROW_NUMBER() OVER (
            PARTITION BY tmd.team_id, tmd.match_date
            ORDER BY ta.attribute_date DESC, ta.team_attributes_id DESC
        ) AS rn
    FROM TeamMatchDates tmd
    LEFT JOIN dbo.Team_Attributes ta
        ON ta.team_id = tmd.team_id
        AND ta.attribute_date <= tmd.match_date
),
TacticalMatches AS (
    -- Keep only the most recent eligible attributes for each match.
    SELECT
        tm.*,
        a.buildUpPlaySpeed,
        a.buildUpPlayPassing,
        a.buildUpPlayDribbling,
        a.chanceCreationPassing,
        a.chanceCreationCrossing,
        a.chanceCreationShooting,
        a.defencePressure,
        a.defenceAggression,
        a.defenceTeamWidth
    FROM TeamMatches tm
    LEFT JOIN RankedAttributes a
        ON a.team_id = tm.team_id
        AND a.match_date = tm.match_date
        AND a.rn = 1
),
TeamSeason AS (
    SELECT
        league_id,
        season_id,
        team_id,
        COUNT(*) AS matches_played,
        AVG(goals_for) AS goals_for,
        AVG(goals_against) AS goals_against,
        AVG(CAST(buildUpPlaySpeed AS float))
            AS build_up_speed,
        AVG(CAST(buildUpPlayPassing AS float))
            AS build_up_passing,
        AVG(CAST(buildUpPlayDribbling AS float))
            AS dribbling,
        AVG(CAST(chanceCreationPassing AS float))
            AS chance_passing,
        AVG(CAST(chanceCreationCrossing AS float))
            AS crossing,
        AVG(CAST(chanceCreationShooting AS float))
            AS shooting,
        AVG(CAST(defencePressure AS float))
            AS defensive_pressure,
        AVG(CAST(defenceAggression AS float))
            AS defensive_aggression,
        AVG(CAST(defenceTeamWidth AS float))
            AS defensive_width
    FROM TacticalMatches
    GROUP BY league_id, season_id, team_id
)
SELECT
    l.league_name,
    s.season_name,
    s.end_year,
    COUNT(*) AS teams,
    ROUND(AVG(ts.build_up_speed), 2)
        AS avg_build_up_speed,
    ROUND(AVG(ts.build_up_passing), 2)
        AS avg_build_up_passing,
    ROUND(AVG(ts.dribbling), 2)
        AS avg_dribbling,
    ROUND(AVG(ts.chance_passing), 2)
        AS avg_chance_passing,
    ROUND(AVG(ts.crossing), 2)
        AS avg_crossing,
    ROUND(AVG(ts.shooting), 2)
        AS avg_shooting,
    ROUND(AVG(ts.defensive_pressure), 2)
        AS avg_defensive_pressure,
    ROUND(AVG(ts.defensive_aggression), 2)
        AS avg_defensive_aggression,
    ROUND(AVG(ts.defensive_width), 2)
        AS avg_defensive_width,
    ROUND(AVG(ts.goals_for), 2)
        AS avg_goals_scored,
    ROUND(AVG(ts.goals_against), 2)
        AS avg_goals_conceded
FROM TeamSeason ts
JOIN dbo.League l
    ON ts.league_id = l.league_id
JOIN dbo.Season s
    ON ts.season_id = s.season_id
GROUP BY
    l.league_name,
    s.season_name,
    s.end_year
ORDER BY
    s.end_year,
    l.league_name;
