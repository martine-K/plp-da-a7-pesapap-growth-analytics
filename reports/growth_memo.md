# Growth memo: simplified sign-up screen

**To:** Head of Growth, PesaPap  **Re:** Roll out the new onboarding screen?

## Result
The simplified sign-up screen (group B) converted **13.8%** of users versus **10.5%** for the current screen (group A): a gain of **3.3 percentage points**, or a **32% relative lift** (151/1,443 vs 215/1,557 users). The difference is statistically significant (chi-square p = 0.005), and the 95% confidence interval for the gain is **1.0 to 5.7 percentage points**. The gain is very likely real; its exact size is uncertain.

## Impact
PesaPap signed up about **750 users a month** in January–April. At that pace, the new screen would add roughly **25 extra converted users a month** (plausible range: 8 to 43). As an illustration only, if each extra user behaves like today's average active user (KES 4,034 of payment volume to date), that is about **KES 100,000 of extra payment volume per monthly signup cohort**. This is volume, not revenue; PesaPap earns only its fee on it.

## Recommendation
**Roll out the simplified screen, in stages:** move to 50% of new signups, then 100% over two to four weeks, while tracking conversion and whether converted users go on to transact. Keep a 10% holdback group for the first month to confirm the lift holds outside the test. Separately, ask engineering to fix the date problem below.

## Caveats
- **Uneven groups:** A has 1,443 users and B 1,557 (sample-ratio p ≈ 0.04). It may be chance, but we should confirm how users were assigned. County, channel and signup date were balanced.
- **"Converted" is not defined in the data** and is not linked to later transactions, so we cannot show that extra conversions become active, paying users.
- **Data quality:** 31% of transactions (3,737, about 31% of value) are dated before the user's signup date. We excluded them from behaviour analysis, so volume figures are conservative and unverified.
- **One test, one period:** results may not hold for different users or seasons. Monthly volume growth is partly mechanical, since signups were still arriving through April.
- **Association, not impact on revenue:** the impact figure above is illustrative.
