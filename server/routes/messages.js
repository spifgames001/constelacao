/**
 * Rotas de Mensagens
 */
const express  = require('express');
const router   = express.Router();
const { Message } = require('../models/models');
const { requireAuth } = require('../middleware/auth');
const mongoose = require('mongoose');

// GET /api/msg/conversation/:userId — Histórico de conversa
router.get('/conversation/:userId', requireAuth, async (req, res) => {
  try {
    const me    = req.user._id;
    const other = mongoose.Types.ObjectId.isValid(req.params.userId)
      ? new mongoose.Types.ObjectId(req.params.userId) : null;
    if (!other) return res.status(400).json({ error: 'ID inválido.' });

    const msgs = await Message.find({
      $or: [{ from: me, to: other }, { from: other, to: me }],
      deletedFor: { $nin: [me] }
    })
    .sort({ createdAt: 1 })
    .limit(100)
    .populate('from', 'name phone photo');

    res.json({ messages: msgs });
  } catch (err) {
    res.status(500).json({ error: 'Erro ao buscar mensagens.' });
  }
});

// POST /api/msg/send — Enviar mensagem (salva no banco; socket notifica em tempo real)
router.post('/send', requireAuth, async (req, res) => {
  try {
    const { to, group, type, content, fileUrl, fileName, fileSize } = req.body;
    const msg = await Message.create({
      from: req.user._id, to, group, type: type || 'text',
      content, fileUrl, fileName, fileSize
    });
    await msg.populate('from', 'name phone photo');
    res.json({ success: true, message: msg });
  } catch (err) {
    res.status(500).json({ error: 'Erro ao enviar mensagem.' });
  }
});

// DELETE /api/msg/:id — Apagar mensagem
router.delete('/:id', requireAuth, async (req, res) => {
  try {
    const msg = await Message.findById(req.params.id);
    if (!msg) return res.status(404).json({ error: 'Mensagem não encontrada.' });
    const isAdmin = req.user.role === 'admin';
    const isOwner = msg.from.toString() === req.user._id.toString();
    if (!isAdmin && !isOwner) return res.status(403).json({ error: 'Sem permissão.' });
    msg.deletedFor.push(req.user._id);
    if (isAdmin) msg.deletedAt = new Date();
    await msg.save();
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Erro ao apagar.' });
  }
});

module.exports = router;
