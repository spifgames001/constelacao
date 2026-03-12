/**
 * Serviço de SMS via Twilio
 * Criador: Paulo R. Gouveia da Silva
 */

const twilio = require('twilio');

const client = twilio(
  process.env.TWILIO_ACCOUNT_SID,
  process.env.TWILIO_AUTH_TOKEN
);

/**
 * Gera código OTP de 6 dígitos
 */
function generateOTP() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

/**
 * Envia SMS com código de verificação
 * @param {string} phone - Número no formato E.164 (+5511999999999)
 * @param {string} code  - Código OTP de 6 dígitos
 */
async function sendOTP(phone, code) {
  try {
    const message = await client.messages.create({
      body: `🌌 Constelação: Seu código de verificação é *${code}*. Válido por 10 minutos. Não compartilhe com ninguém.`,
      from: process.env.TWILIO_PHONE_NUMBER,
      to:   phone
    });

    console.log(`[SMS] Enviado para ${phone} — SID: ${message.sid}`);
    return { success: true, sid: message.sid };

  } catch (err) {
    console.error('[SMS] Erro Twilio:', err.message);

    // Em ambiente de desenvolvimento, loga o código no console
    if (process.env.NODE_ENV !== 'production') {
      console.log(`[SMS-DEV] Código para ${phone}: ${code}`);
      return { success: true, dev: true, code };
    }

    throw new Error('Falha ao enviar SMS: ' + err.message);
  }
}

/**
 * Formata número de telefone brasileiro para E.164
 * Aceita: (11) 99999-9999, 11999999999, +5511999999999
 */
function formatPhone(raw) {
  let digits = raw.replace(/\D/g, '');

  // Se já tem código do país
  if (digits.startsWith('55') && digits.length >= 12) {
    return '+' + digits;
  }
  // Número brasileiro sem código
  if (digits.length === 11 || digits.length === 10) {
    return '+55' + digits;
  }
  // Tenta com + direto
  if (raw.startsWith('+')) {
    return '+' + digits;
  }

  return '+55' + digits;
}

/**
 * Valida formato do telefone
 */
function validatePhone(phone) {
  const e164 = /^\+[1-9]\d{7,14}$/;
  return e164.test(phone);
}

module.exports = { sendOTP, generateOTP, formatPhone, validatePhone };
