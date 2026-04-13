locals {
  alb_controller_sa_namespace = "kube-system"
  alb_controller_sa_name      = "aws-load-balancer-controller"
  alb_controller_oidc_issuer  = replace(module.eks.oidc_provider, "https://", "")
}

data "aws_iam_policy_document" "alb_controller_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = ["arn:aws:iam::${local.account_id}:oidc-provider/${local.alb_controller_oidc_issuer}"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.alb_controller_oidc_issuer}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.alb_controller_oidc_issuer}:sub"
      values   = ["system:serviceaccount:${local.alb_controller_sa_namespace}:${local.alb_controller_sa_name}"]
    }
  }
}

resource "aws_iam_policy" "alb_controller" {
  name   = "AWSLoadBalancerControllerIAMPolicy"
  policy = file("${path.module}/iam/aws-load-balancer-controller-policy.json")
}

resource "aws_iam_role" "alb_controller" {
  name               = "aws-load-balancer-controller-Role"
  assume_role_policy = data.aws_iam_policy_document.alb_controller_assume_role.json
}

resource "aws_iam_role_policy_attachment" "alb_controller" {
  role       = aws_iam_role.alb_controller.name
  policy_arn = aws_iam_policy.alb_controller.arn
}

output "alb_controller_role_arn" {
  value = aws_iam_role.alb_controller.arn
}
