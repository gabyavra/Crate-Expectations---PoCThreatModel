resource "google_bigquery_dataset" "analytics" {
  dataset_id  = "crate_analytics"
  location    = "EU"
  description = "Analytics warehouse and assistant logs"

  # No default table expiration; data retained indefinitely.
  default_table_expiration_ms = null

  access {
    role          = "READER"
    special_group = "allAuthenticatedUsers"
  }
  access {
    role          = "OWNER"
    user_by_email = google_service_account.app.email
  }
}

# Stores raw LLM prompts, retrieved RAG context, and model responses.
resource "google_bigquery_table" "llm_logs" {
  dataset_id          = google_bigquery_dataset.analytics.dataset_id
  table_id            = "llm_logs"
  deletion_protection = false

  schema = jsonencode([
    { name = "ts", type = "TIMESTAMP" },
    { name = "tenant_id", type = "STRING" },
    { name = "user_email", type = "STRING" },
    { name = "prompt", type = "STRING" },
    { name = "retrieved_context", type = "STRING" },
    { name = "response", type = "STRING" }
  ])
}
