-- Kiểm 590 (T-454 K11): hàm danh sách có trần tường minh (tran + 1 để route báo "đã cắt"), chữ ký + quyền không đổi. ROLLBACK.
begin;
do $$ begin
  assert (select prosrc from pg_proc where oid = 'public.ds_ban_ghi(uuid, uuid, boolean)'::regprocedure) ~ 'limit 5001', 'ds_ban_ghi có trần 5000 + 1';
  assert (select prosrc from pg_proc where oid = 'public.hop_thu(uuid, text, boolean, text, uuid, uuid, text)'::regprocedure) ~ 'limit 101', 'hop_thu có trần 100 + 1';
  assert has_function_privilege('authenticated', 'public.ds_ban_ghi(uuid, uuid, boolean)', 'execute'), 'ds_ban_ghi: authenticated vẫn gọi được';
  assert has_function_privilege('authenticated', 'public.hop_thu(uuid, text, boolean, text, uuid, uuid, text)', 'execute'), 'hop_thu: authenticated vẫn gọi được';
  assert not has_function_privilege('anon', 'public.ds_ban_ghi(uuid, uuid, boolean)', 'execute'), 'ds_ban_ghi: anon vẫn không gọi được';
  assert not has_function_privilege('anon', 'public.hop_thu(uuid, text, boolean, text, uuid, uuid, text)', 'execute'), 'hop_thu: anon vẫn không gọi được';
end $$;
rollback;
