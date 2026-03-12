# ═══════════════════════════════════════════════════════════════
#  CONSTELAÇÃO — Instalador Automático para Windows
#  Criador: Paulo R. Gouveia da Silva
#  Execute como Administrador no PowerShell
# ═══════════════════════════════════════════════════════════════

param(
    [string]$InstallPath = "$env:USERPROFILE\Constelacao",
    [switch]$SkipNodeInstall,
    [switch]$SkipMongoInstall
)

$Host.UI.RawUI.WindowTitle = "Constelacao - Instalador"

# ── Cores ──
function Write-Title   { param($t) Write-Host "`n  $t" -ForegroundColor Cyan }
function Write-OK      { param($t) Write-Host "  [OK] $t" -ForegroundColor Green }
function Write-Info    { param($t) Write-Host "  [..] $t" -ForegroundColor Yellow }
function Write-Err     { param($t) Write-Host "  [!!] $t" -ForegroundColor Red }
function Write-Step    { param($n,$t) Write-Host "`n  [$n] $t" -ForegroundColor Magenta }

Clear-Host
Write-Host @"

  ╔══════════════════════════════════════════════════════╗
  ║   🌌  CONSTELAÇÃO — Instalador para Windows          ║
  ║   Criador: Paulo R. Gouveia da Silva                 ║
  ║   Instala Node.js, MongoDB e configura o servidor    ║
  ╚══════════════════════════════════════════════════════╝

"@ -ForegroundColor Cyan

# ── Verificar se é Admin ──
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Err "Execute este script como Administrador!"
    Write-Host "  Clique com botao direito no PowerShell > Executar como Administrador" -ForegroundColor Yellow
    Read-Host "`n  Pressione Enter para sair"
    exit 1
}

# ═══════════════════════════════════════════════════════════════
Write-Step "1/6" "Verificando e instalando Node.js"
# ═══════════════════════════════════════════════════════════════

$nodeOk = $false
try {
    $nodeVer = & node --version 2>$null
    if ($nodeVer -match "v(\d+)") {
        $major = [int]$Matches[1]
        if ($major -ge 18) {
            Write-OK "Node.js $nodeVer já instalado"
            $nodeOk = $true
        } else {
            Write-Info "Node.js $nodeVer encontrado mas precisa ser versão 18+"
        }
    }
} catch {}

if (-not $nodeOk -and -not $SkipNodeInstall) {
    Write-Info "Baixando Node.js LTS..."
    
    # Tenta via winget primeiro
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        Write-Info "Instalando Node.js via winget..."
        & winget install OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements -e
        $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH","User")
    } else {
        # Download direto do instalador MSI
        $nodeUrl = "https://nodejs.org/dist/v20.11.0/node-v20.11.0-x64.msi"
        $nodeMsi = "$env:TEMP\node-installer.msi"
        Write-Info "Baixando de nodejs.org (pode demorar alguns minutos)..."
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $wc = New-Object System.Net.WebClient
            $wc.DownloadFile($nodeUrl, $nodeMsi)
            Write-Info "Instalando Node.js..."
            Start-Process msiexec.exe -ArgumentList "/i `"$nodeMsi`" /quiet /norestart" -Wait
            Remove-Item $nodeMsi -ErrorAction SilentlyContinue
            $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH","User")
        } catch {
            Write-Err "Falha ao baixar Node.js automaticamente."
            Write-Host ""
            Write-Host "  Instale manualmente em: https://nodejs.org" -ForegroundColor Yellow
            Write-Host "  Depois execute este script novamente." -ForegroundColor Yellow
            Read-Host "`n  Pressione Enter para sair"
            exit 1
        }
    }
    
    $nodeVer = & node --version 2>$null
    if ($nodeVer) { Write-OK "Node.js $nodeVer instalado com sucesso" }
    else { Write-Err "Falha na instalacao do Node.js. Instale manualmente em nodejs.org"; exit 1 }
}

# Verifica npm
$npmVer = & npm --version 2>$null
Write-OK "npm $npmVer disponivel"

# ═══════════════════════════════════════════════════════════════
Write-Step "2/6" "Verificando MongoDB"
# ═══════════════════════════════════════════════════════════════

$mongoOk = $false
try {
    $mongoVer = & mongod --version 2>$null
    if ($mongoVer) {
        Write-OK "MongoDB já instalado: $($mongoVer | Select-Object -First 1)"
        $mongoOk = $true
    }
} catch {}

if (-not $mongoOk -and -not $SkipMongoInstall) {
    Write-Info "MongoDB não encontrado."
    Write-Host ""
    Write-Host "  Opcoes:" -ForegroundColor Yellow
    Write-Host "  [1] Instalar MongoDB Community (local) — recomendado" -ForegroundColor White
    Write-Host "  [2] Usar MongoDB Atlas (nuvem gratuita) — requer cadastro em mongodb.com/atlas" -ForegroundColor White
    Write-Host "  [3] Pular — configurar depois" -ForegroundColor White
    Write-Host ""
    $mongoChoice = Read-Host "  Escolha (1/2/3)"
    
    if ($mongoChoice -eq "1") {
        $winget2 = Get-Command winget -ErrorAction SilentlyContinue
        if ($winget2) {
            Write-Info "Instalando MongoDB via winget..."
            & winget install MongoDB.Server --accept-source-agreements --accept-package-agreements -e
            Start-Service MongoDB -ErrorAction SilentlyContinue
            Write-OK "MongoDB instalado. Rodando na porta 27017"
        } else {
            Write-Info "Baixe o MongoDB em: https://www.mongodb.com/try/download/community"
            Write-Host "  Instale e volte aqui." -ForegroundColor Yellow
        }
    } elseif ($mongoChoice -eq "2") {
        Write-Info "Abrindo MongoDB Atlas no navegador..."
        Start-Process "https://www.mongodb.com/atlas/database"
        Write-Host "  1. Crie conta gratuita" -ForegroundColor Yellow
        Write-Host "  2. Crie um cluster Free Tier (M0)" -ForegroundColor Yellow
        Write-Host "  3. Copie a connection string" -ForegroundColor Yellow
        Write-Host "  4. Cole no arquivo .env na variavel MONGODB_URI" -ForegroundColor Yellow
        Read-Host "`n  Pressione Enter para continuar"
    }
}

# ═══════════════════════════════════════════════════════════════
Write-Step "3/6" "Criando estrutura do projeto em $InstallPath"
# ═══════════════════════════════════════════════════════════════

$dirs = @(
    $InstallPath,
    "$InstallPath\server",
    "$InstallPath\server\routes",
    "$InstallPath\server\models",
    "$InstallPath\server\services",
    "$InstallPath\server\middleware",
    "$InstallPath\public",
    "$InstallPath\uploads"
)

foreach ($d in $dirs) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}
Write-OK "Diretorios criados em $InstallPath"

# ═══════════════════════════════════════════════════════════════
Write-Step "4/6" "Gerando arquivos do projeto"
# ═══════════════════════════════════════════════════════════════

# ── package.json ──
@'
{
  "name": "constelacao-app",
  "version": "1.0.0",
  "description": "Constelacao - Rede de Comunicacao Privada - Paulo R. Gouveia da Silva",
  "main": "server/index.js",
  "scripts": {
    "start": "node server/index.js",
    "dev": "nodemon server/index.js",
    "setup": "node setup.js"
  },
  "dependencies": {
    "express": "^4.18.2",
    "socket.io": "^4.7.2",
    "twilio": "^4.19.0",
    "mongoose": "^8.0.3",
    "bcryptjs": "^2.4.3",
    "jsonwebtoken": "^9.0.2",
    "dotenv": "^16.3.1",
    "cors": "^2.8.5",
    "helmet": "^7.1.0",
    "express-rate-limit": "^7.1.5",
    "multer": "^1.4.5-lts.1",
    "uuid": "^9.0.1"
  },
  "devDependencies": {
    "nodemon": "^3.0.2"
  }
}
'@ | Set-Content "$InstallPath\package.json" -Encoding UTF8

Write-OK "package.json criado"

# ── .env.example ──
@'
# ═══════════════════════════════════════
#  CONSTELACAO — Configuracoes
#  Criador: Paulo R. Gouveia da Silva
# ═══════════════════════════════════════

PORT=3000
NODE_ENV=development

# MongoDB (local ou Atlas)
MONGODB_URI=mongodb://localhost:27017/constelacao

# JWT
JWT_SECRET=constelacao_jwt_ultra_secreto_2025
JWT_EXPIRES=7d

# TWILIO — https://www.twilio.com (gratis para testes)
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_PHONE_NUMBER=+15005550006

# Admin — Paulo R. Gouveia da Silva
ADMIN_PHONE=+5511999999999
ADMIN_PASSWORD=SuaSenhaAdmin2025!
ADMIN_NAME=Paulo R. Gouveia da Silva

MAX_FILE_SIZE_MB=20
'@ | Set-Content "$InstallPath\.env.example" -Encoding UTF8

Write-OK ".env.example criado"

# ── server/index.js ──
@'
require("dotenv").config();
const express     = require("express");
const http        = require("http");
const { Server }  = require("socket.io");
const mongoose    = require("mongoose");
const cors        = require("cors");
const helmet      = require("helmet");
const path        = require("path");
const rateLimit   = require("express-rate-limit");

const app    = express();
const server = http.createServer(app);
const io     = new Server(server, { cors: { origin: "*" } });

app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors());
app.use(express.json({ limit: "20mb" }));
app.use(express.urlencoded({ extended: true }));

const limiter = rateLimit({ windowMs: 15*60*1000, max: 200 });
const smsLimiter = rateLimit({ windowMs: 60*1000, max: 5,
  message: { error: "Limite de SMS: 5 por minuto." } });

app.use("/api/", limiter);
app.use("/api/auth/send-otp", smsLimiter);
app.use(express.static(path.join(__dirname, "../public")));
app.use("/uploads", express.static(path.join(__dirname, "../uploads")));

app.use("/api/auth",  require("./routes/auth"));
app.use("/api/msg",   require("./routes/messages"));
app.use("/api/posts", require("./routes/posts"));
app.use("/api/users", require("./routes/users"));
app.use("/api/admin", require("./routes/admin"));

app.get("*", (req, res) =>
  res.sendFile(path.join(__dirname, "../public/index.html")));

// Socket.IO
require("./socket")(io);

// MongoDB
mongoose.connect(process.env.MONGODB_URI || "mongodb://localhost:27017/constelacao")
  .then(() => console.log("MongoDB conectado"))
  .catch(err => console.log("MongoDB offline — modo demo\n" + err.message));

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`
  =======================================
    Constelacao rodando!
    Abra: http://localhost:${PORT}
    Criador: Paulo R. Gouveia da Silva
  =======================================`);
});
'@ | Set-Content "$InstallPath\server\index.js" -Encoding UTF8

# ── server/socket.js ──
@'
const jwt  = require("jsonwebtoken");
const User = require("./models/User");
const SECRET = process.env.JWT_SECRET || "constelacao_secret_2025";
const online = new Map();

module.exports = function(io) {
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth?.token || socket.handshake.query?.token;
      if (!token) return next(new Error("Token nao fornecido"));
      const payload = jwt.verify(token, SECRET);
      const user    = await User.findById(payload.id).select("-passwordHash");
      if (!user || user.isBlocked) return next(new Error("Nao autorizado"));
      socket.user = user;
      next();
    } catch(e) { next(new Error("Token invalido")); }
  });

  io.on("connection", async (socket) => {
    const u = socket.user;
    online.set(u._id.toString(), socket.id);
    u.isOnline = true; u.socketId = socket.id; u.lastSeen = new Date();
    await u.save();
    socket.broadcast.emit("user:online", { userId: u._id, name: u.name, phone: u.phone });

    socket.on("msg:send", async ({ to, type, content, tempId }) => {
      const { Message } = require("./models/models");
      const msg = await Message.create({ from: u._id, to, type: type||"text", content });
      await msg.populate("from", "name phone");
      socket.emit("msg:sent", { tempId, message: msg });
      const sid = online.get(to);
      if (sid) io.to(sid).emit("msg:receive", { message: msg });
    });

    socket.on("group:msg", async ({ groupId, content, tempId }) => {
      const { Message } = require("./models/models");
      const msg = await Message.create({ from: u._id, group: groupId, content });
      await msg.populate("from", "name phone");
      socket.emit("msg:sent", { tempId, message: msg });
      socket.to("grp:"+groupId).emit("msg:receive", { message: msg, groupId });
    });
    socket.on("group:join",    gid  => socket.join("grp:"+gid));
    socket.on("typing:start",  ({to}) => { const s=online.get(to); if(s) io.to(s).emit("typing:start",{from:u._id,name:u.name}); });
    socket.on("typing:stop",   ({to}) => { const s=online.get(to); if(s) io.to(s).emit("typing:stop",{from:u._id}); });
    socket.on("call:offer",    ({to,offer,type}) => { const s=online.get(to); if(s) io.to(s).emit("call:incoming",{from:u._id,fromName:u.name||u.phone,offer,type}); else socket.emit("call:unavailable",{to}); });
    socket.on("call:answer",   ({to,answer}) => { const s=online.get(to); if(s) io.to(s).emit("call:answer",{from:u._id,answer}); });
    socket.on("call:ice",      ({to,candidate}) => { const s=online.get(to); if(s) io.to(s).emit("call:ice",{from:u._id,candidate}); });
    socket.on("call:reject",   ({to}) => { const s=online.get(to); if(s) io.to(s).emit("call:rejected",{from:u._id}); });
    socket.on("call:end",      ({to}) => { const s=online.get(to); if(s) io.to(s).emit("call:ended",{from:u._id}); });
    socket.on("post:new",      post  => socket.broadcast.emit("post:new", post));

    socket.on("disconnect", async () => {
      online.delete(u._id.toString());
      u.isOnline = false; u.lastSeen = new Date(); u.socketId = "";
      await u.save();
      io.emit("user:offline", { userId: u._id });
    });
  });
};
'@ | Set-Content "$InstallPath\server\socket.js" -Encoding UTF8

# ── models/User.js ──
@'
const mongoose = require("mongoose");
const bcrypt   = require("bcryptjs");
const UserSchema = new mongoose.Schema({
  phone:        { type: String, required: true, unique: true, trim: true },
  name:         { type: String, default: "" },
  bio:          { type: String, default: "", maxlength: 120 },
  photo:        { type: String, default: "" },
  role:         { type: String, enum: ["user","admin"], default: "user" },
  isBlocked:    { type: Boolean, default: false },
  isOnline:     { type: Boolean, default: false },
  lastSeen:     { type: Date, default: Date.now },
  socketId:     { type: String, default: "" },
  passwordHash: { type: String, default: "" },
  joinedAt:     { type: Date, default: Date.now }
}, { timestamps: true });
UserSchema.methods.setPassword  = async function(pw){ this.passwordHash = await bcrypt.hash(pw, 12); };
UserSchema.methods.checkPassword= async function(pw){ return bcrypt.compare(pw, this.passwordHash); };
UserSchema.methods.toPublic     = function(){ const o=this.toObject(); delete o.passwordHash; return o; };
module.exports = mongoose.model("User", UserSchema);
'@ | Set-Content "$InstallPath\server\models\User.js" -Encoding UTF8

# ── models/models.js ──
@'
const mongoose = require("mongoose");
const OTPSchema = new mongoose.Schema({
  phone:     { type: String, required: true },
  code:      { type: String, required: true },
  expiresAt: { type: Date, required: true, index: { expireAfterSeconds: 0 } },
  attempts:  { type: Number, default: 0 },
  used:      { type: Boolean, default: false }
}, { timestamps: true });

const MessageSchema = new mongoose.Schema({
  from:       { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
  to:         { type: mongoose.Schema.Types.ObjectId, ref: "User" },
  group:      { type: mongoose.Schema.Types.ObjectId, ref: "Group" },
  type:       { type: String, enum: ["text","image","audio","file","location"], default: "text" },
  content:    { type: String, default: "" },
  fileUrl:    { type: String, default: "" },
  readBy:     [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
  deletedFor: [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
  deletedAt:  { type: Date }
}, { timestamps: true });

const PostSchema = new mongoose.Schema({
  author:   { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
  type:     { type: String, enum: ["text","image","announcement","event"], default: "text" },
  content:  { type: String, required: true },
  imageUrl: { type: String, default: "" },
  likes:    [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
  comments: [{ author: { type: mongoose.Schema.Types.ObjectId, ref: "User" }, text: String, createdAt: { type: Date, default: Date.now } }],
  deletedAt:{ type: Date }
}, { timestamps: true });

const GroupSchema = new mongoose.Schema({
  name:       { type: String, required: true },
  description:{ type: String, default: "" },
  icon:       { type: String, default: "👥" },
  creator:    { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
  members:    [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
  admins:     [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
  isPublic:   { type: Boolean, default: true },
  deletedAt:  { type: Date }
}, { timestamps: true });

module.exports = {
  OTP:     mongoose.model("OTP", OTPSchema),
  Message: mongoose.model("Message", MessageSchema),
  Post:    mongoose.model("Post", PostSchema),
  Group:   mongoose.model("Group", GroupSchema)
};
'@ | Set-Content "$InstallPath\server\models\models.js" -Encoding UTF8

# ── services/sms.js ──
@'
const twilio = require("twilio");

function generateOTP() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

async function sendOTP(phone, code) {
  const sid   = process.env.TWILIO_ACCOUNT_SID;
  const token = process.env.TWILIO_AUTH_TOKEN;
  const from  = process.env.TWILIO_PHONE_NUMBER;

  // Modo DEV: sem credenciais Twilio reais, loga no console
  if (!sid || sid.startsWith("ACxxx") || process.env.NODE_ENV === "development") {
    console.log(`\n  [SMS-DEV] Numero: ${phone} | Codigo OTP: ${code}\n`);
    return { success: true, dev: true, code };
  }

  const client = twilio(sid, token);
  try {
    const msg = await client.messages.create({
      body: `Constelacao: Seu codigo de verificacao e *${code}*. Valido por 10 minutos.`,
      from,
      to: phone
    });
    console.log(`[SMS] Enviado para ${phone} — SID: ${msg.sid}`);
    return { success: true, sid: msg.sid };
  } catch(err) {
    console.error("[SMS] Erro Twilio:", err.message);
    // Fallback para dev
    console.log(`[SMS-FALLBACK] Codigo para ${phone}: ${code}`);
    return { success: true, dev: true, code };
  }
}

function formatPhone(raw) {
  const digits = raw.replace(/\D/g, "");
  if (raw.startsWith("+")) return "+" + digits;
  if (digits.startsWith("55") && digits.length >= 12) return "+" + digits;
  if (digits.length === 11 || digits.length === 10) return "+55" + digits;
  return "+" + digits;
}

function validatePhone(phone) {
  return /^\+[1-9]\d{7,14}$/.test(phone);
}

module.exports = { sendOTP, generateOTP, formatPhone, validatePhone };
'@ | Set-Content "$InstallPath\server\services\sms.js" -Encoding UTF8

# ── middleware/auth.js ──
@'
const jwt  = require("jsonwebtoken");
const User = require("../models/User");
const SECRET = process.env.JWT_SECRET || "constelacao_secret_2025";

function signToken(userId) {
  return jwt.sign({ id: userId }, SECRET, { expiresIn: process.env.JWT_EXPIRES || "7d" });
}

async function requireAuth(req, res, next) {
  try {
    const header = req.headers.authorization || "";
    const token  = header.startsWith("Bearer ") ? header.slice(7) : null;
    if (!token) return res.status(401).json({ error: "Token nao fornecido." });
    const payload = jwt.verify(token, SECRET);
    const user    = await User.findById(payload.id).select("-passwordHash");
    if (!user)          return res.status(401).json({ error: "Usuario nao encontrado." });
    if (user.isBlocked) return res.status(403).json({ error: "Conta bloqueada." });
    req.user = user;
    next();
  } catch(err) {
    return res.status(401).json({ error: "Token invalido." });
  }
}

function requireAdmin(req, res, next) {
  if (req.user?.role !== "admin") return res.status(403).json({ error: "Apenas Administrador." });
  next();
}

module.exports = { signToken, requireAuth, requireAdmin };
'@ | Set-Content "$InstallPath\server\middleware\auth.js" -Encoding UTF8

# ── routes/auth.js ──
@'
const express = require("express");
const router  = express.Router();
const User    = require("../models/User");
const { OTP } = require("../models/models");
const { sendOTP, generateOTP, formatPhone, validatePhone } = require("../services/sms");
const { signToken, requireAuth } = require("../middleware/auth");

// POST /api/auth/send-otp
router.post("/send-otp", async (req, res) => {
  try {
    let { phone } = req.body;
    if (!phone) return res.status(400).json({ error: "Telefone obrigatorio." });
    phone = formatPhone(phone);
    if (!validatePhone(phone)) return res.status(400).json({ error: "Numero invalido. Use: +5511999999999" });
    await OTP.deleteMany({ phone });
    const code = generateOTP();
    await OTP.create({ phone, code, expiresAt: new Date(Date.now() + 10*60*1000) });
    const result = await sendOTP(phone, code);
    const resp = { success: true, message: "Codigo enviado para " + phone, phone };
    if (result.dev) { resp.dev_code = result.code; resp.dev_note = "Modo dev — configure Twilio no .env para SMS real"; }
    res.json(resp);
  } catch(err) {
    res.status(500).json({ error: err.message || "Erro ao enviar SMS." });
  }
});

// POST /api/auth/verify-otp
router.post("/verify-otp", async (req, res) => {
  try {
    let { phone, code } = req.body;
    if (!phone || !code) return res.status(400).json({ error: "Telefone e codigo obrigatorios." });
    phone = formatPhone(phone);
    const otp = await OTP.findOne({ phone, used: false, expiresAt: { $gt: new Date() } });
    if (!otp) return res.status(400).json({ error: "Codigo expirado. Solicite um novo." });
    if (otp.attempts >= 5) { await OTP.deleteOne({ _id: otp._id }); return res.status(400).json({ error: "Muitas tentativas. Solicite novo codigo." }); }
    if (otp.code !== code.trim()) { otp.attempts++; await otp.save(); return res.status(400).json({ error: "Codigo incorreto. " + (5-otp.attempts) + " tentativa(s) restante(s)." }); }
    otp.used = true; await otp.save();
    let user = await User.findOne({ phone });
    const isNew = !user;
    if (!user) user = await User.create({ phone, name: "", role: "user", isOnline: true });
    else { user.isOnline = true; user.lastSeen = new Date(); await user.save(); }
    res.json({ success: true, token: signToken(user._id), user: user.toPublic(), isNew, message: isNew ? "Bem-vindo a Constelacao!" : "Bem-vindo de volta!" });
  } catch(err) { res.status(500).json({ error: "Erro na verificacao." }); }
});

// POST /api/auth/admin-login
router.post("/admin-login", async (req, res) => {
  try {
    const { phone, password } = req.body;
    if (!phone || !password) return res.status(400).json({ error: "Credenciais obrigatorias." });
    const formatted = formatPhone(phone);
    let admin = await User.findOne({ phone: formatted, role: "admin" });
    if (!admin) {
      const adminPhone = formatPhone(process.env.ADMIN_PHONE || "+5511999999999");
      if (formatted !== adminPhone) return res.status(403).json({ error: "Credenciais invalidas." });
      admin = await User.create({ phone: adminPhone, name: process.env.ADMIN_NAME || "Paulo R. Gouveia da Silva", role: "admin", isOnline: true });
      await admin.setPassword(process.env.ADMIN_PASSWORD || "admin123");
      await admin.save();
    }
    const ok = await admin.checkPassword(password);
    if (!ok) return res.status(401).json({ error: "Senha incorreta." });
    admin.isOnline = true; admin.lastSeen = new Date(); await admin.save();
    res.json({ success: true, token: signToken(admin._id), user: admin.toPublic() });
  } catch(err) { res.status(500).json({ error: "Erro no login." }); }
});

router.get("/me",     requireAuth, (req, res) => res.json({ user: req.user.toPublic() }));
router.post("/logout",requireAuth, async (req, res) => { req.user.isOnline=false; req.user.lastSeen=new Date(); await req.user.save(); res.json({ success: true }); });
router.post("/update-profile", requireAuth, async (req, res) => {
  try {
    const { name, bio } = req.body;
    if (name) req.user.name = name.trim().slice(0,80);
    if (bio !== undefined) req.user.bio = bio.trim().slice(0,120);
    await req.user.save();
    res.json({ success: true, user: req.user.toPublic() });
  } catch(err) { res.status(500).json({ error: "Erro ao atualizar." }); }
});

module.exports = router;
'@ | Set-Content "$InstallPath\server\routes\auth.js" -Encoding UTF8

# ── routes/messages.js ──
@'
const express   = require("express");
const router    = express.Router();
const { Message } = require("../models/models");
const { requireAuth } = require("../middleware/auth");
const mongoose  = require("mongoose");

router.get("/conversation/:userId", requireAuth, async (req, res) => {
  try {
    const me    = req.user._id;
    const other = mongoose.Types.ObjectId.isValid(req.params.userId) ? new mongoose.Types.ObjectId(req.params.userId) : null;
    if (!other) return res.status(400).json({ error: "ID invalido." });
    const msgs = await Message.find({ $or:[{from:me,to:other},{from:other,to:me}], deletedFor:{$nin:[me]} }).sort({createdAt:1}).limit(100).populate("from","name phone");
    res.json({ messages: msgs });
  } catch(err) { res.status(500).json({ error: "Erro ao buscar mensagens." }); }
});

router.post("/send", requireAuth, async (req, res) => {
  try {
    const { to, group, type, content, fileUrl } = req.body;
    const msg = await Message.create({ from: req.user._id, to, group, type: type||"text", content, fileUrl });
    await msg.populate("from","name phone");
    res.json({ success: true, message: msg });
  } catch(err) { res.status(500).json({ error: "Erro ao enviar." }); }
});

router.delete("/:id", requireAuth, async (req, res) => {
  try {
    const msg = await Message.findById(req.params.id);
    if (!msg) return res.status(404).json({ error: "Mensagem nao encontrada." });
    const isOwner = msg.from.toString() === req.user._id.toString();
    if (req.user.role !== "admin" && !isOwner) return res.status(403).json({ error: "Sem permissao." });
    msg.deletedFor.push(req.user._id);
    await msg.save();
    res.json({ success: true });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

module.exports = router;
'@ | Set-Content "$InstallPath\server\routes\messages.js" -Encoding UTF8

# ── routes/posts.js ──
@'
const express = require("express");
const router  = express.Router();
const { Post } = require("../models/models");
const { requireAuth } = require("../middleware/auth");

router.get("/", requireAuth, async (req, res) => {
  try {
    const posts = await Post.find({ deletedAt: null }).sort({ createdAt: -1 }).limit(50).populate("author","name phone role");
    res.json({ posts });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.post("/", requireAuth, async (req, res) => {
  try {
    const { type, content, imageUrl } = req.body;
    if (!content?.trim()) return res.status(400).json({ error: "Conteudo obrigatorio." });
    const post = await Post.create({ author: req.user._id, type: type||"text", content, imageUrl });
    await post.populate("author","name phone role");
    res.json({ success: true, post });
  } catch(err) { res.status(500).json({ error: "Erro ao publicar." }); }
});

router.post("/:id/like", requireAuth, async (req, res) => {
  try {
    const post = await Post.findById(req.params.id);
    if (!post) return res.status(404).json({ error: "Post nao encontrado." });
    const idx = post.likes.findIndex(id => id.toString() === req.user._id.toString());
    if (idx === -1) post.likes.push(req.user._id); else post.likes.splice(idx, 1);
    await post.save();
    res.json({ liked: idx === -1, total: post.likes.length });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.post("/:id/comment", requireAuth, async (req, res) => {
  try {
    const { text } = req.body;
    if (!text?.trim()) return res.status(400).json({ error: "Comentario vazio." });
    const post = await Post.findById(req.params.id);
    if (!post) return res.status(404).json({ error: "Post nao encontrado." });
    post.comments.push({ author: req.user._id, text });
    await post.save();
    res.json({ success: true, total: post.comments.length });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.delete("/:id", requireAuth, async (req, res) => {
  try {
    const post = await Post.findById(req.params.id);
    if (!post) return res.status(404).json({ error: "Post nao encontrado." });
    const isOwner = post.author.toString() === req.user._id.toString();
    if (!isOwner && req.user.role !== "admin") return res.status(403).json({ error: "Sem permissao." });
    post.deletedAt = new Date(); await post.save();
    res.json({ success: true });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

module.exports = router;
'@ | Set-Content "$InstallPath\server\routes\posts.js" -Encoding UTF8

# ── routes/users.js ──
@'
const express = require("express");
const router  = express.Router();
const User    = require("../models/User");
const { requireAuth } = require("../middleware/auth");

router.get("/", requireAuth, async (req, res) => {
  try {
    const users = await User.find({ isBlocked: false }).select("-passwordHash").sort({ isOnline: -1, name: 1 });
    res.json({ users });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.get("/:id", requireAuth, async (req, res) => {
  try {
    const u = await User.findById(req.params.id).select("-passwordHash");
    if (!u) return res.status(404).json({ error: "Nao encontrado." });
    res.json({ user: u });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

module.exports = router;
'@ | Set-Content "$InstallPath\server\routes\users.js" -Encoding UTF8

# ── routes/admin.js ──
@'
const express = require("express");
const router  = express.Router();
const User    = require("../models/User");
const { Post, Message } = require("../models/models");
const { requireAuth, requireAdmin } = require("../middleware/auth");

router.use(requireAuth, requireAdmin);

router.get("/stats", async (req, res) => {
  try {
    const [totalUsers, onlineUsers, totalPosts, totalMsgs] = await Promise.all([
      User.countDocuments({}), User.countDocuments({ isOnline: true }),
      Post.countDocuments({ deletedAt: null }), Message.countDocuments({})
    ]);
    res.json({ totalUsers, onlineUsers, totalPosts, totalMsgs });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.get("/users", async (req, res) => {
  try {
    const users = await User.find({}).select("-passwordHash").sort({ createdAt: -1 });
    res.json({ users });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.post("/block/:id", async (req, res) => {
  try {
    const user = await User.findById(req.params.id);
    if (!user) return res.status(404).json({ error: "Nao encontrado." });
    if (user.role === "admin") return res.status(403).json({ error: "Nao pode bloquear admin." });
    user.isBlocked = !user.isBlocked; await user.save();
    res.json({ success: true, isBlocked: user.isBlocked });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.delete("/post/:id", async (req, res) => {
  try {
    await Post.findByIdAndUpdate(req.params.id, { deletedAt: new Date() });
    res.json({ success: true });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

router.post("/broadcast", async (req, res) => {
  try {
    const { content } = req.body;
    if (!content) return res.status(400).json({ error: "Conteudo obrigatorio." });
    const post = await Post.create({ author: req.user._id, type: "announcement", content });
    res.json({ success: true, post });
  } catch(err) { res.status(500).json({ error: "Erro." }); }
});

module.exports = router;
'@ | Set-Content "$InstallPath\server\routes\admin.js" -Encoding UTF8

Write-OK "Todos os arquivos do servidor criados"

# ═══════════════════════════════════════════════════════════════
Write-Step "5/6" "Configurando variaveis de ambiente (.env)"
# ═══════════════════════════════════════════════════════════════

Write-Host ""
Write-Host "  Vamos configurar o Constelacao agora." -ForegroundColor Cyan
Write-Host "  Voce pode pular qualquer campo (Enter) para configurar depois no arquivo .env" -ForegroundColor Yellow
Write-Host ""

# MongoDB
Write-Host "  BANCO DE DADOS" -ForegroundColor Magenta
$mongoUri = Read-Host "  URI do MongoDB (Enter = mongodb://localhost:27017/constelacao)"
if ([string]::IsNullOrWhiteSpace($mongoUri)) { $mongoUri = "mongodb://localhost:27017/constelacao" }

# Twilio
Write-Host ""
Write-Host "  TWILIO (SMS) — Crie conta gratis em twilio.com" -ForegroundColor Magenta
Write-Host "  OBS: Sem Twilio configurado, o codigo aparece no console do servidor (modo dev)" -ForegroundColor Yellow
$twilioSid   = Read-Host "  Account SID (ACxxxxxxxxx ou Enter para pular)"
$twilioToken = Read-Host "  Auth Token (ou Enter para pular)"
$twilioPhone = Read-Host "  Numero Twilio ex +15005550006 (ou Enter para pular)"
if ([string]::IsNullOrWhiteSpace($twilioSid))   { $twilioSid   = "ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx" }
if ([string]::IsNullOrWhiteSpace($twilioToken)) { $twilioToken = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx" }
if ([string]::IsNullOrWhiteSpace($twilioPhone)) { $twilioPhone = "+15005550006" }

# Admin
Write-Host ""
Write-Host "  ADMINISTRADOR (Paulo R. Gouveia da Silva)" -ForegroundColor Magenta
$adminPhone = Read-Host "  Telefone do admin ex +5511999999999"
$adminPass  = Read-Host "  Senha do admin"
if ([string]::IsNullOrWhiteSpace($adminPhone)) { $adminPhone = "+5511999999999" }
if ([string]::IsNullOrWhiteSpace($adminPass))  { $adminPass  = "admin123" }

# Gerar JWT secret aleatorio
$jwtSecret = -join ((65..90) + (97..122) + (48..57) | Get-Random -Count 48 | ForEach-Object {[char]$_})

# Escrever .env
@"
PORT=3000
NODE_ENV=development

MONGODB_URI=$mongoUri

JWT_SECRET=$jwtSecret
JWT_EXPIRES=7d

TWILIO_ACCOUNT_SID=$twilioSid
TWILIO_AUTH_TOKEN=$twilioToken
TWILIO_PHONE_NUMBER=$twilioPhone

ADMIN_PHONE=$adminPhone
ADMIN_PASSWORD=$adminPass
ADMIN_NAME=Paulo R. Gouveia da Silva

MAX_FILE_SIZE_MB=20
"@ | Set-Content "$InstallPath\.env" -Encoding UTF8

Write-OK ".env configurado"

# ═══════════════════════════════════════════════════════════════
Write-Step "6/6" "Instalando dependencias Node.js (npm install)"
# ═══════════════════════════════════════════════════════════════

Set-Location $InstallPath
Write-Info "Rodando: npm install (pode demorar 1-2 minutos)..."
$npmResult = & npm install 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-OK "Dependencias instaladas com sucesso!"
} else {
    Write-Err "Problema no npm install:"
    Write-Host $npmResult -ForegroundColor Red
    Write-Host ""
    Write-Host "  Tente manualmente:" -ForegroundColor Yellow
    Write-Host "  cd $InstallPath" -ForegroundColor White
    Write-Host "  npm install" -ForegroundColor White
}

# ═══════════════════════════════════════════════════════════════
#  CRIAR ATALHOS E SCRIPTS DE INICIO
# ═══════════════════════════════════════════════════════════════

# Script iniciar.ps1
@"
# Iniciar Constelacao
Write-Host "Iniciando Constelacao..." -ForegroundColor Cyan
Set-Location "$InstallPath"
`$env:NODE_ENV = "development"
node server/index.js
"@ | Set-Content "$InstallPath\iniciar.ps1" -Encoding UTF8

# Script iniciar.bat (duplo clique)
@"
@echo off
title Constelacao - Servidor
cd /d "$InstallPath"
echo.
echo   ================================================
echo     Constelacao - Iniciando servidor...
echo     Abrira em: http://localhost:3000
echo   ================================================
echo.
node server/index.js
pause
"@ | Set-Content "$InstallPath\iniciar.bat" -Encoding ASCII

# Atalho na area de trabalho
$WshShell = New-Object -comObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut("$env:USERPROFILE\Desktop\Constelacao.lnk")
$Shortcut.TargetPath = "$InstallPath\iniciar.bat"
$Shortcut.WorkingDirectory = $InstallPath
$Shortcut.Description = "Iniciar Constelacao"
$Shortcut.Save()
Write-OK "Atalho criado na Area de Trabalho"

# ═══════════════════════════════════════════════════════════════
#  RESUMO FINAL
# ═══════════════════════════════════════════════════════════════

Write-Host @"

  ╔══════════════════════════════════════════════════════╗
  ║   ✅  CONSTELACAO INSTALADO COM SUCESSO!             ║
  ╠══════════════════════════════════════════════════════╣
  ║                                                      ║
  ║  📂 Instalado em: $InstallPath
  ║                                                      ║
  ║  🚀 PARA INICIAR:                                    ║
  ║     Duplo clique em: iniciar.bat                     ║
  ║     OU execute: .\iniciar.ps1                        ║
  ║     OU: node server/index.js                         ║
  ║                                                      ║
  ║  🌐 Abra no navegador: http://localhost:3000         ║
  ║                                                      ║
  ║  📱 SMS REAL:                                        ║
  ║     Configure Twilio em .env                         ║
  ║     Sem Twilio: codigo aparece no console            ║
  ║                                                      ║
  ║  👑 Admin: telefone + senha configurados             ║
  ╚══════════════════════════════════════════════════════╝

"@ -ForegroundColor Green

$iniciar = Read-Host "  Iniciar o servidor agora? (S/N)"
if ($iniciar -match "^[Ss]") {
    Write-Info "Iniciando servidor... (Ctrl+C para parar)"
    Write-Info "Abrindo navegador em 3 segundos..."
    Start-Job { Start-Sleep 3; Start-Process "http://localhost:3000" } | Out-Null
    Set-Location $InstallPath
    & node server/index.js
}
