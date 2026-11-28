import { z } from "npm:zod@^4";

/** Item kinds the model may propose (TRD §6.1). */
export const ItemType = z.enum(["appointment", "task", "supply", "observation", "report_deadline"]);

export const ProposalItem = z.object({
  type: ItemType,
  title: z.string().describe("Kısa Türkçe başlık, ör. 'Doktor randevusu', 'İlaç temini'"),
  due_local: z
    .string()
    .nullable()
    .describe("Europe/Istanbul yerel zamanı, 'YYYY-MM-DDTHH:MM' biçiminde; bilinmiyorsa null"),
  assignee_member_id: z.string().nullable().describe("Çember üyeleri listesindeki id; yoksa null"),
  note: z.string().nullable(),
  source_quote: z.string().describe("Mesajdan birebir kopyalanmış ilgili ifade"),
});

export const Proposal = z.object({
  items: z.array(ProposalItem),
  questions: z.array(z.string()).describe("Eksik ya da belirsiz bilgi için kullanıcıya sorulacak kısa sorular"),
});

export type ProposalItem = z.infer<typeof ProposalItem>;
export type Proposal = z.infer<typeof Proposal>;
