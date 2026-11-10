-- =====================================================================
--  Дозировки по списку клиента (ноябрь 2026).
--
--  • Вписывает мг во флаконе там, где стояло «см. этикетку»
--    (BPC-157 + TB-500, 5-Amino-1MQ, Thymosin Alpha-1, Retatrutide,
--    Cagrilintide, NAD+, Oxytocin).
--  • Исправляет Epitalon и Prostamax: 50 мг вместо 10 мг, Lipo-C — флакон 10 мл.
--  • SS-31, Ipamorelin и MOTS-c — по две дозировки на выбор (варианты).
--    У новой дозировки цена 0 € — впишите её в Админке → Товары,
--    прежде чем включать продажи.
--
--  Обновляет фасовку, состав и строку «Фасовка» в характеристиках
--  на всех трёх языках. Описания не трогает.
--
--  Запустите в Supabase → SQL Editor. Повторный запуск безопасен:
--  варианты добавляются, только если у товара их ещё нет.
-- =====================================================================

-- Строка «Фасовка» в характеристиках: заменить, а если её нет — вставить второй (после «Форма выпуска»)
create or replace function pg_temp.set_pack_spec(specs jsonb, label text, val text)
returns jsonb
language sql
as $$
  select case
    when exists (select 1 from jsonb_array_elements(specs) e where e ->> 'label' = label)
      then (select jsonb_agg(case when e ->> 'label' = label then jsonb_build_object('label', label, 'value', val) else e end order by i)
              from jsonb_array_elements(specs) with ordinality as t(e, i))
    when jsonb_array_length(specs) = 0
      then jsonb_build_array(jsonb_build_object('label', label, 'value', val))
    else (select jsonb_agg(e order by i)
            from (select e, i::numeric as i from jsonb_array_elements(specs) with ordinality as t(e, i)
                  union all
                  select jsonb_build_object('label', label, 'value', val), 1.5) s)
  end
$$;

-- Фасовка, состав и характеристики товара сразу на трёх языках.
-- pack_* — «Флакон · 20 мг»; comp_* — состав целиком: [{ name, amount }]
create or replace function pg_temp.set_dosage(
  p_slug text,
  pack_ru text, pack_en text, pack_ro text,
  comp_ru jsonb, comp_en jsonb, comp_ro jsonb
) returns void
language sql
as $$
  update public.products set
    pack = pack_ru,
    composition = comp_ru,
    specs = pg_temp.set_pack_spec(specs, 'Фасовка', pack_ru),
    translations = translations
      || jsonb_build_object('en', coalesce(translations -> 'en', '{}'::jsonb) || jsonb_build_object(
           'pack', pack_en,
           'composition', comp_en,
           'specs', pg_temp.set_pack_spec(coalesce(translations -> 'en' -> 'specs', '[]'::jsonb), 'Pack', pack_en)))
      || jsonb_build_object('ro', coalesce(translations -> 'ro', '{}'::jsonb) || jsonb_build_object(
           'pack', pack_ro,
           'composition', comp_ro,
           'specs', pg_temp.set_pack_spec(coalesce(translations -> 'ro' -> 'specs', '[]'::jsonb), 'Ambalare', pack_ro)))
  where slug = p_slug;
$$;

-- ---------------------------------------------------------------------
--  Одна дозировка
-- ---------------------------------------------------------------------

select pg_temp.set_dosage('bpc-157-tb-500',
  'Флакон · 20 мг', 'Vial · 20 mg', 'Flacon · 20 mg',
  '[{"name":"BPC-157","amount":"10 мг / флакон"},{"name":"TB-500 (фрагмент тимозина β4)","amount":"10 мг / флакон"}]',
  '[{"name":"BPC-157","amount":"10 mg / vial"},{"name":"TB-500 (thymosin β4 fragment)","amount":"10 mg / vial"}]',
  '[{"name":"BPC-157","amount":"10 mg / flacon"},{"name":"TB-500 (fragment de timozină β4)","amount":"10 mg / flacon"}]');

select pg_temp.set_dosage('5-amino-1mq',
  'Флакон · 20 мг', 'Vial · 20 mg', 'Flacon · 20 mg',
  '[{"name":"5-Amino-1MQ","amount":"20 мг / флакон"}]',
  '[{"name":"5-Amino-1MQ","amount":"20 mg / vial"}]',
  '[{"name":"5-Amino-1MQ","amount":"20 mg / flacon"}]');

select pg_temp.set_dosage('thymosin-alpha-1',
  'Флакон · 5 мг', 'Vial · 5 mg', 'Flacon · 5 mg',
  '[{"name":"Тимозин альфа-1","amount":"5 мг / флакон"}]',
  '[{"name":"Thymosin alpha-1","amount":"5 mg / vial"}]',
  '[{"name":"Timozină alfa-1","amount":"5 mg / flacon"}]');

select pg_temp.set_dosage('retatrutide',
  'Флакон · 50 мг', 'Vial · 50 mg', 'Flacon · 50 mg',
  '[{"name":"Ретатрутид","amount":"50 мг / флакон"}]',
  '[{"name":"Retatrutide","amount":"50 mg / vial"}]',
  '[{"name":"Retatrutidă","amount":"50 mg / flacon"}]');

select pg_temp.set_dosage('cagrilintide',
  'Флакон · 10 мг', 'Vial · 10 mg', 'Flacon · 10 mg',
  '[{"name":"Кагрилинтид","amount":"10 мг / флакон"}]',
  '[{"name":"Cagrilintide","amount":"10 mg / vial"}]',
  '[{"name":"Cagrilintidă","amount":"10 mg / flacon"}]');

select pg_temp.set_dosage('nad-plus',
  'Флакон · 100 мг', 'Vial · 100 mg', 'Flacon · 100 mg',
  '[{"name":"NAD+ (никотинамидадениндинуклеотид)","amount":"100 мг / флакон"}]',
  '[{"name":"NAD+ (nicotinamide adenine dinucleotide)","amount":"100 mg / vial"}]',
  '[{"name":"NAD+ (nicotinamid adenin dinucleotid)","amount":"100 mg / flacon"}]');

select pg_temp.set_dosage('oxytocin',
  'Флакон · 10 мг', 'Vial · 10 mg', 'Flacon · 10 mg',
  '[{"name":"Окситоцин","amount":"10 мг / флакон"}]',
  '[{"name":"Oxytocin","amount":"10 mg / vial"}]',
  '[{"name":"Oxitocină","amount":"10 mg / flacon"}]');

select pg_temp.set_dosage('epitalon',
  'Флакон · 50 мг', 'Vial · 50 mg', 'Flacon · 50 mg',
  '[{"name":"Эпиталон","amount":"50 мг / флакон"}]',
  '[{"name":"Epitalon","amount":"50 mg / vial"}]',
  '[{"name":"Epitalon","amount":"50 mg / flacon"}]');

select pg_temp.set_dosage('prostamax',
  'Флакон · 50 мг', 'Vial · 50 mg', 'Flacon · 50 mg',
  '[{"name":"Простамакс (Lys-Glu-Asp-Pro)","amount":"50 мг / флакон"}]',
  '[{"name":"Prostamax (Lys-Glu-Asp-Pro)","amount":"50 mg / vial"}]',
  '[{"name":"Prostamax (Lys-Glu-Asp-Pro)","amount":"50 mg / flacon"}]');

-- Название: Prostamax (было «ProstaMax»)
update public.products set
  name = 'Простамакс (Prostamax)',
  translations = translations
    || jsonb_build_object('en', coalesce(translations -> 'en', '{}'::jsonb) || '{"name":"Prostamax"}')
    || jsonb_build_object('ro', coalesce(translations -> 'ro', '{}'::jsonb) || '{"name":"Prostamax"}')
where slug = 'prostamax';

-- Lipo-C: во флаконе 10 мл (было «526 мг/мл» — это концентрация, она остаётся в составе на 1 мл)
update public.products set
  pack = 'Флакон · 10 мл',
  specs = pg_temp.set_pack_spec(specs, 'Фасовка', 'Флакон · 10 мл'),
  translations = translations
    || jsonb_build_object('en', coalesce(translations -> 'en', '{}'::jsonb) || jsonb_build_object(
         'pack', 'Vial · 10 ml',
         'specs', pg_temp.set_pack_spec(coalesce(translations -> 'en' -> 'specs', '[]'::jsonb), 'Pack', 'Vial · 10 ml')))
    || jsonb_build_object('ro', coalesce(translations -> 'ro', '{}'::jsonb) || jsonb_build_object(
         'pack', 'Flacon · 10 ml',
         'specs', pg_temp.set_pack_spec(coalesce(translations -> 'ro' -> 'specs', '[]'::jsonb), 'Ambalare', 'Flacon · 10 ml')))
where slug = 'lipo-c';

-- ---------------------------------------------------------------------
--  Две дозировки на выбор. Подпись варианта одна на все языки — «10 mg».
--  Прежняя дозировка получает цену и остаток товара, новая — цену 0 €
--  (впишите в админке) и остаток 10.
-- ---------------------------------------------------------------------

select pg_temp.set_dosage('ss-31',
  'Флакон · 10 или 50 мг', 'Vial · 10 or 50 mg', 'Flacon · 10 sau 50 mg',
  '[{"name":"SS-31 (эламипретид)","amount":"10 или 50 мг / флакон"}]',
  '[{"name":"SS-31 (elamipretide)","amount":"10 or 50 mg / vial"}]',
  '[{"name":"SS-31 (elamipretidă)","amount":"10 sau 50 mg / flacon"}]');

select pg_temp.set_dosage('ipamorelin',
  'Флакон · 5 или 10 мг', 'Vial · 5 or 10 mg', 'Flacon · 5 sau 10 mg',
  '[{"name":"Ипаморелин","amount":"5 или 10 мг / флакон"}]',
  '[{"name":"Ipamorelin","amount":"5 or 10 mg / vial"}]',
  '[{"name":"Ipamorelină","amount":"5 sau 10 mg / flacon"}]');

select pg_temp.set_dosage('mots-c',
  'Флакон · 20 или 30 мг', 'Vial · 20 or 30 mg', 'Flacon · 20 sau 30 mg',
  '[{"name":"MOTS-c","amount":"20 или 30 мг / флакон"}]',
  '[{"name":"MOTS-c","amount":"20 or 30 mg / vial"}]',
  '[{"name":"MOTS-c","amount":"20 sau 30 mg / flacon"}]');

insert into public.product_variants (product_id, label, price, stock, sort)
select p.id, v.label, case when v.current then p.price else 0 end, case when v.current then p.stock else 10 end, v.sort
  from public.products p
  join (values
    ('ss-31',      '10 mg', false, 1),
    ('ss-31',      '50 mg', true,  2),
    ('ipamorelin', '5 mg',  false, 1),
    ('ipamorelin', '10 mg', true,  2),
    ('mots-c',     '20 mg', false, 1),
    ('mots-c',     '30 mg', true,  2)
  ) as v (slug, label, current, sort) on v.slug = p.slug
 where not exists (select 1 from public.product_variants x where x.product_id = p.id);

-- Проверка: фасовка и варианты товаров из списка
select p.slug, p.pack, string_agg(v.label || ' — ' || v.price || ' €, ' || v.stock || ' шт.', '; ' order by v.sort) as variants
  from public.products p
  left join public.product_variants v on v.product_id = p.id
 where p.slug in ('bpc-157-tb-500', 'glow', 'ss-31', 'ipamorelin', '5-amino-1mq', 'thymosin-alpha-1', 'retatrutide',
                  'tirzepatide', 'cagrilintide', 'mots-c', 'nad-plus', 'selank', 'oxytocin', 'ghk-cu', 'semax',
                  'prostamax', 'pt-141', 'lemon-bottle', 'epitalon', 'kisspeptin-10', 'cartalax', 'lipo-c')
 group by p.slug, p.pack, p.sort
 order by p.sort;
