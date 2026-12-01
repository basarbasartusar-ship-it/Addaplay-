const mongoose = require('mongoose');

const transactionSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  type: {
    type: String,
    enum: ['recharge', 'withdraw', 'gift_sent', 'gift_received', 'game_win', 'game_entry', 'task_reward'],
    required: true
  },
  currency: { type: String, enum: ['coins', 'diamonds', 'BDT', 'USD'], required: true },
  amount: { type: Number, required: true },
  bdtAmount: { type: Number, default: 0 },
  paymentMethod: { type: String, enum: ['bKash', 'Nagad', 'GooglePlay', 'System'], default: 'System' },
  paymentRefId: { type: String, default: '' },
  status: { type: String, enum: ['pending', 'completed', 'failed'], default: 'completed' }
}, { timestamps: true });

// একই TrxID দিয়ে দুইবার রিচার্জ রিকোয়েস্ট করা যাবে না
transactionSchema.index(
  { paymentRefId: 1 },
  { unique: true, partialFilterExpression: { type: 'recharge', paymentRefId: { $gt: '' } } }
);

module.exports = mongoose.model('Transaction', transactionSchema);
