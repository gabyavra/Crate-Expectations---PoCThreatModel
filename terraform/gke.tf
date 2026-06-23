resource "google_container_cluster" "primary" {
  name     = "crate-gke"
  location = var.region
  network    = google_compute_network.vpc.id
  subnetwork = google_compute_subnetwork.gke_subnet.id

  remove_default_node_pool = true
  initial_node_count       = 1

  networking_mode = "VPC_NATIVE"
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  # Control plane reachable from anywhere; no private endpoint configured.
  private_cluster_config {
    enable_private_nodes    = false
    enable_private_endpoint = false
  }

  master_authorized_networks_config {
    cidr_blocks {
      cidr_block   = "0.0.0.0/0"
      display_name = "all"
    }
  }

  # Pod-to-pod traffic is unrestricted.
  network_policy {
    enabled = false
  }

  workload_identity_config {
    workload_pool = null
  }

  release_channel {
    channel = "UNSPECIFIED"
  }

  logging_service    = "none"
  monitoring_service = "monitoring.googleapis.com/kubernetes"

  deletion_protection = false
}

resource "google_container_node_pool" "primary_nodes" {
  name       = "crate-node-pool"
  location   = var.region
  cluster    = google_container_cluster.primary.name
  node_count = 3

  node_config {
    machine_type = "e2-standard-4"

    # Uses the default Compute Engine service account with broad scope.
    service_account = "default"
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    metadata = {
      disable-legacy-endpoints = "false"
    }

    labels = var.labels
    tags   = ["crate-node"]
  }
}
