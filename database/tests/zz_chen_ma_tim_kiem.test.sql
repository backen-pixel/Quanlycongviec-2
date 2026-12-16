-- Chèn mã ở ô tìm khách: từ khoá độc chỉ là chữ để so, không đổi câu lệnh, không lộ khách ngoài quyền, bảng còn nguyên. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- N1, N2 = nhân viên công ty A
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000c0e' || x)::uuid, 'ucm' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000c0e01', 'h-cm', 'HCM');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-0000000c0e01', '30000000-0000-0000-0000-0000000c0e01', 'ACM', 'ACM');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000c0e' || x)::uuid, '30000000-0000-0000-0000-0000000c0e01', ('00000000-0000-0000-0000-0000000c0e' || x)::uuid, 'cm-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-0000000c0e01', '10000000-0000-0000-0000-0000000c0e01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-0000000c0e02', '10000000-0000-0000-0000-0000000c0e01', 'nhan_vien', '2024-01-01');

-- N1 tạo 2 khách; N2 tạo 1 khách (N1 không được thấy)
select pg_temp.la('00000000-0000-0000-0000-0000000c0e01');
select public.luu_doi_tac('10000000-0000-0000-0000-0000000c0e01', null, '{"ten": "Anh Nam", "sdt": "0903123456", "email": "nam@x.vn"}');
select public.luu_doi_tac('10000000-0000-0000-0000-0000000c0e01', null, '{"ten": "Chị Lan"}');
select pg_temp.la('00000000-0000-0000-0000-0000000c0e02');
select public.luu_doi_tac('10000000-0000-0000-0000-0000000c0e01', null, '{"ten": "Khách Bí Mật N2"}');

select pg_temp.la('00000000-0000-0000-0000-0000000c0e01');
do $t$
declare
  ct constant uuid := '10000000-0000-0000-0000-0000000c0e01';
  doc text;
  r jsonb;
begin
  assert (public.ds_doi_tac(ct, '', '{}', 0, 50) ->> 'tong')::int = 2, 'mốc: N1 thấy 2 khách của mình';
  foreach doc in array array[
    $q$' or '1'='1$q$, $q$' or 1=1 --$q$, $q$'; delete from public.doi_tac; --$q$, $q$'); drop table public.doi_tac; --$q$,
    $q$\'; select 1; --$q$, $q$Nam' union select * from public.doi_tac --$q$, $q$$$; select 1; $$$q$, E'a\\', $q$"$q$, '{a,b}'
  ] loop
    r := public.ds_doi_tac(ct, doc, '{}', 0, 50);
    assert (r ->> 'tong')::int = 0, format('ds_doi_tac(%L) phải ra 0 khách, ra %s', doc, r ->> 'tong');
    r := public.tim_doi_tac(ct, doc);
    assert jsonb_array_length(r) = 0, format('tim_doi_tac(%L) phải ra 0, ra %s', doc, r);
  end loop;
  -- ký tự đại diện của LIKE chỉ mở rộng khớp TRONG phạm vi được xem, không lộ khách của N2
  r := public.ds_doi_tac(ct, '%', '{}', 0, 50);
  assert (r ->> 'tong')::int = 2, format('"%%" chỉ ra khách N1 thấy được, ra %s', r ->> 'tong');
  assert jsonb_array_length(public.tim_doi_tac(ct, '_')) <= 2, '"_" không lộ khách ngoài quyền';
  assert not exists (select 1 from jsonb_array_elements(public.tim_doi_tac(ct, '%')) x where x ->> 'ten' like '%Bí Mật%'), 'không thấy khách N2';
  -- tìm thường vẫn chạy
  assert jsonb_array_length(public.tim_doi_tac(ct, 'Nam')) = 1, 'tìm "Nam" vẫn ra 1';
end $t$;

reset role;
do $$ begin
  assert to_regclass('public.doi_tac') is not null, 'bảng doi_tac còn nguyên';
  assert (select count(*) from public.doi_tac where cong_ty_id = '10000000-0000-0000-0000-0000000c0e01') = 3, 'không khách nào bị xoá';
end $$;

rollback;
