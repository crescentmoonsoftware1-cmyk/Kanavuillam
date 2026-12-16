const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { app, runCostEstimation, runVastuAnalysis } = require('./server');

let server;
let baseUrl;

describe('Kanavu Illam Backend Security, Negative & Boundary Tests', () => {
  before(async () => {
    await new Promise((resolve) => {
      server = app.listen(0, '127.0.0.1', () => {
        const { port } = server.address();
        baseUrl = `http://127.0.0.1:${port}`;
        resolve();
      });
    });
  });

  after(async () => {
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
  });

  // ─── Auth & Access Control ────────────────────────────────────────────────
  it('rejects unauthenticated GET /api/projects (even with ?email=)', async () => {
    const res = await fetch(`${baseUrl}/api/projects?email=victim@example.com`);
    assert.equal(res.status, 401);
  });

  it('rejects removed playstore_reviewer_bypass_token', async () => {
    const res = await fetch(`${baseUrl}/api/projects`, {
      headers: { Authorization: 'Bearer playstore_reviewer_bypass_token' }
    });
    assert.equal(res.status, 401);
  });

  it('rejects unauthenticated POST /api/upload', async () => {
    const res = await fetch(`${baseUrl}/api/upload`, { method: 'POST' });
    assert.equal(res.status, 401);
  });

  it('rejects unauthenticated POST /api/auth/delete-account', async () => {
    const res = await fetch(`${baseUrl}/api/auth/delete-account`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'victim@example.com' })
    });
    assert.equal(res.status, 401);
  });

  it('returns 404 for removed GET /api/auth/google stub', async () => {
    const res = await fetch(`${baseUrl}/api/auth/google`, { redirect: 'manual' });
    assert.equal(res.status, 404);
  });

  it('rejects POST /api/auth/apple/token without idToken', async () => {
    const res = await fetch(`${baseUrl}/api/auth/apple/token`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({})
    });
    assert.equal(res.status, 400);
  });

  it('rejects POST /api/auth/forgot-password with invalid email', async () => {
    const res = await fetch(`${baseUrl}/api/auth/forgot-password`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'not-an-email' })
    });
    assert.equal(res.status, 400);
  });

  // ─── Payment & Promo Security ─────────────────────────────────────────────
  it('rejects unauthenticated POST /api/payment/create-order', async () => {
    const res = await fetch(`${baseUrl}/api/payment/create-order`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ amount: 500 })
    });
    assert.equal(res.status, 401);
  });

  it('rejects unauthenticated POST /api/payment/validate-promo', async () => {
    const res = await fetch(`${baseUrl}/api/payment/validate-promo`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ promo_code: 'TEST' })
    });
    assert.equal(res.status, 401);
  });

  it('rejects unauthenticated POST /api/payment/verify-apple', async () => {
    const res = await fetch(`${baseUrl}/api/payment/verify-apple`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ receipt_data: 'test' })
    });
    assert.equal(res.status, 401);
  });

  it('rejects POST /api/payment/verify-payment with invalid signature', async () => {
    const res = await fetch(`${baseUrl}/api/payment/verify-payment`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        razorpay_order_id: 'order_123',
        razorpay_payment_id: 'pay_123',
        razorpay_signature: 'tampered_signature'
      })
    });
    assert.equal(res.status, 400);
  });

  it('rejects invalid orderId characters on GET /api/payment/status/:orderId', async () => {
    const res = await fetch(`${baseUrl}/api/payment/status/order$bad!`);
    assert.equal(res.status, 400);
  });

  // ─── XSS, SSRF & Path Traversal ───────────────────────────────────────────
  it('sanitizes order_id in /payment-success against reflected XSS', async () => {
    const xssPayload = encodeURIComponent('"><script>alert(1)</script>');
    const res = await fetch(`${baseUrl}/payment-success?order_id=${xssPayload}`);
    assert.equal(res.status, 200);
    const html = await res.text();
    assert.equal(html.includes('<script>alert(1)</script>'), false);
    assert.equal(html.includes('kanavuillam://payment-success?order_id='), true);
  });

  it('blocks SSRF attempts to localhost and metadata IP in /api/proxy-image', async () => {
    const r1 = await fetch(`${baseUrl}/api/proxy-image?url=${encodeURIComponent('http://127.0.0.1:3000/health')}`);
    assert.equal(r1.status, 403);

    const r2 = await fetch(`${baseUrl}/api/proxy-image?url=${encodeURIComponent('http://169.254.169.254/latest/meta-data/')}`);
    assert.equal(r2.status, 403);

    const r3 = await fetch(`${baseUrl}/api/proxy-image?url=${encodeURIComponent('file:///etc/passwd')}`);
    assert.equal(r3.status, 400);
  });

  it('blocks path traversal sequences in URL', async () => {
    const res = await fetch(`${baseUrl}/api/health?file=..%2F..%2Fetc%2Fpasswd`);
    assert.equal(res.status, 400);
  });

  // ─── Feedback & Compliance Pages ──────────────────────────────────────────
  it('rejects out-of-range rating on POST /api/feedback', async () => {
    const res = await fetch(`${baseUrl}/api/feedback`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ rating: 6, comment: 'Too high' })
    });
    assert.equal(res.status, 400);
  });

  it('serves /privacy-policy, /terms, and /delete-account pages', async () => {
    const p1 = await fetch(`${baseUrl}/privacy-policy`);
    const p2 = await fetch(`${baseUrl}/terms`);
    const p3 = await fetch(`${baseUrl}/delete-account`);
    assert.equal(p1.status, 200);
    assert.equal(p2.status, 200);
    assert.equal(p3.status, 200);
  });

  // ─── Vastu & Cost Boundary Tests ──────────────────────────────────────────
  it('computes valid English & Tamil Vastu and Cost outputs for a sample plan', async () => {
    const plan = {
      project: { width: 40, height: 40 },
      rooms: [
        { name: 'Kitchen', x: 25, y: 25, width: 10, height: 10 },
        { name: 'Master Bedroom', x: 5, y: 25, width: 10, height: 10 },
        { name: 'Pooja Room', x: 25, y: 5, width: 10, height: 10 }
      ]
    };
    const vastuEn = await runVastuAnalysis(plan, 'English', 'North');
    assert.equal(typeof vastuEn.score, 'number');
    assert.ok(vastuEn.score >= 20 && vastuEn.score <= 100);

    const vastuTa = await runVastuAnalysis(plan, 'Tamil', 'East');
    assert.equal(vastuTa.orientation, 'East');
    assert.ok(vastuTa.strengths.length >= 3);

    const cost = runCostEstimation(plan);
    assert.equal(cost.currency, 'INR');
    assert.ok(cost.estimates.basic > 0);
    assert.ok(cost.estimates.standard >= cost.estimates.basic);
    assert.ok(cost.estimates.premium >= cost.estimates.standard);
  });

  it('throws SCALE_CALIBRATION_FAILED when Vastu input has zero/missing dimensions', async () => {
    await assert.rejects(
      () => runVastuAnalysis({ project: { width: 0, height: 0 }, rooms: [] }, 'English', 'North'),
      /SCALE_CALIBRATION_FAILED/
    );
  });
});
