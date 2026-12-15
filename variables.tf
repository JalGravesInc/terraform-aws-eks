# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+
# |*|*|*|*| |J|A|L|G|R|A|V|E|S| |*|*|*|*|
# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+

variable "addons" {
  type = object({
    aws_ebs_csi_driver = object({
      enabled = bool
      version = string
    })
    coredns = object({
      enabled = bool
      version = string
    })
    vpc_cni = object({
      enabled = bool
      version = string
    })
  })
}

variable "cluster_name" {
  type        = string
  description = "The name of the EKS cluster"
}

variable "encryption" {
  type = object({
    enabled   = bool
    resources = list(string)
  })
  description = "The encryption configuration for the cluster"
}

variable "endpoint_private_access" {
  type    = bool
  default = true
}

variable "endpoint_public_access" {
  type    = bool
  default = true
}

variable "enabled" {
  type    = bool
  default = true
}

variable "enabled_cluster_log_types" {
  type    = list(string)
  default = ["api", "audit", "authenticator", "controllerManager"]
}

variable "iam_role_arn" {
  type        = string
  description = "The ARN of the IAM role to associate with the EKS cluster"
}

variable "k8s_version" {
  type        = string
  description = "The Kubernetes version to use for the EKS cluster"
}

variable "log_retention_in_days" {
  type        = number
  description = "The number of days to retain log events"
  default     = 14
}

variable "okta" {
  type = object({
    enabled    = bool
    client_id  = string
    issuer_url = string
  })
  description = "The Okta configuration for the cluster"
}

variable "node_groups" {
  type = list(object({
    capacity_type = string
    desired_size  = number
    disk = object({
      encrypted  = bool
      iops       = number
      size       = number
      throughput = number
      type       = string
    })
    ebs_optimized        = bool
    force_update_version = bool
    instance_types       = list(string)
    max_size             = number
    min_size             = number
    name                 = string
    taints = list(object({
      effect = string
      key    = string
    }))
  }))
  description = "The node groups to associate with the EKS cluster"
}

variable "security_group_ids" {
  type        = list(string)
  description = "The IDs of the security groups to associate with the EKS cluster"
}

variable "service_ipv4_cidr" {
  type        = string
  description = "The CIDR block to assign Kubernetes service IP addresses from"
}

variable "subnet_ids" {
  type        = list(string)
  description = "The IDs of the subnets where the EKS cluster will be deployed"
}

variable "tags" {
  type        = map(string)
  description = "The tags to associate with the EKS cluster"
  default     = {}
}
