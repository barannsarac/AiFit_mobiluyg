-- =============================================================
-- AIfit - başlangıç şeması
-- =============================================================

-- -------------------------------------------------------------
-- Yardımcı: updated_at otomatik güncelleme
-- -------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -------------------------------------------------------------
-- profiles
-- -------------------------------------------------------------
create table public.profiles (
  id                    uuid primary key references auth.users (id) on delete cascade,
  full_name             text,
  avatar_url            text,
  birth_date            date,
  height_cm             numeric(5, 1) check (height_cm is null or height_cm between 50 and 260),
  weight_kg             numeric(5, 1) check (weight_kg is null or weight_kg between 20 and 400),
  gender                text check (gender in ('male', 'female', 'other')),
  goal                  text check (goal in ('muscle_gain', 'fat_loss', 'general')),
  level                 text check (level in ('beginner', 'intermediate', 'advanced')),
  daily_calorie_goal    integer check (daily_calorie_goal is null or daily_calorie_goal > 0),
  protein_goal_g        integer check (protein_goal_g is null or protein_goal_g >= 0),
  carb_goal_g           integer check (carb_goal_g is null or carb_goal_g >= 0),
  fat_goal_g            integer check (fat_goal_g is null or fat_goal_g >= 0),
  water_goal_ml         integer check (water_goal_ml is null or water_goal_ml >= 0),
  weekly_workout_goal   integer not null default 4 check (weekly_workout_goal between 0 and 7),
  is_premium            boolean not null default false,
  onboarding_completed  boolean not null default false,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Yeni kullanıcı kaydolunca otomatik profil satırı
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- -------------------------------------------------------------
-- exercises (herkese açık katalog)
-- -------------------------------------------------------------
create table public.exercises (
  id            uuid primary key default gen_random_uuid(),
  name          text not null unique,
  muscle_group  text not null,
  equipment     text,
  description   text,
  image_url     text,
  created_at    timestamptz not null default now()
);

create index exercises_muscle_group_idx on public.exercises (muscle_group);

-- -------------------------------------------------------------
-- programs
-- -------------------------------------------------------------
create table public.programs (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid references auth.users (id) on delete cascade,
  name            text not null,
  category        text not null default 'general'
                  check (category in ('muscle_gain', 'fat_loss', 'general')),
  target_muscles  text,
  duration_min    integer check (duration_min is null or duration_min > 0),
  image_url       text,
  is_template     boolean not null default false,
  created_at      timestamptz not null default now(),
  -- Hazır programların sahibi yoktur; kullanıcı programlarının sahibi olmalıdır.
  constraint programs_owner_chk check (
    (is_template and user_id is null) or (not is_template and user_id is not null)
  )
);

create index programs_user_id_idx on public.programs (user_id);
create index programs_template_idx on public.programs (is_template) where is_template;

-- -------------------------------------------------------------
-- program_exercises
-- -------------------------------------------------------------
create table public.program_exercises (
  id           uuid primary key default gen_random_uuid(),
  program_id   uuid not null references public.programs (id) on delete cascade,
  exercise_id  uuid not null references public.exercises (id) on delete restrict,
  sets         integer not null default 3 check (sets > 0),
  reps_min     integer not null default 8 check (reps_min > 0),
  reps_max     integer not null default 12,
  rest_sec     integer not null default 60 check (rest_sec >= 0),
  order_index  integer not null default 0,
  constraint program_exercises_reps_chk check (reps_max >= reps_min),
  constraint program_exercises_order_uq unique (program_id, order_index)
);

create index program_exercises_exercise_id_idx on public.program_exercises (exercise_id);

-- -------------------------------------------------------------
-- workout_logs
-- -------------------------------------------------------------
create table public.workout_logs (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null default auth.uid() references auth.users (id) on delete cascade,
  program_id       uuid references public.programs (id) on delete set null,
  started_at       timestamptz not null default now(),
  finished_at      timestamptz,
  duration_min     integer check (duration_min is null or duration_min >= 0),
  calories_burned  integer check (calories_burned is null or calories_burned >= 0),
  created_at       timestamptz not null default now()
);

create index workout_logs_user_started_idx on public.workout_logs (user_id, started_at desc);

-- -------------------------------------------------------------
-- set_logs
-- -------------------------------------------------------------
create table public.set_logs (
  id              uuid primary key default gen_random_uuid(),
  workout_log_id  uuid not null references public.workout_logs (id) on delete cascade,
  exercise_id     uuid not null references public.exercises (id) on delete restrict,
  set_number      integer not null check (set_number > 0),
  reps            integer check (reps is null or reps >= 0),
  weight_kg       numeric(6, 2) check (weight_kg is null or weight_kg >= 0),
  completed       boolean not null default false,
  created_at      timestamptz not null default now()
);

create index set_logs_workout_log_idx on public.set_logs (workout_log_id);
create index set_logs_exercise_idx on public.set_logs (exercise_id);

-- -------------------------------------------------------------
-- meals
-- -------------------------------------------------------------
create table public.meals (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name        text not null,
  -- breakfast = kahvaltı, lunch = öğle, dinner = akşam, snack = ara öğün
  meal_type   text not null check (meal_type in ('breakfast', 'lunch', 'dinner', 'snack')),
  calories    integer not null default 0 check (calories >= 0),
  protein_g   numeric(6, 1) not null default 0 check (protein_g >= 0),
  carb_g      numeric(6, 1) not null default 0 check (carb_g >= 0),
  fat_g       numeric(6, 1) not null default 0 check (fat_g >= 0),
  amount_g    numeric(7, 1) check (amount_g is null or amount_g >= 0),
  eaten_at    timestamptz not null default now(),
  created_at  timestamptz not null default now()
);

create index meals_user_eaten_idx on public.meals (user_id, eaten_at desc);

-- -------------------------------------------------------------
-- water_logs
-- -------------------------------------------------------------
create table public.water_logs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  amount_ml  integer not null check (amount_ml > 0),
  logged_at  timestamptz not null default now()
);

create index water_logs_user_logged_idx on public.water_logs (user_id, logged_at desc);

-- -------------------------------------------------------------
-- weight_logs
-- -------------------------------------------------------------
create table public.weight_logs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  weight_kg  numeric(5, 1) not null check (weight_kg between 20 and 400),
  logged_at  timestamptz not null default now()
);

create index weight_logs_user_logged_idx on public.weight_logs (user_id, logged_at desc);

-- -------------------------------------------------------------
-- body_measurements
-- -------------------------------------------------------------
create table public.body_measurements (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  waist_cm   numeric(5, 1) check (waist_cm is null or waist_cm > 0),
  chest_cm   numeric(5, 1) check (chest_cm is null or chest_cm > 0),
  arm_cm     numeric(5, 1) check (arm_cm is null or arm_cm > 0),
  hip_cm     numeric(5, 1) check (hip_cm is null or hip_cm > 0),
  logged_at  timestamptz not null default now()
);

create index body_measurements_user_logged_idx on public.body_measurements (user_id, logged_at desc);

-- -------------------------------------------------------------
-- chat_messages
-- -------------------------------------------------------------
create table public.chat_messages (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  role        text not null check (role in ('user', 'model')),
  content     text not null,
  created_at  timestamptz not null default now()
);

create index chat_messages_user_created_idx on public.chat_messages (user_id, created_at desc);

-- =============================================================
-- Row Level Security
-- =============================================================
alter table public.profiles          enable row level security;
alter table public.exercises         enable row level security;
alter table public.programs          enable row level security;
alter table public.program_exercises enable row level security;
alter table public.workout_logs      enable row level security;
alter table public.set_logs          enable row level security;
alter table public.meals             enable row level security;
alter table public.water_logs        enable row level security;
alter table public.weight_logs       enable row level security;
alter table public.body_measurements enable row level security;
alter table public.chat_messages     enable row level security;

-- profiles: yalnızca kendi profili (satır trigger ile oluşturulur)
create policy "profiles_select_own" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Kullanıcıların is_premium alanını kendilerinin değiştirmesini engelle
-- (yalnızca service_role / sunucu tarafı değiştirebilir)
create or replace function public.protect_profile_premium()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user in ('authenticated', 'anon') then
    new.is_premium := old.is_premium;
  end if;
  return new;
end;
$$;

create trigger profiles_protect_premium
  before update on public.profiles
  for each row execute function public.protect_profile_premium();

-- exercises: giriş yapmış herkes okuyabilir
create policy "exercises_select_authenticated" on public.exercises
  for select to authenticated using (true);

-- programs: hazır programlar herkese, kişisel programlar sahibine
create policy "programs_select" on public.programs
  for select to authenticated
  using (is_template or (select auth.uid()) = user_id);
create policy "programs_insert_own" on public.programs
  for insert to authenticated
  with check ((select auth.uid()) = user_id and not is_template);
create policy "programs_update_own" on public.programs
  for update to authenticated
  using ((select auth.uid()) = user_id and not is_template)
  with check ((select auth.uid()) = user_id and not is_template);
create policy "programs_delete_own" on public.programs
  for delete to authenticated
  using ((select auth.uid()) = user_id and not is_template);

-- program_exercises: bağlı olduğu program üzerinden yetki
create policy "program_exercises_select" on public.program_exercises
  for select to authenticated
  using (exists (
    select 1 from public.programs p
    where p.id = program_id
      and (p.is_template or p.user_id = (select auth.uid()))
  ));
create policy "program_exercises_insert_own" on public.program_exercises
  for insert to authenticated
  with check (exists (
    select 1 from public.programs p
    where p.id = program_id and p.user_id = (select auth.uid()) and not p.is_template
  ));
create policy "program_exercises_update_own" on public.program_exercises
  for update to authenticated
  using (exists (
    select 1 from public.programs p
    where p.id = program_id and p.user_id = (select auth.uid()) and not p.is_template
  ))
  with check (exists (
    select 1 from public.programs p
    where p.id = program_id and p.user_id = (select auth.uid()) and not p.is_template
  ));
create policy "program_exercises_delete_own" on public.program_exercises
  for delete to authenticated
  using (exists (
    select 1 from public.programs p
    where p.id = program_id and p.user_id = (select auth.uid()) and not p.is_template
  ));

-- set_logs: bağlı olduğu workout_log üzerinden yetki
create policy "set_logs_all_own" on public.set_logs
  for all to authenticated
  using (exists (
    select 1 from public.workout_logs w
    where w.id = workout_log_id and w.user_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.workout_logs w
    where w.id = workout_log_id and w.user_id = (select auth.uid())
  ));

-- user_id sütunu olan tablolar: yalnızca kendi satırları
do $$
declare
  t text;
begin
  foreach t in array array[
    'workout_logs', 'meals', 'water_logs', 'weight_logs',
    'body_measurements', 'chat_messages'
  ]
  loop
    execute format(
      'create policy %I on public.%I for all to authenticated
         using ((select auth.uid()) = user_id)
         with check ((select auth.uid()) = user_id)',
      t || '_all_own', t
    );
  end loop;
end;
$$;
