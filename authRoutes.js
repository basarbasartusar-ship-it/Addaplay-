const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const rateLimit = require('express-rate-limit');
const User = require('../models/User');
const auth = require('../middleware/authMiddleware');
const { JWT_SECRET } = require('../config');

const router = express.Router();

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'অনেকবার চেষ্টা হয়েছে, কিছুক্ষণ পরে আবার চেষ্টা করুন' }
});

const isStr = (v) => typeof v === 'string';
const PHONE_RE = /^\+?\d{10,15}$/;

const signToken = (user) => jwt.sign({ id: user._id }, JWT_SECRET, { expiresIn: '30d' });

const publicUser = (u) => ({
  id: u._id,
  uid: u.uid,
  name: u.name,
  avatar: u.avatar,
  bio: u.bio,
  coins: u.coins,
  diamonds: u.diamonds,
  vipLevel: u.vipLevel,
  gender: u.gender
});

async function newUid() {
  for (let i = 0; i < 10; i++) {
    const uid = Math.floor(100000 + Math.random() * 900000).toString();
    if (!(await User.exists({ uid }))) return uid;
  }
  throw new Error('UID তৈরি করা যায়নি');
}

// ১. Register
router.post('/register', authLimiter, async (req, res) => {
  try {
    const { name, phone, password, gender } = req.body;
    if (!isStr(name) || !isStr(phone) || !isStr(password)) {
      return res.status(400).json({ message: 'নাম, ফোন নম্বর ও পাসওয়ার্ড দিন' });
    }
    const cleanName = name.trim();
    const cleanPhone = phone.trim();
    if (cleanName.length < 2 || cleanName.length > 40) {
      return res.status(400).json({ message: 'নাম ২-৪০ অক্ষরের মধ্যে হতে হবে' });
    }
    if (!PHONE_RE.test(cleanPhone)) {
      return res.status(400).json({ message: 'সঠিক ফোন নম্বর দিন' });
    }
    if (password.length < 6 || password.length > 72) {
      return res.status(400).json({ message: 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে' });
    }
    const safeGender = ['male', 'female', 'other'].includes(gender) ? gender : 'male';

    if (await User.exists({ phone: cleanPhone })) {
      return res.status(400).json({ message: 'এই ফোন নম্বরে আগেই অ্যাকাউন্ট আছে' });
    }

    const user = await User.create({
      uid: await newUid(),
      name: cleanName,
      phone: cleanPhone,
      passwordHash: await bcrypt.hash(password, 10),
      gender: safeGender,
      coins: 100
    });

    res.status(201).json({ token: signToken(user), user: publicUser(user) });
  } catch (err) {
    if (err && err.code === 11000) {
      return res.status(400).json({ message: 'এই ফোন নম্বরে আগেই অ্যাকাউন্ট আছে' });
    }
    console.error('register error:', err);
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ২. Login
router.post('/login', authLimiter, async (req, res) => {
  try {
    const { phone, password } = req.body;
    // টাইপ চেক না করলে {"$ne": null} দিয়ে NoSQL injection সম্ভব
    if (!isStr(phone) || !isStr(password)) {
      return res.status(400).json({ message: 'ফোন নম্বর ও পাসওয়ার্ড দিন' });
    }
    const user = await User.findOne({ phone: phone.trim() });
    const ok = user && user.passwordHash && (await bcrypt.compare(password, user.passwordHash));
    if (!ok) return res.status(400).json({ message: 'ফোন নম্বর বা পাসওয়ার্ড ভুল হয়েছে' });
    if (user.isBanned) return res.status(403).json({ message: 'আপনার অ্যাকাউন্ট ব্যান করা হয়েছে' });

    user.liveStatus = 'online';
    await user.save();
    res.json({ token: signToken(user), user: publicUser(user) });
  } catch (err) {
    console.error('login error:', err);
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৩. নিজের প্রোফাইল
router.get('/me', auth, async (req, res) => {
  try {
    const user = await User.findById(req.userId).select('-passwordHash');
    res.json(user);
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৪. Logout
router.post('/logout', auth, async (req, res) => {
  try {
    await User.updateOne({ _id: req.userId }, { liveStatus: 'offline', currentRoomId: null });
    res.json({ message: 'লগআউট হয়েছে' });
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৫. নিজের লোকেশন আপডেট
router.put('/location', auth, async (req, res) => {
  const lng = Number(req.body.lng);
  const lat = Number(req.body.lat);
  if (!Number.isFinite(lng) || !Number.isFinite(lat) || Math.abs(lng) > 180 || Math.abs(lat) > 90) {
    return res.status(400).json({ message: 'লোকেশন ঠিক নয়' });
  }
  await User.updateOne({ _id: req.userId }, { location: { type: 'Point', coordinates: [lng, lat] } });
  res.json({ message: 'লোকেশন আপডেট হয়েছে' });
});

// ৬. Explore (কাছাকাছি ইউজার)
router.get('/explore', auth, async (req, res) => {
  try {
    let lng = parseFloat(req.query.lng);
    let lat = parseFloat(req.query.lat);
    if (!Number.isFinite(lng) || Math.abs(lng) > 180) lng = 90.4125;
    if (!Number.isFinite(lat) || Math.abs(lat) > 90) lat = 23.8103;

    const nearbyUsers = await User.find({
      _id: { $ne: req.userId },
      isBanned: false,
      location: {
        $near: { $geometry: { type: 'Point', coordinates: [lng, lat] }, $maxDistance: 50000 }
      }
    })
      .select('uid name avatar bio gender liveStatus currentRoomId')
      .limit(20);

    res.json(nearbyUsers);
  } catch (err) {
    console.error('explore error:', err);
    res.status(500).json({ message: 'লোকেশন সার্চে সমস্যা হয়েছে' });
  }
});

module.exports = router;
