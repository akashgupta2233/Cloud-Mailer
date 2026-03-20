variable "region" {
  type    = string
  default = "us-east-1"
}

variable "bucket_name" {
  type    = string
  default = "tiny-tales-mail-bucket-12345"
}

variable "lambda_zip" {
  type    = string
  default = "function.zip"  # The zip file of your Python Lambda
}

variable "lambda_handler" {
  type    = string
  default = "lambda_function.lambda_handler"  # filename.function
}

variable "lambda_runtime" {
  type    = string
  default = "python3.11"
}

variable "sender_email" {
  type    = string
  default = "Akashgupta9282@gmail.com"  # Replace with your verified SES email
}