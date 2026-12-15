# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+
# |*|*|*|*| |J|A|L|G|R|A|V|E|S| |*|*|*|*|
# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+

data "aws_iam_policy_document" "eks_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com", "ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks" {
  count              = var.enabled ? 1 : 0
  name               = "${title(local.env)}${title(local.region_code)}EKSCluster"
  assume_role_policy = data.aws_iam_policy_document.eks_assume_role.json
}

resource "aws_iam_instance_profile" "eks_worker" {
  count = var.enabled ? 1 : 0
  name  = "${title(local.env)}${title(local.region_code)}EKSWorker"
  role  = aws_iam_role.eks[0].name
}

data "aws_iam_policy_document" "eks_worker_nlb" {
  statement {
    actions = [
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeRegions",
      "ec2:DescribeVpcs",
      "elasticloadbalancing:AddTags",
      "elasticloadbalancing:CreateListener",
      "elasticloadbalancing:CreateRule",
      "elasticloadbalancing:CreateTargetGroup",
      "elasticloadbalancing:DeleteListener",
      "elasticloadbalancing:DeleteTargetGroup",
      "elasticloadbalancing:DescribeListenerCertificates",
      "elasticloadbalancing:DescribeListeners",
      "elasticloadbalancing:DescribeLoadBalancerPolicies",
      "elasticloadbalancing:DescribeRules",
      "elasticloadbalancing:DescribeTags",
      "elasticloadbalancing:DescribeTargetGroups",
      "elasticloadbalancing:DescribeTargetHealth",
      "elasticloadbalancing:ModifyListener",
      "elasticloadbalancing:ModifyRule",
      "elasticloadbalancing:ModifyTargetGroup",
      "elasticloadbalancing:RegisterTargets",
      "elasticloadbalancing:AddListenerCertificates",
      "elasticloadbalancing:RemoveListenerCertificates",
      "elasticloadbalancing:SetLoadBalancerPoliciesOfListener",
      "shield:GetSubscriptionState",
      "waf-regional:GetWebACLForResource",
      "wafv2:GetWebACLForResource"
    ]
    resources = ["*"]
    effect    = "Allow"
  }
}

resource "aws_iam_policy" "eks_worker_nlb" {
  count       = var.enabled ? 1 : 0
  name        = "${title(local.env)}${title(local.region_code)}EKSWorkerNLBPolicy"
  path        = "/"
  description = "EKS worker node NLB access. Created via Terraform"
  policy      = data.aws_iam_policy_document.eks_worker_nlb.json
}

data "aws_iam_policy_document" "eks_worker_route53" {
  statement {
    actions = [
      "route53:ListHostedZones",
      "route53:ListResourceRecordSets"
    ]
    resources = ["*"]
    effect    = "Allow"
  }
  statement {
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = ["arn:aws:route53:::hostedzone/*"]
    effect    = "Allow"
  }
}

resource "aws_iam_policy" "eks_worker_route53" {
  count       = var.enabled ? 1 : 0
  name        = "${title(local.env)}${title(local.region_code)}EKSWorkerRoute53Policy"
  path        = "/"
  description = "EKS worker node Route53 access used by external-dns. Created via Terraform TFC workspace ${terraform.workspace}"
  policy      = data.aws_iam_policy_document.eks_worker_route53.json
}

data "aws_iam_policy_document" "eks_worker_s3" {
  statement {
    actions = [
      "s3:PutObject",
      "s3:GetObject",
      "s3:DeleteObject",
      "s3:AbortMultipartUpload",
      "s3:ListMultipartUploadParts",
      "s3:ListBucketMultipartUploads",
      "s3:ListAllMyBuckets",
      "s3:ListBucket",
      "s3:GetBucketLocation"
    ]

    resources = ["*"]
  }
}

resource "aws_iam_policy" "eks_worker_s3" {
  count       = var.enabled ? 1 : 0
  name        = "${title(local.env)}${title(local.region_code)}EKSWorkerS3Policy"
  path        = "/"
  description = "EKS worker node S3 access. Created via Terraform"
  policy      = data.aws_iam_policy_document.eks_worker_s3.json
}

data "aws_iam_policy_document" "eks_worker_ecr" {
  statement {
    actions = [
      "ecr:GetAuthorizationToken",
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:GetRepositoryPolicy",
      "ecr:DescribeRepositories",
      "ecr:ListImages",
      "ecr:DescribeImages",
      "ecr:BatchGetImage",
      "ecr:GetLifecyclePolicy",
      "ecr:GetLifecyclePolicyPreview",
      "ecr:ListTagsForResource",
      "ecr:DescribeImageScanFindings"
    ]

    resources = ["*"]
  }
}

resource "aws_iam_policy" "eks_worker_ecr" {
  count       = var.enabled ? 1 : 0
  name        = "${title(local.env)}${title(local.region_code)}EKSWorkerECRPolicy"
  path        = "/"
  description = "EKS worker node ECR access. Created via Terraform"
  policy      = data.aws_iam_policy_document.eks_worker_ecr.json
}

resource "aws_iam_role_policy_attachment" "eks_worker_route53" {
  count      = var.enabled ? 1 : 0
  policy_arn = aws_iam_policy.eks_worker_route53[0].arn
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "eks_worker_s3" {
  count      = var.enabled ? 1 : 0
  policy_arn = aws_iam_policy.eks_worker_s3[0].arn
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "eks_worker_ecr" {
  count      = var.enabled ? 1 : 0
  policy_arn = aws_iam_policy.eks_worker_ecr[0].arn
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "eks_worker_nlb" {
  count      = var.enabled ? 1 : 0
  policy_arn = aws_iam_policy.eks_worker_nlb[0].arn
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "amazon_eks_cluster_policy" {
  count      = var.enabled ? 1 : 0
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "amazon_eks_vpc_resource_controller" {
  count      = var.enabled ? 1 : 0
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "amazon_eks_worker_node_policy" {
  count      = var.enabled ? 1 : 0
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "amazon_eks_cni_policy" {
  count      = var.enabled ? 1 : 0
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.eks[0].name
}

resource "aws_iam_role_policy_attachment" "amazon_ec2_container_registry_readonly" {
  count      = var.enabled ? 1 : 0
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.eks[0].name
}
