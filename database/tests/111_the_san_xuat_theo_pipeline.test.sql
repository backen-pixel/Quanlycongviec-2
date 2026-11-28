-- Test 111: thân hàm gọi buoc_bat_dau, không còn tự chọn bat_dau. Tự rollback.
begin;
do $$ begin
  if position('buoc_bat_dau' in pg_get_functiondef('public.tao_the_san_xuat'::regproc)) = 0 then raise exception '111: chưa gọi buoc_bat_dau'; end if;
  if position('loai = ''bat_dau''' in pg_get_functiondef('public.tao_the_san_xuat'::regproc)) > 0 then raise exception '111: còn tự chọn bat_dau'; end if;
end $$;
rollback;
