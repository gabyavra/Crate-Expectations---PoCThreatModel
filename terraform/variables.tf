variable "project_id" {
  type    = string
  default = "crate-prod-7421"
}

variable "region" {
  type    = string
  default = "europe-west1"
}

variable "zone" {
  type    = string
  default = "europe-west1-b"
}

# Database credentials for the Cloud SQL instance.
variable "db_user" {
  type    = string
  default = "crate_app"
}

variable "db_password" {
  type    = string
  default = "Wholesale123!"
}

# Shared API key used by services to call the external LLM fallback provider.
variable "external_llm_api_key" {
  type    = string
  default = "sk-crate-llm-9f4ad21c7e8b40a3a1c0fakekey00000"
}

variable "labels" {
  type = map(string)
  default = {
    app = "crate-expectations"
    env = "prod"
  }
}
