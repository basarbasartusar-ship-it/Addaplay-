# AddaPlay — সেটআপ ও APK বিল্ড

## ১. ডাটাবেস (MongoDB Atlas, ফ্রি)
cluster বানিয়ে connection string নিন (`mongodb+srv://...`)। Network Access-এ `0.0.0.0/0` দিন।

## ২. ব্যাকএন্ড হোস্ট করুন (যেমন Render.com)
- New → Web Service → এই রিপোর `backend` ফোল্ডার (Root Directory: `backend`)
- Build: `npm install` | Start: `npm start`
- Environment Variables:
  - `MONGO_URI` = Atlas লিংক
  - `JWT_SECRET` = লম্বা র‍্যান্ডম স্ট্রিং
  - `ADMIN_SECRET` = অ্যাডমিন পাসওয়ার্ড (লম্বা রাখুন)
  - `CORS_ORIGIN` = অ্যাডমিন প্যানেলের ডোমেইন (ঐচ্ছিক)
- চালু হলে লিংক পাবেন, যেমন `https://addaplay.onrender.com`

লোকালে চালাতে: `cd backend && cp .env.example .env` (মান বসান) → `npm install` → `npm run dev`

## ৩. APK বিল্ড (GitHub Actions, ফ্রি, কম্পিউটারে কিছু ইনস্টল লাগবে না)
1. এই পুরো ফোল্ডার GitHub-এ একটা রিপোতে `main` ব্রাঞ্চে পুশ করুন।
2. Repo → Settings → Secrets and variables → Actions → **Variables** →
   - `API_BASE` = আপনার সার্ভারের লিংক (https সহ, শেষে / ছাড়া)
   - `PAY_NUMBER` = আপনার bKash/Nagad নম্বর
3. Actions ট্যাব → **Build Android APK** → Run workflow।
4. ৫-১০ মিনিট পর রান খুলে নিচে **Artifacts → AddaPlay-apk** ডাউনলোড করুন, ফোনে ইনস্টল করুন।

> APK debug কী দিয়ে সাইন হয় (নিজের ফোনে টেস্টের জন্য ঠিক আছে)। Play Store-এ দিতে হলে নিজের keystore লাগবে।

## ৪. অ্যাডমিন প্যানেল
`admin/index.html` যেকোনো স্ট্যাটিক হোস্টে (Netlify ইত্যাদি) দিন। খুলে সার্ভার URL ও `ADMIN_SECRET` দিয়ে ঢুকুন।
