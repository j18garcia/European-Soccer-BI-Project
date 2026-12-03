# European Soccer BI — Historical Performance Analysis

**CAP2761C — Intermediate Analytics | Miami Dade College**  
**Team:** Jose Luis Garcia · Octavio Pedraza · Henry Regalado  
**Database:** `EuropeanSoccerBI` · Microsoft Azure SQL Database  
**Period:** 2011/12–2015/16 · **Leagues:** England, Germany, Spain

## Project Overview

We used **T-SQL and business analytics** to compare historical European soccer performance across three leagues and five seasons. Our business scenario is a sports marketing team identifying clubs that **may warrant further sponsorship evaluation** based on performance, consistency and improvement. Sporting results are an initial screening tool—not evidence of audience reach, financial returns or sponsorship ROI.

**Objectives:** Compare league and team performance; examine scoring, home advantage, defense and tactical indicators; identify consistent, improving and competitive mid-table clubs; demonstrate reproducible SQL analyses.

## Dataset and Database Preparation

**Source:** [European Soccer Database — Hugo Mathien (Kaggle)](https://www.kaggle.com/datasets/hugomathien/soccer)

| Selected league | League ID | Matches (five seasons) |
|---|---:|---:|
| England Premier League | 1729 | 1,900 |
| Germany 1. Bundesliga | 7809 | 1,530 |
| Spain LIGA BBVA | 21518 | 1,900 |
| **Total** | | **5,330** |

We limited the original dataset to these leagues and seasons, prepared identifiers and relationships, organized the data into **six related tables**, and loaded it into Azure SQL. We reviewed league/season coverage, joins, missing or repeated observations and analytical outputs. The 5,330 figure refers to **matches**, not the total records in every table.

**Database tables:** `Country`, `League`, `Season`, `Match`, `Team`, `Team_Attributes`. The `Match` table links matches to leagues, seasons and home/away teams; `Team_Attributes` holds dated team indicators.

## Tools and Project Files

**Tools:** Azure SQL Database · T-SQL · Visual Studio Code (MSSQL extension) · Excel · GitHub.

| Deliverable | File / folder |
|---|---|
| Database schema and data | [EuropeanSoccerBI.bacpac](Database%20File/EuropeanSoccerBI.bacpac) |
| Consolidated 12 queries, View and Stored Procedure | [Final SQL script](sql/European_Soccer_BI_Final_Queries.sql) |
| Individual SQL files | [SQL folders](sql/) |
| Query outputs (CSV / Excel) | [Results](results/) |
| Screenshots and execution checks | [Evidence](evidence/) |
| Charts and supporting workbooks | [Visualizations](visualizations/) |
| Team presentation | [Final PowerPoint](Presentation/European_Soccer_BI_Presentation.pptx) |

## SQL Business Questions and Findings

### Jose Luis Garcia — Team Performance and Opportunities

| Query | Business question | Key result |
|---|---|---|
| **JL-Q01** | Which teams had the highest overall win rates? | FC Bayern Munich **78.82%**; FC Barcelona **76.84%**; Real Madrid **75.26%**. |
| **JL-Q02** | Which mid-table clubs repeatedly exceeded their league's average points per match (PPM)? | **11 recurring clubs**; Tottenham qualified in **3 seasons** with an average gap of about **+0.42 PPM**. |
| **JL-Q03** | Which competitive clubs showed the most consistent season-level PPM? | **17 qualifying clubs**; Tottenham had the smallest PPM range (**0.21**). |
| **JL-Q04** | Which clubs improved most between 2011/12 and 2015/16? | Atlético Madrid **+0.84 PPM**, Villarreal **+0.61**, Hertha BSC Berlin **+0.56**. |

### Octavio Pedraza — Offensive Performance and Competitiveness

| Query | Business question | Key result |
|---|---|---|
| **O1** | How did goals per match and home-win rates vary across leagues and seasons? | **15 league-season observations**; Germany peaked at **3.16 goals/match** in 2013/14. |
| **O2** | Which clubs with at least 50 home matches averaged over 2.00 home goals per match? | **10 clubs**; Real Madrid **3.53**, Barcelona **3.48**, Bayern Munich **2.94**. |
| **O3** | Who were the top three clubs in each league by 2015/16 points? | **9 clubs**; Spain's top three finished on **91, 90 and 88** points. |
| **O4** | Which clubs scored more goals than the calculated global club average? | **42 clubs**; Real Madrid **556**, Barcelona **551**, Bayern Munich **429** goals. |

### Henry Regalado — Home/Away, Defense and Tactics

| Query | Business question | Analytical output |
|---|---|---|
| **H1** | Which clubs had the strongest home-field advantage? | Top 10 ranked by the gap between home and away win percentages. |
| **H2** | How did home and away results differ across the three leagues? | League-level comparison of wins, draws and percentages across **5,330 matches**. |
| **H3** | Which clubs had the strongest defensive performance? | Ten teams compared using goals conceded per match and clean-sheet percentage; ranking primarily uses fewer goals conceded per match. |
| **H4** | How did selected tactical indicators vary by league and season? | **15 league-season results** based on dated team-attribute snapshots and season-level indicators. |

## SQL Methods and Required Objects

The 12 queries demonstrate `JOIN`, `CASE WHEN`, `GROUP BY`, `HAVING`, subqueries, **CTEs**, aggregates, `UNION ALL`, and window functions such as `RANK()` and `ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)` (covered in Lecture 9).

- **SQL View — Henry:** `dbo.vw_TeamPerformance` summarizes each team's matches, wins, losses, draws and win percentage.
- **Stored Procedure — Octavio:** `dbo.usp_GetLeagueSeasonStats` returns league-season metrics for all leagues or a selected league; demonstrates input validation and `IF / ELSE`.

```sql
-- View example
SELECT TOP (10) *
FROM dbo.vw_TeamPerformance
ORDER BY WinPercentage DESC;

-- Stored procedure examples
EXEC dbo.usp_GetLeagueSeasonStats;
EXEC dbo.usp_GetLeagueSeasonStats @LeagueName = 'England Premier League';
```

## Visualizations

- [Recurrent Mid-Table Clubs](visualizations/jose_luis/JL_V01_Recurrent_Mid_Table_Clubs.png) — Jose Luis.
- [Top 7 Clubs by PPM Improvement](visualizations/jose_luis/JL_V02_Performance_Improvement.png) — Jose Luis.
- [Goals per Match by League and Season](visualizations/octavio/V3_goals_per_match_by_league_season.png) — Octavio.
- [Top 10 Home-Field Advantages](visualizations/Henry/Top10HomeFieldadvantage.png) — Henry.
- [Defensive Performance](visualizations/Henry/Top%2010%20teams%20with%20the%20lowest%20goals%20conceded%20per%20match.png) — additional supporting chart by Henry.


### Visualization 1 — Recurrent Mid-Table Clubs

![Recurrent Mid-Table Clubs Above League Average](visualizations/jose_luis/JL_V01_Recurrent_Mid_Table_Clubs.png)

This chart identifies clubs that repeatedly finished in mid-table positions while performing above their league's average points per match.

### Visualization 2 — Performance Improvement

![Top 7 Clubs by Points Per Match Improvement](visualizations/jose_luis/JL_V02_Performance_Improvement.png)

This chart compares the change in points per match between 2011/12 and 2015/16, highlighting clubs with the greatest improvement.



## How to Reproduce

1. Download the [BACPAC file](Database%20File/EuropeanSoccerBI.bacpac) and import it into a compatible Azure SQL / SQL Server environment.
2. Confirm the six tables, View and Stored Procedure are available.
3. Open the [consolidated SQL file](sql/European_Soccer_BI_Final_Queries.sql) in VS Code with the MSSQL extension, connected to the imported database.
4. Execute the 12 query sections and compare the results with the files in [Results](results/) and [Evidence](evidence/). The script also contains View and Stored Procedure definitions.

**Reproducibility note:** The BACPAC was exported from Azure SQL and published here; an independent clean import has not been documented.

## Business Implications and Limitations

Historical performance may help **shortlist** clubs for further commercial research. Before recommending sponsorship investment, companies would also need current audience metrics, fan demographics, commercial terms, brand fit, media reach and financial data. This dataset covers **2011/12–2015/16**, not current results; tactical snapshots are descriptive, and results do not establish a causal relationship with commercial success.

## Generative AI Use

Generative AI tools supported data-preparation and Azure migration planning, GitHub organization, business-question framing, documentation, presentation drafting, revision and troubleshooting. Team members reviewed and executed the analyses and remain responsible for understanding and explaining the submitted work. 

## Team and Submission

- **Jose Luis Garcia:** JL-Q01–JL-Q04, two visualizations, BACPAC export, SQL integration and documentation.
- **Octavio Pedraza:** O1–O4, Stored Procedure, offensive analysis and visualization, presentation coordination.
- **Henry Regalado:** H1–H4, SQL View, home/away, defense and tactical analysis, visualizations.

**Presentation:** approximately 10 minutes for the team, followed by Q&A. The final team presentation is available in the Presentation/ folder; the repository URL and teammate names are to be submitted in Canvas as instructed.

## References

- [European Soccer Database — Kaggle](https://www.kaggle.com/datasets/hugomathien/soccer)
- [Microsoft Azure SQL Database documentation](https://learn.microsoft.com/azure/azure-sql/database/)
- CAP2761C class materials and final project instructions.

