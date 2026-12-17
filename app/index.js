const { randomUUID } = require('node:crypto');
const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, PutCommand } = require('@aws-sdk/lib-dynamodb');

const db = DynamoDBDocumentClient.from(new DynamoDBClient(), {
  marshallOptions: { removeUndefinedValues: true },
});
    
// API Gateway puts the API key in headers
const hideApiKey = (key, value) => (/^(x-api-key|apikey)$/i.test(key) ? '[REDACTED]' : value);

const reply = (statusCode, body) => ({ statusCode, body: JSON.stringify(body) });

exports.handler = async (event) => {
  console.log(JSON.stringify(event, hideApiKey));

  let payload;
  if (event.httpMethod === 'POST') {
    try {
      payload = JSON.parse(event.body).payload;
    } catch {
      // no body or invalid JSON: payload stays undefined
    }
    if (payload === undefined) {
      return reply(400, { status: 'error', message: "Missing 'payload' in JSON body." });
    }
  }

  const { requestId, identity } = event.requestContext;
  await db.send(new PutCommand({
    TableName: process.env.TABLE_NAME,
    Item: {
      id: randomUUID(),
      createdAt: new Date().toISOString(),
      method: event.httpMethod,
      path: event.path,
      sourceIp: identity.sourceIp,
      userAgent: identity.userAgent,
      requestId,
      stage: event.requestContext.stage,
      apiKeyId: identity.apiKeyId,
      payload,
    },
  }));

  return reply(200, { status: 'healthy', message: 'Request processed and saved.' });
};
