const { test, beforeEach, mock } = require('node:test');
const assert = require('node:assert/strict');
const { DynamoDBDocumentClient } = require('@aws-sdk/lib-dynamodb');
const { handler } = require('./index.js');

process.env.TABLE_NAME = 'test-table';

// No AWS in tests: fake the DynamoDB call and capture the log lines
const save = mock.method(DynamoDBDocumentClient.prototype, 'send', async () => ({}));
const log = mock.method(console, 'log', () => {});

beforeEach(() => {
  save.mock.resetCalls();
  log.mock.resetCalls();
});

const event = (httpMethod, body = null) => ({
  httpMethod,
  path: '/health',
  body,
  headers: { 'x-api-key': 'secret-key' },
  requestContext: {
    requestId: 'request-1',
    stage: 'test',
    identity: { sourceIp: '127.0.0.1', userAgent: 'node-test', apiKey: 'secret-key', apiKeyId: 'key-1' },
  },
});

const healthy = {
  statusCode: 200,
  body: '{"status":"healthy","message":"Request processed and saved."}',
};

test('GET returns 200 and saves the request', async () => {
  assert.deepEqual(await handler(event('GET')), healthy);
  assert.equal(save.mock.callCount(), 1);

  const { TableName, Item } = save.mock.calls[0].arguments[0].input;
  assert.equal(TableName, 'test-table');
  assert.match(Item.id, /^[0-9a-f-]{36}$/);
  assert.equal(Item.method, 'GET');
  assert.equal(Item.stage, 'test');
  assert.equal(Item.apiKeyId, 'key-1');
  assert.equal(Item.payload, undefined);
});

test('POST with payload returns 200 and saves the payload', async () => {
  assert.deepEqual(await handler(event('POST', '{"payload":{"hello":"world"}}')), healthy);
  assert.deepEqual(save.mock.calls[0].arguments[0].input.Item.payload, { hello: 'world' });
});

for (const body of [null, 'not json', '{"hello":"world"}']) {
  test(`POST with body ${body} returns 400 and saves nothing`, async () => {
    assert.deepEqual(await handler(event('POST', body)), {
      statusCode: 400,
      body: `{"status":"error","message":"Missing 'payload' in JSON body."}`,
    });
    assert.equal(save.mock.callCount(), 0);
  });
}

test('the API key is not logged', async () => {
  await handler(event('GET'));
  assert.doesNotMatch(log.mock.calls[0].arguments[0], /secret-key/);
});
