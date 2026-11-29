import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

// Verifikasi langganan Paket Keluarga (Fase 8) lalu ubah paket akun.
// Klien TIDAK bisa menulis kolom paket (trigger `parents_guard_plan`, migrasi
// 0015); hanya fungsi ini (service role) yang boleh.
//
// Secrets (Supabase > Edge Functions > Secrets), JANGAN di repo:
//   GOOGLE_PLAY_PACKAGE            com.example.miro_app (applicationId)
//   GOOGLE_PLAY_SERVICE_ACCOUNT    isi JSON service account (Play Console >
//                                  Pengguna & izin, akses "Lihat data keuangan")
//   APPLE_SHARED_SECRET            App Store Connect > App > Langganan
//   APPLE_BUNDLE_ID                bundle id iOS
//
// Body: { platform: "android"|"ios", productId, token }
// Balas: { plan, status, expiresAt, trialEndsAt }

const PRODUCTS = new Set(["miro_plus_monthly", "miro_plus_yearly"]);
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

type Verdict = {
  status: "trial" | "active" | "grace" | "canceled" | "expired" | "pending";
  expiresAt: string | null;
  trialEndsAt: string | null;
  autoRenew: boolean;
  storeRef: string;
  accountRef: string | null;
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const auth = req.headers.get("Authorization");
    if (!auth) return json({ error: "Missing authorization" }, 401);
    const url = Deno.env.get("SUPABASE_URL")!;
    const caller = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: auth } },
    });
    const { data: { user } } = await caller.auth.getUser();
    if (!user) return json({ error: "Invalid session" }, 401);

    const { platform, productId, token } = await req.json();
    if (!PRODUCTS.has(productId) || typeof token !== "string" || !token) {
      return json({ error: "bad_request" }, 400);
    }

    const v = platform === "ios"
      ? await verifyApple(token, productId)
      : await verifyGoogle(token, productId);
    if (!v) return json({ error: "not_verified" }, 422);
    // Pembelian harus dibuat dari akun ini (applicationUserName = uid).
    if (v.accountRef && v.accountRef !== user.id) {
      return json({ error: "other_account" }, 403);
    }

    const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { data: existing } = await admin.from("subscriptions")
      .select("parent_id").eq("store_ref", v.storeRef).maybeSingle();
    if (existing && existing.parent_id !== user.id) {
      return json({ error: "other_account" }, 403);
    }
    const { error: subErr } = await admin.from("subscriptions").upsert({
      parent_id: user.id,
      platform: platform === "ios" ? "ios" : "android",
      product_id: productId,
      store_ref: v.storeRef,
      status: v.status,
      trial_ends_at: v.trialEndsAt,
      expires_at: v.expiresAt,
      auto_renew: v.autoRenew,
      updated_at: new Date().toISOString(),
    }, { onConflict: "store_ref" });
    if (subErr) throw subErr;

    const { data: parent } = await admin.from("parents")
      .select("plan_source").eq("id", user.id).single();
    const legacy = parent?.plan_source === "legacy";
    const live = ["trial", "active", "grace"].includes(v.status) ||
      (v.status === "canceled" && v.expiresAt !== null &&
        Date.parse(v.expiresAt) > Date.now());
    let plan = "free";
    if (legacy) {
      plan = "family"; // pengguna lama tidak pernah turun (H1)
    } else if (live) {
      plan = "family";
      await admin.from("parents").update({
        plan: "family",
        plan_source: "store",
        plan_expires_at: v.expiresAt,
        trial_ends_at: v.status === "trial" ? v.trialEndsAt : null,
      }).eq("id", user.id);
    } else {
      await admin.from("parents").update({
        plan: "free",
        plan_source: "store",
        plan_expires_at: v.expiresAt,
        trial_ends_at: null,
      }).eq("id", user.id);
    }
    return json({
      plan,
      status: v.status,
      expiresAt: v.expiresAt,
      trialEndsAt: v.status === "trial" ? v.trialEndsAt : null,
    });
  } catch (e) {
    // Tanpa data anak; hanya jenis galat.
    console.error("verify-purchase", e instanceof Error ? e.name : "error");
    return json({ error: "server_error" }, 500);
  }
});

// ---------- Google Play (subscriptionsv2) ----------

async function verifyGoogle(token: string, productId: string): Promise<Verdict | null> {
  const pkg = Deno.env.get("GOOGLE_PLAY_PACKAGE")!;
  const access = await googleAccessToken();
  const res = await fetch(
    `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${pkg}/purchases/subscriptionsv2/tokens/${encodeURIComponent(token)}`,
    { headers: { Authorization: `Bearer ${access}` } },
  );
  if (!res.ok) return null;
  const s = await res.json();
  const item = (s.lineItems ?? []).find((l: { productId: string }) => l.productId === productId);
  if (!item) return null;
  const expiresAt: string | null = item.expiryTime ?? null;
  const trial = !!item.offerPhase?.freeTrial ||
    /trial/i.test(item.offerDetails?.offerId ?? "");
  const state: string = s.subscriptionState ?? "";
  const status: Verdict["status"] =
    state === "SUBSCRIPTION_STATE_ACTIVE" ? (trial ? "trial" : "active")
    : state === "SUBSCRIPTION_STATE_IN_GRACE_PERIOD" ? "grace"
    : state === "SUBSCRIPTION_STATE_CANCELED" ? "canceled"
    : state === "SUBSCRIPTION_STATE_PENDING" ? "pending"
    : "expired";
  return {
    status,
    expiresAt,
    trialEndsAt: trial ? expiresAt : null,
    autoRenew: !!item.autoRenewingPlan?.autoRenewEnabled,
    storeRef: token,
    accountRef: s.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? null,
  };
}

async function googleAccessToken(): Promise<string> {
  const sa = JSON.parse(Deno.env.get("GOOGLE_PLAY_SERVICE_ACCOUNT")!);
  const now = Math.floor(Date.now() / 1000);
  const b64 = (o: unknown) =>
    btoa(typeof o === "string" ? o : JSON.stringify(o))
      .replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  const header = b64({ alg: "RS256", typ: "JWT" });
  const claims = b64({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  });
  const pem = (sa.private_key as string).replace(/-----[^-]+-----|\s/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claims}`)),
  );
  const jwt = `${header}.${claims}.${b64(String.fromCharCode(...sig))}`;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });
  const j = await res.json();
  if (!j.access_token) throw new Error("google_auth");
  return j.access_token;
}

// ---------- App Store (verifyReceipt) ----------

async function verifyApple(receipt: string, productId: string): Promise<Verdict | null> {
  const body = JSON.stringify({
    "receipt-data": receipt,
    password: Deno.env.get("APPLE_SHARED_SECRET"),
    "exclude-old-transactions": true,
  });
  let r = await (await fetch("https://buy.itunes.apple.com/verifyReceipt", { method: "POST", body })).json();
  if (r.status === 21007) {
    r = await (await fetch("https://sandbox.itunes.apple.com/verifyReceipt", { method: "POST", body })).json();
  }
  if (r.status !== 0) return null;
  if (r.receipt?.bundle_id !== Deno.env.get("APPLE_BUNDLE_ID")) return null;
  const txs = (r.latest_receipt_info ?? [])
    .filter((t: { product_id: string }) => t.product_id === productId)
    .sort((a: { expires_date_ms: string }, b: { expires_date_ms: string }) =>
      Number(b.expires_date_ms) - Number(a.expires_date_ms));
  const t = txs[0];
  if (!t) return null;
  const exp = Number(t.expires_date_ms);
  const expiresAt = new Date(exp).toISOString();
  const trial = t.is_trial_period === "true";
  const renewal = (r.pending_renewal_info ?? [])
    .find((p: { original_transaction_id: string }) => p.original_transaction_id === t.original_transaction_id);
  const autoRenew = renewal?.auto_renew_status === "1";
  const live = exp > Date.now();
  return {
    status: !live ? "expired" : !autoRenew ? "canceled" : trial ? "trial" : "active",
    expiresAt,
    trialEndsAt: trial ? expiresAt : null,
    autoRenew,
    storeRef: t.original_transaction_id,
    accountRef: t.app_account_token ?? null,
  };
}
