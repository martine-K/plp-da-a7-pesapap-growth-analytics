# PesaPap Growth Analytics: SQL, KPIs and an Experiment

## Project summary
PesaPap, a Kenyan digital-payments start-up, wants a clear view of growth and a decision on whether to roll out a simplified onboarding screen. This project validates the data, answers eight business questions in SQL, builds a KPI scorecard with definitions, segments users with RFM, measures cohort retention, and analyses the onboarding A/B test.

**Headline recommendation:** roll out the simplified sign-up screen in stages. It lifted conversion from 10.5% to 13.8% (+3.3 pp, 32% relative lift, p = 0.005, 95% CI 1.0 to 5.7 pp), worth about 25 extra converted users a month. Caveats: slightly uneven groups, "converted" is undefined, and 31% of transactions pre-date the user's signup (excluded). See `reports/growth_memo.md`.

## Tables
| Table | Primary key | Foreign key | Description |
|---|---|---|---|
| `users` | `user_id` | none | One row per registered user: signup date, county, acquisition channel (3,000 rows) |
| `transactions` | `txn_id` | `user_id` -> `users.user_id` | One row per payment: date, product, amount in KES (12,000 rows) |
| `experiment` | `user_id` | `user_id` -> `users.user_id` | One row per user in the onboarding test: group A/B and converted flag (3,000 rows) |

The view `valid_txns` keeps only transactions on or after the user's signup date.

## How to run
```bash
pip install -r requirements.txt jupyter
python generate_data.py           # creates users.csv, transactions.csv, experiment.csv
jupyter nbconvert --to notebook --execute --inplace pesapap_analysis.ipynb
```
The notebook builds `pesapap.db` from the CSVs and runs every query in `sql/queries.sql` through `pd.read_sql`. The CSVs and the database are git-ignored; regenerate them with the first command.

## Repository contents
| Path | Purpose |
|---|---|
| `generate_data.py` | PesaPap generator (seed 77), unchanged |
| `sql/queries.sql` | Validation query plus questions a–h, each preceded by its business question |
| `pesapap_analysis.ipynb` | Database build, queries, KPI scorecard and dictionary, RFM, cohort retention, experiment |
| `reports/growth_memo.md` | One-page memo: Result, Impact, Recommendation, Caveats |
| `requirements.txt`, `.gitignore` | Libraries; excludes `*.db` and generated CSVs |

## Questions answered in SQL
Validation: dates before signup · (a) signups by month and channel · (b) TPV by product · (c) volume by county · (d) activation by channel · (e) top 10 users · (f) never-active users by county · (g) monthly TPV trend with month-on-month growth (CTE, CASE WHEN, LAG) · (h) return speed between transactions (CTE, CASE WHEN, LAG).

## Data-quality note
31.1% of transactions (3,737, from 1,749 users) are dated before the user's signup date. They are excluded from behavioural analysis; the notebook quantifies and justifies this.
