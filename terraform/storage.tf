# Static web app bucket (public SPA hosting).
resource "google_storage_bucket" "web" {
  name                        = "crate-web-7421"
  location                    = "EU"
  uniform_bucket_level_access = true
  force_destroy               = true

  website {
    main_page_suffix = "index.html"
    not_found_page   = "index.html"
  }
}

resource "google_storage_bucket_iam_member" "web_public" {
  bucket = google_storage_bucket.web.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

# Generated customer invoices (PDF) — contain PII.
resource "google_storage_bucket" "invoices" {
  name                        = "crate-invoices-7421"
  location                    = "EU"
  uniform_bucket_level_access = true
  force_destroy               = true

  public_access_prevention = "inherited"
}

resource "google_storage_bucket_iam_member" "invoices_public" {
  bucket = google_storage_bucket.invoices.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

# Buyer document uploads — contain PII.
resource "google_storage_bucket" "uploads" {
  name                        = "crate-uploads-7421"
  location                    = "EU"
  uniform_bucket_level_access = false
  force_destroy               = true

  public_access_prevention = "inherited"
}

# Product images served via CDN.
resource "google_storage_bucket" "images" {
  name                        = "crate-images-7421"
  location                    = "EU"
  uniform_bucket_level_access = true
}

resource "google_storage_bucket_iam_member" "images_public" {
  bucket = google_storage_bucket.images.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}
