-- Kiểm 634: tối ưu KHÔNG đổi kết quả.
--   (1) viec_dung_bo mới = phép tính cũ (253, qua loai_bo_cua_ma) trên mọi thẻ × mọi mã giai đoạn × có / không phát sinh; thân mới không còn
--       gọi loai_bo_cua_ma; quyền vẫn đóng.
--   (2) nhac_han_crm có chặn ngày; việc quá hạn đúng ngưỡng vẫn báo quản lý, việc ngoài ngưỡng thì không.
--   (3) có chỉ mục dọn tin 'xong' của tin_vao. ROLLBACK.
begin;

-- phép tính cũ (thân 253) để so
create function pg_temp.cu(p_ban_ghi uuid, p_ma text, p_ps text) returns boolean language sql stable as $$
  select p_ma is null or p_ps is not null or coalesce((
    select lt is null or lv is null or lt = lv
    from (select nullif(public.loai_bo_cua_ma(b.module_id, s.ma_chuan), 'chung') lt, nullif(public.loai_bo_cua_ma(b.module_id, p_ma), 'chung') lv
          from public.ban_ghi b join public.module_buoc s on s.id = b.buoc_id where b.id = p_ban_ghi) x), true);
$$;

-- QL = quản lý · NV = người làm (quản lý là QL)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006220' || x)::uuid, 'u622' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000622a01', 'h-622', 'H622');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000622c01', '30000000-0000-0000-0000-000000622a01', 'ct622', 'Công ty 622');
-- công ty dùng mọi khối → mọi module
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000622c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000622a01' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006220' || x)::uuid, '30000000-0000-0000-0000-000000622a01', ('00000000-0000-0000-0000-0000006220' || x)::uuid, 'NV 622-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, quan_ly_id) values
  ('20000000-0000-0000-0000-000000622001', '10000000-0000-0000-0000-000000622c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000622002', '10000000-0000-0000-0000-000000622c01', 'nhan_vien', '2024-01-01', '20000000-0000-0000-0000-000000622001');

-- mỗi giai đoạn của mỗi module một thẻ (đủ nhóm lead / deal / khách / không chia)
insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id)
select '30000000-0000-0000-0000-000000622a01', '10000000-0000-0000-0000-000000622c01', s.module_id, s.id,
       row_number() over (partition by s.module_id order by s.thu_tu, s.id), 'Thẻ 622 ' || s.ten, '20000000-0000-0000-0000-000000622002'
from public.module_buoc s join public.module m on m.id = s.module_id
where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000622a01';

-- ── (1) viec_dung_bo: bản mới = bản cũ ──
do $$ declare v_lech int; v_tong int; v_dung int; begin
  select count(*) filter (where public.viec_dung_bo(b.id, x.ma, p.ps) is distinct from pg_temp.cu(b.id, x.ma, p.ps)),
         count(*), count(*) filter (where public.viec_dung_bo(b.id, x.ma, p.ps))
  into v_lech, v_tong, v_dung
  from public.ban_ghi b
  cross join lateral (select g.ma_chuan as ma from public.module_buoc g where g.module_id = b.module_id
                      union select null union select 'khong-co-622') x
  cross join (values (null::text), ('ps')) p(ps)
  where b.he_sinh_thai_id = '30000000-0000-0000-0000-000000622a01';
  assert v_tong > 100, 'đủ tổ hợp để so: ' || v_tong;
  assert v_dung > 0 and v_dung < v_tong, 'có cả việc đúng bộ lẫn khác bộ: ' || v_dung || '/' || v_tong;
  assert v_lech = 0, 'viec_dung_bo mới lệch bản cũ ở ' || v_lech || '/' || v_tong || ' tổ hợp';
  -- thẻ không tồn tại: như cũ
  assert public.viec_dung_bo('99999999-0000-0000-0000-000000622999', 'x', null) is not distinct from pg_temp.cu('99999999-0000-0000-0000-000000622999', 'x', null), 'thẻ không tồn tại';
  -- thân mới không còn gọi hàm lồng (lý do chậm); quyền vẫn đóng như 253
  assert (select prosrc !~ 'loai_bo_cua_ma' and prosecdef and provolatile = 's' from pg_proc where oid = 'public.viec_dung_bo(uuid, text, text)'::regprocedure),
    'viec_dung_bo tự tính, không gọi loai_bo_cua_ma';
  assert not has_function_privilege('authenticated', 'public.viec_dung_bo(uuid, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.viec_dung_bo(uuid, text, text)', 'execute'), 'viec_dung_bo không mở';
end $$;

-- ── (2) nhac_han_crm: việc quá hạn đúng ngưỡng báo quản lý; ngoài ngưỡng thì không ──
--   Hai module ngưỡng khác nhau (CRM 2 ngày, Sản xuất 9 ngày) để chặn ngày 634 sai mép trên hay mép dưới đều làm test đỏ.
update public.module set leo_thang_ngay = 2 where he_sinh_thai_id = '30000000-0000-0000-0000-000000622a01' and ma = 'crm';
update public.module set leo_thang_ngay = 9 where he_sinh_thai_id = '30000000-0000-0000-0000-000000622a01' and ma = 'san_xuat';
create temp table v622 (ten text primary key, id uuid, bao boolean);
do $$ declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; r record; v_id uuid; begin
  assert (select position('select max(leo_thang_ngay) from public.module' in prosrc) > 0 from pg_proc where oid = 'public.nhac_han_crm()'::regprocedure), 'nhac_han_crm có chặn ngày 622';
  -- cửa sổ báo của một module: hạn từ (hôm nay − ngưỡng − 7) tới (hôm nay − ngưỡng)
  for r in select * from (values ('crm', 'crm mép trên', 2, true), ('crm', 'crm mép dưới', 9, true), ('crm', 'crm chưa tới', 1, false), ('crm', 'crm quá cũ', 10, false),
                                 ('san_xuat', 'sx mép trên', 9, true), ('san_xuat', 'sx mép dưới', 16, true),
                                 ('san_xuat', 'sx chưa tới', 8, false), ('san_xuat', 'sx quá cũ', 17, false)) x(ma, ten, lui, bao) where x.ma in ('crm', 'san_xuat') loop
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han)
    select b.id, 'Việc 622 ' || r.ten, '20000000-0000-0000-0000-000000622002', v_nay - r.lui
    from public.ban_ghi b join public.module m on m.id = b.module_id
    where b.he_sinh_thai_id = '30000000-0000-0000-0000-000000622a01' and m.ma = r.ma order by b.so limit 1 returning id into v_id;
    insert into v622 values (r.ten, v_id, r.bao);
  end loop;
  perform public.nhac_han_crm();
  for r in select v.ten, v.bao, exists (select 1 from public.nhac_da_gui n where n.doi_tuong_id = v.id and n.loai = 'leo_thang'
                                         and n.nhan_vien_id = '20000000-0000-0000-0000-000000622001') as co from v622 v loop
    assert r.co = r.bao, 'việc "' || r.ten || '": báo quản lý phải là ' || r.bao || ', thực tế ' || r.co;
  end loop;
  assert (select count(*) from v622) = 8, 'đủ 8 việc thử';
end $$;

-- ── (3) chỉ mục dọn tin_vao ──
do $$ begin
  assert exists (select 1 from pg_indexes where schemaname = 'public' and tablename = 'tin_vao' and indexname = 'tin_vao_xong_idx'
                 and indexdef ~ 'tao_luc' and indexdef ~ 'xong'), 'có chỉ mục dọn tin xong';
end $$;

rollback;
