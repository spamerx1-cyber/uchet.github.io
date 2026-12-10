// Edge Function: проверяет подпись данных мини-приложения MAX и выдаёт вход в Supabase без пароля.
// Деплой: slug обязательно "max-auth" (так её вызывает index.html), verify_jwt = false,
// потому что функцию вызывают до входа, с публичным ключом, который не является JWT.
// Секреты: MAX_BOT_TOKEN.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const enc = new TextEncoder();
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

async function hmac(key: Uint8Array, data: string): Promise<Uint8Array> {
  const k = await crypto.subtle.importKey("raw", key, { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return new Uint8Array(await crypto.subtle.sign("HMAC", k, enc.encode(data)));
}
const hex = (b: Uint8Array) => [...b].map((x) => x.toString(16).padStart(2, "0")).join("");

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const { initData } = await req.json();
    const token = Deno.env.get("MAX_BOT_TOKEN");
    if (!token) return json({ error: "secret MAX_BOT_TOKEN is not set" }, 500);

    const params = new URLSearchParams(String(initData || ""));
    const hash = params.get("hash");
    params.delete("hash");
    if (!hash) return json({ error: "no hash" }, 401);

    // launch_params: пары key=value без hash, по алфавиту ключей, через \n
    const check = [...params.entries()]
      .sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0))
      .map(([k, v]) => `${k}=${v}`)
      .join("\n");
    const secret = await hmac(enc.encode("WebAppData"), token);
    if (hex(await hmac(secret, check)) !== hash) return json({ error: "bad signature" }, 401);
    if (Date.now() / 1000 - Number(params.get("auth_date")) > 86400) return json({ error: "expired" }, 401);

    const user = JSON.parse(params.get("user") || "{}");
    if (!user.id) return json({ error: "no user" }, 401);
    const maxId = String(user.id);
    const email = `max_${maxId}@max.stroyuchet.local`;

    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    // MAX id кладём в app_metadata: её может менять только сервер, в отличие от user_metadata.
    await admin.auth.admin.createUser({
      email,
      email_confirm: true,
      app_metadata: { max_id: maxId },
      user_metadata: { name: user.first_name },
    });
    const { data, error } = await admin.auth.admin.generateLink({ type: "magiclink", email });
    if (error || !data) return json({ error: error?.message || "link failed" }, 500);
    // Аккаунт с такой почтой мог заранее зарегистрировать кто-то другой через обычную регистрацию.
    // Входим только в аккаунт, который создала эта функция для этого же MAX id.
    if (data.user?.app_metadata?.max_id !== maxId) return json({ error: "account conflict" }, 409);
    return json({ token_hash: data.properties.hashed_token });
  } catch (e) {
    return json({ error: String(e) }, 400);
  }
});
