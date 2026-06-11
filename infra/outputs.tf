output "server_ip" {
  description = "Public IPv4 address of the server"
  value       = vultr_instance.main.main_ip
}

output "server_id" {
  description = "Vultr instance ID"
  value       = vultr_instance.main.id
}

output "api_url" {
  description = "API base URL — use HTTPS once setup-ssl.sh has been run"
  value       = var.domain_name != "" ? "https://${var.domain_name}" : "http://${vultr_instance.main.main_ip}"
}

output "health_url" {
  description = "Health check endpoint"
  value       = var.domain_name != "" ? "https://${var.domain_name}/health" : "http://${vultr_instance.main.main_ip}/health"
}

output "domain_name" {
  description = "Configured domain (empty = IP-only deployment)"
  value       = var.domain_name
}

output "ssh_command" {
  description = "SSH into the server"
  value       = "ssh root@${vultr_instance.main.main_ip}"
}

output "deploy_command" {
  description = "Deploy the application"
  value       = "bash deploy.sh"
}
