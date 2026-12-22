const assert = require('node:assert/strict');
const test = require('node:test');

const reportService = require('../services/reportService');
const reportController = require('./reportController');

function makeResponse() {
  return {
    statusCode: null,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(body) {
      this.body = body;
      return this;
    },
  };
}

test('sales report exposes shared summary and labels Sandbox simulations', async (t) => {
  const originalGetSalesReport = reportService.getSalesReport;
  const simulatedOrder = {
    id: 22,
    buyer_user_id: 7,
    property_id: 51,
    payment_method: 'QRIS',
    payment_amount: 250000000,
    property_price: 250000000,
    status: 'confirmed',
    midtrans_payment_status: 'simulated',
    midtrans_gross_amount: 1000000,
  };
  reportService.getSalesReport = async () => {
    const summary = reportService.aggregateTransactions([simulatedOrder], []);
    return {
      rows: [simulatedOrder],
      historicalRows: [],
      totalRevenue: summary.totalRevenue,
      summary,
    };
  };
  t.after(() => {
    reportService.getSalesReport = originalGetSalesReport;
  });

  const response = makeResponse();
  await reportController.getSalesReport(
    {
      query: {},
      protocol: 'https',
      get: () => 'example.test',
    },
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.summary.totalRevenue, 0);
  assert.equal(response.body.summary.confirmedTransactions, 0);
  assert.equal(response.body.transactions[0].status, 'confirmed');
  assert.equal(response.body.transactions[0].isSandboxSimulated, true);
  assert.equal(response.body.transactions[0].midtransGrossAmount, 1000000);
});

test('sales report exposes received payment-review revenue separately from sold units', async (t) => {
  const originalGetSalesReport = reportService.getSalesReport;
  const reviewedOrder = {
    id: 23,
    buyer_user_id: 9,
    property_id: 52,
    payment_method: 'QRIS',
    payment_amount: 180000000,
    property_price: 180000000,
    status: 'payment_review',
    midtrans_payment_status: 'settlement',
    midtrans_environment: 'production',
  };
  reportService.getSalesReport = async () => {
    const summary = reportService.aggregateTransactions([reviewedOrder], []);
    return {
      rows: [reviewedOrder],
      historicalRows: [],
      totalRevenue: summary.totalRevenue,
      summary,
    };
  };
  t.after(() => {
    reportService.getSalesReport = originalGetSalesReport;
  });

  const response = makeResponse();
  await reportController.getSalesReport(
    {
      query: {},
      protocol: 'https',
      get: () => 'example.test',
    },
    response,
    (error) => {
      throw error;
    },
  );

  assert.equal(response.statusCode, 200);
  assert.equal(response.body.summary.soldUnits, 0);
  assert.equal(response.body.summary.paymentReviewTransactions, 1);
  assert.equal(response.body.summary.paymentReviewRevenue, 180000000);
  assert.equal(response.body.summary.totalRevenue, 180000000);
});
