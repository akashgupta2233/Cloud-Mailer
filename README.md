# Cloud-Mailer

Cloud-Mailer is a serverless email marketing project that sends personalized emails using AWS Lambda, S3, SES, and scheduled triggers.

## Overview

This project is designed to:

- store email templates and contact lists in S3
- merge template placeholders with contact data
- send personalized emails through AWS SES
- run on a schedule using CloudWatch Events / EventBridge
- manage infrastructure with Terraform

## Architecture

The infrastructure for Cloud-Mailer is defined inside the `architecture/` folder using Terraform.

<img width="368" height="333" alt="image" src="https://github.com/user-attachments/assets/1bff47d1-cca3-4fb3-9422-ccd0ba2bc456" />


The architecture includes:

- an S3 bucket for templates and contacts
- an IAM role and policy for Lambda
- a Lambda function for reading files from S3 and sending emails through SES
- a scheduled trigger using CloudWatch Events / EventBridge

## Repository Structure

```text
Cloud-Mailer/
├── architecture/
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
├── lambda_function.py
├── template.js
└── README.md
