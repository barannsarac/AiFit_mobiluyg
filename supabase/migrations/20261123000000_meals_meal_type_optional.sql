-- Basit makro girişi: öğün türü isteğe bağlı.
-- (CHECK kısıtı NULL değeri zaten kabul eder; sadece NOT NULL kaldırılıyor.)
alter table public.meals alter column meal_type drop not null;
