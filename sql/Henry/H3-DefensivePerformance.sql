--Which teams showed the strongest defensive performance?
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
