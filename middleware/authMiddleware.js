const jwt = require('jsonwebtoken');
const User = require('../models/User');
const { JWT_SECRET } = require('../config');

module.exports = async function (req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'অনুমতি নেই (No token provided)' });
  }

  try {
    const decoded = jwt.verify(authHeader.split(' ')[1], JWT_SECRET);
    const user = await User.findById(decoded.id).select('isBanned');
    if (!user) return res.status(401).json({ message: 'অ্যাকাউন্ট পাওয়া যায়নি' });
    if (user.isBanned) return res.status(403).json({ message: 'আপনার অ্যাকাউন্ট ব্যান করা হয়েছে' });
    req.userId = String(user._id);
    next();
  } catch (err) {
    return res.status(401).json({ message: 'সেশন শেষ বা টোকেন ভুল (Invalid token)' });
  }
};
