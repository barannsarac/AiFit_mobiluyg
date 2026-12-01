# Görsel Kaynakları ve Lisanslar

## Egzersiz görselleri (`assets/exercises/`)

- **Kaynak:** [free-exercise-db](https://github.com/yuhonas/free-exercise-db) — yuhonas
- **Lisans:** [The Unlicense](https://unlicense.org/) (kamu malı). Ticari kullanım,
  değiştirme ve dağıtım serbesttir; atıf zorunlu değildir, ancak kaynağı burada
  belirtiyoruz.
- **İşlem:** Her hareketin ilk görseli (`exercises/<Hareket>/0.jpg`) indirildi,
  600 px genişliğe küçültüldü ve JPEG kalite 80 ile sıkıştırıldı
  (her dosya < 150 KB; şu an en büyüğü ≈ 45 KB).
- Veritabanında `exercises.image_url` alanı bu dosyalara asset yolu olarak
  bağlanır (ör. `assets/exercises/bench_press.jpg`). Bağlantı
  `supabase/migrations/20261122000000_exercise_images_and_program_rpc.sql`
  içindedir.

| Dosya | AIfit hareketi | free-exercise-db kaydı |
|---|---|---|
| bench_press.jpg | Düz Bench Press | Barbell Bench Press - Medium Grip |
| incline_dumbbell_press.jpg | Eğimli Dambıl Press | Incline Dumbbell Press |
| dumbbell_fly.jpg | Dambıl Açış | Dumbbell Flyes |
| push_up.jpg | Şınav | Pushups |
| cable_crossover.jpg | Kablo Çapraz Açış | Cable Crossover |
| deadlift.jpg | Ölü Kaldırış | Barbell Deadlift |
| pull_up.jpg | Barfiks | Pullups |
| lat_pulldown.jpg | Geniş Tutuş Lat Çekiş | Wide-Grip Lat Pulldown |
| barbell_row.jpg | Eğilerek Halter Çekiş | Bent Over Barbell Row |
| one_arm_dumbbell_row.jpg | Tek Kol Dambıl Çekiş | One-Arm Dumbbell Row |
| seated_cable_row.jpg | Oturarak Kablo Çekiş | Seated Cable Rows |
| overhead_press.jpg | Ayakta Omuz Press | Standing Military Press |
| dumbbell_shoulder_press.jpg | Dambıl Omuz Press | Dumbbell Shoulder Press |
| lateral_raise.jpg | Yana Açış | Side Lateral Raise |
| face_pull.jpg | Halatla Yüze Çekiş | Face Pull |
| barbell_curl.jpg | Halterle Kol Bükme | Barbell Curl |
| hammer_curl.jpg | Çekiç Tutuş Kol Bükme | Hammer Curls |
| concentration_curl.jpg | Konsantrasyon Kol Bükme | Concentration Curls |
| triceps_pushdown.jpg | Kabloda Triceps İtiş | Triceps Pushdown |
| dips.jpg | Paralel Bar Dips | Dips - Triceps Version |
| lying_triceps_extension.jpg | Yatarak Triceps Uzatma | EZ-Bar Skullcrusher |
| squat.jpg | Halterle Squat | Barbell Squat |
| leg_press.jpg | Bacak Presi | Leg Press |
| romanian_deadlift.jpg | Romen Ölü Kaldırış | Romanian Deadlift |
| walking_lunge.jpg | Dambılla Hamle | Dumbbell Lunges |
| leg_curl.jpg | Yatarak Bacak Bükme | Lying Leg Curls |
| calf_raise.jpg | Baldır Kaldırma | Standing Calf Raises |
| plank.jpg | Plank | Plank |
| hanging_leg_raise.jpg | Asılı Bacak Kaldırma | Hanging Leg Raise |

**Burpee** için free-exercise-db'de görsel bulunmadığından uygulama, kas grubuna
göre ikonlu bir gradient placeholder gösterir (`ExerciseImage` widget'ı).

## Uygulama ikonları

Arayüzdeki ikonlar Flutter'ın Material Icons setinden gelir
(Apache License 2.0).
