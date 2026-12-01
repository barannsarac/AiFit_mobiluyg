-- =============================================================
-- AIfit - başlangıç verisi (tekrar çalıştırılabilir)
-- Adlar ve görseller 20261122000000 migration'ı ile uyumludur.
-- Görseller: free-exercise-db (Unlicense), bkz. README_ASSETS.md
-- =============================================================

-- -------------------------------------------------------------
-- 30 temel egzersiz
-- -------------------------------------------------------------
insert into public.exercises (name, muscle_group, equipment, description, image_url) values
  -- Göğüs
  ('Düz Bench Press',          'Göğüs',     'Halter',          'Düz sehpada yatarak halteri göğüs hizasına indirip kontrollü şekilde yukarı it.', 'assets/exercises/bench_press.jpg'),
  ('Eğimli Dambıl Press',      'Göğüs',     'Dambıl',          '30-45° eğimli sehpada dambılları üst göğüs hizasından yukarı it.', 'assets/exercises/incline_dumbbell_press.jpg'),
  ('Dambıl Açış',              'Göğüs',     'Dambıl',          'Düz sehpada kollar hafif bükük, dambılları yay çizerek yanlara açıp kapat.', 'assets/exercises/dumbbell_fly.jpg'),
  ('Şınav',                    'Göğüs',     'Vücut Ağırlığı',  'Gövdeyi düz tutarak göğsü yere yaklaştır ve kollarla geri it.', 'assets/exercises/push_up.jpg'),
  ('Kablo Çapraz Açış',        'Göğüs',     'Kablo',           'Kablo makinesinde kolları önde birleştirerek göğsü sık.', 'assets/exercises/cable_crossover.jpg'),
  -- Sırt
  ('Ölü Kaldırış',             'Sırt',      'Halter',          'Sırt düz, halteri kalça ve bacak gücüyle yerden kaldırıp dik pozisyona gel.', 'assets/exercises/deadlift.jpg'),
  ('Barfiks',                  'Sırt',      'Barfiks Barı',    'Bara asılıp çeneni barın üzerine çıkana kadar kendini yukarı çek.', 'assets/exercises/pull_up.jpg'),
  ('Geniş Tutuş Lat Çekiş',    'Sırt',      'Makine',          'Barı göğsün üst kısmına doğru çek, kürek kemiklerini birbirine yaklaştır.', 'assets/exercises/lat_pulldown.jpg'),
  ('Eğilerek Halter Çekiş',    'Sırt',      'Halter',          'Öne eğilerek halteri karın hizasına çek, sırtı düz tut.', 'assets/exercises/barbell_row.jpg'),
  ('Tek Kol Dambıl Çekiş',     'Sırt',      'Dambıl',          'Bir el ve dizle sehpaya destek al, dambılı kalçaya doğru çek.', 'assets/exercises/one_arm_dumbbell_row.jpg'),
  ('Oturarak Kablo Çekiş',     'Sırt',      'Kablo',           'Dik oturarak tutamağı karnına çek, omuzları geride tut.', 'assets/exercises/seated_cable_row.jpg'),
  -- Omuz
  ('Ayakta Omuz Press',        'Omuz',      'Halter',          'Ayakta halteri omuz hizasından baş üstüne it, karnı sıkı tut.', 'assets/exercises/overhead_press.jpg'),
  ('Dambıl Omuz Press',        'Omuz',      'Dambıl',          'Oturarak dambılları omuz hizasından yukarı it.', 'assets/exercises/dumbbell_shoulder_press.jpg'),
  ('Yana Açış',                'Omuz',      'Dambıl',          'Dambılları yanlardan omuz hizasına kadar kaldır, yavaşça indir.', 'assets/exercises/lateral_raise.jpg'),
  ('Halatla Yüze Çekiş',       'Omuz',      'Kablo',           'Halat tutamağı yüz hizasına çekerek arka omuz ve üst sırtı çalıştır.', 'assets/exercises/face_pull.jpg'),
  -- Biceps
  ('Halterle Kol Bükme',       'Biceps',    'Halter',          'Dirsekleri sabit tutarak halteri omuz hizasına bük.', 'assets/exercises/barbell_curl.jpg'),
  ('Çekiç Tutuş Kol Bükme',    'Biceps',    'Dambıl',          'Avuç içleri birbirine bakacak şekilde dambılları yukarı bük.', 'assets/exercises/hammer_curl.jpg'),
  ('Konsantrasyon Kol Bükme',  'Biceps',    'Dambıl',          'Oturarak dirseği iç bacağa dayayıp tek kolla bükme yap.', 'assets/exercises/concentration_curl.jpg'),
  -- Triceps
  ('Kabloda Triceps İtiş',     'Triceps',   'Kablo',           'Dirsekler gövdeye yakın, kablo barını aşağı doğru it.', 'assets/exercises/triceps_pushdown.jpg'),
  ('Paralel Bar Dips',         'Triceps',   'Paralel Bar',     'Paralel barlarda gövdeyi indirip kollarla yukarı it.', 'assets/exercises/dips.jpg'),
  ('Yatarak Triceps Uzatma',   'Triceps',   'Halter',          'Sehpada yatarak EZ barı alnına doğru indir ve yukarı uzat.', 'assets/exercises/lying_triceps_extension.jpg'),
  -- Bacak
  ('Halterle Squat',           'Bacak',     'Halter',          'Halter omuzda, kalçayı geriye iterek diz hizasının altına çömel ve kalk.', 'assets/exercises/squat.jpg'),
  ('Bacak Presi',              'Bacak',     'Makine',          'Platformu ayaklarla iterek bacakları uzat, kontrollü geri dön.', 'assets/exercises/leg_press.jpg'),
  ('Romen Ölü Kaldırış',       'Bacak',     'Halter',          'Dizler hafif bükük, kalçadan menteşe yaparak halteri baldır ortasına indir.', 'assets/exercises/romanian_deadlift.jpg'),
  ('Dambılla Hamle',           'Bacak',     'Dambıl',          'Dambıllarla öne adım atıp arka diz yere yaklaşana kadar çömel.', 'assets/exercises/walking_lunge.jpg'),
  ('Yatarak Bacak Bükme',      'Bacak',     'Makine',          'Makinede arka bacak kaslarıyla pedi kalçaya doğru bük.', 'assets/exercises/leg_curl.jpg'),
  ('Baldır Kaldırma',          'Bacak',     'Makine',          'Parmak uçlarında yükselerek baldır kaslarını sık.', 'assets/exercises/calf_raise.jpg'),
  -- Karın
  ('Plank',                    'Karın',     'Vücut Ağırlığı',  'Önkollar üzerinde gövdeyi düz bir çizgide sabit tut.', 'assets/exercises/plank.jpg'),
  ('Asılı Bacak Kaldırma',     'Karın',     'Barfiks Barı',    'Bara asılı halde bacakları kalça hizasına kadar kaldır.', 'assets/exercises/hanging_leg_raise.jpg'),
  -- Tüm Vücut (free-exercise-db'de görseli yok -> placeholder)
  ('Burpee',                   'Tüm Vücut', 'Vücut Ağırlığı',  'Çömel, şınav pozisyonuna atla, geri gel ve yukarı sıçra.', null)
on conflict (name) do nothing;

-- -------------------------------------------------------------
-- 4 hazır program
-- -------------------------------------------------------------
insert into public.programs (id, user_id, name, category, target_muscles, duration_min, is_template) values
  ('00000000-0000-4000-a000-000000000001', null, 'Push Day',  'muscle_gain', 'Göğüs, Omuz, Triceps', 50, true),
  ('00000000-0000-4000-a000-000000000002', null, 'Pull Day',  'muscle_gain', 'Sırt, Biceps',         50, true),
  ('00000000-0000-4000-a000-000000000003', null, 'Leg Day',   'muscle_gain', 'Bacak',                55, true),
  ('00000000-0000-4000-a000-000000000004', null, 'Full Body', 'fat_loss',    'Tüm Vücut',            45, true)
on conflict (id) do nothing;

-- -------------------------------------------------------------
-- Program hareketleri
-- -------------------------------------------------------------
insert into public.program_exercises (program_id, exercise_id, sets, reps_min, reps_max, rest_sec, order_index)
select v.program_id::uuid, e.id, v.sets, v.reps_min, v.reps_max, v.rest_sec, v.order_index
from (values
  -- Push Day
  ('00000000-0000-4000-a000-000000000001', 'Düz Bench Press',         4,  8, 10,  90, 1),
  ('00000000-0000-4000-a000-000000000001', 'Eğimli Dambıl Press',     3,  8, 12,  75, 2),
  ('00000000-0000-4000-a000-000000000001', 'Dambıl Omuz Press',       3, 10, 12,  75, 3),
  ('00000000-0000-4000-a000-000000000001', 'Yana Açış',               3, 12, 15,  60, 4),
  ('00000000-0000-4000-a000-000000000001', 'Kabloda Triceps İtiş',    3, 10, 12,  60, 5),
  ('00000000-0000-4000-a000-000000000001', 'Paralel Bar Dips',        3,  8, 12,  60, 6),
  -- Pull Day
  ('00000000-0000-4000-a000-000000000002', 'Ölü Kaldırış',            3,  5,  6, 120, 1),
  ('00000000-0000-4000-a000-000000000002', 'Barfiks',                 3,  6, 10,  90, 2),
  ('00000000-0000-4000-a000-000000000002', 'Eğilerek Halter Çekiş',   3,  8, 10,  90, 3),
  ('00000000-0000-4000-a000-000000000002', 'Geniş Tutuş Lat Çekiş',   3, 10, 12,  60, 4),
  ('00000000-0000-4000-a000-000000000002', 'Halatla Yüze Çekiş',      3, 12, 15,  60, 5),
  ('00000000-0000-4000-a000-000000000002', 'Halterle Kol Bükme',      3, 10, 12,  60, 6),
  ('00000000-0000-4000-a000-000000000002', 'Çekiç Tutuş Kol Bükme',   3, 10, 12,  60, 7),
  -- Leg Day
  ('00000000-0000-4000-a000-000000000003', 'Halterle Squat',          4,  6,  8, 120, 1),
  ('00000000-0000-4000-a000-000000000003', 'Romen Ölü Kaldırış',      3,  8, 10,  90, 2),
  ('00000000-0000-4000-a000-000000000003', 'Bacak Presi',             3, 10, 12,  90, 3),
  ('00000000-0000-4000-a000-000000000003', 'Dambılla Hamle',          3, 10, 12,  60, 4),
  ('00000000-0000-4000-a000-000000000003', 'Yatarak Bacak Bükme',     3, 10, 12,  60, 5),
  ('00000000-0000-4000-a000-000000000003', 'Baldır Kaldırma',         4, 12, 15,  45, 6),
  -- Full Body
  ('00000000-0000-4000-a000-000000000004', 'Halterle Squat',          3, 10, 12,  60, 1),
  ('00000000-0000-4000-a000-000000000004', 'Şınav',                   3, 10, 15,  45, 2),
  ('00000000-0000-4000-a000-000000000004', 'Tek Kol Dambıl Çekiş',    3, 10, 12,  45, 3),
  ('00000000-0000-4000-a000-000000000004', 'Dambıl Omuz Press',       3, 10, 12,  45, 4),
  ('00000000-0000-4000-a000-000000000004', 'Romen Ölü Kaldırış',      3, 10, 12,  60, 5),
  ('00000000-0000-4000-a000-000000000004', 'Burpee',                  3, 10, 15,  45, 6)
) as v(program_id, exercise_name, sets, reps_min, reps_max, rest_sec, order_index)
join public.exercises e on e.name = v.exercise_name
on conflict (program_id, order_index) do nothing;
