const mongoose = require('mongoose');

const gameRoomSchema = new mongoose.Schema({
  roomCode: { type: String, unique: true, required: true },
  gameType: {
    type: String,
    required: true,
    enum: [
      'whos_the_spy', 'space_werewolf', 'tricksters_cafe', 'mic_grab',
      'hide_and_seek', 'oh_my_card', 'jackaroo', 'guess_my_drawing',
      'carrom', 'bingo', 'ludo', 'chess'
    ]
  },
  hostId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  entryFee: { type: Number, default: 0 },
  maxPlayers: { type: Number, default: 6 },
  players: [{
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
    score: { type: Number, default: 0 },
    isReady: { type: Boolean, default: false }
  }],
  status: {
    type: String,
    enum: ['waiting', 'playing', 'finished'],
    default: 'waiting'
  },
  gameState: { type: mongoose.Schema.Types.Mixed, default: {} }
}, { timestamps: true });

module.exports = mongoose.model('GameRoom', gameRoomSchema);
