# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+
# |*|*|*|*| |J|A|L|G|R|A|V|E|S| |*|*|*|*|
# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+

resource "aws_cloudwatch_log_group" "eks_cluster" {
  # The log group name format is /aws/eks/<cluster-name>/cluster
  # Reference: https://docs.aws.amazon.com/eks/latest/userguide/control-plane-logs.html
  count             = var.enabled ? 1 : 0
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = var.log_retention_in_days
}

resource "aws_eks_cluster" "this" {
  count                     = var.enabled ? 1 : 0
  name                      = var.cluster_name
  role_arn                  = var.iam_role_arn
  enabled_cluster_log_types = var.enabled_cluster_log_types
  version                   = var.k8s_version

  kubernetes_network_config {
    service_ipv4_cidr = var.service_ipv4_cidr
  }

  vpc_config {
    endpoint_private_access = var.endpoint_private_access
    endpoint_public_access  = var.endpoint_public_access
    subnet_ids              = var.subnet_ids
    security_group_ids      = var.security_group_ids
  }

  dynamic "encryption_config" {
    for_each = var.encryption.enabled && var.enabled ? [var.encryption] : []

    content {
      provider {
        key_arn = aws_kms_key.this[0].arn
      }
      resources = encryption_config.value.resources
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.eks_cluster
  ]
}

resource "aws_ec2_tag" "karpenter" {
  count       = var.enabled ? 1 : 0
  resource_id = aws_eks_cluster.this[0].vpc_config[0].cluster_security_group_id
  key         = "karpenter.sh/discovery/${var.cluster_name}"
  value       = var.cluster_name
}

data "tls_certificate" "this" {
  count = var.enabled ? 1 : 0
  url   = aws_eks_cluster.this[0].identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "this" {
  count           = var.enabled ? 1 : 0
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.this[0].certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.this[0].identity[0].oidc[0].issuer
}

resource "aws_eks_identity_provider_config" "okta" {
  count        = var.okta.enabled && var.enabled ? 1 : 0
  cluster_name = aws_eks_cluster.this[0].name

  oidc {
    client_id                     = var.okta.client_id
    identity_provider_config_name = "${var.cluster_name}-oidc"
    issuer_url                    = var.okta.issuer_url
    groups_claim                  = "groups"
    username_claim                = "email"
  }
}

resource "aws_eks_addon" "aws_ebs_csi_driver" {
  count                       = var.addons.aws_ebs_csi_driver.enabled && var.enabled ? 1 : 0
  cluster_name                = aws_eks_cluster.this[0].id
  addon_name                  = "aws-ebs-csi-driver"
  addon_version               = var.addons.aws_ebs_csi_driver.version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "coredns" {
  count                       = var.addons.coredns.enabled && var.enabled ? 1 : 0
  cluster_name                = aws_eks_cluster.this[0].id
  addon_name                  = "coredns"
  addon_version               = var.addons.coredns.version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "vpc_cni" {
  count                       = var.addons.vpc_cni.enabled && var.enabled ? 1 : 0
  cluster_name                = aws_eks_cluster.this[0].id
  addon_name                  = "vpc-cni"
  addon_version               = var.addons.vpc_cni.version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
}

data "aws_ssm_parameter" "eks_ami_release_version" {
  count = var.enabled ? 1 : 0
  name  = "/aws/service/eks/optimized-ami/${aws_eks_cluster.this[0].version}/amazon-linux-2/recommended/release_version"
}

resource "aws_launch_template" "this" {
  for_each = {
    for group in var.node_groups : group.name => group
    if var.enabled
  }

  default_version = 1
  ebs_optimized   = each.value.ebs_optimized

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      delete_on_termination = true
      encrypted             = each.value.disk.encrypted
      iops                  = each.value.disk.iops
      throughput            = each.value.disk.throughput
      volume_size           = each.value.disk.size
      volume_type           = each.value.disk.type
    }
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.cluster_name}-${each.value.name}"
    }
  }
}

resource "aws_eks_node_group" "this" {
  for_each = {
    for group in var.node_groups : group.name => group
    if var.enabled
  }
  capacity_type          = each.value.capacity_type
  cluster_name           = aws_eks_cluster.this[0].name
  force_update_version   = each.value.force_update_version
  instance_types         = each.value.instance_types
  node_group_name_prefix = "${each.value.name}-"
  node_role_arn          = var.iam_role_arn
  release_version        = nonsensitive(data.aws_ssm_parameter.eks_ami_release_version[0].value)
  subnet_ids             = var.subnet_ids
  labels = {
    role = each.value.name
  }
  tags = {
    Name = "${var.cluster_name}-${each.value.name}"
  }

  launch_template {
    name    = aws_launch_template.this[each.value.name].name
    version = aws_launch_template.this[each.value.name].latest_version
  }
  scaling_config {
    desired_size = each.value.desired_size
    max_size     = each.value.max_size
    min_size     = each.value.min_size
  }

  dynamic "taint" {
    for_each = length(each.value.taints) > 0 ? each.value.taints : []

    content {
      effect = taint.value.effect
      key    = taint.value.key
    }
  }
  update_config {
    max_unavailable = 1
  }
  lifecycle {
    create_before_destroy = true
  }
  depends_on = [
    aws_eks_cluster.this
  ]
}
