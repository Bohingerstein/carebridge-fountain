// extract-care-info: message → AI proposal (TRD §6.1). Never writes care records;
// the user confirms proposals through the confirm_extraction RPC.
import Anthropic from "npm:@anthropic-ai/sdk";
import { zodOutputFormat } from "npm:@anthropic-ai/sdk/helpers/zod";
import { createClient } from "npm:@supabase/supabase-js@2";

import { type AttentionEntry, type CircleMember, SYSTEM_PROMPT, userPrompt } from "./prompt.ts";
import { Proposal } from "./schema.ts";
import { validateProposal } from "./validate.ts";

const MODEL = "claude-haiku-4-5";

const anthropic = new Anthropic({
  apiKey: Deno.env.get("ANTHROPIC_API_KEY"),
  timeout: 15_000,
});

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

interface RequestBody {
  message_id?: string;
  /** Organizer-only evaluation mode: no database writes. */
  eval?: { recipient_id: string; text: string; now: string };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return json({ error: "unauthorized" }, 401);

  const url = Deno.env.get("SUPABASE_URL")!;
  const userClient = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: auth } = await userClient.auth.getUser();
  if (!auth.user) return json({ error: "unauthorized" }, 401);

  let body: RequestBody;
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }

  // Resolve the message through the user's own rights (RLS = circle membership).
  let recipientId: string;
  let text: string;
  let now = new Date();
  let messageId: string | null = null;

  if (body.eval) {
    const { data: isOrganizer } = await userClient.rpc("is_organizer", { rid: body.eval.recipient_id });
    if (isOrganizer !== true) return json({ error: "forbidden" }, 403);
    recipientId = body.eval.recipient_id;
    text = body.eval.text;
    now = new Date(body.eval.now);
  } else if (body.message_id) {
    const { data: message } = await userClient
      .from("messages")
      .select("id, recipient_id, body")
      .eq("id", body.message_id)
      .maybeSingle();
    if (!message) return json({ error: "message_not_found" }, 404);
    const { data: canWrite } = await userClient.rpc("can_write_care", { rid: message.recipient_id });
    if (canWrite !== true) return json({ error: "forbidden" }, 403);
    recipientId = message.recipient_id;
    text = message.body;
    messageId = message.id;
  } else {
    return json({ error: "message_id_required" }, 400);
  }

  const { data: memberRows, error: membersError } = await userClient
    .from("circle_members")
    .select("id, role, profiles!circle_members_user_id_fkey(full_name)")
    .eq("recipient_id", recipientId);
  if (membersError) return json({ error: "members_unavailable" }, 500);
  const members: CircleMember[] = (memberRows ?? []).map((m) => ({
    member_id: m.id,
    name: (m.profiles as unknown as { full_name: string }).full_name,
    role: m.role,
  }));

  // Current Dikkat Listesi, so the model can update or remove items and skip duplicates.
  const { data: attentionRows, error: attentionError } = await userClient
    .from("attention_items")
    .select("id, category, text")
    .eq("recipient_id", recipientId)
    .order("sort_order", { ascending: true });
  if (attentionError) return json({ error: "attention_unavailable" }, 500);
  const attention: AttentionEntry[] = attentionRows ?? [];

  // Ask Claude for a schema-constrained proposal.
  const started = Date.now();
  let response;
  try {
    response = await anthropic.messages.parse({
      model: MODEL,
      max_tokens: 4096,
      system: SYSTEM_PROMPT,
      messages: [{ role: "user", content: userPrompt(text, members, now, attention) }],
      output_config: { format: zodOutputFormat(Proposal) },
    });
  } catch (err) {
    if (err instanceof Anthropic.RateLimitError) return json({ error: "ai_busy" }, 503);
    if (err instanceof Anthropic.APIConnectionError) return json({ error: "ai_unreachable" }, 503);
    if (err instanceof Anthropic.APIError) return json({ error: "ai_error", status: err.status }, 502);
    throw err;
  }
  const latencyMs = Date.now() - started;

  if (response.stop_reason === "refusal" || response.stop_reason === "max_tokens" || !response.parsed_output) {
    return json({ error: "ai_unparsed", stop_reason: response.stop_reason }, 422);
  }

  const proposal = validateProposal(response.parsed_output, text, members, now, attention);
  const usage = {
    model: MODEL,
    latency_ms: latencyMs,
    input_tokens: response.usage.input_tokens,
    output_tokens: response.usage.output_tokens,
  };

  if (body.eval) return json({ proposal, raw: response.parsed_output, ...usage });

  // Store the proposal only; care tables are written after the user confirms.
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: saved, error: saveError } = await admin
    .from("ai_extractions")
    .insert({
      message_id: messageId,
      recipient_id: recipientId,
      proposal,
      created_by: auth.user.id,
      ...usage,
    })
    .select("id")
    .single();
  if (saveError) return json({ error: "save_failed" }, 500);

  return json({ extraction_id: saved.id, proposal, ...usage });
});
