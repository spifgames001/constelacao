/**
 * CONSTELAÇÃO — Servidor Principal
 * Criador: Paulo R. Gouveia da Silva
 * Tecnologias: Node.js + Express + Socket.IO + Twilio + MongoDB
 */

require('dotenv').config();
const express      = require('express');
const http         = require('http');
const { Server }   = require('socket.io');
const mongoose     = require('mongoose');
const cors         = require('cors');
const helmet       = require('helmet');
const path         = require('path');
const rateLimit    = require('express-rate-limit');

const authRoutes   = require('./routes/auth');
const msgRoutes    = require('./routes/messages');
const postRoutes   = require('./routes/posts');
const userRoutes   = require('./routes/users');
const callRoutes   = require('./routes/calls');
const adminRoutes  = require('./routes/admin');
const { socketHandler } = require('./socket');

const app    = express();
const server = http.createServer(app);
const io     = new Server(server, {
  cors: { origin: '*', methods: ['GET','POST'] }
});

// ── Segurança ──
app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors());
app.use(express.json({ limit: '20mb' }));
app.use(express.urlencoded({ extended: true, limit: '20mb' }));

// ── Rate limiting ──
const limiter = rateLimit({ windowMs: 15*60*1000, max: 100, message: { error: 'Muitas requisições. Tente em 15 minutos.' } });
const smsLimiter = rateLimit({ windowMs: 60*1000, max: 3, message: { error: 'Limite de SMS: 3 por minuto.' } });
app.use('/api/', limiter);
app.use('/api/auth/send-otp', smsLimiter);

// ── Arquivos estáticos ──
app.use(express.static(path.join(__dirname, '../public')));
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

// ── Rotas da API ──
app.use('/api/auth',   authRoutes);
app.use('/api/msg',    msgRoutes);
app.use('/api/posts',  postRoutes);
app.use('/api/users',  userRoutes);
app.use('/api/calls',  callRoutes);
app.use('/api/admin',  adminRoutes);

// ── Rota principal ──
app.get('*', (req, res) => {
  res.sendFile(path.join(__dirname, '../public/index.html'));
});

// ── Socket.IO ──
socketHandler(io);

// ── MongoDB ──
const MONGO_URI = process.env.MONGODB_URI || 'mongodb://localhost:27017/constelacao';
mongoose.connect(MONGO_URI)
  .then(() => console.log('✦ MongoDB conectado'))
  .catch(err => console.log('⚠ MongoDB offline — modo demo ativo\n', err.message));

// ── Iniciar servidor ──
const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`
  ╔═══════════════════════════════════════╗
  ║   🌌  CONSTELAÇÃO — Servidor Ativo   ║
  ║   Criador: Paulo R. Gouveia da Silva  ║
  ║   http://localhost:${PORT}               ║
  ╚═══════════════════════════════════════╝
  `);
});

module.exports = { app, io };
