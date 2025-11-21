// start-nodered-with-profiling.js

// 1. Start Pyroscope / Grafana Code Profiling safely
try {
  const pyroscope = require('@pyroscope/nodejs');

  pyroscope.init({
    appName: 'node-red-webapp',
    serverAddress: process.env.PYROSCOPE_SERVER_ADDRESS || 'http://pyroscope:4040',
    sampleRate: 100, // Hz
    profilingTypes: ['cpu', 'wall'],
    tags: {
      service: 'node-red',
      env: process.env.NODE_ENV || 'dev'
    }
  });

  pyroscope.start();
  console.log('[pyroscope] profiling started');
} catch (err) {
  console.error('[pyroscope] failed to start profiler, continuing without it:', err);
}

// 2. Start Node-RED using its official programmatic API pattern
const http = require('http');
const express = require('express');
const RED = require('node-red');

// Create an Express app
const app = express();

// Node-RED settings
const settings = {
  httpAdminRoot: '/red',     // editor UI
  httpNodeRoot: '/',         // HTTP In/Out nodes
  userDir: __dirname,        // directory for flows, settings, etc.
  flowFile: 'flows.json',    // adjust to your actual flow file name
  functionGlobalContext: {}
};

// Initialise Node-RED with the HTTP server (we'll create it below)
const server = http.createServer(app);
RED.init(server, settings);

// Mount the Node-RED Editor UI and HTTP Nodes onto the Express app
app.use(settings.httpAdminRoot, RED.httpAdmin);
app.use(settings.httpNodeRoot, RED.httpNode);

// Optional: your own routes *before* a final 404
// app.get('/health', (req, res) => res.send('ok'));

// Final catch-all 404 handler (Express-style)
app.use((req, res) => {
  if (!res.headersSent) {
    res.status(404).send('Not found');
  }
});

// Start the HTTP server
const port = process.env.PORT || 1880;
server.listen(port, () => {
  console.log(`[node-red] server listening on http://localhost:${port}`);
});

// Start Node-RED runtime
RED.start()
  .then(() => {
    console.log('[node-red] runtime started');
  })
  .catch(err => {
    console.error('[node-red] failed to start runtime:', err);
  });