--How do home/away win rates compare across the three leagues? is the home field advantage more prevalent in certain leaguesmif so investigation might be warranted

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
CAST(Home_wins *100.0/Total_matches AS decimal(5,2)) AS Home_Win_Pct,
CAST(away_wins *100.0/Total_matches as decimal(5,2)) as Away_Win_Pct,
CAST(draws *100.0/ Total_matches AS decimal(5,2)) AS Draw_Pct,
CAST((Home_wins *100.0/Total_matches) -(away_wins *100.0/Total_matches) AS decimal(5,2)) AS home_field_advantage
from 
LeaguePerformance
ORDER BY home_field_advantage DESC;