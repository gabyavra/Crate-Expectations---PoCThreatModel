resource "google_secret_manager_secret" "db_password" {
  secret_id = "crate-db-password"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = var.db_password
}

resource "google_secret_manager_secret" "llm_api_key" {
  secret_id = "crate-llm-api-key"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "llm_api_key" {
  secret      = google_secret_manager_secret.llm_api_key.id
  secret_data = var.external_llm_api_key
}

# Secret access granted broadly.
resource "google_secret_manager_secret_iam_member" "llm_key_access" {
  secret_id = google_secret_manager_secret.llm_api_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "allAuthenticatedUsers"
}
