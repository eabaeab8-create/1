# US Region (Primary)
module "vpc_us" {
  source = "../modules/vpc"

  vpc_cidr            = var.vpc_cidr_us
  region              = var.primary_region
  availability_zones   = var.availability_zones_us
  project_name        = var.project_name
  environment         = var.environment
  enable_nat_gateway  = true
  single_nat_gateway  = false
  enable_vpn_gateway  = true
}

module "security_us" {
  source = "../modules/security"

  project_name = var.project_name
  environment  = var.environment
  log_groups   = module.monitoring_us.log_group_arns
}

module "loadbalancer_us" {
  source = "../modules/loadbalancer"

  vpc_id             = module.vpc_us.vpc_id
  public_subnet_ids  = module.vpc_us.public_subnet_ids
  target_group_arns  = [module.compute_us.target_group_arn]
  project_name       = var.project_name
  environment        = var.environment
  region             = var.primary_region
  certificate_arn    = var.certificate_arn
}

module "compute_us" {
  source = "../modules/compute"

  vpc_id                 = module.vpc_us.vpc_id
  subnet_ids             = module.vpc_us.private_subnet_ids
  instance_type          = var.instance_type
  min_size               = var.min_instance_count
  max_size               = var.max_instance_count
  desired_capacity       = var.desired_capacity_us
  project_name           = var.project_name
  environment            = var.environment
  region                 = var.primary_region
  instance_profile_name  = module.security_us.instance_profile_name
  key_name               = var.key_name
  enable_monitoring      = var.enable_monitoring
  lb_security_group_id   = module.loadbalancer_us.security_group_id
}

module "monitoring_us" {
  source = "../modules/monitoring"

  project_name         = var.project_name
  environment          = var.environment
  asg_names            = [module.compute_us.asg_name]
  lb_arns              = [module.loadbalancer_us.lb_arn]
  alarm_actions        = [module.monitoring_global.sns_topic_arn]
  enable_dashboard     = var.enable_monitoring
}

# Europe Region
module "vpc_europe" {
  source = "../modules/vpc"

  vpc_cidr            = var.vpc_cidr_europe
  region              = var.europe_region
  availability_zones   = var.availability_zones_europe
  project_name        = var.project_name
  environment         = var.environment
  enable_nat_gateway  = true
  single_nat_gateway  = true
  enable_vpn_gateway  = true

  providers = {
    aws = aws.europe
  }
}

module "security_europe" {
  source = "../modules/security"

  project_name = var.project_name
  environment  = var.environment
  log_groups   = module.monitoring_europe.log_group_arns

  providers = {
    aws = aws.europe
  }
}

module "loadbalancer_europe" {
  source = "../modules/loadbalancer"

  vpc_id             = module.vpc_europe.vpc_id
  public_subnet_ids  = module.vpc_europe.public_subnet_ids
  target_group_arns  = [module.compute_europe.target_group_arn]
  project_name       = var.project_name
  environment        = var.environment
  region             = var.europe_region
  certificate_arn    = var.certificate_arn

  providers = {
    aws = aws.europe
  }
}

module "compute_europe" {
  source = "../modules/compute"

  vpc_id                 = module.vpc_europe.vpc_id
  subnet_ids             = module.vpc_europe.private_subnet_ids
  instance_type          = var.instance_type
  min_size               = var.min_instance_count
  max_size               = var.max_instance_count
  desired_capacity       = var.desired_capacity_europe
  project_name           = var.project_name
  environment            = var.environment
  region                 = var.europe_region
  instance_profile_name  = module.security_europe.instance_profile_name
  key_name               = var.key_name
  enable_monitoring      = var.enable_monitoring
  lb_security_group_id   = module.loadbalancer_europe.security_group_id

  providers = {
    aws = aws.europe
  }
}

module "monitoring_europe" {
  source = "../modules/monitoring"

  project_name         = var.project_name
  environment          = var.environment
  asg_names            = [module.compute_europe.asg_name]
  lb_arns              = [module.loadbalancer_europe.lb_arn]
  alarm_actions        = [module.monitoring_global.sns_topic_arn]
  enable_dashboard     = var.enable_monitoring

  providers = {
    aws = aws.europe
  }
}

# Global Resources
module "monitoring_global" {
  source = "../modules/monitoring"

  project_name         = var.project_name
  environment          = var.environment
  asg_names            = []
  lb_arns              = []
  enable_dashboard     = false
}

# VPC Peering for cross-region connectivity
resource "aws_vpc_peering_connection" "us_europe" {
  vpc_id      = module.vpc_us.vpc_id
  peer_vpc_id = module.vpc_europe.vpc_id
  peer_region = var.europe_region

  auto_accept = false

  tags = {
    Name = "${var.project_name}-${var.environment}-us-europe-peering"
  }
}

resource "aws_vpc_peering_connection_accepter" "us_europe_accepter" {
  vpc_peering_connection_id = aws_vpc_peering_connection.us_europe.id
  auto_accept               = true

  tags = {
    Name = "${var.project_name}-${var.environment}-us-europe-peering-accepter"
  }

  provider = aws.europe
}

# Route tables for VPC peering
resource "aws_route" "us_to_europe" {
  count                  = length(module.vpc_us.private_route_table_ids)
  route_table_id         = module.vpc_us.private_route_table_ids[count.index]
  destination_cidr_block = var.vpc_cidr_europe
  vpc_peering_connection_id = aws_vpc_peering_connection.us_europe.id
}

resource "aws_route" "europe_to_us" {
  count                  = length(module.vpc_europe.private_route_table_ids)
  route_table_id         = module.vpc_europe.private_route_table_ids[count.index]
  destination_cidr_block = var.vpc_cidr_us
  vpc_peering_connection_id = aws_vpc_peering_connection.us_europe.id

  provider = aws.europe
}

# CDN Configuration
module "cdn" {
  source = "../modules/cdn"

  project_name       = var.project_name
  environment        = var.environment
  origin_domains     = [
    module.loadbalancer_us.lb_dns_name,
    module.loadbalancer_europe.lb_dns_name
  ]
  certificate_arn    = var.certificate_arn
  aliases           = var.aliases
  enable_ipv6       = true
  default_ttl       = 86400
  min_ttl           = 0
  max_ttl           = 31536000

  depends_on = [
    module.loadbalancer_us,
    module.loadbalancer_europe
  ]
}

# Route53 DNS Configuration
resource "aws_route53_zone" "main" {
  count   = var.create_route53_zone ? 1 : 0
  name    = var.domain_name

  tags = {
    Name        = "${var.project_name}-${var.environment}-route53-zone"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_route53_record" "us" {
  zone_id = var.create_route53_zone ? aws_route53_zone.main[0].zone_id : var.route53_zone_id
  name    = "us.${var.domain_name}"
  type    = "A"

  alias {
    name                   = module.loadbalancer_us.lb_dns_name
    zone_id                = module.loadbalancer_us.lb_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "europe" {
  zone_id = var.create_route53_zone ? aws_route53_zone.main[0].zone_id : var.route53_zone_id
  name    = "europe.${var.domain_name}"
  type    = "A"

  alias {
    name                   = module.loadbalancer_europe.lb_dns_name
    zone_id                = module.loadbalancer_europe.lb_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "cdn" {
  count   = var.enable_cdn ? 1 : 0
  zone_id = var.create_route53_zone ? aws_route53_zone.main[0].zone_id : var.route53_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = module.cdn.cdn_domain_name
    zone_id                = "Z2FDTNDATAQYW2"
    evaluate_target_health = true
  }
}

# Latency-based routing records
resource "aws_route53_record" "latency_us" {
  zone_id = var.create_route53_zone ? aws_route53_zone.main[0].zone_id : var.route53_zone_id
  name    = "api.${var.domain_name}"
  type    = "A"

  set_identifier = "us-east-1"
  latency_routing_policy {
    region = var.primary_region
  }

  alias {
    name                   = module.loadbalancer_us.lb_dns_name
    zone_id                = module.loadbalancer_us.lb_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "latency_europe" {
  zone_id = var.create_route53_zone ? aws_route53_zone.main[0].zone_id : var.route53_zone_id
  name    = "api.${var.domain_name}"
  type    = "A"

  set_identifier = "eu-central-1"
  latency_routing_policy {
    region = var.europe_region
  }

  alias {
    name                   = module.loadbalancer_europe.lb_dns_name
    zone_id                = module.loadbalancer_europe.lb_zone_id
    evaluate_target_health = true
  }
}
