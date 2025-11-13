// index.js
const { S3Client, GetObjectCommand } = require("@aws-sdk/client-s3");
const { SESClient, SendEmailCommand } = require("@aws-sdk/client-ses");
const streamToString = async (stream) =>
  new Promise((resolve, reject) => {
    const chunks = [];
    stream.on("data", (c) => chunks.push(c));
    stream.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
    stream.on("error", reject);
  });

const REGION = process.env.AWS_REGION || process.env.REGION || "us-east-1";
const s3 = new S3Client({ region: REGION });
const ses = new SESClient({ region: REGION });

const TEMPLATE_BUCKET = process.env.TEMPLATE_BUCKET;
const TEMPLATE_KEY = process.env.TEMPLATE_KEY; 
const CONTACTS_KEY = process.env.CONTACTS_KEY;  
const SENDER_EMAIL = process.env.SENDER_EMAIL;   

if (!TEMPLATE_BUCKET || !TEMPLATE_KEY || !CONTACTS_KEY || !SENDER_EMAIL) {
  console.warn("One or more required env vars are missing.");
}

function parseCSV(csvText) {
  // Very small CSV parser: assumes simple CSV with header line and no quotes/commas in values.
  const lines = csvText.split(/\r?\n/).filter(Boolean);
  if (lines.length === 0) return [];
  const headers = lines[0].split(",").map(h => h.trim());
  return lines.slice(1).map(line => {
    const cols = line.split(",").map(c => c.trim());
    const obj = {};
    headers.forEach((h, i) => obj[h] = cols[i] ?? "");
    return obj;
  });
}

function personalize(template, data) {
  // Replace placeholders like {{name}} with data.name
  return template.replace(/\{\{\s*([a-zA-Z0-9_]+)\s*\}\}/g, (_, key) => data[key] ?? "");
}

exports.handler = async (event) => {
  console.log("Event:", JSON.stringify(event));
  try {
    // Fetch template
    const tmplResp = await s3.send(new GetObjectCommand({
      Bucket: TEMPLATE_BUCKET,
      Key: TEMPLATE_KEY
    }));
    const templateHtml = await streamToString(tmplResp.Body);
    // Fetch contacts CSV
    const csvResp = await s3.send(new GetObjectCommand({
      Bucket: TEMPLATE_BUCKET, // same bucket - if contacts are in different bucket set env var accordingly
      Key: CONTACTS_KEY
    }));
    const csvText = await streamToString(csvResp.Body);
    const contacts = parseCSV(csvText);
    console.log(`Loaded ${contacts.length} contacts`);

    // Loop through contacts and send email
    // IMPORTANT: in production, consider batching / SES rate limits, retries, error handling, or use bulk API.
    const results = [];
    for (const contact of contacts) {
      if (!contact.email) {
        console.warn("Skipping contact with no email:", contact);
        continue;
      }
      const personalizedHtml = personalize(templateHtml, contact);
      const subject = contact.subject || "Weekly update from Cloud Mailer";
      const params = {
        Destination: { ToAddresses: [contact.email] },
        Message: {
          Body: {
            Html: {
              Charset: "UTF-8",
              Data: personalizedHtml
            }
          },
          Subject: { Charset: "UTF-8", Data: subject }
        },
        Source: SENDER_EMAIL
      };
      try {
        const sendResp = await ses.send(new SendEmailCommand(params));
        console.log("Sent to", contact.email, "MessageId:", sendResp.MessageId);
        results.push({ email: contact.email, status: "SENT", messageId: sendResp.MessageId });
      } catch (err) {
        console.error("Failed to send to", contact.email, err);
        results.push({ email: contact.email, status: "ERROR", error: err.message });
      }
    }

    return {
      statusCode: 200,
      body: JSON.stringify({ message: `Processed ${results.length} contacts`, results })
    };
  } catch (err) {
    console.error("Fatal error", err);
    return { statusCode: 500, body: JSON.stringify({ error: err.message }) };
  }
};
