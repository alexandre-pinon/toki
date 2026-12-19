-- Recipe photos: a Member writes under their own Household's path only.
begin;

select plan(5);

insert into storage.objects (bucket_id, name, owner_id)
values ('toki-images', 'd0000000-0000-0000-0000-000000000001/recipes/b0000000-0000-0000-0000-000000000001.jpg', '11111111-1111-1111-1111-111111111111');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "44444444-4444-4444-4444-444444444444", "role": "authenticated"}', true);

select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('toki-images', 'd0000000-0000-0000-0000-000000000001/recipes/intrus.jpg')$$,
  '42501', null, 'Outsider writes no photo under another Household''s path'
);

select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('toki-images', 'recipes/intrus.jpg')$$,
  '42501', null, 'Outsider writes no photo outside a Household path'
);

select set_config('storage.allow_delete_query', 'true', true);

select is_empty(
  $$delete from storage.objects where name = 'd0000000-0000-0000-0000-000000000001/recipes/b0000000-0000-0000-0000-000000000001.jpg' returning id$$,
  'Outsider deletes no photo under another Household''s path'
);

select is_empty(
  $$update storage.objects set name = 'd0000000-0000-0000-0000-000000000004/recipes/vol.jpg' where name = 'd0000000-0000-0000-0000-000000000001/recipes/b0000000-0000-0000-0000-000000000001.jpg' returning id$$,
  'Outsider overwrites no photo under another Household''s path'
);

select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('toki-images', 'd0000000-0000-0000-0000-000000000004/recipes/b0000000-0000-0000-0000-000000000101.jpg')$$,
  'Outsider writes a photo under their own Household''s path'
);

select * from finish();

rollback;
