resource "aws_sns_topic" "events" {
  name = "${var.project_name}-events"
}

resource "aws_sqs_queue" "worker_dlq" {
  name                      = "${var.project_name}-worker-dlq"
  message_retention_seconds = 1209600 # 14 days for inspection and replay
}

resource "aws_sqs_queue" "worker_queue" {
  name                       = "${var.project_name}-worker-queue"
  visibility_timeout_seconds = 30

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.worker_dlq.arn
    maxReceiveCount     = 3
  })
}

data "aws_iam_policy_document" "worker_queue_policy" {
  statement {
    sid     = "AllowSNSTopicPublish"
    effect  = "Allow"
    actions = ["sqs:SendMessage"]

    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }

    resources = [aws_sqs_queue.worker_queue.arn]

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_sns_topic.events.arn]
    }
  }
}

resource "aws_sqs_queue_policy" "worker_queue" {
  queue_url = aws_sqs_queue.worker_queue.id
  policy    = data.aws_iam_policy_document.worker_queue_policy.json
}

resource "aws_sns_topic_subscription" "events_to_worker_queue" {
  topic_arn            = aws_sns_topic.events.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.worker_queue.arn
  raw_message_delivery = true
}
