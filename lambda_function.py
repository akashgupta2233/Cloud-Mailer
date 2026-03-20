import boto3
import csv
import os

# Initialize AWS clients
s3_client = boto3.client('s3', region_name=os.environ['REGION'])
ses_client = boto3.client('ses', region_name=os.environ['REGION'])

def lambda_handler(event, context):
    bucket_name = os.environ['TEMPLATE_BUCKET']
    template_key = os.environ['TEMPLATE_KEY']
    contacts_key = os.environ['CONTACTS_KEY']
    sender_email = os.environ['SENDER_EMAIL']

    try:
        # Fetch email template from S3
        template_obj = s3_client.get_object(Bucket=bucket_name, Key=template_key)
        email_html = template_obj['Body'].read().decode('utf-8')

        # Fetch contacts CSV from S3
        contacts_obj = s3_client.get_object(Bucket=bucket_name, Key=contacts_key)
        lines = contacts_obj['Body'].read().decode('utf-8').splitlines()
        contacts = csv.DictReader(lines)

        for contact in contacts:
            first_name = contact.get('FirstName', 'Subscriber')
            recipient_email = contact['Email']

            # Merge template with contact info
            personalized_email = email_html.replace('{{FirstName}}', first_name)

            # Send email via SES
            response = ses_client.send_email(
                Source=sender_email,
                Destination={'ToAddresses': [recipient_email]},
                Message={
                    'Subject': {'Data': 'Your Weekly Tiny Tales Mail!', 'Charset': 'UTF-8'},
                    'Body': {'Html': {'Data': personalized_email, 'Charset': 'UTF-8'}}
                }
            )
            print(f"Email sent to {recipient_email}: MessageId {response['MessageId']}")

    except Exception as e:
        print(f"Error occurred: {e}")