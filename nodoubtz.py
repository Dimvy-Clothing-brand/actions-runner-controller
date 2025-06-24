from google.cloud import bigquery

# Global configuration
PROJECT_ID = "gtm-kqqwvx2-zgi2z"
SERVICE_ACCOUNT_EMAIL = "nodoubtz.248@gmail.com"  # For documentation/ownership

def run_query(request):
    client = bigquery.Client(project=PROJECT_ID)  # Uses the Cloud Function's service account and explicit project

    query = """
    WITH logs AS (
      SELECT * FROM `gtm-kqqwvx2-zgi2z.global._Default._AllLogs`
      UNION ALL
      SELECT * FROM `gtm-kqqwvx2-zgi2z.global._Required._AllLogs`
    )
    SELECT
      timestamp,
      severity,
      text_payload,
      proto_payload,
      json_payload
    FROM logs
    WHERE
      (NORMALIZE_AND_CASEFOLD(logs.resource.type, NFKC) = "audited_resource"
       AND NORMALIZE_AND_CASEFOLD(SAFE.STRING(logs.resource.labels["method"]), NFKC) = "google.cloud.bigquery.analyticshub.v1.analyticshubservice.setiampolicy"
       AND NORMALIZE_AND_CASEFOLD(SAFE.STRING(logs.resource.labels["service"]), NFKC) = "analyticshub.googleapis.com")
    ORDER BY timestamp DESC, insert_id DESC
    LIMIT 10000
    """

    job = client.query(query)
    results = job.result()
    output = []
    for row in results:
        output.append(dict(row))
    return {"rows": output}

main:
  steps:
    - call_function:
        call: http.get
        args:
          url: "<FUNCTION_URL>"
        result: response
    - return_result:
        return: ${response.body}
