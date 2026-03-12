/**
 * Rotas de Autenticação
 * POST /api/auth/send-otp     → Envia SMS com código
 * POST /api/auth/verify-otp   → Verifica código e faz login
 * POST /api/auth/admin-login  → Login do administrador (Paulo)
 * POST /api/auth/refresh      → Renova token
 */

const express = require('express');
const router  = express.Router();
const bcrypt  = require('bcryptjs');
const User    = require('../models/User');
const { OTP } = require('../models/models');
const { sendOTP, generateOTP, formatPhone, validatePhone } = require('../services/sms');
const { signToken, requireAuth } = require('../middleware/auth');

// ── POST /api/auth/send-otp ──────────────────────────────────────
router.post('/send-otp', async (req, res) => {
  try {
    let { phone } = req.body;
    if (!phone) return res.status(400).json({ error: 'Número de telefone obrigatório.' });

    // Formata e valida
    phone = formatPhone(phone);
    if (!validatePhone(phone)) {
      return res.status(400).json({ error: 'Número de telefone inválido. Use o formato +55 (DDD) 9XXXX-XXXX' });
    }

    // Remove OTPs anteriores do mesmo número
    await OTP.deleteMany({ phone });

    // Gera código
    const code = generateOTP();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 minutos

    // Salva no banco
    await OTP.create({ phone, code, expiresAt });

    // Envia SMS via Twilio
    const result = await sendOTP(phone, code);

    const response = { success: true, message: `Código enviado para ${phone}`, phone };

    // Em dev, retorna o código para facilitar testes
    if (result.dev) {
      response.dev_code = result.code;
      response.dev_note = 'APENAS EM DESENVOLVIMENTO — configure Twilio em produção';
    }

    res.json(response);

  } catch (err) {
    console.error('[auth/send-otp]', err);
    res.status(500).json({ error: err.message || 'Erro ao enviar SMS.' });
  }
});

// ── POST /api/auth/verify-otp ────────────────────────────────────
router.post('/verify-otp', async (req, res) => {
  try {
    let { phone, code } = req.body;
    if (!phone || !code) return res.status(400).json({ error: 'Telefone e código obrigatórios.' });

    phone = formatPhone(phone);

    // Busca OTP válido
    const otp = await OTP.findOne({ phone, used: false, expiresAt: { $gt: new Date() } });

    if (!otp) {
      return res.status(400).json({ error: 'Código expirado ou inválido. Solicite um novo.' });
    }

    // Limite de tentativas
    if (otp.attempts >= 5) {
      await OTP.deleteOne({ _id: otp._id });
      return res.status(400).json({ error: 'Muitas tentativas. Solicite um novo código.' });
    }

    // Verifica código
    if (otp.code !== code.trim()) {
      otp.attempts += 1;
      await otp.save();
      const left = 5 - otp.attempts;
      return res.status(400).json({ error: `Código incorreto. ${left} tentativa(s) restante(s).` });
    }

    // Marca como usado
    otp.used = true;
    await otp.save();

    // Cria ou busca usuário
    let user = await User.findOne({ phone });
    const isNew = !user;

    if (!user) {
      user = await User.create({ phone, name: '', role: 'user', isOnline: true });
    } else {
      user.isOnline = true;
      user.lastSeen = new Date();
      await user.save();
    }

    const token = signToken(user._id);

    res.json({
      success: true,
      token,
      user: user.toPublic(),
      isNew,
      message: isNew ? 'Bem-vindo à Constelação! 🌌' : 'Bem-vindo de volta!'
    });

  } catch (err) {
    console.error('[auth/verify-otp]', err);
    res.status(500).json({ error: 'Erro na verificação.' });
  }
});

// ── POST /api/auth/admin-login ───────────────────────────────────
router.post('/admin-login', async (req, res) => {
  try {
    const { phone, password } = req.body;
    if (!phone || !password) return res.status(400).json({ error: 'Credenciais obrigatórias.' });

    const formatted = formatPhone(phone);

    // Busca admin
    let admin = await User.findOne({ phone: formatted, role: 'admin' });

    // Primeiro acesso: cria admin com senha do .env
    if (!admin) {
      const adminPhone = formatPhone(process.env.ADMIN_PHONE || '+5511999999999');
      if (formatted !== adminPhone) {
        return res.status(403).json({ error: 'Credenciais inválidas.' });
      }
      admin = await User.create({
        phone: adminPhone,
        name: process.env.ADMIN_NAME || 'Paulo R. Gouveia da Silva',
        role: 'admin',
        isOnline: true
      });
      await admin.setPassword(process.env.ADMIN_PASSWORD || 'admin123');
      await admin.save();
    }

    const ok = await admin.checkPassword(password);
    if (!ok) return res.status(401).json({ error: 'Senha incorreta.' });

    admin.isOnline = true;
    admin.lastSeen = new Date();
    await admin.save();

    const token = signToken(admin._id);
    res.json({ success: true, token, user: admin.toPublic() });

  } catch (err) {
    console.error('[auth/admin-login]', err);
    res.status(500).json({ error: 'Erro no login.' });
  }
});

// ── GET /api/auth/me ─────────────────────────────────────────────
router.get('/me', requireAuth, (req, res) => {
  res.json({ user: req.user.toPublic() });
});

// ── POST /api/auth/logout ────────────────────────────────────────
router.post('/logout', requireAuth, async (req, res) => {
  req.user.isOnline = false;
  req.user.lastSeen = new Date();
  await req.user.save();
  res.json({ success: true });
});

// ── POST /api/auth/update-profile ───────────────────────────────
router.post('/update-profile', requireAuth, async (req, res) => {
  try {
    const { name, bio } = req.body;
    if (name) req.user.name = name.trim().slice(0, 80);
    if (bio !== undefined) req.user.bio = bio.trim().slice(0, 120);
    await req.user.save();
    res.json({ success: true, user: req.user.toPublic() });
  } catch (err) {
    res.status(500).json({ error: 'Erro ao atualizar perfil.' });
  }
});

module.exports = router;
