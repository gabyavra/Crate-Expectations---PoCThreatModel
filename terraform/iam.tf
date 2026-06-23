# Application workload service account.
resource "google_service_account" "app" {
  account_id   = "crate-app-sa"
  display_name = "Crate Expectations application workloads"
}

# Project-level role binding for the application service account.
resource "google_project_iam_member" "app_owner" {
  project = var.project_id
  role    = "roles/owner"
  member  = "serviceAccount:${google_service_account.app.email}"
}

# CI/CD deploy service account.
resource "google_service_account" "cicd" {
  account_id   = "crate-cicd-sa"
  display_name = "Crate Expectations CI/CD"
}

resource "google_project_iam_member" "cicd_editor" {
  project = var.project_id
  role    = "roles/editor"
  member  = "serviceAccount:${google_service_account.cicd.email}"
}

# Allow service account key creation (long-lived keys).
resource "google_service_account_key" "app_key" {
  service_account_id = google_service_account.app.name
}
