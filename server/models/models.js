/**
 * Models: OTP, Message, Post, Group
 */
const mongoose = require('mongoose');

// ── OTP (código SMS) ──
const OTPSchema = new mongoose.Schema({
  phone: { type: String, required: true },
  code:  { type: String, required: true },
  expiresAt: { type: Date, required: true, index: { expireAfterSeconds: 0 } },
  attempts: { type: Number, default: 0 },
  used: { type: Boolean, default: false }
}, { timestamps: true });

// ── Mensagem ──
const MessageSchema = new mongoose.Schema({
  from:      { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  to:        { type: mongoose.Schema.Types.ObjectId, ref: 'User' },    // null = grupo
  group:     { type: mongoose.Schema.Types.ObjectId, ref: 'Group' },   // null = privado
  type:      { type: String, enum: ['text','image','audio','file','location'], default: 'text' },
  content:   { type: String, default: '' },
  fileUrl:   { type: String, default: '' },
  fileName:  { type: String, default: '' },
  fileSize:  { type: Number, default: 0 },
  readBy:    [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  deletedFor:[{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  deletedAt: { type: Date }
}, { timestamps: true });

// ── Postagem ──
const PostSchema = new mongoose.Schema({
  author:   { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  type:     { type: String, enum: ['text','image','announcement','event'], default: 'text' },
  content:  { type: String, required: true },
  imageUrl: { type: String, default: '' },
  likes:    [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  comments: [{
    author:  { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    text:    String,
    createdAt: { type: Date, default: Date.now }
  }],
  deletedAt: { type: Date }
}, { timestamps: true });

// ── Grupo ──
const GroupSchema = new mongoose.Schema({
  name:       { type: String, required: true },
  description:{ type: String, default: '' },
  icon:       { type: String, default: '👥' },
  photo:      { type: String, default: '' },
  creator:    { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  members:    [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  admins:     [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  isPublic:   { type: Boolean, default: true },
  deletedAt:  { type: Date }
}, { timestamps: true });

module.exports = {
  OTP:     mongoose.model('OTP', OTPSchema),
  Message: mongoose.model('Message', MessageSchema),
  Post:    mongoose.model('Post', PostSchema),
  Group:   mongoose.model('Group', GroupSchema)
};
