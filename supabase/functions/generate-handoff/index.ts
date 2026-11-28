// generate-handoff: AI summary for a care handoff (TRD §6.2). Generated once, when the
// receiving member first opens it, and stored. Dikkat Listesi and the completed count come
// from the database, never from the model; items without a known ref_id are dropped.
import Anthropic from "npm:@anthropic-ai/sdk";
import { zodOutputFormat } from "npm:@anthropic-ai/sdk/helpers/zod";
import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@^4";

const MODEL = "claude-haiku-4-5";
const anthropic = new Anthropic({ apiKey: Deno.env.get("ANTHROPIC_API_KEY"), timeout: 20_000 });

const Line = z.object({
  text: z.string().describe("Kısa Türkçe ifade, ör. 'Pazartesi 10.00 doktor randevusu'"),
  ref_ids: z.array(z.string()).describe("Bu maddenin dayandığı kayıtların id'leri"),
});
// Pending and unowned work come straight from the database; the model only writes notes.
const Summary = z.object({
  notes: z.array(Line).describe("Önemli gözlemler ve gelişmeler (iştah, uyku, verilmeyen dozlar)"),
});

const SYSTEM = `Sen CareBridge AI'ın bakım devri asistanısın. Bir yaşlı yakının bakımını bir aile üyesinden diğerine devrederken, devralan kişinin bilmesi gerekenleri özetlersin.

Kurallar:
1. Yalnızca verilen kayıtları kullan. Bilgi uydurma, tahmin etme.
2. Her maddenin ref_ids alanına dayandığı kaydın id'sini yaz. Kaydı olmayan madde yazma.
3. notes: devralan kişinin bilmesi gereken gözlemler, verilmeyen ya da atlanan dozlar ve dikkat gerektiren gelişmeler. Bekleyen görevleri tekrar etme; onlar ayrıca listeleniyor.
4. Maddeler kısa olsun; gün varsa başa yaz ("Pazar iştah azalması").
5. Doz, tedavi, teşhis ya da ilaç etkileşimi yorumu yapma, öneri verme.
`;

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

const WEEKDAYS = ["Pazar", "Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi"];
const local = (iso: string | null) => {
  if (!iso) return "tarih yok";
  const d = new Date(new Date(iso).getTime() + 3 * 3600 * 1000);
  return `${WEEKDAYS[d.getUTCDay()]} ${d.toISOString().slice(0, 10)} ${d.toISOString().slice(11, 16)}`;
};

/**
 * Deterministic headline from the care period (handoff → next scheduled handover):
 * a period covering Saturday and Sunday is "Hafta sonu", one inside Mon–Fri is "Hafta içi".
 */
function headlineFor(startIso: string, schedule: { weekday: number; handover_time: string }[]): string {
  const start = new Date(startIso).getTime();
  const DAY = 24 * 3600 * 1000;
  const localStart = new Date(start + 3 * 3600 * 1000);
  const mondayUtc = Date.UTC(localStart.getUTCFullYear(), localStart.getUTCMonth(), localStart.getUTCDate()) -
    ((localStart.getUTCDay() + 6) % 7) * DAY;
  const moments = schedule.flatMap((s) => [0, 1].map((week) => {
    const [h, m] = s.handover_time.split(":").map(Number);
    return mondayUtc + (s.weekday - 1 + week * 7) * DAY + (h * 60 + m) * 60_000 - 3 * 3600 * 1000;
  })).filter((t) => t > start + 60_000).sort((a, b) => a - b);
  const end = moments[0] ?? start + 7 * DAY;
  const days = new Set<number>();
  for (let t = start; t < end; t += 3600 * 1000) days.add(new Date(t + 3 * 3600 * 1000).getUTCDay());
  if (days.has(6) && days.has(0)) return "Hafta sonu bakımı sende";
  if (!days.has(6) && !days.has(0)) return "Hafta içi bakımı sende";
  return "Bakım sende";
}

/** "Bugün" / "Yarın" / weekday name (Europe/Istanbul). */
function dayLabel(iso: string, nowIso: string): string {
  const day = (x: string) => Math.floor((new Date(x).getTime() + 3 * 3600 * 1000) / (24 * 3600 * 1000));
  const diff = day(iso) - day(nowIso);
  if (diff === 0) return "Bugün";
  if (diff === 1) return "Yarın";
  return local(iso).split(" ")[0];
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "unauthorized" }, 401);

  const url = Deno.env.get("SUPABASE_URL")!;
  const user = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: authHeader } } });
  const { data: auth } = await user.auth.getUser();
  if (!auth.user) return json({ error: "unauthorized" }, 401);

  const { handoff_id, regenerate } = await req.json().catch(() => ({}));
  if (!handoff_id) return json({ error: "handoff_id_required" }, 400);

  // RLS: only circle members can see the handoff.
  const { data: handoff } = await user.from("handoffs").select("*").eq("id", handoff_id).maybeSingle();
  if (!handoff) return json({ error: "not_found" }, 404);
  // Organizers may regenerate (e.g. before the demo); everyone else gets the stored summary.
  const { data: isOrganizer } = await user.rpc("is_organizer", { rid: handoff.recipient_id });
  if (handoff.summary && !(regenerate === true && isOrganizer === true)) return json({ summary: handoff.summary });

  const rid = handoff.recipient_id;
  const from = handoff.window_start;
  const now = new Date().toISOString();

  const [members, tasks, observations, doses, attention, schedule] = await Promise.all([
    user.from("circle_members").select("id, user_id, profiles!circle_members_user_id_fkey(full_name)").eq("recipient_id", rid),
    user.from("tasks").select("id, type, title, due_at, status, assignee_id, completed_at, created_at, created_by").eq("recipient_id", rid)
      .or(`status.eq.pending,completed_at.gte.${from},created_at.gte.${from}`),
    user.from("observations").select("id, text, observed_on, created_by").eq("recipient_id", rid).gte("created_at", from),
    user.from("dose_logs").select("id, status, scheduled_at, medications(name)").eq("recipient_id", rid).gte("scheduled_at", from),
    user.from("attention_items").select("category, text, source").eq("recipient_id", rid).order("sort_order", { ascending: true }),
    user.from("care_schedule").select("weekday, handover_time").eq("recipient_id", rid),
  ]);
  if (members.error || tasks.error || observations.error || doses.error || attention.error || schedule.error) {
    return json({ error: "read_failed" }, 500);
  }

  const memberName = new Map<string, string>();
  const userName = new Map<string, string>();
  for (const m of members.data ?? []) {
    const name = (m.profiles as unknown as { full_name: string }).full_name;
    memberName.set(m.id, name);
    userName.set(m.user_id, name);
  }

  const completedCount =
    (tasks.data ?? []).filter((t) => t.status === "done" && t.completed_at && t.completed_at >= from).length +
    (doses.data ?? []).filter((d) => d.status === "given").length;

  const lines: string[] = [];
  const known = new Set<string>();
  for (const t of tasks.data ?? []) {
    if (t.status !== "pending") continue;
    lines.push(`[görev ${t.id}] ${t.title} · tür: ${t.type} · zaman: ${local(t.due_at)} · sorumlu: ${t.assignee_id ? memberName.get(t.assignee_id) : "yok"} · ekleyen: ${userName.get(t.created_by) ?? "?"}`);
  }
  for (const o of observations.data ?? []) {
    known.add(o.id);
    lines.push(`[gözlem ${o.id}] ${o.text} · gün: ${o.observed_on} · ekleyen: ${userName.get(o.created_by) ?? "?"}`);
  }
  for (const d of doses.data ?? []) {
    // Given doses are counted above; unmarked ones only matter once their time has passed.
    if (d.status === "given" || (d.status === null && d.scheduled_at > now)) continue;
    known.add(d.id);
    const med = (d.medications as unknown as { name: string } | null)?.name ?? "ilaç";
    lines.push(`[doz ${d.id}] ${med} · ${local(d.scheduled_at)} · durum: ${d.status ?? "işaretlenmedi"}`);
  }

  const receiver = memberName.get(handoff.to_member) ?? "devralan";
  const giver = handoff.from_member ? memberName.get(handoff.from_member) : null;
  const prompt = `Şu an: ${local(now)}
Devreden: ${giver ?? "bilinmiyor"} · Devralan: ${receiver}
Devir zamanı: ${local(handoff.scheduled_at)} · Dönem başlangıcı: ${local(from)}

Kayıtlar:
${lines.length ? lines.join("\n") : "(kayıt yok)"}`;

  let response;
  try {
    response = await anthropic.messages.parse({
      model: MODEL,
      max_tokens: 4096,
      system: SYSTEM,
      messages: [{ role: "user", content: prompt }],
      output_config: { format: zodOutputFormat(Summary) },
    });
  } catch (err) {
    if (err instanceof Anthropic.APIError) return json({ error: "ai_error", status: err.status }, 502);
    throw err;
  }
  if (response.stop_reason === "refusal" || response.stop_reason === "max_tokens" || !response.parsed_output) {
    return json({ error: "ai_unparsed" }, 422);
  }

  const keep = (items: z.infer<typeof Line>[]) =>
    items
      .map((i) => ({ text: i.text, ref_ids: i.ref_ids.filter((id) => known.has(id)) }))
      .filter((i) => i.ref_ids.length > 0);

  const out = response.parsed_output;
  const openWork = (tasks.data ?? [])
    .filter((t) => t.status === "pending")
    .sort((a, b) => (a.due_at ?? "9999").localeCompare(b.due_at ?? "9999"));
  const workLine = (t: { id: string; title: string; due_at: string | null }) => ({
    text: t.due_at ? `${dayLabel(t.due_at, now)} ${local(t.due_at).slice(-5).replace(":", ".")} ${t.title}` : t.title,
    ref_ids: [t.id],
  });
  const summary = {
    headline: headlineFor(handoff.scheduled_at, schedule.data ?? []),
    giver,
    attention: attention.data ?? [],
    completed_count: completedCount,
    pending: openWork.filter((t) => t.assignee_id).map(workLine),
    unowned: openWork.filter((t) => !t.assignee_id).map(workLine),
    notes: keep(out.notes),
    model: MODEL,
  };

  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { error: saveError } = await admin
    .from("handoffs")
    .update({
      summary,
      generated_at: new Date().toISOString(),
      status: handoff.status === "scheduled" ? "opened" : handoff.status,
    })
    .eq("id", handoff_id);
  if (saveError) return json({ error: "save_failed" }, 500);

  return json({ summary });
});
