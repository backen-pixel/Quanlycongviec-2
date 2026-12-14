-- Kiểm 566: một cách tính "đợt còn thiếu" (trừ dần theo thứ tự đợt, kể cả đợt không hạn) cho cổng, cọc, nhắc, Tổng quan, trang Hạn,
--   Công nợ, Phải thu. Dữ liệu như #413 (vòng thử 10): ba đợt không hạn 45/35/30 tr đã thu 110 tr, đợt 6 tr hạn hôm qua chưa thu.
--   01 QT (quản trị HST) xem tiền · 02 NV (nhân viên, không phụ trách deal) không thấy tiền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005660' || x)::uuid, 'u566' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000566a01', 'h-566', 'H566');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000566c01', '30000000-0000-0000-0000-000000566a01', 'ban566', 'Bán 566');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000005660' || x)::uuid, '30000000-0000-0000-0000-000000566a01', ('00000000-0000-0000-0000-0000005660' || x)::uuid, 'NV 566-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000566001', '10000000-0000-0000-0000-000000566c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000566002', '10000000-0000-0000-0000-000000566c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000566a01', '20000000-0000-0000-0000-000000566001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000566a01' and ma = 'crm';
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t values ('deal', '50000000-0000-0000-0000-000000566b01'), ('hd', '60000000-0000-0000-0000-000000566e01');

insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
values (pg_temp.v('deal'), '30000000-0000-0000-0000-000000566a01', '10000000-0000-0000-0000-000000566c01', pg_temp.v('crm'), pg_temp.v('d1'), 1,
        'Bếp chữ U anh Mười', '20000000-0000-0000-0000-000000566001', '20000000-0000-0000-0000-000000566001');
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values
  (pg_temp.v('deal'), 1, 'Đặt cọc', 45000000, null), (pg_temp.v('deal'), 2, 'Trước giao hàng', 35000000, null),
  (pg_temp.v('deal'), 3, 'Sau nghiệm thu', 30000000, null), (pg_temp.v('deal'), 4, 'Trước giao lần 2', 6000000, current_date - 1);
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien, ngay)
values (pg_temp.v('hd'), '30000000-0000-0000-0000-000000566a01', '10000000-0000-0000-0000-000000566c01', pg_temp.v('deal'), 'hoa_don', 56601, 'thu_mot_phan', 116000000, current_date);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values (pg_temp.v('hd'), 45000000, current_date), (pg_temp.v('hd'), 35000000, current_date),
  (pg_temp.v('hd'), 30000000, current_date);

-- ── Hàm chung + các hàm nội bộ (chạy như máy chủ) ──
do $$ declare v_hom text := to_char(current_date - 1, 'DD/MM/YYYY'); begin
  assert (select array_agg(thieu order by thu_tu) from public.dot_con_thieu(pg_temp.v('deal'))) = array[0, 0, 0, 6000000]::numeric[],
    'dot_con_thieu: ' || (select string_agg(thieu::text, ',' order by thu_tu) from public.dot_con_thieu(pg_temp.v('deal')));
  assert public.thieu_thanh_toan(pg_temp.v('deal')) = format('đợt "Trước giao lần 2" (hạn %s) chưa thu đủ', v_hom), 'cổng';
  assert public.coc_chua_thu(pg_temp.v('deal')) = format('đợt "Trước giao lần 2" (hạn %s) chưa thu đủ', v_hom), 'cọc khi bàn giao (490)';
  assert (select count(*) from public.dot_qua_han_chua_thu() where deal_id = pg_temp.v('deal') and ten = 'Trước giao lần 2') = 1, 'thợ nhắc (482)';
end $$;

-- ── Quản trị: Phải thu, Tổng quan, Công nợ, trang Hạn đều thấy 6 tr quá hạn (trước 566: "Chưa có hạn", 0 quá hạn) ──
select pg_temp.la('00000000-0000-0000-0000-000000566001');
do $$ declare v jsonb; begin
  v := public.ke_toan_phai_thu('10000000-0000-0000-0000-000000566c01') -> 0;
  assert (v ->> 'con_no')::numeric = 6000000 and (v ->> 'd1_30')::numeric = 6000000 and (v ->> 'chua_co_han')::numeric = 0,
    'Phải thu: ' || v::text;
  v := public.tien_cac_du_an('10000000-0000-0000-0000-000000566c01');
  assert (v ->> 'dot_qua_han')::int = 1 and (v ->> 'tien_qua_han')::numeric = 6000000, 'Tổng quan: ' || v::text;
  v := public.ds_chung_tu('10000000-0000-0000-0000-000000566c01', 'hoa_don') -> 0;
  assert (v ->> 'dot_qua_han')::numeric = 6000000 and (v ->> 'dot_han')::date = current_date - 1, 'Công nợ: ' || v::text;
  assert exists (select 1 from public.ds_han_sap_toi('10000000-0000-0000-0000-000000566c01') h where h.loai = 'dot_tt' and h.noi_dung = 'Trước giao lần 2'),
    'trang Hạn có mốc đợt';
end $$;

-- ── Nhân viên không phụ trách: không thấy tiền như cũ (không nới quyền) ──
select pg_temp.la('00000000-0000-0000-0000-000000566002');
do $$ begin
  assert jsonb_array_length(public.ke_toan_phai_thu('10000000-0000-0000-0000-000000566c01')) = 0, 'NV không thấy Phải thu';
  assert coalesce((public.tien_cac_du_an('10000000-0000-0000-0000-000000566c01') ->> 'so_du_an')::int, 0) = 0, 'NV không thấy dự án của người khác';
end $$;
reset role;

-- ── Thu đủ 116 tr → hết thiếu ở mọi nơi ──
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values (pg_temp.v('hd'), 6000000, current_date);
do $$ begin
  assert public.thieu_thanh_toan(pg_temp.v('deal')) is null and public.coc_chua_thu(pg_temp.v('deal')) is null, 'đủ tiền → qua';
  assert not exists (select 1 from public.dot_qua_han_chua_thu() where deal_id = pg_temp.v('deal')), 'không nhắc';
end $$;

-- ── Cọc = đợt đầu theo thứ tự (trước 566: đợt có hạn sớm nhất, đợt cọc không hạn xếp cuối → "Đã thu cọc" sai) ──
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de)
values ('50000000-0000-0000-0000-000000566b02', '30000000-0000-0000-0000-000000566a01', '10000000-0000-0000-0000-000000566c01', pg_temp.v('crm'), pg_temp.v('d1'), 2, 'Deal cọc');
insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han) values
  ('50000000-0000-0000-0000-000000566b02', 1, 'Cọc', 45000000, null), ('50000000-0000-0000-0000-000000566b02', 2, 'Đợt 2', 10000000, current_date + 10);
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_tien, ngay)
values ('60000000-0000-0000-0000-000000566e02', '30000000-0000-0000-0000-000000566a01', '10000000-0000-0000-0000-000000566c01', '50000000-0000-0000-0000-000000566b02', 'hoa_don', 56602, 'thu_mot_phan', 55000000, current_date);
insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values ('60000000-0000-0000-0000-000000566e02', 10000000, current_date);
do $$ begin
  assert (select thieu from public.dot_con_thieu('50000000-0000-0000-0000-000000566b02') order by thu_tu limit 1) = 35000000, 'cọc còn thiếu 35 tr';
  assert public.thieu_thanh_toan('50000000-0000-0000-0000-000000566b02') is null, 'chưa đợt có hạn nào tới hạn → cổng chưa chặn (K1)';
  assert not has_function_privilege('authenticated', 'public.dot_con_thieu(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.dot_con_thieu(uuid)', 'execute'), 'hàm chung nội bộ';
end $$;

rollback;
