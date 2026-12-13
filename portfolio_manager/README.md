## Portfolio Manager dbt Project

This project transforms the bronze portfolio and market-data tables into validated silver tables in the `portfolio_manager` catalog.


## Run the Pipeline

From the repository root in PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
Set-Location .\portfolio_manager
dbt debug
dbt build --select path:models/silver
```

`dbt build` creates or replaces the selected silver tables, then runs their data tests. Running `dbt test` alone only tests relations that have already been built; it does not create missing silver tables.

The dbt profile must be named `portfolio_manager` and configured in `%USERPROFILE%\.dbt\profiles.yml`. The workspace dbt Power User setting points to the repository virtual environment so the extension uses the same dbt installation as the terminal.

## Gold Historical VaR

Build the silver dependencies, gold models, and tests with:

```powershell
dbt build --select +path:models/gold
```

The final one-row-per-account table is `portfolio_manager.gold.gold_account_historical_var`. It reports 95% and 99% VaR for one- and ten-trading-session horizons by equity, fixed income, FX, commodities, options, and the total portfolio. VaR is the positive loss at the empirical lower-tail P&L percentile. Ten-session shocks use overlapping historical closing-price moves from a date to ten observations earlier. Portfolio VaR uses combined same-date P&L scenarios; component VaRs are not additive.

P&Ls are translated into account base currency using available historical USD-cross FX rates. Currency-pair histories are synthesized from the USD crosses supplied in bronze. Positions without a matching price history or supported currency conversion are excluded from the VaR calculation and counted in `unpriced_position_count`; `pricing_status = 'INCOMPLETE'` means the reported VaR is partial and may understate risk. `position_history_coverage_pct` is position-count coverage, not notional-weighted coverage.

The source trades do not provide a side for fixed-income or FX positions, so those exposures are assumed long (FX base currency long). FX forwards use spot-pair changes as a proxy because forward curves are not provided. Options use the matching `UNDERLYING_ATM_30D` benchmark premium series and one premium unit per contract because trade premium and contract multiplier are absent. These are explicit approximations, not a fully revalued or regulatory VaR model; review the assumptions before using results for limits or reporting.
