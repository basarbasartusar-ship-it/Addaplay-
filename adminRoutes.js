const express = require('express');
const crypto = require('crypto');
const mongoose = require('mongoose');
const User = require('../models/User');
const VoiceRoom = require('../models/VoiceRoom');
const GameRoom = require('../models/GameRoom');
const Transaction = require('../models/Transaction');
const { ADMIN_SECRET } = require('../config');

const router = express.Router();

const digest = (s) => crypto.createHash('sha256').update(String(s)).digest();
const secretHash = digest(ADMIN_SECRET);

const adminAuth = (req, res, next) => {
  const given = req.headers['x-admin-secret'];
  if (typeof given !== 'string' || !crypto.timingSafeEqual(digest(given), secretHash)) {
    return res.status(403).json({ message: 'অ্যাডমিন এক্সেস অনুমোদিত নয়!' });
  }
  next();
};

const validId = (req, res, next) => {
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ message: 'আইডি ঠিক নয়' });
  next();
};

router.use(adminAuth);

// যাচাই: শুধু সঠিক সিক্রেট দিয়ে লগইন বোতামের জন্য
router.get('/ping', (req, res) => res.json({ ok: true }));

router.get('/stats', async (req, res) => {
  try {
    const [totalUsers, activeVoiceRooms, activeGameRooms, pendingRecharges] = await Promise.all([
      User.countDocuments(),
      VoiceRoom.countDocuments({ isActive: true }),
      GameRoom.countDocuments({ status: { $ne: 'finished' } }),
      Transaction.countDocuments({ type: 'recharge', status: 'pending' })
    ]);
    res.json({ totalUsers, activeVoiceRooms, activeGameRooms, pendingRecharges });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

router.get('/recharges', async (req, res) => {
  try {
    const list = await Transaction.find({ type: 'recharge', status: 'pending' })
      .populate('userId', 'uid name phone')
      .sort({ createdAt: -1 })
      .limit(100);
    res.json(list);
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// অ্যাপ্রুভ: স্ট্যাটাস বদল ও কয়েন যোগ, দুইবার প্রসেস হবে না
router.post('/recharges/:id/approve', validId, async (req, res) => {
  try {
    const tx = await Transaction.findOneAndUpdate(
      { _id: req.params.id, type: 'recharge', status: 'pending' },
      { status: 'completed' },
      { new: true }
    );
    if (!tx) return res.status(400).json({ message: 'রিচার্জ রিকোয়েস্ট পাওয়া যায়নি বা আগেই প্রসেস হয়েছে' });

    try {
      await User.updateOne({ _id: tx.userId }, { $inc: { coins: tx.amount } });
    } catch (e) {
      await Transaction.updateOne({ _id: tx._id }, { status: 'pending' });
      throw e;
    }
    res.json({ message: `✅ ${tx.amount} কয়েন ইউজারের অ্যাকাউন্টে যোগ করা হয়েছে!` });
  } catch (err) {
    console.error('approve error:', err);
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

router.post('/recharges/:id/reject', validId, async (req, res) => {
  try {
    const tx = await Transaction.findOneAndUpdate(
      { _id: req.params.id, type: 'recharge', status: 'pending' },
      { status: 'failed' },
      { new: true }
    );
    if (!tx) return res.status(400).json({ message: 'রিকোয়েস্ট পাওয়া যায়নি বা আগেই প্রসেস হয়েছে' });
    res.json({ message: 'রিকোয়েস্ট বাতিল করা হয়েছে' });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

router.get('/users', async (req, res) => {
  try {
    const filter = {};
    if (typeof req.query.q === 'string' && req.query.q.trim()) {
      const q = req.query.q.trim().slice(0, 40).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      filter.$or = [{ name: new RegExp(q, 'i') }, { uid: new RegExp(q) }, { phone: new RegExp(q) }];
    }
    const users = await User.find(filter)
      .select('uid name phone coins diamonds vipLevel isBanned liveStatus')
      .sort({ createdAt: -1 })
      .limit(50);
    res.json(users);
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

router.post('/users/:id/toggle-ban', validId, async (req, res) => {
  try {
    const user = await User.findById(req.params.id);
    if (!user) return res.status(404).json({ message: 'ইউজার পাওয়া যায়নি' });
    user.isBanned = !user.isBanned;
    if (user.isBanned) user.liveStatus = 'offline';
    await user.save();
    res.json({
      message: user.isBanned ? 'ইউজারকে ব্যান করা হয়েছে' : 'ইউজারকে আনব্যান করা হয়েছে',
      isBanned: user.isBanned
    });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

module.exports = router;
