# Cloud-Mailer

Cloud-Mailer is a serverless email marketing project that sends personalized emails using AWS Lambda, S3, SES, and scheduled triggers.

## Overview

This project is designed to:

- store email templates and contact lists in S3
- merge template placeholders with contact data
- send personalized emails through AWS SES
- run on a schedule using CloudWatch Events / EventBridge
- manage infrastructure with Terraform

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