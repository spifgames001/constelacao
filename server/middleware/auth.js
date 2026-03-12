/**
 * Middleware de Autenticação JWT
 */
const jwt  = require('jsonwebtoken');
const User = require('../models/User');

const SECRET = process.env.JWT_SECRET || 'constelacao_secret_2025';

/**
 * Gera token JWT
 */
function signToken(userId) {
  return jwt.sign({ id: userId }, SECRET, { expiresIn: process.env.JWT_EXPIRES || '7d' });
}

/**
 * Middleware: verifica token
 */
async function requireAuth(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    const token  = header.startsWith('Bearer ') ? header.slice(7) : null;

    if (!token) return res.status(401).json({ error: 'Token não fornecido.' });

    const payload = jwt.verify(token, SECRET);
    const user    = await User.findById(payload.id).select('-passwordHash');

    if (!user)            return res.status(401).json({ error: 'Usuário não encontrado.' });
    if (user.isBlocked)   return res.status(403).json({ error: 'Conta bloqueada pelo administrador.' });

    req.user = user;
    next();
  } catch (err) {
    return res.status(401).json({ error: 'Token inválido ou expirado.' });
  }
}

/**
 * Middleware: exige admin
 */
function requireAdmin(req, res, next) {
  if (req.user?.role !== 'admin') {
    return res.status(403).json({ error: 'Acesso restrito ao Administrador.' });
  }
  next();
}

module.exports = { signToken, requireAuth, requireAdmin };
