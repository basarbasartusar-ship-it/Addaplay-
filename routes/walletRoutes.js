const express = require('express');
const User = require('../models/User');
const Transaction = require('../models/Transaction');
const auth = require('../middleware/authMiddleware');
const { PACKAGES } = require('../catalog');

const router = express.Router();

// ১. "প্রথম জয়ের গিফট প্যাক" (অ্যাটমিক, একবারই পাওয়া যাবে)
// নোট: গেমগুলো এখনো ক্লায়েন্টে চলে, তাই "জয়" সার্ভার যাচাই করতে পারে না।
// গেম সার্ভার-অথরিটেটিভ করলে এখানে জয়ের শর্ত যোগ করুন।
router.post('/claim-first-win', auth, async (req, res) => {
  try {
    const user = await User.findOneAndUpdate(
      { _id: req.userId, firstWinGiftClaimed: false },
      { $set: { firstWinGiftClaimed: true }, $inc: { coins: 500 } },
      { new: true }
    );
    if (!user) return res.status(400).json({ message: 'আপনি আগেই এই গিফট প্যাক নিয়েছেন!' });

    await Transaction.create({
      userId: user._id, type: 'task_reward', currency: 'coins', amount: 500, paymentMethod: 'System'
    });
    res.json({ message: '৫০০ কয়েন গিফট পেয়েছেন!', coins: user.coins });
  } catch (err) {
    console.error('claim error:', err);
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ২. bKash / Nagad রিচার্জ রিকোয়েস্ট
router.post('/recharge-request', auth, async (req, res) => {
  try {
    const { packageId, paymentMethod, paymentRefId } = req.body;
    const pkg = typeof packageId === 'string' && Object.prototype.hasOwnProperty.call(PACKAGES, packageId)
      ? PACKAGES[packageId] : null;
    if (!pkg) return res.status(400).json({ message: 'প্যাকেজ ঠিক নয়' });
    if (!['bKash', 'Nagad'].includes(paymentMethod)) {
      return res.status(400).json({ message: 'পেমেন্ট মাধ্যম ঠিক নয়' });
    }
    const trx = typeof paymentRefId === 'string' ? paymentRefId.trim().toUpperCase() : '';
    if (!/^[A-Z0-9]{6,20}$/.test(trx)) {
      return res.status(400).json({ message: 'সঠিক TrxID দিন (৬-২০ অক্ষর/সংখ্যা)' });
    }

    const pending = await Transaction.countDocuments({ userId: req.userId, type: 'recharge', status: 'pending' });
    if (pending >= 5) {
      return res.status(429).json({ message: 'আগের রিকোয়েস্টগুলো ভেরিফাই হওয়া পর্যন্ত অপেক্ষা করুন' });
    }

    const tx = await Transaction.create({
      userId: req.userId,
      type: 'recharge',
      currency: 'coins',
      amount: pkg.coins,
      bdtAmount: pkg.bdt,
      paymentMethod,
      paymentRefId: trx,
      status: 'pending'
    });
    res.status(201).json({
      message: 'রিচার্জ রিকোয়েস্ট পাঠানো হয়েছে, ভেরিফাই হলে কয়েন যোগ হবে।',
      transaction: tx
    });
  } catch (err) {
    if (err && err.code === 11000) {
      return res.status(400).json({ message: 'এই TrxID আগেই ব্যবহার করা হয়েছে' });
    }
    console.error('recharge error:', err);
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

// ৩. লেনদেনের হিস্ট্রি
router.get('/history', auth, async (req, res) => {
  try {
    const list = await Transaction.find({ userId: req.userId }).sort({ createdAt: -1 }).limit(30);
    res.json(list);
  } catch (err) {
    res.status(500).json({ message: 'সার্ভার এরর' });
  }
});

module.exports = router;
