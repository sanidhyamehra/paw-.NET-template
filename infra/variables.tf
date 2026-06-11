variable "vultr_api_key" {
  description = "Vultr API key (get from https://my.vultr.com/settings/#settingsapi)"
  type        = string
  sensitive   = true
}

variable "project_name" {
  description = "Project name used for resource labels and hostnames"
  type        = string
  default     = "paw-template"
}

variable "region" {
  description = "Vultr region ID (ewr=New Jersey, lax=Los Angeles, fra=Frankfurt, sgp=Singapore, nrt=Tokyo)"
  type        = string
  default     = "ewr"
}

variable "plan" {
  description = "Vultr instance plan (vc2-2c-4gb = 2 vCPU / 4GB RAM / 80GB SSD / $24mo)"
  type        = string
  default     = "vc2-2c-4gb"
}

variable "domain_name" {
  description = "Optional custom domain (e.g. api.example.com). Leave empty to use the server IP."
  type        = string
  default     = ""

  validation {
    condition     = var.domain_name == "" || can(regex("^([a-zA-Z0-9]([a-zA-Z0-9\\-]{0,61}[a-zA-Z0-9])?\\.)+[a-zA-Z]{2,}$", var.domain_name))
    error_message = "domain_name must be a valid domain (e.g. api.example.com) or an empty string."
  }
}

variable "ssh_public_key" {
  description = "Your SSH public key content (run: cat ~/.ssh/id_rsa.pub)"
  type        = string
}

variable "db_password" {
  description = "SQL Server SA password — must meet SQL Server complexity rules (uppercase + lowercase + digit + symbol, min 8 chars)"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8
    error_message = "db_password must be at least 8 characters."
  }
}

variable "jwt_key" {
  description = "JWT signing key — minimum 32 characters. Generate with: openssl rand -base64 48"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.jwt_key) >= 32
    error_message = "jwt_key must be at least 32 characters."
  }
}

variable "cors_origins" {
  description = "Allowed CORS origins (comma-separated, e.g. https://app.example.com,https://admin.example.com)"
  type        = string
  default     = ""
}
