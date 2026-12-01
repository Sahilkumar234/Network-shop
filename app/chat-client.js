// chat-client.js - robot buyer.
// Usage: node chat-client.js [messages=50] [host=10.10.3.10]
// Sends messages one at a time, waits for each reply, and times the round trip.
// Prints ONE summary line: chat_mean_ms=... (the experiment script parses it).
// Set VERBOSE=1 to also print every round trip.
const { io } = require('socket.io-client');

const N = parseInt(process.argv[2] || '50', 10);
const HOST = process.argv[3] || process.env.HOST || '10.10.3.10';
const VERBOSE = process.env.VERBOSE === '1';

const socket = io(`http://${HOST}:3000`, { transports: ['websocket'], reconnection: false });
const rtts = [];
let timer;

function fail(why) {
  console.error('chat error:', why);
  process.exit(1);
}

function sendNext() {
  if (rtts.length === N) return finish();
  clearTimeout(timer);
  timer = setTimeout(() => fail('no reply within 15 s'), 15000);
  socket.emit('chat', { text: 'message ' + (rtts.length + 1), sent: performance.now() });
}

function finish() {
  clearTimeout(timer);
  const mean = rtts.reduce((a, b) => a + b, 0) / rtts.length;
  console.log(`chat_mean_ms=${mean.toFixed(2)} n=${rtts.length} ` +
              `min_ms=${Math.min(...rtts).toFixed(2)} max_ms=${Math.max(...rtts).toFixed(2)}`);
  socket.close();
}

socket.on('connect', sendNext);
socket.on('connect_error', (e) => fail('connect_error: ' + e.message));
socket.on('reply', (msg) => {
  const rtt = performance.now() - msg.sent;
  rtts.push(rtt);
  if (VERBOSE) console.log(msg.text, '- round trip:', rtt.toFixed(2), 'ms');
  sendNext();
});
