# SnapMart Free FCM Push Worker (Cloudflare Workers)

Sends real background/killed-app push notifications via **Firebase Cloud Messaging (FCM HTTP v1)** while keeping your Firebase project on the **100% free Spark plan** (no Blaze card required).

## 5-Minute Setup

1. **Get your Firebase Service Account JSON**
   - Open Firebase Console → Project `ecommerce69-5a7ad` → **Project Settings** → **Service accounts**
   - Click **Generate new private key** (keep this file private — never commit it to Git!)
   - From **Project Settings → Cloud Messaging**, verify **Firebase Cloud Messaging API (V1)** is **Enabled**.

2. **Deploy to Cloudflare Workers (Free: 100,000 requests/day)**
   ```bash
   cd push_worker
   npx wrangler login
   npx wrangler secret put FIREBASE_PROJECT_ID     # enter: ecommerce69-5a7ad
   npx wrangler secret put FIREBASE_CLIENT_EMAIL   # paste client_email from JSON
   npx wrangler secret put FIREBASE_PRIVATE_KEY    # paste private_key from JSON
   npx wrangler secret put PUSH_SHARED_SECRET      # invent a strong random string
   npx wrangler deploy
   ```
   Copy the deployed URL (e.g. `https://snapmart-push-worker.<your-name>.workers.dev`).

3. **Connect in SnapMart Admin**
   - Open **Admin → Settings → Admin Store Operations → Real Push Notifications (FCM)**
   - Paste the Worker URL and the exact `PUSH_SHARED_SECRET`
   - Tap **Save** → **Send Test Push**!

## Notification Topics Used Automatically
- `snapmart_admin` — Admin alerts (new seller apps, pending products, payout requests, return requests)
- `snapmart_promos` — Shoppers with Promo Alerts turned ON (flash deals)
- `user_<uid>` — Targeted alerts to that exact Shopper or Seller (order updates, new orders, approvals/rejections, payouts, refunds, restock alerts)
- `snapmart_all` — General announcements
