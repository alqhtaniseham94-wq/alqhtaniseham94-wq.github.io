-- =====================================================================
--  مقعد · الحماية من الغياب + رجوع الطاولة بعد مهلة التأخير
--  يُشغَّل مرة وحدة في Supabase > SQL Editor، بعد schema.sql و security.sql
--  كل القواعد هنا تنفَّذ داخل قاعدة البيانات، فما يقدر أحد يتجاوزها من المتصفح.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) حد الغياب لكل مكان: بعد كم مرة "ما حضر" يتقفل الحجز من الرابط (٠ = بدون قفل)
-- ---------------------------------------------------------------------
alter table public.cafes add column if not exists noshow_limit int not null default 4;
do $$ begin
  alter table public.cafes add constraint cafes_noshow_limit_chk check (noshow_limit between 0 and 20);
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------
-- 2) سجل رفع القفل: صاحب المكان يقدر يسامح رقم، فيبدأ العد من جديد
--    الجدول مقفل تماماً (RLS بدون سياسات)، ويُقرأ ويُكتب من داخل الدوال فقط
-- ---------------------------------------------------------------------
create table if not exists public.noshow_forgive (
  cafe_id     uuid not null references public.cafes(id) on delete cascade,
  phone       text not null,
  forgiven_at timestamptz not null default now(),
  primary key (cafe_id, phone)
);
alter table public.noshow_forgive enable row level security;
revoke all on public.noshow_forgive from public;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    revoke all on public.noshow_forgive from anon, authenticated;
  end if;
end $$;

-- عدد مرات "ما حضر" لرقم في مكان: آخر ١٨٠ يوم، وبعد آخر رفع قفل
create or replace function public._noshow_count(p_cafe uuid, p_phone text) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from bookings b
  where b.cafe_id = p_cafe and b.phone = p_phone and b.status = 'noshow'
    and b.start_at > now() - interval '180 days'
    and b.start_at > coalesce((select f.forgiven_at from noshow_forgive f
                               where f.cafe_id = p_cafe and f.phone = p_phone), '-infinity'::timestamptz)
$$;
revoke all on function public._noshow_count(uuid, text) from public;

-- ---------------------------------------------------------------------
-- 3) القفل: أي حجز جديد من الرابط يُرفض لو الرقم وصل الحد
--    الرسالة عامة، وما تكشف عدد المرات ولا أي بيانات ثانية
-- ---------------------------------------------------------------------
create or replace function public._no_show_block() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_limit int;
begin
  if new.source <> 'link' or new.phone is null then return new; end if;   -- حجوزات الموظف ما تتقفل
  select c.noshow_limit into v_limit from cafes c where c.id = new.cafe_id;
  if coalesce(v_limit, 0) > 0 and public._noshow_count(new.cafe_id, new.phone) >= v_limit then
    raise exception 'NOSHOW_BLOCKED';
  end if;
  return new;
end $$;

drop trigger if exists bookings_noshow on public.bookings;
create trigger bookings_noshow before insert on public.bookings
for each row execute function public._no_show_block();

-- ---------------------------------------------------------------------
-- 4) دوال صاحب المكان (لازم يكون مسجل دخول)
-- ---------------------------------------------------------------------
-- عدد مرات الغياب لأرقام حجوزات اليوم (عشان اللوحة تنبه الموظف)
create or replace function public.owner_noshow(p_phones text[])
returns table (phone text, misses int, blocked boolean)
language plpgsql stable security definer set search_path = public as $$
declare c cafes;
begin
  select * into c from cafes where owner_id = auth.uid() limit 1;
  if not found then raise exception 'NOT_OWNER'; end if;
  return query
    select p, public._noshow_count(c.id, p), c.noshow_limit > 0 and public._noshow_count(c.id, p) >= c.noshow_limit
    from unnest(p_phones[1:200]) as p                  -- حد أعلى ٢٠٠ رقم في الطلب
    where p ~ '^05[0-9]{8}$' and public._noshow_count(c.id, p) > 0;
end $$;

-- رفع القفل عن رقم
create or replace function public.forgive_noshow(p_phone text)
returns boolean
language plpgsql volatile security definer set search_path = public as $$
declare c cafes; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  select * into c from cafes where owner_id = auth.uid() limit 1;
  if not found then raise exception 'NOT_OWNER'; end if;
  if v_phone like '966%' then v_phone := '0' || substr(v_phone, 4); end if;
  if v_phone !~ '^05[0-9]{8}$' then raise exception 'BAD_PHONE'; end if;
  insert into noshow_forgive (cafe_id, phone, forgiven_at) values (c.id, v_phone, now())
  on conflict (cafe_id, phone) do update set forgiven_at = excluded.forgiven_at;
  return true;
end $$;

revoke all on function public.owner_noshow(text[])   from public;
revoke all on function public.forgive_noshow(text)    from public;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    revoke all on function public.owner_noshow(text[]) from anon;
    revoke all on function public.forgive_noshow(text)  from anon;
    revoke all on function public._noshow_count(uuid, text) from anon, authenticated;
    grant execute on function public.owner_noshow(text[]) to authenticated;
    grant execute on function public.forgive_noshow(text)  to authenticated;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5) رجوع الطاولة: الحجز اللي تعدّى مهلة التأخير وما وصل صاحبه، ما يحسب على الطاولة
--    نفس الدالتين الأصليتين، والتغيير الوحيد شرط "الحجز الحي"
-- ---------------------------------------------------------------------
create or replace function public.get_availability(p_slug text, p_from date, p_to date)
returns table (night date, type_id text, start_at timestamptz, end_at timestamptz)
language sql stable security definer set search_path = public as $$
  select b.night, b.type_id, b.start_at, b.end_at
  from bookings b join cafes c on c.id = b.cafe_id
  where c.slug = p_slug and b.night between p_from - 1 and p_to
    and (b.status = 'arrived'
         or (b.status = 'booked' and now() <= b.start_at + make_interval(mins => c.grace_minutes)))
$$;

create or replace function public.create_booking(
  p_slug text, p_night date, p_time time, p_type text, p_people int, p_name text, p_phone text)
returns json
language plpgsql volatile security definer set search_path = public, extensions as $$
declare
  c        cafes;
  t        jsonb;
  is_owner boolean;
  v_phone  text := nullif(regexp_replace(coalesce(p_phone,''), '\D', '', 'g'), '');
  v_start  timestamptz; v_end timestamptz;
  v_taken  int; v_code text; v_token text;
begin
  select * into c from cafes where slug = p_slug;
  if not found then raise exception 'NOT_FOUND'; end if;
  is_owner := coalesce(c.owner_id = auth.uid(), false);   -- coalesce مهم: بدون دخول تكون القيمة null

  select x into t from jsonb_array_elements(c.types) x where x->>'id' = p_type;
  if t is null or (t->>'cap')::int <= 0 then raise exception 'BAD_TYPE'; end if;

  if v_phone like '966%' then v_phone := '0' || substr(v_phone, 4); end if;
  if length(trim(coalesce(p_name,''))) not between 2 and 60 then raise exception 'BAD_NAME'; end if;
  if not is_owner and (v_phone is null or v_phone !~ '^05[0-9]{8}$') then raise exception 'BAD_PHONE'; end if;
  if p_people < 1 or p_people > (case when is_owner then 50 else c.max_group end) then raise exception 'BAD_PEOPLE'; end if;
  if not public._valid_slot(c, p_time) then raise exception 'BAD_TIME'; end if;
  if not is_owner and (p_night = any(c.closed_dates)) then raise exception 'CLOSED'; end if;
  if not is_owner and (p_night < public._tonight(c) or p_night > public._tonight(c) + 6) then raise exception 'BAD_DATE'; end if;

  select w_start, w_end into v_start, v_end from public._window(c, p_night, p_time, (t->>'dur')::int);
  v_taken := case when is_owner then -30 else 10 end;   -- العميل: قبل الموعد بـ ١٠ دقائق على الأقل
  if v_start < now() + make_interval(mins => v_taken) then raise exception 'PAST'; end if;

  -- قفل لحظي: طلبين على نفس الكوفي ونفس النوع ونفس الليلة ينتظرون بعض
  perform pg_advisory_xact_lock(hashtext(c.id::text || p_night::text || p_type));

  -- الحجوزات الحية فقط: وصل صاحبها، أو لسا ما تعدّت مهلة التأخير
  select count(*) into v_taken from bookings b
  where b.cafe_id = c.id and b.type_id = p_type
    and (b.status = 'arrived'
         or (b.status = 'booked' and now() <= b.start_at + make_interval(mins => c.grace_minutes)))
    and b.night between p_night - 1 and p_night + 1
    and b.start_at < v_end and v_start < b.end_at;
  if v_taken >= (t->>'cap')::int then raise exception 'FULL'; end if;

  if not is_owner and (select count(*) from bookings b
      where b.cafe_id = c.id and b.phone = v_phone and b.status = 'booked' and b.end_at > now()) >= 3 then
    raise exception 'TOO_MANY';
  end if;

  loop
    v_code := 'S' || (1000 + floor(random() * 9000))::int;
    exit when not exists (select 1 from bookings b where b.cafe_id = c.id and b.code = v_code
                          and b.night >= public._tonight(c) - 1);
  end loop;
  v_token := encode(gen_random_bytes(12), 'hex');

  insert into bookings (cafe_id, code, token, night, slot_time, start_at, end_at, type_id, people,
                        name, phone, dur_minutes, source)
  values (c.id, v_code, v_token, p_night, p_time, v_start, v_end, p_type, p_people,
          trim(p_name), v_phone, (t->>'dur')::int, case when is_owner then 'manual' else 'link' end);

  return json_build_object('token', v_token, 'code', v_code);
end $$;
