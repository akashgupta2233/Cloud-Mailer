terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.5.0"
    }
  }
  required_version = ">= 1.2"
}

provider "aws" {
  region = var.region
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "bucket_name" {
  type    = string
  default = "cloud-mailer-templates-12345" 
}

variable "lambda_zip" {
  type    = string
  default = "function.zip"
}

variable "lambda_handler" {
  default = "index.handler"
}

variable "lambda_runtime" {
  default = "nodejs18.x"
}

variable "sender_email" {
  type = string
  default = "Akashgupta9282@gmail.com" 
}

resource "aws_s3_bucket" "templates" {
  bucket = var.bucket_name
  acl    = "private"
  tags = {
    Application = "cloud-mailer"
    Environment = "dev"
  }
}

# IAM role for lambda
resource "aws_iam_role" "lambda_role" {
  name = "cloud_mailer_lambda_role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "lambda_policy" {
  name = "cloud_mailer_lambda_policy"
  role = aws_iam_role.lambda_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid = "S3Access",
        Effect = "Allow",
        Action = ["s3:GetObject", "s3:ListBucket"],
        Resource = [
          "arn:aws:s3:::${aws_s3_bucket.templates.id}",
          "arn:aws:s3:::${aws_s3_bucket.templates.id}/*"
        ]
      },
      {
        Sid = "SESSend",
        Effect = "Allow",
        Action = ["ses:SendEmail", "ses:SendRawEmail"],
        Resource = "*"
      },
      {
        Sid = "Logs",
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

# Lambda function (expects function.zip present locally)
resource "aws_lambda_function" "mailer" {
  filename         = var.lambda_zip
  function_name    = "cloud-mailer-lambda"
  role             = aws_iam_role.lambda_role.arn
  handler          = var.lambda_handler
  runtime          = var.lambda_runtime
  source_code_hash = filebase64sha256(var.lambda_zip)

  environment {
    variables = {
      TEMPLATE_BUCKET = aws_s3_bucket.templates.bucket
      TEMPLATE_KEY    = "templates/weekly.html"   
      CONTACTS_KEY    = "lists/contacts.csv"    
      SENDER_EMAIL    = var.sender_email
      REGION          = var.region
    }
  }
}

resource "aws_cloudwatch_event_rule" "weekly_schedule" {
  name                = "cloud-mailer-weekly"
  schedule_expression = "rate(7 days)" 
  description         = "Trigger Cloud Mailer weekly"
}

resource "aws_cloudwatch_event_target" "invoke_lambda" {
  rule      = aws_cloudwatch_event_rule.weekly_schedule.name
  target_id = "invoke_mailer"
  arn       = aws_lambda_function.mailer.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.mailer.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.weekly_schedule.arn
}

output "s3_bucket" {
  value = aws_s3_bucket.templates.bucket
}

output "lambda_name" {
  value = aws_lambda_function.mailer.function_name
}
