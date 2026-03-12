/**
 * Socket.IO — Mensagens e chamadas em tempo real
 * Constelação · Paulo R. Gouveia da Silva
 */

const jwt  = require('jsonwebtoken');
const User = require('./models/User');

const SECRET = process.env.JWT_SECRET || 'constelacao_secret_2025';

// Mapas em memória
const onlineUsers = new Map(); // userId → socketId
const rooms       = new Map(); // roomId → Set<socketId>

function socketHandler(io) {

  // Autenticação via token no handshake
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth?.token || socket.handshake.query?.token;
      if (!token) return next(new Error('Token não fornecido'));
      const payload = jwt.verify(token, SECRET);
      const user    = await User.findById(payload.id).select('-passwordHash');
      if (!user || user.isBlocked) return next(new Error('Não autorizado'));
      socket.user = user;
      next();
    } catch (err) {
      next(new Error('Token inválido'));
    }
  });

  io.on('connection', async (socket) => {
    const user = socket.user;
    console.log(`[Socket] ${user.name || user.phone} conectado — ${socket.id}`);

    // Registra online
    onlineUsers.set(user._id.toString(), socket.id);
    user.isOnline  = true;
    user.socketId  = socket.id;
    user.lastSeen  = new Date();
    await user.save();

    // Notifica outros
    socket.broadcast.emit('user:online', { userId: user._id, name: user.name, phone: user.phone });

    // ── Mensagem privada ──
    socket.on('msg:send', async (data) => {
      try {
        const { to, type, content, fileUrl, fileName, fileSize, tempId } = data;
        const { Message } = require('./models/models');
        const msg = await Message.create({
          from: user._id, to, type: type || 'text',
          content, fileUrl, fileName, fileSize
        });
        await msg.populate('from', 'name phone photo');

        // Confirma para quem enviou
        socket.emit('msg:sent', { tempId, message: msg });

        // Entrega ao destinatário (se online)
        const toSocketId = onlineUsers.get(to);
        if (toSocketId) {
          io.to(toSocketId).emit('msg:receive', { message: msg });
        }
      } catch (err) {
        socket.emit('msg:error', { error: err.message });
      }
    });

    // ── Mensagem de grupo ──
    socket.on('group:msg', async (data) => {
      try {
        const { groupId, type, content, fileUrl, tempId } = data;
        const { Message } = require('./models/models');
        const msg = await Message.create({ from: user._id, group: groupId, type: type || 'text', content, fileUrl });
        await msg.populate('from', 'name phone photo');
        socket.emit('msg:sent', { tempId, message: msg });
        socket.to('group:' + groupId).emit('msg:receive', { message: msg, groupId });
      } catch (err) {
        socket.emit('msg:error', { error: err.message });
      }
    });

    // ── Entrar em grupo ──
    socket.on('group:join', (groupId) => {
      socket.join('group:' + groupId);
    });

    // ── Digitando ──
    socket.on('typing:start', ({ to }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('typing:start', { from: user._id, name: user.name });
    });
    socket.on('typing:stop', ({ to }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('typing:stop', { from: user._id });
    });

    // ── Sinalização WebRTC (chamadas) ──
    socket.on('call:offer', ({ to, offer, type }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('call:incoming', { from: user._id, fromName: user.name || user.phone, offer, type });
      else socket.emit('call:unavailable', { to });
    });
    socket.on('call:answer', ({ to, answer }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('call:answer', { from: user._id, answer });
    });
    socket.on('call:ice', ({ to, candidate }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('call:ice', { from: user._id, candidate });
    });
    socket.on('call:reject', ({ to }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('call:rejected', { from: user._id });
    });
    socket.on('call:end', ({ to }) => {
      const sid = onlineUsers.get(to);
      if (sid) io.to(sid).emit('call:ended', { from: user._id });
    });

    // ── Nova postagem (broadcast) ──
    socket.on('post:new', (post) => {
      socket.broadcast.emit('post:new', post);
    });

    // ── Desconexão ──
    socket.on('disconnect', async () => {
      console.log(`[Socket] ${user.name || user.phone} desconectado`);
      onlineUsers.delete(user._id.toString());
      user.isOnline = false;
      user.lastSeen = new Date();
      user.socketId = '';
      await user.save();
      io.emit('user:offline', { userId: user._id });
    });
  });
}

module.exports = { socketHandler, onlineUsers };
