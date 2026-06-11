# DNS resources are only created when var.domain_name is set.
# Vultr DNS will be authoritative for the domain — point your registrar
# nameservers to Vultr's NS records after deployment.

resource "vultr_dns_domain" "main" {
  count  = var.domain_name != "" ? 1 : 0
  domain = var.domain_name
  ip     = vultr_instance.main.main_ip
}

resource "vultr_dns_record" "www" {
  count  = var.domain_name != "" ? 1 : 0
  domain = vultr_dns_domain.main[0].domain
  name   = "www"
  type   = "A"
  data   = vultr_instance.main.main_ip
  ttl    = 300
}
