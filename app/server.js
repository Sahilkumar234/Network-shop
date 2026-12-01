// server.js - shop REST API (SQLite) + Socket.IO chat, all on port 3000
const path = require('path');
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const Database = require('better-sqlite3');

// ---- database (one file, no separate DB server) ----
const db = new Database(path.join(__dirname, 'shop.db'));
db.exec(`
  CREATE TABLE IF NOT EXISTS products (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL, price REAL NOT NULL);
  CREATE TABLE IF NOT EXISTS orders (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id INTEGER NOT NULL, qty INTEGER NOT NULL,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP);
`);
if (db.prepare('SELECT COUNT(*) AS n FROM products').get().n === 0) {
  const ins = db.prepare('INSERT INTO products (id, name, price) VALUES (?, ?, ?)');
  [[1, 'Laptop', 800], [2, 'Phone', 400], [3, 'Headphones', 90],
   [4, 'Keyboard', 45], [5, 'Monitor', 210]].forEach(p => ins.run(...p));
}
const listProducts = db.prepare('SELECT id, name, price FROM products');
const getProduct   = db.prepare('SELECT id FROM products WHERE id = ?');
const addOrder     = db.prepare('INSERT INTO orders (product_id, qty) VALUES (?, ?)');

// ---- REST API (HTTP) ----
const app = express();
app.use(express.json());

app.get('/api/products', (req, res) => res.json(listProducts.all()));

app.post('/api/order', (req, res) => {
  const { product_id, qty = 1 } = req.body || {};
  if (!getProduct.get(product_id)) {
    return res.status(400).json({ status: 'error', message: 'unknown product_id' });
  }
  const info = addOrder.run(product_id, qty);
  res.json({ status: 'ok', order_id: info.lastInsertRowid });
});

// ---- chat (WebSocket via Socket.IO) ----
const httpServer = http.createServer(app);
const io = new Server(httpServer);

io.on('connection', (socket) => {
  console.log('buyer connected', socket.id);
  socket.on('chat', (msg) => {
    // the "seller" answers immediately; the client times the round trip
    socket.emit('reply', { text: 'Seller: got "' + msg.text + '"', sent: msg.sent });
  });
  socket.on('disconnect', () => console.log('buyer disconnected', socket.id));
});

httpServer.listen(3000, () => console.log('server on :3000'));
