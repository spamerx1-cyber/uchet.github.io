// Edge Function: после списания проверяет остаток и шлёт сообщение в MAX, если он стал ниже минимума.
// Деплой: slug обязательно "low-stock-notify" (так её вызывает index.html), verify_jwt = true.
// Секреты: MAX_BOT_TOKEN, по желанию MAX_API_HOST.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const { item_id, project_id, qty } = await req.json();
    const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: req.headers.get("Authorization") || "" } },
    });
    const { data: u } = await db.auth.getUser();
    if (!u?.user) return json({ error: "unauthorized" }, 401);
    // Берём MAX id только из app_metadata: её пишет лишь max-auth на сервере.
    // user_metadata пользователь меняет сам, и по ней можно было слать сообщения чужим людям.
    const maxId = u.user.app_metadata?.max_id;
    if (!maxId || !/^\d+$/.test(String(maxId))) return json({ skipped: "не пользователь MAX" });

    const [it, pr, en] = await Promise.all([
      db.from("items").select("name,unit,min_stock,pack_size,min_packs").eq("id", item_id).single(),
      db.from("projects").select("name").eq("id", project_id).single(),
      db.from("entries").select("kind,qty").eq("item_id", item_id).eq("project_id", project_id),
    ]);
    const item = it.data, rows = en.data;
    const min = Math.max(Number(item?.min_stock) || 0, (Number(item?.min_packs) || 0) * (Number(item?.pack_size) || 0));
    if (!item || !rows || !(min > 0)) return json({ skipped: "минимум не задан" });

    const after = rows.reduce((s, r) => s + (r.kind === "buy" || r.kind === "tin" ? +r.qty : -r.qty), 0);
    const before = after + Number(qty || 0);
    // «Низкий остаток» это остаток, не больший минимума (последняя упаковка тоже считается)
    if (!(before > min && after <= min)) return json({ skipped: "порог не пересечён" });

    const host = Deno.env.get("MAX_API_HOST") || "https://platform-api.max.ru";
    const text = `⚠️ Заканчивается: ${item.name}\nПроект: ${pr.data?.name ?? "—"}\nОсталось ${after} ${item.unit}, минимум ${min}`;
    const res = await fetch(`${host}/messages?user_id=${encodeURIComponent(String(maxId))}`, {
      method: "POST",
      headers: { Authorization: Deno.env.get("MAX_BOT_TOKEN")!, "Content-Type": "application/json" },
      body: JSON.stringify({ text }),
    });
    return json({ sent: res.ok, status: res.status });
  } catch (e) {
    return json({ error: String(e) }, 400);
  }
});
