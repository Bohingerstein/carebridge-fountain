-- CareBridge AI: core schema (TRD §4)

create extension if not exists pgcrypto with schema extensions;

-- Enums ---------------------------------------------------------------------

create type public.member_role as enum ('organizer', 'caregiver', 'viewer');
create type public.attention_category as enum ('avoid', 'allergy', 'no_combine', 'other');
create type public.attention_source as enum ('family', 'doctor');
create type public.message_input as enum ('text', 'voice');
create type public.extraction_status as enum ('proposed', 'confirmed', 'discarded');
create type public.task_type as enum ('task', 'appointment', 'supply', 'report_deadline');
create type public.task_status as enum ('pending', 'done', 'cancelled');
create type public.dose_status as enum ('given', 'not_given', 'skipped');
create type public.handoff_status as enum ('scheduled', 'opened', 'accepted');
create type public.handoff_trigger as enum ('schedule', 'manual');
create type public.notification_type as enum ('missed_dose', 'deadline', 'handoff', 'task_claimed');

-- People and circles ----------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  color text,
  created_at timestamptz not null default now()
);

create table public.care_recipients (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  relation_label text,
  birth_year int check (birth_year between 1900 and 2100),
  blood_type text,
  family_doctor text,
  emergency_phone text,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid()
);

create table public.circle_members (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.member_role not null,
  is_professional boolean not null default false,
  simple_mode boolean not null default false,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid(),
  unique (recipient_id, user_id)
);

create table public.invites (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  code text not null unique check (code ~ '^[0-9]{6}$'),
  role public.member_role not null,
  is_professional boolean not null default false,
  simple_mode boolean not null default false,
  used_by uuid references public.profiles (id),
  used_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid()
);

create table public.attention_items (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  category public.attention_category not null,
  text text not null,
  source public.attention_source not null default 'family',
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid()
);

-- Each row is a handover: on `weekday` at `handover_time`, responsibility passes to `member_id`.
create table public.care_schedule (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  weekday smallint not null check (weekday between 1 and 7),
  handover_time time not null,
  member_id uuid not null references public.circle_members (id) on delete cascade,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid(),
  unique (recipient_id, weekday, handover_time)
);

-- Messages and AI proposals --------------------------------------------------

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  author_id uuid not null references public.profiles (id) default auth.uid(),
  input_type public.message_input not null default 'text',
  body text not null check (length(body) between 1 and 4000),
  created_at timestamptz not null default now()
);

create table public.ai_extractions (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.messages (id) on delete cascade,
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  status public.extraction_status not null default 'proposed',
  proposal jsonb not null,
  model text not null,
  latency_ms int,
  input_tokens int,
  output_tokens int,
  confirmed_by uuid references public.profiles (id),
  confirmed_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

-- Care records ---------------------------------------------------------------

create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  type public.task_type not null default 'task',
  title text not null,
  due_at timestamptz,
  assignee_id uuid references public.circle_members (id) on delete set null,
  status public.task_status not null default 'pending',
  note text,
  source_message_id uuid references public.messages (id) on delete set null,
  ai_generated boolean not null default false,
  confirmed_by uuid references public.profiles (id),
  completed_by uuid references public.profiles (id),
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid()
);

create table public.observations (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  text text not null,
  observed_on date not null default (now() at time zone 'Europe/Istanbul')::date,
  source_message_id uuid references public.messages (id) on delete set null,
  ai_generated boolean not null default false,
  confirmed_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid()
);

create table public.medications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  name text not null,
  dose_text text,
  instructions text,
  times time[] not null default '{}',
  is_critical boolean not null default false,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id) default auth.uid()
);

create table public.dose_logs (
  id uuid primary key default gen_random_uuid(),
  medication_id uuid not null references public.medications (id) on delete cascade,
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  scheduled_at timestamptz not null,
  status public.dose_status,
  marked_by uuid references public.profiles (id),
  marked_at timestamptz,
  note text,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id),
  unique (medication_id, scheduled_at)
);

-- Handoffs, notifications, audit --------------------------------------------

create table public.handoffs (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  from_member uuid references public.circle_members (id) on delete set null,
  to_member uuid not null references public.circle_members (id) on delete cascade,
  scheduled_at timestamptz not null,
  window_start timestamptz not null,
  status public.handoff_status not null default 'scheduled',
  trigger public.handoff_trigger not null default 'schedule',
  summary jsonb,
  generated_at timestamptz,
  accepted_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id),
  unique (recipient_id, to_member, scheduled_at)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  type public.notification_type not null,
  payload jsonb not null default '{}',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.activity_log (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.care_recipients (id) on delete cascade,
  entity text not null,
  entity_id uuid not null,
  action text not null,
  actor_id uuid references public.profiles (id),
  at timestamptz not null default now(),
  diff jsonb
);

-- Indexes ---------------------------------------------------------------------

create index on public.circle_members (user_id);
create index on public.attention_items (recipient_id, sort_order);
create index on public.messages (recipient_id, created_at desc);
create index on public.ai_extractions (message_id);
create index on public.tasks (recipient_id, status, due_at);
create index on public.tasks (assignee_id);
create index on public.observations (recipient_id, observed_on desc);
create index on public.medications (recipient_id) where active;
create index on public.dose_logs (recipient_id, scheduled_at);
create index on public.handoffs (recipient_id, scheduled_at desc);
create index on public.notifications (user_id, created_at desc) where read_at is null;
create index on public.activity_log (recipient_id, entity, entity_id, at);

-- Realtime --------------------------------------------------------------------

alter publication supabase_realtime add table
  public.tasks,
  public.dose_logs,
  public.handoffs,
  public.notifications,
  public.ai_extractions;
