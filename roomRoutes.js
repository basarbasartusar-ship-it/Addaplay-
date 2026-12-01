const express = require('express');
const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const VoiceRoom = require('../models/VoiceRoom');
const GameRoom = require('../models/GameRoom');
const User = require('../models/User');
const Transaction = require('../models/Transaction');
const auth = require('../middleware/authMiddleware');
const { GIFTS } = require('../catalog');

const router = express.Router();

const populateRoom = (q) => q.populate('hostId', 'uid name avatar').populate('seats.userId', 'name avatar');

// পাসওয়ার্ড কখনো ক্লায়েন্টকে পাঠানো হয় না
function publicRoom(room) {
  const obj = room.toObject ? room.toObject() : room;
  const hasPassword = !!obj.password;
  delete obj.password;
  obj.hasPassword = hasPassword;
  return obj;
}

const validId = (req, res, next) => {
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ message: 'রুম আইডি ঠিক নয়' });
  }
  next();
};

// ১. অ্যাক্টিভ ভয়েস রুমের লিস্ট
router.get('/voice', auth, async (req, res) => {
  try {
    const rooms = await populateRoom(
      VoiceRoom.find({ isActive: true }).sort({ updatedAt: -1 }).limit(30)
    );
    res.json(rooms.map(publicRoom));
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ২. নতুন ভয়েস রুম
router.post('/voice/create', auth, async (req, res) => {
  try {
    let { title, category, maxSeats = 8, password = null } = req.body;
    title = typeof title === 'string' && title.trim() ? title.trim().slice(0, 60) : 'AddaPlay Voice Room';
    category = typeof category === 'string' && category.trim() ? category.trim().slice(0, 30) : 'Chatting';
    maxSeats = Number(maxSeats);
    if (!Number.isInteger(maxSeats) || maxSeats < 2 || maxSeats > 12) {
      return res.status(400).json({ message: 'সিট সংখ্যা ২ থেকে ১২ এর মধ্যে হতে হবে' });
    }
    let passwordHash = null;
    if (typeof password === 'string' && password.length > 0) {
      if (password.length > 32) return res.status(400).json({ message: 'পাসওয়ার্ড বেশি বড়' });
      passwordHash = await bcrypt.hash(password, 8);
    }

    const roomCode = 'VR' + Math.floor(10000 + Math.random() * 90000);
    const seats = [];
    for (let i = 0; i < maxSeats; i++) {
      seats.push({ seatIndex: i, userId: i === 0 ? req.userId : null, isLocked: false, isMuted: false });
    }

    const room = await VoiceRoom.create({
      roomCode, title, hostId: req.userId, category, maxSeats, password: passwordHash, seats, activeListenersCount: 1
    });
    const full = await populateRoom(VoiceRoom.findById(room._id));
    res.status(201).json(publicRoom(full));
  } catch (err) {
    if (err && err.code === 11000) return res.status(409).json({ message: 'আবার চেষ্টা করুন' });
    console.error('voice create error:', err);
    res.status(500).json({ message: 'রুম তৈরি করা যায়নি' });
  }
});

// ৩. রুমে জয়েন (পাসওয়ার্ড যাচাই)
router.post('/voice/:id/join', auth, validId, async (req, res) => {
  try {
    const room = await VoiceRoom.findOne({ _id: req.params.id, isActive: true });
    if (!room) return res.status(404).json({ message: 'রুম পাওয়া যায়নি' });
    if (room.password) {
      const pass = typeof req.body.password === 'string' ? req.body.password : '';
      if (!(await bcrypt.compare(pass, room.password))) {
        return res.status(403).json({ message: 'রুমের পাসওয়ার্ড ভুল' });
      }
    }
    await User.updateOne({ _id: req.userId }, { liveStatus: 'in_voice', currentRoomId: String(room._id) });
    const full = await populateRoom(VoiceRoom.findById(room._id));
    res.json(publicRoom(full));
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৪. রুম থেকে বের হওয়া (সিট খালি হবে)
router.post('/voice/:id/leave', auth, validId, async (req, res) => {
  try {
    await VoiceRoom.updateOne({ _id: req.params.id, 'seats.userId': req.userId }, { $set: { 'seats.$.userId': null } });
    await User.updateOne({ _id: req.userId }, { liveStatus: 'online', currentRoomId: null });
    req.app.get('io').to(req.params.id).emit('room_seats_changed');
    res.json({ message: 'ok' });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৫. সিটে বসা (অ্যাটমিক, একই সিটে দুইজন বসতে পারবে না)
router.post('/voice/:id/seat', auth, validId, async (req, res) => {
  try {
    const idx = Number(req.body.index);
    if (!Number.isInteger(idx) || idx < 0 || idx > 11) {
      return res.status(400).json({ message: 'সিট নম্বর ঠিক নয়' });
    }
    await VoiceRoom.updateOne({ _id: req.params.id, 'seats.userId': req.userId }, { $set: { 'seats.$.userId': null } });
    const updated = await VoiceRoom.findOneAndUpdate(
      {
        _id: req.params.id,
        isActive: true,
        seats: { $elemMatch: { seatIndex: idx, userId: null, isLocked: false } }
      },
      { $set: { 'seats.$.userId': req.userId } },
      { new: true }
    );
    if (!updated) return res.status(409).json({ message: 'সিটটি খালি নেই বা লক করা' });
    req.app.get('io').to(req.params.id).emit('room_seats_changed');
    res.json({ message: 'সিটে বসেছেন' });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৬. ভার্চুয়াল গিফট (কয়েন সার্ভারে কাটে)
router.post('/voice/:id/gift', auth, validId, async (req, res) => {
  try {
    const giftId = req.body.giftId;
    const gift = typeof giftId === 'string' && Object.prototype.hasOwnProperty.call(GIFTS, giftId) ? GIFTS[giftId] : null;
    if (!gift) return res.status(400).json({ message: 'গিফট ঠিক নয়' });

    const room = await VoiceRoom.findOne({ _id: req.params.id, isActive: true }).select('_id');
    if (!room) return res.status(404).json({ message: 'রুম পাওয়া যায়নি' });

    const sender = await User.findOneAndUpdate(
      { _id: req.userId, coins: { $gte: gift.price } },
      { $inc: { coins: -gift.price } },
      { new: true }
    );
    if (!sender) return res.status(400).json({ message: 'পর্যাপ্ত কয়েন নেই' });

    await Transaction.create({
      userId: sender._id, type: 'gift_sent', currency: 'coins', amount: gift.price, paymentMethod: 'System'
    });
    req.app.get('io').to(req.params.id).emit('room_gift', {
      senderName: sender.name, giftName: gift.name, price: gift.price
    });
    res.json({ message: `${gift.name} পাঠানো হয়েছে`, coins: sender.coins });
  } catch (err) {
    console.error('gift error:', err);
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৭. হোস্ট রুম বন্ধ করবে
router.post('/voice/:id/close', auth, validId, async (req, res) => {
  try {
    const r = await VoiceRoom.updateOne({ _id: req.params.id, hostId: req.userId }, { isActive: false });
    if (!r.matchedCount) return res.status(403).json({ message: 'শুধু হোস্ট রুম বন্ধ করতে পারবেন' });
    req.app.get('io').to(req.params.id).emit('room_closed');
    res.json({ message: 'রুম বন্ধ হয়েছে' });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৮. গেম রুম তৈরি
router.post('/game/create', auth, async (req, res) => {
  try {
    const { gameType } = req.body;
    const entryFee = Number(req.body.entryFee ?? 0);
    const maxPlayers = Number(req.body.maxPlayers ?? 6);
    if (typeof gameType !== 'string') return res.status(400).json({ message: 'গেমের ধরন দিন' });
    if (!Number.isInteger(entryFee) || entryFee < 0 || entryFee > 10000) {
      return res.status(400).json({ message: 'এন্ট্রি ফি ঠিক নয়' });
    }
    if (!Number.isInteger(maxPlayers) || maxPlayers < 2 || maxPlayers > 12) {
      return res.status(400).json({ message: 'প্লেয়ার সংখ্যা ২ থেকে ১২ হতে হবে' });
    }
    const roomCode = 'GM' + Math.floor(10000 + Math.random() * 90000);
    const room = await GameRoom.create({
      roomCode, gameType, hostId: req.userId, entryFee, maxPlayers,
      players: [{ userId: req.userId, isReady: true }]
    });
    res.status(201).json(room);
  } catch (err) {
    if (err && err.name === 'ValidationError') return res.status(400).json({ message: 'গেমের ধরন ঠিক নয়' });
    res.status(500).json({ message: 'গেম রুম তৈরি করা যায়নি' });
  }
});

// ৯. গেম রুমের লিস্ট
router.get('/game', auth, async (req, res) => {
  try {
    const rooms = await GameRoom.find({ status: 'waiting' })
      .populate('hostId', 'uid name avatar')
      .sort({ createdAt: -1 })
      .limit(20);
    res.json(rooms);
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

module.exports = router;
