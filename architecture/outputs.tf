output "s3_bucket" {
  value = aws_s3_bucket.templates.bucket
}

output "lambda_name" {
  value = aws_lambda_function.mailer.function_name
}

output "cloudwatch_rule" {
  value = aws_cloudwatch_event_rule.weekly_schedule.name
}