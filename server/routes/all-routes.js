// ─── POSTS ───────────────────────────────────────────────────────
const express = require('express');
const postsRouter = express.Router();
const { Post } = require('../models/models');
const { requireAuth, requireAdmin } = require('../middleware/auth');

postsRouter.get('/', requireAuth, async (req, res) => {
  try {
    const posts = await Post.find({ deletedAt: null })
      .sort({ createdAt: -1 }).limit(50)
      .populate('author', 'name phone photo role');
    res.json({ posts });
  } catch (err) { res.status(500).json({ error: 'Erro ao buscar posts.' }); }
});

postsRouter.post('/', requireAuth, async (req, res) => {
  try {
    const { type, content, imageUrl } = req.body;
    if (!content?.trim()) return res.status(400).json({ error: 'Conteúdo obrigatório.' });
    const post = await Post.create({ author: req.user._id, type: type || 'text', content, imageUrl });
    await post.populate('author', 'name phone photo role');
    res.json({ success: true, post });
  } catch (err) { res.status(500).json({ error: 'Erro ao publicar.' }); }
});

postsRouter.post('/:id/like', requireAuth, async (req, res) => {
  try {
    const post = await Post.findById(req.params.id);
    if (!post) return res.status(404).json({ error: 'Post não encontrado.' });
    const idx = post.likes.indexOf(req.user._id);
    if (idx === -1) post.likes.push(req.user._id);
    else post.likes.splice(idx, 1);
    await post.save();
    res.json({ liked: idx === -1, total: post.likes.length });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

postsRouter.post('/:id/comment', requireAuth, async (req, res) => {
  try {
    const { text } = req.body;
    if (!text?.trim()) return res.status(400).json({ error: 'Comentário vazio.' });
    const post = await Post.findById(req.params.id);
    if (!post) return res.status(404).json({ error: 'Post não encontrado.' });
    post.comments.push({ author: req.user._id, text });
    await post.save();
    res.json({ success: true, total: post.comments.length });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

postsRouter.delete('/:id', requireAuth, async (req, res) => {
  try {
    const post = await Post.findById(req.params.id);
    if (!post) return res.status(404).json({ error: 'Post não encontrado.' });
    const isOwner = post.author.toString() === req.user._id.toString();
    if (!isOwner && req.user.role !== 'admin') return res.status(403).json({ error: 'Sem permissão.' });
    post.deletedAt = new Date();
    await post.save();
    res.json({ success: true });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

// ─── USERS ───────────────────────────────────────────────────────
const usersRouter = express.Router();
const User = require('../models/User');
const multer = require('multer');
const path = require('path');
const { v4: uuidv4 } = require('uuid');

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, path.join(__dirname, '../../uploads')),
  filename:    (req, file, cb) => cb(null, uuidv4() + path.extname(file.originalname))
});
const upload = multer({
  storage,
  limits: { fileSize: (parseInt(process.env.MAX_FILE_SIZE_MB) || 20) * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const allowed = /jpeg|jpg|png|gif|webp/;
    cb(null, allowed.test(file.mimetype));
  }
});

usersRouter.get('/', requireAuth, async (req, res) => {
  try {
    const users = await User.find({ isBlocked: false }).select('-passwordHash').sort({ isOnline: -1, name: 1 });
    res.json({ users });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

usersRouter.get('/:id', requireAuth, async (req, res) => {
  try {
    const u = await User.findById(req.params.id).select('-passwordHash');
    if (!u) return res.status(404).json({ error: 'Usuário não encontrado.' });
    res.json({ user: u });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

usersRouter.post('/upload-photo', requireAuth, upload.single('photo'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ error: 'Nenhuma imagem.' });
    const url = '/uploads/' + req.file.filename;
    req.user.photo = url;
    await req.user.save();
    res.json({ success: true, url });
  } catch (err) { res.status(500).json({ error: 'Erro ao salvar foto.' }); }
});

// ─── CALLS ───────────────────────────────────────────────────────
const callsRouter = express.Router();

// Registro de chamadas (salvo em memória para demo — em produção usar MongoDB)
const callLog = [];

callsRouter.get('/history', requireAuth, (req, res) => {
  const uid = req.user._id.toString();
  const mine = callLog.filter(c => c.from === uid || c.to === uid).slice(-50);
  res.json({ calls: mine });
});

callsRouter.post('/log', requireAuth, (req, res) => {
  const { to, type, duration } = req.body;
  callLog.push({ from: req.user._id.toString(), to, type, duration, at: new Date() });
  res.json({ success: true });
});

// ─── ADMIN ───────────────────────────────────────────────────────
const adminRouter = express.Router();

adminRouter.use(requireAuth, requireAdmin);

adminRouter.get('/stats', async (req, res) => {
  try {
    const [totalUsers, onlineUsers, totalPosts] = await Promise.all([
      User.countDocuments({}),
      User.countDocuments({ isOnline: true }),
      Post.countDocuments({ deletedAt: null })
    ]);
    const { Message } = require('../models/models');
    const totalMsgs = await Message.countDocuments({});
    res.json({ totalUsers, onlineUsers, totalPosts, totalMsgs });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

adminRouter.get('/users', async (req, res) => {
  try {
    const users = await User.find({}).select('-passwordHash').sort({ createdAt: -1 });
    res.json({ users });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

adminRouter.post('/block/:id', async (req, res) => {
  try {
    const user = await User.findById(req.params.id);
    if (!user) return res.status(404).json({ error: 'Usuário não encontrado.' });
    if (user.role === 'admin') return res.status(403).json({ error: 'Não é possível bloquear o admin.' });
    user.isBlocked = !user.isBlocked;
    await user.save();
    res.json({ success: true, isBlocked: user.isBlocked });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

adminRouter.delete('/post/:id', async (req, res) => {
  try {
    const post = await Post.findByIdAndUpdate(req.params.id, { deletedAt: new Date() });
    if (!post) return res.status(404).json({ error: 'Post não encontrado.' });
    res.json({ success: true });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

adminRouter.post('/broadcast', async (req, res) => {
  try {
    const { content } = req.body;
    if (!content) return res.status(400).json({ error: 'Conteúdo obrigatório.' });
    const post = await Post.create({ author: req.user._id, type: 'announcement', content });
    res.json({ success: true, post });
  } catch (err) { res.status(500).json({ error: 'Erro.' }); }
});

module.exports = { postsRouter, usersRouter, callsRouter, adminRouter };
