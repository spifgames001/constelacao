# 🌌 Constelação — Rede de Comunicação Privada

**Criador: Paulo R. Gouveia da Silva**  
Versão: 1.0.0 · © 2025 Todos os direitos reservados

---

## 📋 Visão Geral

O **Constelação** é uma rede de comunicação privada completa com:
- ✦ Mensagens privadas e em grupo (tempo real via Socket.IO)
- ✦ Ligações de voz e vídeo (WebRTC)
- ✦ Feed de publicações (tipo rede social)
- ✦ Login por número de telefone com código SMS (Twilio)
- ✦ Painel exclusivo do Administrador (Paulo R. Gouveia da Silva)
- ✦ Assinatura digital RSA-4096

---

## 🚀 Instalação Rápida

### Pré-requisitos
- Node.js 18+ ([nodejs.org](https://nodejs.org))
- MongoDB 6+ (local ou [MongoDB Atlas](https://www.mongodb.com/atlas) — gratuito)
- Conta Twilio para envio de SMS ([twilio.com](https://www.twilio.com) — teste gratuito)

### Passo 1 — Clonar e instalar
```bash
cd constelacao
npm install
```

### Passo 2 — Configurar variáveis de ambiente
```bash
cp .env.example .env
```

Edite o arquivo `.env` com suas credenciais:

```env
# Twilio (obrigatório para SMS real)
TWILIO_ACCOUNT_SID=ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_AUTH_TOKEN=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
TWILIO_PHONE_NUMBER=+15005550006

# MongoDB
MONGODB_URI=mongodb://localhost:27017/constelacao

# Admin (Paulo R. Gouveia da Silva)
ADMIN_PHONE=+5511999999999
ADMIN_PASSWORD=SuaSenhaSegura2025!
```

### Passo 3 — Iniciar o servidor
```bash
npm start
```

O app estará disponível em: **http://localhost:3000**

---

## 📱 Como Usar

### Login de Usuário Comum
1. Abra o app no navegador ou celular
2. Digite seu número de telefone
3. Receba o código SMS e digite-o
4. Pronto! Você entra automaticamente na rede Constelação

### Login de Administrador (Paulo R. Gouveia da Silva)
1. Toque em "Acesso Administrador"
2. Digite o telefone do admin (configurado no .env)
3. Digite a senha privada (configurada no .env)
4. Acesso completo ao Painel do Administrador

---

## 🔐 Como Obter Credenciais Twilio (SMS Real)

1. Crie conta gratuita em https://www.twilio.com
2. No painel: **Account Info** → copie `Account SID` e `Auth Token`
3. Vá em **Phone Numbers** → **Get a free number**
4. Cole os valores no `.env`

**Cota gratuita Twilio:** ~15 USD de crédito = ~150 SMS

---

## 🏗️ Estrutura do Projeto

```
constelacao/
├── server/
│   ├── index.js              ← Servidor principal
│   ├── socket.js             ← Socket.IO (tempo real)
│   ├── models/
│   │   ├── User.js           ← Model de usuário
│   │   └── models.js         ← OTP, Message, Post, Group
│   ├── routes/
│   │   ├── auth.js           ← Login, OTP, JWT
│   │   ├── messages.js       ← Mensagens
│   │   ├── posts.js          ← Publicações
│   │   ├── users.js          ← Usuários
│   │   ├── calls.js          ← Chamadas
│   │   └── admin.js          ← Painel admin
│   ├── services/
│   │   └── sms.js            ← Twilio / envio de SMS
│   └── middleware/
│       └── auth.js           ← JWT middleware
├── public/
│   └── index.html            ← Frontend completo (SPA)
├── uploads/                  ← Arquivos enviados (criado automaticamente)
├── .env.example              ← Template de configuração
├── package.json
└── README.md
```

---

## 🛡️ Segurança

| Recurso | Implementação |
|---|---|
| Autenticação | JWT (7 dias) + bcrypt |
| SMS OTP | Twilio API · código de 6 dígitos · expira em 10 min |
| Rate Limiting | 100 req/15min geral; 3 SMS/min |
| Helmet | Headers de segurança HTTP |
| Upload | Multer · máx 20MB · apenas imagens |
| Chave do App | RSA-4096 assina todas as atualizações |
| Admin | Senha hasheada com bcrypt (12 rounds) |

---

## 📡 API Endpoints

### Autenticação
| Método | Rota | Descrição |
|---|---|---|
| POST | `/api/auth/send-otp` | Envia SMS com código OTP |
| POST | `/api/auth/verify-otp` | Verifica código e faz login |
| POST | `/api/auth/admin-login` | Login do administrador |
| GET  | `/api/auth/me` | Dados do usuário logado |
| POST | `/api/auth/logout` | Logout |
| POST | `/api/auth/update-profile` | Atualiza nome/bio |

### Mensagens (requer token)
| Método | Rota | Descrição |
|---|---|---|
| GET | `/api/msg/conversation/:userId` | Histórico |
| POST | `/api/msg/send` | Enviar mensagem |
| DELETE | `/api/msg/:id` | Apagar mensagem |

### Postagens
| Método | Rota | Descrição |
|---|---|---|
| GET | `/api/posts` | Listar posts |
| POST | `/api/posts` | Criar post |
| POST | `/api/posts/:id/like` | Curtir |
| DELETE | `/api/posts/:id` | Excluir |

### Admin (requer token admin)
| Método | Rota | Descrição |
|---|---|---|
| GET | `/api/admin/stats` | Estatísticas da rede |
| GET | `/api/admin/users` | Listar todos usuários |
| POST | `/api/admin/block/:id` | Bloquear/desbloquear |
| DELETE | `/api/admin/post/:id` | Excluir qualquer post |

---

## 🌐 Deploy em Produção

### Opção 1: Railway (mais fácil)
```bash
npm install -g railway
railway login
railway up
```

### Opção 2: VPS (Ubuntu)
```bash
# Instalar Node.js
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt-get install -y nodejs

# Instalar PM2 (mantém o app rodando)
npm install -g pm2
pm2 start server/index.js --name constelacao
pm2 startup
pm2 save
```

### Opção 3: Heroku
```bash
heroku create constelacao-app
heroku config:set TWILIO_ACCOUNT_SID=xxx MONGODB_URI=xxx
git push heroku main
```

---

## 📲 Distribuição do App

Para distribuir como **app nativo** (Android/iOS):
1. Use **Capacitor** ou **Cordova** para empacotar o `public/index.html`
2. Assine o APK com sua chave RSA-4096 privada
3. Distribua via Google Play ou diretamente (sideload)

Para **Windows**:
1. Use **Electron** para empacotar
2. Assine o executável com sua chave privada

---

## 🔑 Chave Privada RSA-4096

Gere sua chave privada real (em produção):
```bash
# Gerar chave privada
openssl genrsa -out chave_privada_paulo.pem 4096

# Gerar chave pública correspondente
openssl rsa -in chave_privada_paulo.pem -pubout -out chave_publica.pem

# MANTENHA chave_privada_paulo.pem ABSOLUTAMENTE SEGURA
# Nunca suba para o GitHub ou compartilhe
```

---

## 📞 Suporte

**Criador:** Paulo R. Gouveia da Silva  
**App:** Constelação v1.0  
**Tecnologias:** Node.js · Express · Socket.IO · MongoDB · Twilio · JWT

---

*Todos os direitos reservados © Constelação 2025 · Paulo R. Gouveia da Silva*
