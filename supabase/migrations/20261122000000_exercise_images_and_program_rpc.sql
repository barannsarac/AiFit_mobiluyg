-- =============================================================
-- AIfit - egzersiz görselleri, Türkçe adlar ve program kaydetme RPC'si
-- =============================================================

-- -------------------------------------------------------------
-- 1) Egzersiz adlarını Türkçeleştir ve görsel yollarını ekle.
--    Görseller: free-exercise-db (Unlicense) -> assets/exercises/
--    Programlar egzersizlere id ile bağlı olduğundan ad değişikliği
--    mevcut programları ve antrenman kayıtlarını etkilemez.
-- -------------------------------------------------------------
update public.exercises as e
set name = v.new_name,
    image_url = v.image_url
from (values
  ('Bench Press',               'Düz Bench Press',            'assets/exercises/bench_press.jpg'),
  ('Eğimli Dambıl Press',       'Eğimli Dambıl Press',        'assets/exercises/incline_dumbbell_press.jpg'),
  ('Dambıl Fly',                'Dambıl Açış',                'assets/exercises/dumbbell_fly.jpg'),
  ('Şınav',                     'Şınav',                      'assets/exercises/push_up.jpg'),
  ('Kablo Crossover',           'Kablo Çapraz Açış',          'assets/exercises/cable_crossover.jpg'),
  ('Deadlift',                  'Ölü Kaldırış',               'assets/exercises/deadlift.jpg'),
  ('Barfiks',                   'Barfiks',                    'assets/exercises/pull_up.jpg'),
  ('Lat Pulldown',              'Geniş Tutuş Lat Çekiş',      'assets/exercises/lat_pulldown.jpg'),
  ('Halter Row',                'Eğilerek Halter Çekiş',      'assets/exercises/barbell_row.jpg'),
  ('Tek Kol Dambıl Row',        'Tek Kol Dambıl Çekiş',       'assets/exercises/one_arm_dumbbell_row.jpg'),
  ('Oturarak Kablo Row',        'Oturarak Kablo Çekiş',       'assets/exercises/seated_cable_row.jpg'),
  ('Ayakta Omuz Press',         'Ayakta Omuz Press',          'assets/exercises/overhead_press.jpg'),
  ('Dambıl Omuz Press',         'Dambıl Omuz Press',          'assets/exercises/dumbbell_shoulder_press.jpg'),
  ('Yana Açış',                 'Yana Açış',                  'assets/exercises/lateral_raise.jpg'),
  ('Face Pull',                 'Halatla Yüze Çekiş',         'assets/exercises/face_pull.jpg'),
  ('Halter Curl',               'Halterle Kol Bükme',         'assets/exercises/barbell_curl.jpg'),
  ('Hammer Curl',               'Çekiç Tutuş Kol Bükme',      'assets/exercises/hammer_curl.jpg'),
  ('Konsantrasyon Curl',        'Konsantrasyon Kol Bükme',    'assets/exercises/concentration_curl.jpg'),
  ('Triceps Pushdown',          'Kabloda Triceps İtiş',       'assets/exercises/triceps_pushdown.jpg'),
  ('Dips',                      'Paralel Bar Dips',           'assets/exercises/dips.jpg'),
  ('Yatarak Triceps Extension', 'Yatarak Triceps Uzatma',     'assets/exercises/lying_triceps_extension.jpg'),
  ('Squat',                     'Halterle Squat',             'assets/exercises/squat.jpg'),
  ('Leg Press',                 'Bacak Presi',                'assets/exercises/leg_press.jpg'),
  ('Romanian Deadlift',         'Romen Ölü Kaldırış',         'assets/exercises/romanian_deadlift.jpg'),
  ('Yürüyen Lunge',             'Dambılla Hamle',             'assets/exercises/walking_lunge.jpg'),
  ('Leg Curl',                  'Yatarak Bacak Bükme',        'assets/exercises/leg_curl.jpg'),
  ('Baldır Kaldırma',           'Baldır Kaldırma',            'assets/exercises/calf_raise.jpg'),
  ('Plank',                     'Plank',                      'assets/exercises/plank.jpg'),
  ('Asılı Bacak Kaldırma',      'Asılı Bacak Kaldırma',       'assets/exercises/hanging_leg_raise.jpg')
  -- 'Burpee' için free-exercise-db'de görsel yok; uygulama placeholder gösterir.
) as v(old_name, new_name, image_url)
where e.name = v.old_name;

-- -------------------------------------------------------------
-- 2) Kullanıcı programını (yeni veya mevcut) hareketleriyle birlikte
--    tek işlemde kaydeder. SECURITY INVOKER: RLS politikaları geçerlidir,
--    kullanıcı yalnızca kendi (hazır olmayan) programını yazabilir.
--
--    p_exercises: [{"exercise_id": "...", "sets": 3, "reps_min": 8,
--                   "reps_max": 12, "rest_sec": 60}, ...]  (sıra = dizi sırası)
-- -------------------------------------------------------------
create or replace function public.save_user_program(
  p_program_id     uuid,
  p_name           text,
  p_category       text,
  p_target_muscles text,
  p_duration_min   integer,
  p_exercises      jsonb
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id  uuid;
begin
  if v_uid is null then
    raise exception 'Oturum açılmamış.' using errcode = '42501';
  end if;
  if coalesce(btrim(p_name), '') = '' then
    raise exception 'Program adı boş olamaz.' using errcode = '22023';
  end if;
  if p_exercises is null
     or jsonb_typeof(p_exercises) <> 'array'
     or jsonb_array_length(p_exercises) = 0 then
    raise exception 'Programda en az bir hareket olmalı.' using errcode = '22023';
  end if;

  if p_program_id is null then
    insert into public.programs
      (user_id, name, category, target_muscles, duration_min, is_template)
    values
      (v_uid, btrim(p_name), p_category, p_target_muscles, p_duration_min, false)
    returning id into v_id;
  else
    update public.programs
    set name           = btrim(p_name),
        category       = p_category,
        target_muscles = p_target_muscles,
        duration_min   = p_duration_min
    where id = p_program_id
      and user_id = v_uid
      and not is_template
    returning id into v_id;

    if v_id is null then
      raise exception 'Program bulunamadı.' using errcode = 'P0002';
    end if;

    -- Sıralama değişmiş olabilir: hareketleri baştan yaz.
    -- (set_logs egzersize bağlıdır, program_exercises'a değil; geçmiş korunur.)
    delete from public.program_exercises where program_id = v_id;
  end if;

  insert into public.program_exercises
    (program_id, exercise_id, sets, reps_min, reps_max, rest_sec, order_index)
  select v_id,
         (x ->> 'exercise_id')::uuid,
         (x ->> 'sets')::integer,
         (x ->> 'reps_min')::integer,
         (x ->> 'reps_max')::integer,
         (x ->> 'rest_sec')::integer,
         t.ord::integer
  from jsonb_array_elements(p_exercises) with ordinality as t(x, ord);

  return v_id;
end;
$$;

revoke execute on function public.save_user_program(uuid, text, text, text, integer, jsonb)
  from public, anon;
grant execute on function public.save_user_program(uuid, text, text, text, integer, jsonb)
  to authenticated;
