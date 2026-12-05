import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
const corsHeaders = {
  "Access-Control-Allow-Origin": "https://playearn777.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
function reply(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}
function isUuid(value: unknown): value is string {
  return typeof value === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return reply(405, { error: "Method not allowed" });
  const authHeader = req.headers.get("Authorization") || "";
  const token = authHeader.startsWith("Bearer ") ? authHeader.slice(7) : "";
  if (!token) return reply(401, { error: "Sign in required" });
  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceKey) return reply(500, { error: "Server configuration unavailable" });
  const auth = createClient(url, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: authData, error: authError } = await auth.auth.getUser(token);
  if (authError || !authData.user) return reply(401, { error: "Invalid session" });
  let body: Record<string, unknown>;
  try {
    body = await req.json();
    if (!body || typeof body !== "object" || Array.isArray(body)) return reply(400, { error: "Invalid request" });
  } catch { return reply(400, { error: "Invalid JSON" }); }
  if (body.action !== "buy_catalog_item" || typeof body.product_id !== "string" ||
      !body.product_id.trim() || body.product_id.length > 180 ||
      !Number.isSafeInteger(body.quantity) || Number(body.quantity) < 1 ||
      Number(body.quantity) > 1000 || !isUuid(body.request_key)) {
    return reply(400, { error: "Check product, quantity and request key" });
  }
  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const result = await admin.rpc("server_create_catalog_purchase", {
    p_user_id: authData.user.id, p_product_id: body.product_id,
    p_quantity: body.quantity, p_request_key: body.request_key,
  });
  if (result.error) {
    const message = result.error.message || "";
    const known = ["Product unavailable", "Insufficient stock", "Insufficient wallet balance",
      "Buyer profile not found", "Wallet not found", "Invalid product price"];
    const safe = known.find((item) => message.includes(item));
    return reply(safe ? 409 : 400, { error: safe || "Purchase could not be processed" });
  }
  return reply(200, { ok: true, data: result.data });
});