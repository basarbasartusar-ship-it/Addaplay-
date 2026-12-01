const mongoose = require('mongoose');

const seatSchema = new mongoose.Schema({
  seatIndex: { type: Number, required: true },
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  isLocked: { type: Boolean, default: false },
  isMuted: { type: Boolean, default: false }
}, { _id: false });

const voiceRoomSchema = new mongoose.Schema({
  roomCode: { type: String, unique: true, required: true },
  title: { type: String, required: true },
  hostId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  coHosts: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
  category: { type: String, default: 'Chatting' },
  themeWallpaper: { type: String, default: 'default_bg' },
  password: { type: String, default: null },
  maxSeats: { type: Number, default: 8 },
  seats: [seatSchema],
  activeListenersCount: { type: Number, default: 0 },
  isActive: { type: Boolean, default: true }
}, { timestamps: true });

module.exports = mongoose.model('VoiceRoom', voiceRoomSchema);
