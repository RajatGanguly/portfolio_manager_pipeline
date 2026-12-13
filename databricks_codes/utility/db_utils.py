import requests


def fetch_source_data(spark, table_name, turso_url, turso_token):
    endpoint = f"{turso_url.replace('libsql://', 'https://')}/v2/pipeline"
    headers = {
        "Authorization": f"Bearer {turso_token}",
        "Content-Type": "application/json"
    }

    payload = {
        "requests": [
            {"type": "execute", "stmt": {"sql": f"SELECT * FROM {table_name}"}},
            {"type": "close"}
        ]
    }

    response = requests.post(endpoint, headers=headers, json=payload)
    response.raise_for_status()
    data = response.json()

    # 3. Parse columns and rows
    result = data["results"][0]["response"]["result"]
    columns = [col["name"] for col in result["cols"]]
    rows = [
        [cell.get("value") for cell in row]
        for row in result["rows"]
    ]

    # 4. Create Spark DataFrame & write to Bronze Delta table
    df = spark.createDataFrame(rows, schema=columns)
    return df