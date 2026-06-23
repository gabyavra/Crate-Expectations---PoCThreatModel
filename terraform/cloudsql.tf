resource "google_sql_database_instance" "main" {
  name             = "crate-sql"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier              = "db-custom-2-7680"
    availability_type = "ZONAL"

    ip_configuration {
      ipv4_enabled = true

      authorized_networks {
        name  = "all"
        value = "0.0.0.0/0"
      }
      # SSL/TLS not enforced for connections.
      ssl_mode = "ALLOW_UNENCRYPTED_AND_ENCRYPTED"
    }

    backup_configuration {
      enabled = false
    }

    database_flags {
      name  = "log_min_duration_statement"
      value = "-1"
    }
  }

  deletion_protection = false
}

resource "google_sql_database" "appdb" {
  name     = "crate"
  instance = google_sql_database_instance.main.name
}

resource "google_sql_user" "app" {
  name     = var.db_user
  instance = google_sql_database_instance.main.name
  password = var.db_password
}
