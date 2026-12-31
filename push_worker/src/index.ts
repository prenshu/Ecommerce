/**
 * SnapMart Free FCM Push Worker (Cloudflare Workers — ₹0 free tier)
 *
 * Holds your Firebase Service Account credentials as encrypted Cloudflare
 * Worker Secrets and calls the FCM HTTP v1 API on behalf of your Flutter app.
 *
 * Required secrets (`wrangler secret put <NAME>`):
 *   FIREBASE_PROJECT_ID   -> e.g. ecommerce69-5a7ad
 *   FIREBASE_CLIENT_EMAIL -> service_account.client_email
 *   FIREBASE_PRIVATE_KEY  -> service_account.private_key (PEM string)
 *   PUSH_SHARED_SECRET    -> any random secret string (paste same value in Admin Settings)
 */

interface Env {
  FIREBASE_PROJECT_ID: string;
  FIREBASE_CLIENT_EMAIL: string;
  FIREBASE_PRIVATE_KEY: string;
  PUSH_SHARED_SECRET?: string;
}

interface PushRequestBody {
  topic?: string;
  token?: string;
  title?: string;
  body?: string;
  data?: Record<string, string>;
}

let cachedAccessToken: string | null = null;
let tokenExpiresAt = 0;

function base64UrlEncode(input: string | ArrayBuffer): string {
  const bytes =
    typeof input === "string"
      ? new TextEncoder().encode(input)
      : new Uint8Array(input);
  let binary = "";
  for (let i = 0; i < bytes.byteLength; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const normalized = pem
    .replace(/\\n/g, "\n")
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(normalized);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getGoogleAccessToken(env: Env): Promise<string> {
  const nowSec = Math.floor(Date.now() / 1000);
  if (cachedAccessToken && nowSec < tokenExpiresAt - 120) {
    return cachedAccessToken;
  }

  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: env.FIREBASE_CLIENT_EMAIL,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: nowSec,
      exp: nowSec + 3600,
    }),
  );
  const unsignedJwt = `${header}.${claim}`;

  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(env.FIREBASE_PRIVATE_KEY),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsignedJwt),
  );
  const assertion = `${unsignedJwt}.${base64UrlEncode(sig)}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`OAuth2 token error (${res.status}): ${errText}`);
  }
  const json = (await res.json()) as { access_token: string; expires_in: number };
  cachedAccessToken = json.access_token;
  tokenExpiresAt = nowSec + (json.expires_in || 3600);
  return cachedAccessToken;
}

function corsHeaders(): Record<string, string> {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type, X-SnapMart-Secret",
  };
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders() });
    }
    if (url.pathname === "/health" && request.method === "GET") {
      return Response.json(
        { ok: true, projectId: env.FIREBASE_PROJECT_ID },
        { headers: corsHeaders() },
      );
    }
    if (url.pathname !== "/send" || request.method !== "POST") {
      return Response.json(
        { ok: false, error: "Use POST /send" },
        { status: 404, headers: corsHeaders() },
      );
    }

    // Optional shared secret check
    const expected = (env.PUSH_SHARED_SECRET || "").trim();
    if (expected) {
      const provided = (request.headers.get("X-SnapMart-Secret") || "").trim();
      if (provided !== expected) {
        return Response.json(
          { ok: false, error: "Unauthorized" },
          { status: 401, headers: corsHeaders() },
        );
      }
    }

    let body: PushRequestBody;
    try {
      body = (await request.json()) as PushRequestBody;
    } catch {
      return Response.json(
        { ok: false, error: "Invalid JSON body" },
        { status: 400, headers: corsHeaders() },
      );
    }

    const title = (body.title || "").trim();
    const messageBody = (body.body || "").trim();
    const topic = (body.topic || "").trim();
    const token = (body.token || "").trim();

    if (!title || !messageBody || (!topic && !token)) {
      return Response.json(
        { ok: false, error: "Provide title, body, and either topic or token." },
        { status: 400, headers: corsHeaders() },
      );
    }

    try {
      const accessToken = await getGoogleAccessToken(env);
      const dataStrings: Record<string, string> = {};
      if (body.data) {
        for (const [k, v] of Object.entries(body.data)) {
          dataStrings[k] = String(v);
        }
      }

      const fcmMessage: Record<string, unknown> = {
        notification: { title, body: messageBody },
        data: dataStrings,
        android: {
          priority: "HIGH",
          notification: {
            channel_id: "snapmart_high_importance",
            sound: "default",
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
        },
        apns: {
          headers: { "apns-priority": "10" },
          payload: {
            aps: { sound: "default", badge: 1 },
          },
        },
      };
      if (token) {
        fcmMessage.token = token;
      } else {
        fcmMessage.topic = topic;
      }

      const fcmUrl = `https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`;
      const fcmRes = await fetch(fcmUrl, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ message: fcmMessage }),
      });
      const resultText = await fcmRes.text();
      return new Response(resultText, {
        status: fcmRes.status,
        headers: {
          "Content-Type": "application/json",
          ...corsHeaders(),
        },
      });
    } catch (e) {
      return Response.json(
        { ok: false, error: String(e) },
        { status: 500, headers: corsHeaders() },
      );
    }
  },
};
