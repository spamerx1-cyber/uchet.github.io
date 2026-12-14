-- Стройучёт: снимок схемы базы Supabase (проект uchet), снят 2026-12-10 после migration-v11.
-- Собран из системных каталогов живой базы. Применяется к чистому проекту Supabase целиком
-- (SQL Editor), чтобы получить ту же структуру. Данные сюда не входят.

-- =====================================================================
-- Таблицы
-- =====================================================================

create table public.projects (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  name text not null,
  created_at timestamp with time zone not null default now(),
  budget numeric not null default 0,
  customer_status text not null default 'work'::text,
  customer_paid_at date,
  plan_days numeric not null default 0,
  constraint projects_pkey PRIMARY KEY (id),
  constraint projects_budget_check CHECK ((budget >= (0)::numeric)),
  constraint projects_customer_status_check CHECK ((customer_status = ANY (ARRAY['work'::text, 'handed'::text, 'accepted'::text, 'paid'::text]))),
  constraint projects_plan_days_check CHECK ((plan_days >= (0)::numeric))
);

create table public.houses (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  project_id uuid not null,
  address text not null,
  note text not null default ''::text,
  customer_status text not null default 'work'::text,
  customer_paid_at date,
  plan_days numeric not null default 0,
  created_at timestamp with time zone not null default now(),
  constraint houses_pkey PRIMARY KEY (id),
  constraint houses_customer_status_check CHECK ((customer_status = ANY (ARRAY['work'::text, 'handed'::text, 'accepted'::text, 'paid'::text]))),
  constraint houses_plan_days_check CHECK ((plan_days >= (0)::numeric))
);

create table public.items (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  name text not null,
  unit text not null default 'шт'::text,
  kind text not null default 'material'::text,
  min_stock numeric not null default 0,
  created_at timestamp with time zone not null default now(),
  category text not null default ''::text,
  pack_name text not null default ''::text,
  pack_size numeric not null default 0,
  min_packs numeric not null default 0,
  constraint items_pkey PRIMARY KEY (id),
  constraint items_kind_check CHECK ((kind = ANY (ARRAY['material'::text, 'tool'::text, 'equipment'::text]))),
  constraint items_min_packs_check CHECK ((min_packs >= (0)::numeric)),
  constraint items_min_stock_check CHECK ((min_stock >= (0)::numeric)),
  constraint items_pack_size_check CHECK ((pack_size >= (0)::numeric))
);

create table public.suppliers (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  name text not null,
  phone text not null default ''::text,
  note text not null default ''::text,
  created_at timestamp with time zone not null default now(),
  constraint suppliers_pkey PRIMARY KEY (id)
);

create table public.entries (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  project_id uuid not null,
  item_id uuid not null,
  kind text not null,
  qty numeric not null,
  price numeric not null default 0,
  supplier text not null default ''::text,
  note text not null default ''::text,
  date date not null default CURRENT_DATE,
  created_at timestamp with time zone not null default now(),
  link_id uuid,
  supplier_id uuid,
  payment text not null default ''::text,
  constraint entries_pkey PRIMARY KEY (id),
  constraint entries_kind_check CHECK ((kind = ANY (ARRAY['buy'::text, 'use'::text, 'tin'::text, 'tout'::text]))),
  constraint entries_payment_check CHECK ((payment = ANY (ARRAY[''::text, 'cash'::text, 'transfer'::text, 'account'::text]))),
  constraint entries_price_check CHECK ((price >= (0)::numeric)),
  constraint entries_qty_check CHECK ((qty > (0)::numeric))
);

create table public.events (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  project_id uuid,
  title text not null,
  note text not null default ''::text,
  kind text not null default 'plan'::text,
  event_date date not null default CURRENT_DATE,
  event_time time without time zone,
  remind_days_before integer not null default 0,
  remind_time time without time zone not null default '09:00:00'::time without time zone,
  done boolean not null default false,
  created_at timestamp with time zone not null default now(),
  constraint events_pkey PRIMARY KEY (id),
  constraint events_kind_check CHECK ((kind = ANY (ARRAY['plan'::text, 'delivery'::text, 'payment'::text, 'meeting'::text, 'deadline'::text, 'other'::text]))),
  constraint events_remind_days_before_check CHECK (((remind_days_before >= 0) AND (remind_days_before <= 365)))
);

create table public.employees (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  name text not null,
  "position" text not null default ''::text,
  phone text not null default ''::text,
  pay_type text not null default 'day'::text,
  day_rate numeric not null default 0,
  schedule smallint[] not null default '{1,2,3,4,5}'::smallint[],
  shift_start text not null default ''::text,
  shift_end text not null default ''::text,
  project_id uuid,
  active boolean not null default true,
  note text not null default ''::text,
  created_at timestamp with time zone not null default now(),
  salary numeric not null default 0,
  foreman boolean not null default false,
  constraint employees_pkey PRIMARY KEY (id),
  constraint employees_day_rate_check CHECK ((day_rate >= (0)::numeric)),
  constraint employees_pay_type_check CHECK ((pay_type = ANY (ARRAY['day'::text, 'piece'::text, 'salary'::text]))),
  constraint employees_salary_check CHECK ((salary >= (0)::numeric))
);

create table public.payouts (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  employee_id uuid not null,
  project_id uuid,
  kind text not null,
  date_from date not null,
  date_to date not null,
  weekdays smallint[] not null default '{}'::smallint[],
  days numeric not null default 0,
  rate numeric not null default 0,
  qty numeric not null default 0,
  unit text not null default ''::text,
  amount numeric not null,
  payment text not null default ''::text,
  title text not null default ''::text,
  note text not null default ''::text,
  created_at timestamp with time zone not null default now(),
  salary numeric not null default 0,
  norm_days integer not null default 0,
  absent date[] not null default '{}'::date[],
  house_id uuid,
  constraint payouts_pkey PRIMARY KEY (id),
  constraint payouts_amount_check CHECK ((amount >= (0)::numeric)),
  constraint payouts_kind_check CHECK ((kind = ANY (ARRAY['day'::text, 'salary'::text, 'piece'::text, 'fuel'::text, 'housing'::text, 'other'::text, 'bonus'::text]))),
  constraint payouts_payment_check CHECK ((payment = ANY (ARRAY[''::text, 'cash'::text, 'transfer'::text, 'account'::text]))),
  constraint payouts_values_chk CHECK (((date_to >= date_from) AND (days >= (0)::numeric) AND (rate >= (0)::numeric) AND (qty >= (0)::numeric) AND (salary >= (0)::numeric) AND (norm_days >= 0))) NOT VALID
);

create table public.attendance (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  employee_id uuid not null,
  project_id uuid,
  work_date date not null,
  status text not null,
  rate numeric not null default 0,
  note text not null default ''::text,
  created_at timestamp with time zone not null default now(),
  house_id uuid,
  constraint attendance_employee_id_work_date_key UNIQUE (employee_id, work_date),
  constraint attendance_pkey PRIMARY KEY (id),
  constraint attendance_rate_chk CHECK ((rate >= (0)::numeric)) NOT VALID,
  constraint attendance_status_check CHECK ((status = ANY (ARRAY['worked'::text, 'idle'::text, 'absent'::text, 'sick'::text, 'vacation'::text])))
);

create table public.scope_items (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  project_id uuid not null,
  work_type text not null,
  unit text not null default 'шт'::text,
  plan_qty numeric not null default 0,
  rate numeric not null default 0,
  created_at timestamp with time zone not null default now(),
  house_id uuid not null,
  constraint scope_items_pkey PRIMARY KEY (id),
  constraint scope_items_plan_qty_check CHECK ((plan_qty >= (0)::numeric)),
  constraint scope_items_rate_check CHECK ((rate >= (0)::numeric))
);

create table public.work_logs (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null default auth.uid(),
  project_id uuid not null,
  scope_id uuid not null,
  work_date date not null,
  qty numeric not null,
  participants uuid[] not null default '{}'::uuid[],
  foreman_id uuid,
  note text not null default ''::text,
  created_at timestamp with time zone not null default now(),
  house_id uuid not null,
  rate numeric,
  constraint work_logs_pkey PRIMARY KEY (id),
  constraint work_logs_qty_check CHECK ((qty > (0)::numeric)),
  constraint work_logs_rate_check CHECK ((rate >= (0)::numeric))
);

-- =====================================================================
-- Внешние ключи
-- =====================================================================

alter table public.attendance add constraint attendance_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES public.employees(id);
alter table public.attendance add constraint attendance_house_id_fkey FOREIGN KEY (house_id) REFERENCES public.houses(id) ON DELETE SET NULL;
alter table public.attendance add constraint attendance_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;
alter table public.attendance add constraint attendance_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.employees add constraint employees_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;
alter table public.employees add constraint employees_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.entries add constraint entries_item_id_fkey FOREIGN KEY (item_id) REFERENCES public.items(id) ON DELETE CASCADE;
alter table public.entries add constraint entries_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;
alter table public.entries add constraint entries_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES public.suppliers(id) ON DELETE SET NULL;
alter table public.entries add constraint entries_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.events add constraint events_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;
alter table public.events add constraint events_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.houses add constraint houses_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;
alter table public.houses add constraint houses_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.items add constraint items_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.payouts add constraint payouts_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES public.employees(id);
alter table public.payouts add constraint payouts_house_id_fkey FOREIGN KEY (house_id) REFERENCES public.houses(id) ON DELETE SET NULL;
alter table public.payouts add constraint payouts_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;
alter table public.payouts add constraint payouts_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.projects add constraint projects_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.scope_items add constraint scope_items_house_id_fkey FOREIGN KEY (house_id) REFERENCES public.houses(id) ON DELETE CASCADE;
alter table public.scope_items add constraint scope_items_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;
alter table public.scope_items add constraint scope_items_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.suppliers add constraint suppliers_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.work_logs add constraint work_logs_foreman_id_fkey FOREIGN KEY (foreman_id) REFERENCES public.employees(id) ON DELETE SET NULL;
alter table public.work_logs add constraint work_logs_house_id_fkey FOREIGN KEY (house_id) REFERENCES public.houses(id) ON DELETE CASCADE;
alter table public.work_logs add constraint work_logs_project_id_fkey FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;
alter table public.work_logs add constraint work_logs_scope_id_fkey FOREIGN KEY (scope_id) REFERENCES public.scope_items(id) ON DELETE CASCADE;
alter table public.work_logs add constraint work_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- =====================================================================
-- Индексы
-- =====================================================================

CREATE INDEX attendance_house_idx ON public.attendance USING btree (house_id);
CREATE INDEX attendance_project_idx ON public.attendance USING btree (project_id);
CREATE INDEX attendance_user_date_idx ON public.attendance USING btree (user_id, work_date);
CREATE INDEX employees_user_idx ON public.employees USING btree (user_id);
CREATE INDEX entries_item_id_idx ON public.entries USING btree (item_id);
CREATE INDEX entries_item_project_idx ON public.entries USING btree (project_id, item_id);
CREATE INDEX entries_link_idx ON public.entries USING btree (link_id);
CREATE INDEX entries_user_id_project_id_idx ON public.entries USING btree (user_id, project_id);
CREATE INDEX events_project_idx ON public.events USING btree (project_id);
CREATE INDEX events_user_date_idx ON public.events USING btree (user_id, event_date);
CREATE INDEX houses_project_idx ON public.houses USING btree (project_id);
CREATE INDEX houses_user_idx ON public.houses USING btree (user_id);
CREATE INDEX payouts_employee_idx ON public.payouts USING btree (employee_id);
CREATE INDEX payouts_user_date_idx ON public.payouts USING btree (user_id, date_from);
CREATE INDEX scope_items_house_idx ON public.scope_items USING btree (house_id);
CREATE INDEX scope_items_project_idx ON public.scope_items USING btree (project_id);
CREATE INDEX scope_items_user_idx ON public.scope_items USING btree (user_id);
CREATE UNIQUE INDEX suppliers_user_name_idx ON public.suppliers USING btree (user_id, lower(name));
CREATE INDEX work_logs_house_idx ON public.work_logs USING btree (house_id);
CREATE INDEX work_logs_project_idx ON public.work_logs USING btree (project_id);
CREATE INDEX work_logs_user_idx ON public.work_logs USING btree (user_id);

-- =====================================================================
-- Функции и триггеры
-- =====================================================================

CREATE OR REPLACE FUNCTION public.payouts_no_overlap()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  if new.kind in ('day', 'salary') and exists (
    select 1 from public.payouts p
    where p.employee_id = new.employee_id and p.kind = new.kind and p.id <> new.id
      and p.project_id is not distinct from new.project_id
      and p.date_from <= new.date_to and p.date_to >= new.date_from) then
    raise exception 'Такая выплата за пересекающийся период уже внесена. Проверьте журнал выплат.';
  end if;
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public.work_logs_check_participants()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  if exists (select 1 from unnest(new.participants) as pid
             where not exists (select 1 from public.employees e where e.id = pid and e.user_id = new.user_id)) then
    raise exception 'Участник выработки не найден среди сотрудников';
  end if;
  return new;
end $function$;

CREATE TRIGGER payouts_overlap_chk BEFORE INSERT OR UPDATE ON public.payouts
  FOR EACH ROW EXECUTE FUNCTION public.payouts_no_overlap();
CREATE TRIGGER work_logs_participants_chk BEFORE INSERT OR UPDATE OF participants ON public.work_logs
  FOR EACH ROW EXECUTE FUNCTION public.work_logs_check_participants();

-- =====================================================================
-- Доступ: RLS, политики, права
-- =====================================================================

alter table public.projects enable row level security;
alter table public.houses enable row level security;
alter table public.items enable row level security;
alter table public.suppliers enable row level security;
alter table public.entries enable row level security;
alter table public.events enable row level security;
alter table public.employees enable row level security;
alter table public.payouts enable row level security;
alter table public.attendance enable row level security;
alter table public.scope_items enable row level security;
alter table public.work_logs enable row level security;

grant select, insert, update, delete on
  public.projects, public.houses, public.items, public.suppliers, public.entries, public.events,
  public.employees, public.payouts, public.attendance, public.scope_items, public.work_logs
  to authenticated;
-- В живой базе у роли anon есть права на public.events. Политики пускают только authenticated,
-- так что доступа это не даёт, но право лишнее: здесь оно не воспроизводится.

create policy "own projects" on public.projects for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "own items" on public.items for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "own suppliers" on public.suppliers for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "own employees" on public.employees for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and (project_id is null or exists (select 1 from public.projects p where p.id = employees.project_id and p.user_id = (select auth.uid()))));

create policy "own events" on public.events for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and (project_id is null or exists (select 1 from public.projects p where p.id = events.project_id and p.user_id = (select auth.uid()))));

create policy "own entries" on public.entries for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.projects p where p.id = entries.project_id and p.user_id = (select auth.uid()))
    and exists (select 1 from public.items i where i.id = entries.item_id and i.user_id = (select auth.uid()))
    and (entries.supplier_id is null or exists (select 1 from public.suppliers s where s.id = entries.supplier_id and s.user_id = (select auth.uid()))));

create policy "own houses" on public.houses for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.projects p where p.id = houses.project_id and p.user_id = (select auth.uid())));

create policy "own scope_items" on public.scope_items for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.houses h where h.id = scope_items.house_id
                and h.project_id = scope_items.project_id and h.user_id = (select auth.uid())));

create policy "own work_logs" on public.work_logs for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.houses h where h.id = work_logs.house_id
                and h.project_id = work_logs.project_id and h.user_id = (select auth.uid()))
    and exists (select 1 from public.scope_items s where s.id = work_logs.scope_id
                and s.house_id = work_logs.house_id and s.user_id = (select auth.uid())));

create policy "own attendance" on public.attendance for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = (select auth.uid()))
    and (attendance.project_id is null or exists (select 1 from public.projects p where p.id = attendance.project_id and p.user_id = (select auth.uid())))
    and (attendance.house_id is null or exists (select 1 from public.houses h where h.id = attendance.house_id
                and h.project_id = attendance.project_id and h.user_id = (select auth.uid()))));

create policy "own payouts" on public.payouts for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
    and exists (select 1 from public.employees e where e.id = payouts.employee_id and e.user_id = (select auth.uid()))
    and (payouts.project_id is null or exists (select 1 from public.projects p where p.id = payouts.project_id and p.user_id = (select auth.uid())))
    and (payouts.house_id is null or exists (select 1 from public.houses h where h.id = payouts.house_id
                and h.project_id = payouts.project_id and h.user_id = (select auth.uid()))));

-- =====================================================================
-- Realtime: приложение подписано на изменения всех таблиц
-- =====================================================================

alter publication supabase_realtime add table
  public.projects, public.houses, public.items, public.suppliers, public.entries, public.events,
  public.employees, public.payouts, public.attendance, public.scope_items, public.work_logs;

-- =====================================================================
-- Хранилище: временные файлы отчётов для выгрузки в MAX (папка = id пользователя)
-- =====================================================================

insert into storage.buckets (id, name, public, allowed_mime_types)
values ('reports', 'reports', false,
  array['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','text/calendar','text/calendar;charset=utf-8'])
on conflict (id) do nothing;

-- В живой базе эти три политики продублированы под именами "reports own insert/select/delete".
create policy reports_insert_own on storage.objects for insert to authenticated
  with check (bucket_id = 'reports' and (storage.foldername(name))[1] = (auth.uid())::text);
create policy reports_select_own on storage.objects for select to authenticated
  using (bucket_id = 'reports' and (storage.foldername(name))[1] = (auth.uid())::text);
create policy reports_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'reports' and (storage.foldername(name))[1] = (auth.uid())::text);
