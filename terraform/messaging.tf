resource "google_pubsub_topic" "events" {
  name   = "crate-events"
  labels = var.labels
}

resource "google_pubsub_topic" "tasks" {
  name = "crate-tasks"
}

# Topic publish permissions.
resource "google_pubsub_topic_iam_member" "events_publisher" {
  topic  = google_pubsub_topic.events.name
  role   = "roles/pubsub.publisher"
  member = "allAuthenticatedUsers"
}

resource "google_pubsub_subscription" "payment" {
  name  = "crate-events-payment"
  topic = google_pubsub_topic.events.name

  ack_deadline_seconds = 20
}

resource "google_pubsub_subscription" "notify" {
  name  = "crate-events-notify"
  topic = google_pubsub_topic.events.name
}
