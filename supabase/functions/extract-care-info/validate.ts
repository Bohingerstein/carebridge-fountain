import type { AttentionEntry, CircleMember } from "./prompt.ts";
import type { Proposal, ProposalItem } from "./schema.ts";

export interface ValidatedItem extends Omit<ProposalItem, "due_local"> {
  /** ISO-8601 with +03:00 offset, or null. */
  due_at: string | null;
}

export interface ValidatedProposal {
  items: ValidatedItem[];
  questions: string[];
}

const LOCAL = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/;

/** Wording the attention title may add around the user's own words. */
const ATTENTION_WORDS = new Set(
  ["yok", "yasak", "yenmeli", "yenmemeli", "kısıtlı", "alerjisi", "alerji", "verilmez", "birlikte", "azaltılmalı", "dikkat", "yesin", "yemesin"]
    .map((w) => w.normalize("NFKD").replace(/\p{M}/gu, "")),
);
const PAST_GRACE_MS = 60 * 60 * 1000;

/**
 * Locale-free comparison key: the Edge runtime's ICU data may not include tr-TR,
 * so decompose, drop combining marks (İ → I), lowercase, keep letters and digits only.
 */
const normalize = (s: string) =>
  s.normalize("NFKD").replace(/\p{M}/gu, "").toLowerCase().replace(/[^\p{L}\p{N}]+/gu, " ").trim();

/**
 * Server-side checks from TRD §6.1. The model's output is never trusted as is:
 * - assignee must be a member of this circle, otherwise null
 * - source_quote must appear in the message, otherwise the item is dropped
 * - due time must parse and not be in the past, otherwise it becomes a question
 * - observations never carry a time or an assignee
 */
export function validateProposal(
  proposal: Proposal,
  message: string,
  members: CircleMember[],
  now: Date,
  attention: AttentionEntry[] = [],
): ValidatedProposal {
  const memberIds = new Set(members.map((m) => m.member_id));
  const haystack = normalize(message);
  const questions = [...proposal.questions];
  const items: ValidatedItem[] = [];

  const mentionsDoctor = /\b(doktor|hekim|dr)\b/u.test(haystack);
  const messageWords = haystack.split(" ");
  const byId = new Map(attention.map((a) => [a.id, a]));
  const touched = new Set<string>();
  const prefix = (w: string) => w.slice(0, Math.min(4, w.length));
  const inWords = (pool: string[]) => (w: string) => pool.some((h) => h.startsWith(prefix(w)));
  const keyWords = (s: string) => normalize(s).split(" ").filter((w) => w.length >= 3 && !ATTENTION_WORDS.has(w));

  for (const item of proposal.items) {
    const quote = normalize(item.source_quote);
    if (!quote || !haystack.includes(quote)) continue;
    const { due_local: _due, ...rest } = item;
    const source = item.attention_source === "doctor" && mentionsDoctor ? "doctor" : "family";

    if (item.type === "attention") {
      // Every meaningful word of the title must come from the message, so the
      // model cannot add a food, drug or allergy of its own.
      const words = normalize(item.title).split(" ").filter((w) => w.length >= 3);
      const fromMessage = inWords(messageWords);
      const grounded = words.some(fromMessage) && words.every((w) => fromMessage(w) || ATTENTION_WORDS.has(w));
      if (!grounded) continue;
      // Already on the list: no duplicate.
      const keys = keyWords(item.title);
      const duplicate = keys.length > 0 &&
        attention.some((a) => keys.every(inWords(normalize(a.text).split(" "))));
      if (duplicate) continue;
      items.push({
        ...rest,
        due_at: null,
        assignee_member_id: null,
        attention_id: null,
        attention_category: item.attention_category ?? "other",
        attention_source: source,
      });
      continue;
    }

    if (item.type === "attention_update" || item.type === "attention_remove") {
      // Only an item that is on the list, once, and only when the message names it.
      const target = item.attention_id ? byId.get(item.attention_id) : undefined;
      if (!target || touched.has(target.id)) continue;
      if (!keyWords(target.text).some(inWords(messageWords))) continue;
      if (item.type === "attention_update") {
        // The new text may only use words of the old item or the message.
        const pool = [...messageWords, ...normalize(target.text).split(" ")];
        const words = normalize(item.title).split(" ").filter((w) => w.length >= 3);
        if (words.length === 0 || !words.every((w) => inWords(pool)(w) || ATTENTION_WORDS.has(w))) continue;
      }
      touched.add(target.id);
      items.push({
        ...rest,
        title: item.type === "attention_remove" ? target.text : item.title,
        note: target.text,
        due_at: null,
        assignee_member_id: null,
        attention_category: item.type === "attention_remove" ? target.category as ValidatedItem["attention_category"] : item.attention_category ?? target.category as ValidatedItem["attention_category"],
        attention_source: item.type === "attention_remove" ? null : source,
      });
      continue;
    }

    const isObservation = item.type === "observation";
    let due_at: string | null = null;
    if (!isObservation && item.due_local && LOCAL.test(item.due_local)) {
      const candidate = `${item.due_local}:00+03:00`;
      if (new Date(candidate).getTime() >= now.getTime() - PAST_GRACE_MS) {
        due_at = candidate;
      } else {
        questions.push(`"${item.title}" için verilen zaman geçmişte görünüyor. Doğru tarihi yazar mısın?`);
      }
    }

    const assignee =
      !isObservation && item.assignee_member_id && memberIds.has(item.assignee_member_id)
        ? item.assignee_member_id
        : null;

    items.push({ ...rest, due_at, assignee_member_id: assignee, attention_id: null, attention_category: null, attention_source: null });
  }

  return { items, questions };
}
