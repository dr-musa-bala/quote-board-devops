# --- Default Trust Policy (Local / Floci / EC2) ---

data "aws_iam_policy_document" "service_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# --- EKS IRSA Trust Policies (OIDC Web Identity) ---

data "aws_iam_policy_document" "api_irsa_assume_role" {
  count = var.enable_irsa ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.eks_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.eks_oidc_provider_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.eks_oidc_provider_url}:sub"
      values   = ["system:serviceaccount:${var.k8s_namespace}:quote-board-api"]
    }
  }
}

data "aws_iam_policy_document" "worker_irsa_assume_role" {
  count = var.enable_irsa ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.eks_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.eks_oidc_provider_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.eks_oidc_provider_url}:sub"
      values   = ["system:serviceaccount:${var.k8s_namespace}:quote-board-worker"]
    }
  }
}

# --- API / Producer Role (S3 quotes/* + SNS Publish) ---

resource "aws_iam_role" "api_role" {
  name = "${var.project_name}-api-role"
  assume_role_policy = var.enable_irsa ? (
    data.aws_iam_policy_document.api_irsa_assume_role[0].json
    ) : (
    data.aws_iam_policy_document.service_assume_role.json
  )
}

data "aws_iam_policy_document" "api_least_privilege" {
  statement {
    sid    = "ScopedQuoteObjectAccess"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    resources = [
      "${aws_s3_bucket.uploads.arn}/quotes/*"
    ]
  }

  statement {
    sid       = "ListOnlyScopedQuotesPrefix"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.uploads.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["quotes/*", "quotes/"]
    }
  }

  statement {
    sid       = "PublishQuoteBoardEvents"
    effect    = "Allow"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.events.arn]
  }
}

resource "aws_iam_role_policy" "api_inline" {
  name   = "${var.project_name}-api-policy"
  role   = aws_iam_role.api_role.id
  policy = data.aws_iam_policy_document.api_least_privilege.json
}

# --- Worker / Consumer Role (SQS Receive/Ack on main queue only) ---

resource "aws_iam_role" "worker_role" {
  name = "${var.project_name}-worker-role"
  assume_role_policy = var.enable_irsa ? (
    data.aws_iam_policy_document.worker_irsa_assume_role[0].json
    ) : (
    data.aws_iam_policy_document.service_assume_role.json
  )
}

data "aws_iam_policy_document" "worker_least_privilege" {
  statement {
    sid    = "ConsumeWorkerQueue"
    effect = "Allow"
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ChangeMessageVisibility"
    ]
    resources = [aws_sqs_queue.worker_queue.arn]
  }
}

resource "aws_iam_role_policy" "worker_inline" {
  name   = "${var.project_name}-worker-policy"
  role   = aws_iam_role.worker_role.id
  policy = data.aws_iam_policy_document.worker_least_privilege.json
}
