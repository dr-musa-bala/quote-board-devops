output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "uploads_bucket_name" {
  value = aws_s3_bucket.uploads.bucket
}

output "api_role_arn" {
  value = aws_iam_role.api_role.arn
}

output "worker_role_arn" {
  value = aws_iam_role.worker_role.arn
}

output "events_topic_arn" {
  value = aws_sns_topic.events.arn
}

output "worker_queue_url" {
  value = aws_sqs_queue.worker_queue.url
}

output "worker_dlq_url" {
  value = aws_sqs_queue.worker_dlq.url
}
