// দাম ও প্যাকেজ সবসময় সার্ভার ঠিক করে, ক্লায়েন্টের পাঠানো সংখ্যা বিশ্বাস করা হয় না
module.exports = {
  PACKAGES: {
    p50: { coins: 500, bdt: 50 },
    p100: { coins: 1200, bdt: 100 },
    p250: { coins: 3500, bdt: 250 },
    p500: { coins: 8000, bdt: 500 }
  },
  GIFTS: {
    rose: { name: 'গোলাপ 🌹', price: 10 },
    crown: { name: 'মুকুট 👑', price: 100 },
    car: { name: 'স্পোর্টস কার 🏎️', price: 500 }
  }
};
