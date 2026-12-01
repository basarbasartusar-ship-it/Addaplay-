const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  uid: { type: String, unique: true, required: true },
  name: { type: String, required: true, trim: true },
  phone: { type: String, unique: true, sparse: true },
  email: { type: String, unique: true, sparse: true },
  passwordHash: { type: String },

  avatar: { type: String, default: 'default_avatar.png' },
  avatarFrame: { type: String, default: '' },
  bio: { type: String, default: 'This is a very mysterious...', maxlength: 150 },
  gender: { type: String, enum: ['male', 'female', 'other'], default: 'male' },
  language: { type: String, enum: ['bn', 'en'], default: 'bn' },

  coins: { type: Number, default: 100 },
  diamonds: { type: Number, default: 0 },
  vipLevel: { type: Number, default: 0 },
  xp: { type: Number, default: 0 },

  friends: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  cpPartner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },

  liveStatus: {
    type: String,
    enum: ['offline', 'online', 'in_voice', 'in_game'],
    default: 'offline'
  },
  currentRoomId: { type: String, default: null },

  location: {
    type: { type: String, enum: ['Point'], default: 'Point' },
    coordinates: { type: [Number], default: [90.4125, 23.8103] }
  },

  deviceId: { type: String, default: '' },
  isBanned: { type: Boolean, default: false },
  firstWinGiftClaimed: { type: Boolean, default: false },
  recentlyPlayedGames: [{ type: String }]
}, { timestamps: true });

userSchema.index({ location: '2dsphere' });

module.exports = mongoose.model('User', userSchema);
