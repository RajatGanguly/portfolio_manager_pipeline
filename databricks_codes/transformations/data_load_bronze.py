import dlt

import requests
from pyspark.sql import types as T
import utility.db_utils as utils

# Fetch credentials from Databricks Secrets
turso_url   = dbutils.secrets.get(scope="portfolio_manager", key="turso_url")
turso_token = dbutils.secrets.get(scope="portfolio_manager", key="turso_token")

# Query Turso via the v2 HTTP Pipeline endpoint
tables = [
  "accounts",
  "oltp_equity_trades",
  "oltp_fixed_income_trades",
  "oltp_fx_trades",
  "oltp_commodity_trades",
  "oltp_options_trades",
  "hist_equity_rates",
  "hist_fixed_income_rates",
  "hist_fx_rates",
  "hist_commodity_rates",
  "hist_options_rates"
]

for table in tables:
    @dlt.table(name=table)
    def accounts(t=table):
        return utils.fetch_source_data(spark, t, turso_url, turso_token)
    # (
    #     df.write
    #     .format("delta")
    #     .mode("overwrite")  # Use "append" with a watermark column for incremental loads
    #     .saveAsTable("catalog_name.bronze.your_table")
    # )