terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.5.0"
    }
  }
  required_version = ">= 1.2"
}

provider "aws" {
  region = var.region
}

# S3 Bucket to store templates and contact lists
resource "aws_s3_bucket" "templates" {
  bucket = var.bucket_name
  acl    = "private"

  tags = {
    Application = "tiny-tales-mail"
    Environment = "dev"
  }
}

# IAM Role for Lambda
data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "tiny_tales_lambda_role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

# IAM Policy for Lambda
resource "aws_iam_role_policy" "lambda_policy" {
  name = "tiny_tales_lambda_policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid    = "S3Access",
        Effect = "Allow",
        Action = ["s3:GetObject", "s3:ListBucket"],
        Resource = [
          "arn:aws:s3:::${aws_s3_bucket.templates.id}",
          "arn:aws:s3:::${aws_s3_bucket.templates.id}/*"
        ]
      },
      {
        Sid    = "SESSend",
        Effect = "Allow",
        Action = ["ses:SendEmail", "ses:SendRawEmail"],
        Resource = "*"
      },
      {
        Sid    = "Logs",
        Effect = "Allow",
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# Python Lambda Function
resource "aws_lambda_function" "mailer" {
  filename         = var.lambda_zip
  function_name    = "tiny-tales-mail-lambda"
  role             = aws_iam_role.lambda_role.arn
  handler          = var.lambda_handler
  runtime          = var.lambda_runtime
  source_code_hash = filebase64sha256(var.lambda_zip)

  environment {
    variables = {
      TEMPLATE_BUCKET = aws_s3_bucket.templates.bucket
      TEMPLATE_KEY    = "email_template.html"
      CONTACTS_KEY    = "contacts.csv"
      SENDER_EMAIL    = var.sender_email
      REGION          = var.region
    }
  }
}

# CloudWatch Event Rule for weekly schedule
resource "aws_cloudwatch_event_rule" "weekly_schedule" {
  name                = "tiny-tales-weekly-schedule"
  schedule_expression = "rate(7 days)"
  description         = "Trigger Tiny Tales Lambda weekly"
}

# CloudWatch Event Target
resource "aws_cloudwatch_event_target" "invoke_lambda" {
  rule      = aws_cloudwatch_event_rule.weekly_schedule.name
  target_id = "tiny-tales-lambda-target"
  arn       = aws_lambda_function.mailer.arn
}

# Lambda Permission for EventBridge
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.mailer.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.weekly_schedule.arn
}