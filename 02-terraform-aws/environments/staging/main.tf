terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.70" }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Environment = var.environment
      Owner       = "platform-team"
      ManagedBy   = "terraform"
    }
  }
}

module "vpc" {
  source             = "../../modules/vpc"
  name               = "${var.project}-${var.environment}"
  cidr               = var.vpc_cidr
  az_count           = 3
  single_nat_gateway = var.single_nat_gateway
}

module "eks" {
  source              = "../../modules/eks"
  cluster_name        = "${var.project}-${var.environment}"
  cluster_version     = "1.30"
  vpc_id              = module.vpc.vpc_id
  private_subnet_ids  = module.vpc.private_subnet_ids
  api_allowed_cidrs   = var.api_allowed_cidrs
  node_instance_types = var.node_instance_types
  node_min_size       = var.node_min_size
  node_max_size       = var.node_max_size
  node_desired_size   = var.node_desired_size
}

module "rds" {
  source                     = "../../modules/rds"
  identifier                 = "${var.project}-${var.environment}-pg"
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.database_subnet_ids
  allowed_security_group_ids = [module.eks.node_security_group_id]
  db_name                    = "app"
  instance_class             = var.db_instance_class
  multi_az                   = var.db_multi_az
  deletion_protection        = var.db_deletion_protection
}

output "cluster_endpoint" { value = module.eks.cluster_endpoint }
output "db_endpoint" { value = module.rds.endpoint }
