data "vultr_os" "ubuntu" {
  filter {
    name   = "name"
    values = ["Ubuntu 22.04 LTS x64"]
  }
}

resource "vultr_ssh_key" "main" {
  name    = "${var.project_name}-deploy-key"
  ssh_key = var.ssh_public_key
}

resource "vultr_instance" "main" {
  plan              = var.plan
  region            = var.region
  os_id             = data.vultr_os.ubuntu.id
  label             = "${var.project_name}-server"
  hostname          = "${var.project_name}-server"
  enable_ipv6       = false
  ssh_key_ids       = [vultr_ssh_key.main.id]
  firewall_group_id = vultr_firewall_group.main.id

  user_data = templatefile("${path.module}/scripts/cloud-init.yaml", {
    project_name = var.project_name
    domain_name  = var.domain_name
    nginx_host   = var.domain_name != "" ? var.domain_name : "_"
    db_password  = var.db_password
    jwt_key      = var.jwt_key
    cors_origins = var.cors_origins
  })

  tags = [var.project_name, "api", "production"]
}
