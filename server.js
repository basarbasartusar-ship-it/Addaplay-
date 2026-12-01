const { JWT_SECRET, MONGO_URI, PORT, CORS_ORIGIN } = require('./config');
const express = require('express');
const http = require('http');
const cors = require('cors');
const jwt = require('jsonwebtoken');
const mongoose = require('mongoose');
const { Server } = require('socket.io');
const User = require('./models/User');

const app = express();
const server = http.createServer(app);

// Render/Railway-এর মতো প্রক্সির পেছনে থাকলে আসল ইউজারের IP ধরার জন্য (রেট লিমিট ঠিকভাবে কাজ করবে)
app.set('trust proxy', 1);
app.use(cors({ origin: CORS_ORIGIN }));
app.use(express.json({ limit: '50kb' }));

mongoose.connect(MONGO_URI)
  .then(() => console.log('✅ MongoDB Connected for AddaPlay'))
  .catch((err) => {
    console.error('❌ MongoDB Error:', err);
    process.exit(1);
  });

const io = new Server(server, {
  cors: { origin: CORS_ORIGIN, methods: ['GET', 'POST'] }
});
app.set('io', io);

app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/wallet', require('./routes/walletRoutes'));
app.use('/api/rooms', require('./routes/roomRoutes'));
app.use('/api/admin', require('./routes/adminRoutes'));

app.get('/', (req, res) => res.json({ app: 'AddaPlay Backend', status: 'Running 🚀' }));
app.get('/health', (req, res) => res.json({ ok: true }));

// ---- Socket.io: JWT ছাড়া কানেকশন নেওয়া হয় না ----
io.use(async (socket, next) => {
  try {
    const token = socket.handshake.auth && socket.handshake.auth.token;
    const decoded = jwt.verify(String(token), JWT_SECRET);
    const user = await User.findById(decoded.id).select('name isBanned');
    if (!user || user.isBanned) return next(new Error('unauthorized'));
    socket.data.userId = String(user._id);
    socket.data.name = user.name;
    next();
  } catch (e) {
    next(new Error('unauthorized'));
  }
});

io.on('connection', (socket) => {
  const { userId, name } = socket.data;
  let recent = []; // সাধারণ স্প্যাম লিমিট
  User.updateOne({ _id: userId }, { liveStatus: 'online' }).catch(() => {});

  const roomOk = (roomId) => typeof roomId === 'string' && roomId.length > 0 && roomId.length <= 40;

  socket.on('join_room', ({ roomId } = {}) => {
    if (!roomOk(roomId)) return;
    socket.join(roomId);
    io.to(roomId).emit('room_notice', { message: `${name} রুমে যোগ দিয়েছেন!`, userId });
  });

  socket.on('leave_room', ({ roomId } = {}) => {
    if (!roomOk(roomId)) return;
    socket.leave(roomId);
    io.to(roomId).emit('room_notice', { message: `${name} রুম ছেড়েছেন`, userId });
  });

  socket.on('send_room_message', ({ roomId, text } = {}) => {
    if (!roomOk(roomId) || !socket.rooms.has(roomId)) return;
    if (typeof text !== 'string' || !text.trim()) return;
    const now = Date.now();
    recent = recent.filter((t) => now - t < 3000);
    if (recent.length >= 5) return;
    recent.push(now);
    io.to(roomId).emit('receive_room_message', {
      senderName: name, // নাম টোকেন থেকে, ক্লায়েন্ট থেকে নয়
      userId,
      text: text.trim().slice(0, 300),
      time: new Date().toISOString()
    });
  });

  socket.on('game_action', ({ roomId, actionType, payload } = {}) => {
    if (!roomOk(roomId) || !socket.rooms.has(roomId) || typeof actionType !== 'string') return;
    socket.to(roomId).emit('game_state_update', { from: userId, actionType: actionType.slice(0, 40), payload });
  });

  socket.on('disconnect', () => {
    User.updateOne({ _id: userId }, { liveStatus: 'offline', currentRoomId: null }).catch(() => {});
  });
});

server.listen(PORT, () => console.log(`🚀 AddaPlay Server running on port ${PORT}`));
