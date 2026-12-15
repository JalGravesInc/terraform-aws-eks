# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+
# |*|*|*|*| |J|A|L|G|R|A|V|E|S| |*|*|*|*|
# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+

terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "us-east-2"
  default_tags {
    tags = {
      Environment = "test"
      Provisioner = "terratest"
      RegionCode  = "use2"
    }
  }
}

locals {
  addons = {
    aws_ebs_csi_driver = {
      enabled = true
      version = "v1.16.1-eksbuild.1"
    }
    coredns = {
      enabled = false
      version = "v1.8.7-eksbuild.3"
    }
    vpc_cni = {
      enabled = false
      version = "v1.11.4-eksbuild.1"
    }
  }
  availability_zones = ["us-east-2a", "us-east-2b"]
  cidr_block         = "10.20.0.0/16"
  encryption = {
    enabled   = true
    resources = ["secrets"]
  }
  env = "test"
  okta = {
    enabled    = false
    client_id  = "test"
    issuer_url = "test"
  }
  node_groups = [
    {
      # Node group for running istiod and istio-ingressgateway
      capacity_type = "SPOT"
      desired_size  = 1
      ebs_optimized = true
      disk = {
        encrypted  = true
        iops       = 3000
        size       = 50
        throughput = 125
        type       = "gp3"
      }
      force_update_version = true
      instance_types = [
        "t2.medium", "t2.large",
        "t3.small", "t3.medium", "t3.large",
        "t3a.small", "t3a.medium", "t3a.large"
      ]
      max_size = 3
      min_size = 1
      name     = "istio"
      taints = [
        {
          effect = "NO_SCHEDULE"
          key    = "node-role/istio"
        }
      ]
    },
    {
      # Node group that karpenter pods run on
      capacity_type = "SPOT"
      desired_size  = 1
      disk = {
        encrypted  = true
        iops       = 3000
        size       = 50
        throughput = 125
        type       = "gp3"
      }
      ebs_optimized        = true
      force_update_version = true
      instance_types = [
        "m4.4xlarge", "m4.10xlarge"
      ]
      max_size = 3
      min_size = 0
      name     = "worker"
      taints   = []
    }
  ]
  region      = "us-east-1"
  region_code = "use1"
  public_subnet_tags = {
    "cpco.io/subnet/type"                                     = "public"
    "kubernetes.io/cluster/${local.env}-${local.region_code}" = "owned"
    "kubernetes.io/role/elb"                                  = "1"
    "Name"                                                    = "${local.env}-public-${local.region_code}"
  }
  private_subnet_tags = {
    "cpco.io/subnet/type"                                     = "private"
    "kubernetes.io/cluster/${local.env}-${local.region_code}" = "owned"
    "kubernetes.io/role/internal-elb"                         = "1"
  }
}

module "vpc" {
  source = "git::https://github.com/JalGravesInc/terraform-aws-vpc?ref=1b765baa0eda552c20f1fbaaa31fb068db6d17ec"

  availability_zones              = local.availability_zones
  env                             = local.env
  cidr_block                      = local.cidr_block
  private_subnets_additional_tags = local.private_subnet_tags
  public_subnets_additional_tags  = local.public_subnet_tags
  vpc_name                        = "${local.env}-${local.region_code}"
}


module "eks_cluster" {
  source = "../.."

  addons             = local.addons
  cluster_name       = "test-use2"
  enabled            = var.enabled
  encryption         = local.encryption
  iam_role_arn       = var.enabled ? aws_iam_role.eks[0].arn : ""
  k8s_version        = "1.36"
  okta               = local.okta
  node_groups        = local.node_groups
  security_group_ids = []
  service_ipv4_cidr  = "10.96.0.0/12"
  subnet_ids         = module.vpc.subnets.private_subnet_ids
}
