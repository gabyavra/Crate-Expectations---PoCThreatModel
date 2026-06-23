output "lb_ip" {
  value = google_compute_global_address.lb_ip.address
}

output "sql_connection_name" {
  value = google_sql_database_instance.main.connection_name
}

output "db_user" {
  value = var.db_user
}

output "db_password" {
  value = var.db_password
}

output "app_sa_key" {
  value = google_service_account_key.app_key.private_key
}
