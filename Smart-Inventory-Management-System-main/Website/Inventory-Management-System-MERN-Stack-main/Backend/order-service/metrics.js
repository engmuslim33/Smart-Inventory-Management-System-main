const client = require('prom-client');

client.collectDefaultMetrics({ prefix: 'ims_' });

const httpRequestDuration = new client.Histogram({
  name: 'ims_http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['service', 'method', 'route', 'status_code'],
  buckets: [0.01, 0.05, 0.1, 0.5, 1, 2, 5],
});

const metricsMiddleware = (service) => (req, res, next) => {
  const end = httpRequestDuration.startTimer();
  res.on('finish', () => end({
    service,
    method: req.method,
    route: req.route?.path || req.path,
    status_code: String(res.statusCode),
  }));
  next();
};

const metricsEndpoint = async (_req, res, next) => {
  try {
    res.set('Content-Type', client.register.contentType);
    res.end(await client.register.metrics());
  } catch (err) {
    next(err);
  }
};

module.exports = { metricsMiddleware, metricsEndpoint };

