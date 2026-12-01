require('dotenv').config();

function need(key) {
  if (!process.env[key]) {
    console.error(`❌ .env এ ${key} সেট করা নেই। সার্ভার চালু হবে না।`);
    process.exit(1);
  }
  return process.env[key];
}

module.exports = {
  JWT_SECRET: need('JWT_SECRET'),
  ADMIN_SECRET: need('ADMIN_SECRET'),
  MONGO_URI: process.env.MONGO_URI || 'mongodb://127.0.0.1:27017/addaplay',
  PORT: process.env.PORT || 5000,
  CORS_ORIGIN: process.env.CORS_ORIGIN
    ? process.env.CORS_ORIGIN.split(',').map((s) => s.trim())
    : '*'
};
