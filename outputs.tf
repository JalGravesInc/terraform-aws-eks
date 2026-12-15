# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+
# |*|*|*|*| |J|A|L|G|R|A|V|E|S| |*|*|*|*|
# +-+-+-+-+ +-+-+-+-+-+-+-+-+-+ +-+-+-+-+

output "cluster" {
  value = aws_eks_cluster.this
}

output "node_groups" {
  value = aws_eks_node_group.this
}

output "aws_iam_openid_connect_provider" {
  value = aws_iam_openid_connect_provider.this
}
