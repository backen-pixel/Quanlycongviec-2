-- Kiểm 604 (T-454 PR-4; nguyên là test 601 của PR-2 cũ) (T-454 hậu kiểm PR #29, mục A.4): người đã đổi công ty của thẻ (giữ dòng Theo dõi chéo, 578) không đọc được hồ sơ khách của
--   công ty nhận qua thẻ đó — bản khách chép, sau khi công ty nhận gộp khách (gop_doi_tac) hay gắn hồ sơ sẵn có (gan_doi_tac); cả qua RLS
--   doi_tac / doi_tac_kenh lẫn chi_tiet_doi_tac. Không siết quá: công ty nhận, quản trị HST, thành viên chéo do quản trị HST thêm (282),
--   người đổi đã khôi phục, người đổi sau đó vào làm ở công ty nhận vẫn đọc như cũ. Chéo công ty: NV C, người đã rời B, quản trị HST.
--   Soát vòng 1 PR-2: cả các hàm trả tên / SĐT / địa chỉ khách theo quyền xem thẻ — thong_tin_lap (địa chỉ), lich_su_kien (khách của deal gốc),
--   chi_tiet_du_an, ds_du_an (tên khách) — cũng không trả hồ sơ của công ty nhận cho người đổi ("CA2b"); quản trị HST cố ý đổi vai người đổi
--   khác Theo dõi (vd. Tham gia) thì người đó đọc như thành viên chéo khác (bước 5b). Dữ liệu giả. Trước 604 (--max 603): đỏ ở "CA1";
--   ở PR-2 cũ trên 2c144fa: đỏ ở "CA2b". Codex vòng 1: qua thẻ con Sản xuất / Lắp đặt lập trước lần đổi (thong_tin_lap, xem_sdt_lenh_lap) — bước 7;
--   trên 2bc580a: đỏ ở "CA7". PR-4 (CHẶN Codex vòng 2): quản lý A lập lệnh lắp MỚI qua RPC tao_the_ldvc từ thẻ Sản xuất cũ sau lần đổi —
--   bước 8; trên bản chép 601 → 604 chưa sửa: đỏ ở "CA8". GHI CHÚ kiem-duyet vòng 2 (ẩn thừa khi deal về lại công ty của thẻ con) — bước 9,
--   trên bản chép chưa sửa: đỏ ở "CA9". Soát vòng 1 PR-4 (chữ hồ sơ khách CHÉP vào thẻ / tin: doi_dia_chi_the_lap, tao_sx_con, doi_ban_giao_sx)
--   — bước 8b; trên ea8e593 đỏ ở "CA11" (4 khối) và "CA10" (2 khối), mỗi khối đỏ riêng khi bỏ các khối trước. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- 01 SALE (A, phụ trách deal) · 02 TG (A, Chịu trách nhiệm deal, sẽ đổi) · 03 QL B (quản trị B) · 04 NV C · 05 QT HST · 06 NV B đã rời B
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006010' || x)::uuid, 'u601' || x || '@t.local' from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000601a01', 'h-601', 'H601');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000601c01', '30000000-0000-0000-0000-000000601a01', 'a601', 'Công ty A 601'),
  ('10000000-0000-0000-0000-000000601c02', '30000000-0000-0000-0000-000000601a01', 'b601', 'Công ty B 601'),
  ('10000000-0000-0000-0000-000000601c03', '30000000-0000-0000-0000-000000601a01', 'c601', 'Công ty C 601');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.khoi k join public.cong_ty c on c.he_sinh_thai_id = k.he_sinh_thai_id
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000601a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006010' || x)::uuid, '30000000-0000-0000-0000-000000601a01', ('00000000-0000-0000-0000-0000006010' || x)::uuid, 'NV 601-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000601001', '10000000-0000-0000-0000-000000601c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000601002', '10000000-0000-0000-0000-000000601c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000601003', '10000000-0000-0000-0000-000000601c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000601004', '10000000-0000-0000-0000-000000601c03', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000601006', '10000000-0000-0000-0000-000000601c02', 'quan_tri', '2024-01-01', current_date - 1);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000601a01', '20000000-0000-0000-0000-000000601005');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- người đang đăng nhập đọc được hồ sơ khách k không: qua RLS bảng doi_tac, doi_tac_kenh và qua chi_tiet_doi_tac
create function pg_temp.doc(k text) returns boolean language sql as $$
  select (select count(*) from public.doi_tac where id = pg_temp.v(k)) > 0
      or (select count(*) from public.doi_tac_kenh where doi_tac_id = pg_temp.v(k)) > 0
      or public.chi_tiet_doi_tac(pg_temp.v(k)) is not null $$;
grant execute on function pg_temp.doc(text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000601a01'), ('a', '10000000-0000-0000-0000-000000601c01'),
  ('b', '10000000-0000-0000-0000-000000601c02'), ('c', '10000000-0000-0000-0000-000000601c03'),
  ('sale', '20000000-0000-0000-0000-000000601001'), ('tg', '20000000-0000-0000-0000-000000601002'), ('qlb', '20000000-0000-0000-0000-000000601003'),
  ('nvc', '20000000-0000-0000-0000-000000601004'), ('qt', '20000000-0000-0000-0000-000000601005'), ('roi_b', '20000000-0000-0000-0000-000000601006');
insert into t select 'crm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'crm';
insert into t select 'd_mo', id from public.module_buoc where pipeline_id = (select id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null)
  and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
do $$ begin assert pg_temp.v('crm') is not null and pg_temp.v('d_mo') is not null
  and exists (select 1 from public.cong_ty_module where cong_ty_id = pg_temp.v('b') and module_id = pg_temp.v('crm')), 'fixture: B dùng CRM'; end $$;

-- khách A (SĐT giả); deal d1 của A gắn khách A, TG Chịu trách nhiệm
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, dia_chi) values
  ('60000000-0000-0000-0000-000000601d01', pg_temp.v('hst'), pg_temp.v('a'), 'Khách 601', '0900000601', '1 Đường Giả 601');
insert into t values ('ka', '60000000-0000-0000-0000-000000601d01');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000601b01', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 41, 'Deal 601 nhầm công ty', pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.v('ka'));
insert into t values ('d1', '50000000-0000-0000-0000-000000601b01');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('d1'), pg_temp.v('tg'), 'chiu_trach_nhiem');
-- công ty B có hồ sơ khách cùng SĐT, ghi chú riêng của B, kèm kênh; tao_luc sớm hơn (trong một giao dịch now() như nhau)
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, ghi_chu, dia_chi, tao_luc) values
  ('60000000-0000-0000-0000-000000601d02', pg_temp.v('hst'), pg_temp.v('b'), 'Khách sẵn có của B', '0900000601', 'Ghi chú riêng của B',
   'Địa chỉ riêng của B 601', now() - interval '1 day');
insert into t values ('kb', '60000000-0000-0000-0000-000000601d02');
insert into public.doi_tac_kenh (doi_tac_id, kenh, tai_khoan, ma, ten_hien_thi) values (pg_temp.v('kb'), 'zalo', 'oa-gia-601', 'zalo-gia-601', 'Khách B (Zalo giả)');
-- deal riêng của B gắn hồ sơ sẵn có
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000601b02', pg_temp.v('hst'), pg_temp.v('b'), pg_temp.v('crm'), pg_temp.v('d_mo'), 7, 'Deal riêng B 601', pg_temp.v('qlb'), pg_temp.v('qlb'), pg_temp.v('kb'));
insert into t values ('db', '50000000-0000-0000-0000-000000601b02');
-- lịch lắp (Sự kiện) của A lập từ d1, TG phụ trách, không gắn khách riêng → khách lấy theo deal gốc (lich_su_kien 257)
insert into t select 'sk', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'su_kien';
insert into t select 'sk_dau', id from public.module_buoc where module_id = pg_temp.v('sk') and dang_hoat_dong order by thu_tu limit 1;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, han_chot) values
  ('50000000-0000-0000-0000-000000601b03', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('sk'), pg_temp.v('sk_dau'), 1, 'Lịch lắp 601', pg_temp.v('tg'), pg_temp.v('tg'), current_date);
insert into t values ('ev', '50000000-0000-0000-0000-000000601b03');
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (pg_temp.v('d1'), pg_temp.v('ev'), 'tay:su_kien', null, 'tom_tat');
-- hồ sơ khách người đang đăng nhập nhận qua các hàm theo quyền xem thẻ: địa chỉ (thong_tin_lap d1), khách của lịch lắp (lich_su_kien của A),
-- tên khách của dự án (chi_tiet_du_an d1, ds_du_an của công ty đang giữ d1) — gộp thành một chuỗi để dò; hàm báo lỗi (không có quyền) thì bỏ qua
create function pg_temp.qua_the() returns text language plpgsql as $$
declare v text := ''; v_ct uuid := (select cong_ty_id from public.ban_ghi where id = pg_temp.v('d1'));
begin
  begin v := v || coalesce(public.thong_tin_lap(pg_temp.v('d1'))::text, ''); exception when others then null; end;
  begin v := v || coalesce((select string_agg(e::text, ' ') from jsonb_array_elements(public.lich_su_kien(pg_temp.v('a'), current_date - 1, current_date + 1)) e
                            where e ->> 'id' = pg_temp.v('ev')::text), ''); exception when others then null; end;
  begin v := v || coalesce((public.chi_tiet_du_an(pg_temp.v('d1')) -> 'deal')::text, ''); exception when others then null; end;
  begin v := v || coalesce((select string_agg(e::text, ' ') from jsonb_array_elements(public.ds_du_an(v_ct)) e
                            where e ->> 'id' = pg_temp.v('d1')::text), ''); exception when others then null; end;
  return v;
end $$;
grant execute on function pg_temp.qua_the() to authenticated;

-- ── 1. TG đổi d1 sang B: khách được CHÉP ở B (TG không làm ở B); TG vẫn xem thẻ nhưng không đọc bản chép ──
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Tạo nhầm công ty'); end $$;
reset role;
insert into t select 'chep', doi_tac_id from public.ban_ghi where id = pg_temp.v('d1');
do $$ begin assert pg_temp.v('chep') is not null and pg_temp.v('chep') not in (pg_temp.v('ka'), pg_temp.v('kb')), 'fixture: khách được chép ở B'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('d1'), 'xem'), 'TG vẫn xem thẻ (để khôi phục)';
  assert not public.xem_duoc_doi_tac(pg_temp.v('chep')) and not pg_temp.doc('chep'), 'CA1: TG không đọc bản chép ở B';
end $$;

-- ── 2. QL B sửa bản chép rồi gộp bản chép vào hồ sơ sẵn có: QL B đọc đủ; TG, NV C, người đã rời B không đọc; quản trị HST đọc ──
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin
  perform public.gop_doi_tac(pg_temp.v('kb'), array[pg_temp.v('chep')]);
  assert (public.chi_tiet_doi_tac(pg_temp.v('kb')) -> 'khach' ->> 'ghi_chu') like 'Ghi chú riêng của B%', 'QL B vẫn đọc ghi chú của B';
end $$;
reset role;
do $$ begin assert (pg_temp.v('kb')) = (select doi_tac_id from public.ban_ghi where id = pg_temp.v('d1')), 'fixture: d1 nay gắn hồ sơ của B'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin
  assert not public.xem_duoc_doi_tac(pg_temp.v('kb')) and not pg_temp.doc('kb'), 'CA2: sau gộp TG không đọc hồ sơ B (RLS + chi_tiet)';
  assert public.co_quyen_ban_ghi(pg_temp.v('d1'), 'xem'), 'CA2: TG vẫn xem thẻ';
  assert pg_temp.qua_the() <> '' and pg_temp.qua_the() not like '%riêng của B%' and pg_temp.qua_the() not like '%Khách sẵn có của B%',
    'CA2b: TG không nhận địa chỉ / tên khách của B qua thong_tin_lap, lich_su_kien, chi_tiet_du_an, ds_du_an';
  assert public.thong_tin_lap(pg_temp.v('d1')) ->> 'dia_chi_khach' is null, 'CA2b: thong_tin_lap không trả địa chỉ khách của B';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin
  assert public.thong_tin_lap(pg_temp.v('d1')) ->> 'dia_chi_khach' = 'Địa chỉ riêng của B 601', 'đối chứng: QL B đọc địa chỉ khách qua thong_tin_lap';
  assert pg_temp.qua_the() like '%Khách sẵn có của B%', 'đối chứng: QL B thấy tên khách ở dự án';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601004');
do $$ begin assert not pg_temp.doc('kb'), 'chéo công ty: NV C không đọc hồ sơ B'; end $$;
do $$ begin assert pg_temp.qua_the() not like '%riêng của B%' and pg_temp.qua_the() not like '%Khách sẵn có của B%', 'chéo công ty: NV C không nhận khách B qua thẻ'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601006');
do $$ begin assert not pg_temp.doc('kb'), 'chéo công ty: người đã rời B không đọc hồ sơ B'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin assert pg_temp.doc('kb'), 'quản trị HST vẫn đọc hồ sơ B'; end $$;

-- ── 3. TG khôi phục d1 về A: đọc lại khách A như cũ ──
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin
  perform public.khoi_phuc_doi_cong_ty_crm(pg_temp.v('d1'), 'Đổi nhầm, đưa về');
  assert public.xem_duoc_doi_tac(pg_temp.v('ka')) and pg_temp.doc('ka'), 'về A: TG đọc khách A';
  assert not pg_temp.doc('kb'), 'về A: TG vẫn không đọc hồ sơ B';
end $$;

-- ── 4. TG đổi lần hai, QL B gắn hồ sơ sẵn có (gan_doi_tac): TG không đọc ──
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d1'), pg_temp.v('b'), null, 'Lần hai'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.gan_doi_tac(pg_temp.v('d1'), pg_temp.v('kb')); assert pg_temp.doc('kb'), 'QL B đọc'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin assert not public.xem_duoc_doi_tac(pg_temp.v('kb')) and not pg_temp.doc('kb'), 'CA4: sau gắn TG không đọc hồ sơ B'; end $$;

-- ── 5. Đối chứng 282: quản trị HST thêm NV C làm thành viên chéo (Theo dõi) trên deal riêng của B → NV C vẫn đọc khách của thẻ đó ──
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('db'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('nvc'), 'vai', 'theo_doi')), '{}'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601004');
do $$ begin assert public.xem_duoc_doi_tac(pg_temp.v('kb')), 'đối chứng 282: thành viên chéo do quản trị HST thêm vẫn thấy khách'; end $$;

-- ── 5b. GHI_CHU vòng 1: quản trị HST lưu lại TG với vai Theo dõi (như lần đổi đặt) → vẫn ẩn (không phân biệt được, đóng khi nghi ngờ);
--        quản trị HST cố ý đổi vai TG sang Tham gia trên d1 → TG đọc khách như thành viên chéo khác ──
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('d1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('tg'), 'vai', 'theo_doi')), '{}'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin assert not pg_temp.doc('kb') and pg_temp.qua_the() not like '%riêng của B%', '5b: vai vẫn Theo dõi → TG vẫn không đọc'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('d1'), jsonb_build_array(jsonb_build_object('nhan_vien_id', pg_temp.v('tg'), 'vai', 'tham_gia')), '{}'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin
  assert public.xem_duoc_doi_tac(pg_temp.v('kb')) and pg_temp.doc('kb'), '5b: quản trị HST đổi vai TG sang Tham gia → TG đọc hồ sơ khách';
  assert public.thong_tin_lap(pg_temp.v('d1')) ->> 'dia_chi_khach' = 'Địa chỉ riêng của B 601', '5b: TG (Tham gia) đọc địa chỉ qua thong_tin_lap';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601006');
do $$ begin assert not pg_temp.doc('kb') and pg_temp.qua_the() not like '%riêng của B%', '5b chéo công ty: người đã rời B vẫn không đọc'; end $$;

-- ── 6. Không siết quá: TG được nhận vào làm ở B → đọc hồ sơ khách của thẻ như nhân viên B ──
reset role;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values (pg_temp.v('tg'), pg_temp.v('b'), 'nhan_vien', current_date);
select pg_temp.la('00000000-0000-0000-0000-000000601002');
do $$ begin assert public.xem_duoc_doi_tac(pg_temp.v('kb')), 'TG vào làm ở B: đọc được khách của thẻ'; end $$;

-- ── 7. Codex vòng 1 — lối qua THẺ CON: deal d3 của A (khách A) có thẻ Sản xuất (SALE lập bằng RPC thật) và lệnh Lắp đặt (LAP — đội lắp A — phụ
--        trách) lập TRƯỚC lần đổi. SALE đổi d3 sang B, QL B gộp bản chép vào hồ sơ riêng của B. thong_tin_lap / xem_sdt_lenh_lap đọc khách theo deal
--        gốc: SALE (người đổi) và LAP (không đọc được hồ sơ B) không nhận địa chỉ / SĐT của B qua thẻ con — cả sau khi QL B gỡ SALE khỏi deal.
--        Đối chứng: trước lúc đổi cả hai nhận khách A; quản trị HST vẫn nhận; thẻ con lập SAU lần đổi (bàn giao của B) giữ như cũ; NV C không xem thẻ ──
reset role;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000601007', 'u60107@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000601007', pg_temp.v('hst'), '00000000-0000-0000-0000-000000601007', 'NV 601-07', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000601007', pg_temp.v('a'), 'nhan_vien', '2024-01-01');
insert into t values ('lap', '20000000-0000-0000-0000-000000601007');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000601b07', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 47, 'Deal 601 có thẻ con', pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.v('ka'));
insert into t values ('d3', '50000000-0000-0000-0000-000000601b07');
do $$ begin assert exists (select 1 from public.cong_ty_module cm join public.module m on m.id = cm.module_id
  where cm.cong_ty_id = pg_temp.v('a') and m.ma = 'san_xuat'), 'fixture: A dùng Sản xuất'; end $$;
update public.module_buoc set tao_san_xuat = true where id = pg_temp.v('d_mo');
insert into t select 'pl_truong', id from public.module_truong where module_id = (select id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'san_xuat') and ten = 'Phân loại';
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin insert into t values ('sx3', public.tao_the_san_xuat(pg_temp.v('d3'), null,
  jsonb_build_object('truong', jsonb_build_object(pg_temp.v('pl_truong'), 'Tủ bếp')))); end $$;
reset role;
insert into t select 'ldm', id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma = 'ldvc';
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao) values
  ('50000000-0000-0000-0000-000000601b08', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('ldm'),
   (select id from public.module_buoc where module_id = pg_temp.v('ldm') and dang_hoat_dong order by thu_tu limit 1), 1, 'Lệnh lắp 601', pg_temp.v('lap'), pg_temp.v('lap'));
insert into t values ('ld3', '50000000-0000-0000-0000-000000601b08');
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (pg_temp.v('sx3'), pg_temp.v('ld3'), 'tay:ldvc', null, 'tom_tat');
do $$ begin assert pg_temp.v('sx3') is not null and public.the_deal_goc(pg_temp.v('ld3')) = pg_temp.v('d3'), 'fixture: chuỗi deal → Sản xuất → Lắp đặt'; end $$;
-- trước lúc đổi: SALE nhận địa chỉ khách A qua thẻ Sản xuất, LAP nhận SĐT khách A qua lệnh lắp
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin assert public.thong_tin_lap(pg_temp.v('sx3')) ->> 'dia_chi_lap' = '1 Đường Giả 601', 'đối chứng trước đổi: SALE nhận địa chỉ khách A qua thẻ Sản xuất'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601007');
do $$ begin assert public.xem_sdt_lenh_lap(pg_temp.v('ld3')) = '0900000601', 'đối chứng trước đổi: LAP nhận SĐT khách A qua lệnh lắp'; end $$;
-- SALE đổi d3 sang B; QL B gộp bản chép vào hồ sơ riêng của B
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d3'), pg_temp.v('b'), null, 'Tạo nhầm công ty'); end $$;
reset role;
insert into t select 'chep3', doi_tac_id from public.ban_ghi where id = pg_temp.v('d3');
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.gop_doi_tac(pg_temp.v('kb'), array[pg_temp.v('chep3')]); end $$;
reset role;
do $$ begin
  assert (select doi_tac_id from public.ban_ghi where id = pg_temp.v('d3')) = pg_temp.v('kb')
     and (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sx3')) = pg_temp.v('a'), 'fixture: d3 gắn hồ sơ của B, thẻ Sản xuất vẫn ở A';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('sx3'), 'xem') and not public.xem_duoc_doi_tac(pg_temp.v('kb')), 'fixture: SALE xem thẻ Sản xuất, không đọc hồ sơ B';
  assert coalesce(public.thong_tin_lap(pg_temp.v('sx3')) ->> 'dia_chi_lap', '') not like '%riêng của B%',
    'CA7: SALE (người đổi) không nhận địa chỉ riêng của B qua thẻ Sản xuất';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601007');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('ld3'), 'xem') and not public.xem_duoc_doi_tac(pg_temp.v('kb')), 'fixture: LAP xem lệnh lắp, không đọc hồ sơ B';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld3')) is null, 'CA7: lệnh lắp lập trước lần đổi không trả SĐT hồ sơ B cho LAP';
  assert coalesce(public.thong_tin_lap(pg_temp.v('ld3')) ->> 'dia_chi_lap', '') not like '%riêng của B%', 'CA7: LAP không nhận địa chỉ riêng của B qua lệnh lắp';
end $$;
-- QL B gỡ SALE khỏi d3: SALE không còn xem deal nhưng vẫn xem thẻ Sản xuất ở A — vẫn không nhận địa chỉ của B
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.luu_thanh_vien_the(pg_temp.v('d3'), '[]'::jsonb, array[pg_temp.v('sale')]); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('d3'), 'xem') and public.co_quyen_ban_ghi(pg_temp.v('sx3'), 'xem'), 'fixture: SALE bị gỡ khỏi deal, còn xem thẻ Sản xuất';
  assert coalesce(public.thong_tin_lap(pg_temp.v('sx3')) ->> 'dia_chi_lap', '') not like '%riêng của B%',
    'CA7: sau khi bị gỡ khỏi deal, SALE vẫn không nhận địa chỉ riêng của B qua thẻ Sản xuất';
end $$;
-- đối chứng: quản trị HST (đọc được hồ sơ B) vẫn nhận; thẻ con lập SAU lần đổi (bàn giao của B, LAP phụ trách) giữ như cũ
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin
  assert public.thong_tin_lap(pg_temp.v('sx3')) ->> 'dia_chi_lap' = 'Địa chỉ riêng của B 601', 'đối chứng: quản trị HST nhận địa chỉ qua thẻ Sản xuất';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld3')) = '0900000601', 'đối chứng: quản trị HST nhận SĐT qua lệnh lắp';
end $$;
reset role;
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, tao_luc) values
  ('50000000-0000-0000-0000-000000601b09', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('ldm'),
   (select id from public.module_buoc where module_id = pg_temp.v('ldm') and dang_hoat_dong order by thu_tu limit 1), 2, 'Lệnh lắp sau đổi 601',
   pg_temp.v('lap'), pg_temp.v('qlb'), now() + interval '1 minute');
insert into t values ('ld_moi', '50000000-0000-0000-0000-000000601b09');
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (pg_temp.v('d3'), pg_temp.v('ld_moi'), 'tay:ldvc', null, 'tom_tat');
select pg_temp.la('00000000-0000-0000-0000-000000601007');
do $$ begin
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld_moi')) = '0900000601', 'không siết quá: lệnh lắp lập sau lần đổi (B bàn giao) vẫn trả SĐT cho đội lắp';
  assert public.thong_tin_lap(pg_temp.v('ld_moi')) ->> 'dia_chi_lap' = 'Địa chỉ riêng của B 601', 'không siết quá: lệnh lắp lập sau lần đổi trả địa chỉ lắp';
end $$;
-- chéo công ty: NV C không xem thẻ Sản xuất / lệnh lắp của A
select pg_temp.la('00000000-0000-0000-0000-000000601004');
do $$ begin
  begin perform public.thong_tin_lap(pg_temp.v('sx3')); assert false, 'chéo công ty: NV C gọi thong_tin_lap thẻ Sản xuất của A phải bị chặn';
  exception when insufficient_privilege then null; end;
  begin perform public.xem_sdt_lenh_lap(pg_temp.v('ld3')); assert false, 'chéo công ty: NV C gọi xem_sdt_lenh_lap của A phải bị chặn';
  exception when insufficient_privilege then null; end;
end $$;

-- ── 8. PR-4 — CHẶN Codex vòng 2 PR-2 cũ: deal d4 của A (khách A) có thẻ Sản xuất sx4 (SALE lập bằng RPC thật) TRƯỚC lần đổi. SALE đổi d4 sang B,
--        QL B gộp bản chép vào hồ sơ riêng của B. SAU đó QL A (quản trị A, không đọc được hồ sơ B) lập lệnh lắp MỚI ld4 qua RPC tao_the_ldvc từ
--        sx4 (vẫn ở A): ld4 không phải bàn giao của B → QL A không nhận địa chỉ / SĐT hồ sơ B qua ld4; mô tả ld4 không chép tên / địa chỉ hồ sơ B.
--        Khi dùng thật, lập thẻ và đổi công ty ở các giao dịch khác nhau; test chạy trong một giao dịch (now() như nhau) nên lùi tao_luc sx4 và
--        luc lần đổi để mô phỏng. Đối chứng: QL B đọc địa chỉ hồ sơ B qua deal; quản trị HST vẫn nhận qua ld4; B bàn giao thật (QL B lập thẻ Sản
--        xuất sx5 cho xưởng A từ deal d5 sau lần đổi) → lệnh lắp QL A lập từ sx5 vẫn nhận địa chỉ / SĐT và mô tả có địa chỉ; NV C (công ty C)
--        không gọi được trên ld4 / ld5 ──
reset role;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000601008', 'u60108@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000601008', pg_temp.v('hst'), '00000000-0000-0000-0000-000000601008', 'NV 601-08', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000601008', pg_temp.v('a'), 'quan_tri', '2024-01-01');
insert into t values ('qla', '20000000-0000-0000-0000-000000601008');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id) values
  ('50000000-0000-0000-0000-000000601b0a', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 48, 'Deal 601 lệnh lắp sau đổi', pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.v('ka')),
  ('50000000-0000-0000-0000-000000601b0b', pg_temp.v('hst'), pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('d_mo'), 49, 'Deal 601 B bàn giao', pg_temp.v('sale'), pg_temp.v('sale'), pg_temp.v('ka'));
insert into t values ('d4', '50000000-0000-0000-0000-000000601b0a'), ('d5', '50000000-0000-0000-0000-000000601b0b');
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin insert into t values ('sx4', public.tao_the_san_xuat(pg_temp.v('d4'), null,
  jsonb_build_object('truong', jsonb_build_object(pg_temp.v('pl_truong'), 'Tủ bếp')))); end $$;
reset role;
update public.ban_ghi set tao_luc = now() - interval '2 day' where id = pg_temp.v('sx4');
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin
  perform public.doi_cong_ty_crm(pg_temp.v('d4'), pg_temp.v('b'), null, 'Tạo nhầm công ty');
  perform public.doi_cong_ty_crm(pg_temp.v('d5'), pg_temp.v('b'), null, 'Tạo nhầm công ty');
end $$;
reset role;
update public.ban_ghi_chuyen_ct set luc = now() - interval '1 day' where ban_ghi_id in (pg_temp.v('d4'), pg_temp.v('d5'));
insert into t select 'chep4', doi_tac_id from public.ban_ghi where id = pg_temp.v('d4');
insert into t select 'chep5', doi_tac_id from public.ban_ghi where id = pg_temp.v('d5');
-- 645: lần bàn giao d5 → xưởng A dưới đây kiểm thẻ Sản xuất sinh ngay (người tạo = QL B). Từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước,
--      nên A tạm bỏ mục CRM cho đúng lần này rồi trả lại ngay sau.
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('a') and module_id = pg_temp.v('crm');
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin
  perform public.gop_doi_tac(pg_temp.v('kb'), array[pg_temp.v('chep4'), pg_temp.v('chep5')]);
  assert public.thong_tin_lap(pg_temp.v('d4')) ->> 'dia_chi_khach' = 'Địa chỉ riêng của B 601', 'đối chứng: QL B đọc địa chỉ hồ sơ B qua deal d4';
  -- B bàn giao thật: QL B lập thẻ Sản xuất cho xưởng A từ d5 (sau lần đổi)
  insert into t values ('sx5', public.tao_the_san_xuat(pg_temp.v('d5'), pg_temp.v('a'),
    jsonb_build_object('truong', jsonb_build_object(pg_temp.v('pl_truong'), 'Tủ bếp'))));
end $$;
reset role;
insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id) values (pg_temp.v('a'), pg_temp.v('crm'), pg_temp.v('hst'));   -- 645: trả mục CRM cho A
select pg_temp.la('00000000-0000-0000-0000-000000601008');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('sx4'), 'sua') and not public.xem_duoc_doi_tac(pg_temp.v('kb')),
    'fixture: QL A sửa được thẻ Sản xuất cũ sx4, không đọc hồ sơ B';
  insert into t values ('ld4', public.tao_the_ldvc(pg_temp.v('sx4'), null, jsonb_build_object('ngay_giao', current_date::text)));
  insert into t values ('ld5', public.tao_the_ldvc(pg_temp.v('sx5'), null, jsonb_build_object('ngay_giao', current_date::text)));
end $$;
reset role;
do $$ begin
  assert (select doi_tac_id from public.ban_ghi where id = pg_temp.v('d4')) = pg_temp.v('kb')
     and (select doi_tac_id from public.ban_ghi where id = pg_temp.v('d5')) = pg_temp.v('kb')
     and (select cong_ty_id from public.ban_ghi where id = pg_temp.v('ld4')) = pg_temp.v('a')
     and (select nguoi_tao from public.ban_ghi where id = pg_temp.v('ld4')) = pg_temp.v('qla')
     and (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sx5')) = pg_temp.v('a')
     and (select nguoi_tao from public.ban_ghi where id = pg_temp.v('sx5')) = pg_temp.v('qlb')
     and public.the_deal_goc(pg_temp.v('ld4')) = pg_temp.v('d4') and public.the_deal_goc(pg_temp.v('ld5')) = pg_temp.v('d5'),
    'fixture: d4 / d5 gắn hồ sơ B; ld4 do QL A lập ở A; sx5 do QL B lập cho xưởng A; chuỗi deal → Sản xuất → Lắp đặt';
  assert (select tao_luc from public.ban_ghi where id = pg_temp.v('ld4')) > (select max(luc) from public.ban_ghi_chuyen_ct where ban_ghi_id = pg_temp.v('d4')),
    'fixture: ld4 lập SAU lần đổi';
  assert position('riêng của B' in coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('ld4')), '')) = 0
     and position(public.ten_viet_tat('Khách sẵn có của B') in coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('ld4')), '')) = 0,
    'CA8: mô tả lệnh lắp QL A lập từ thẻ Sản xuất cũ không chép tên / địa chỉ hồ sơ B';
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('ld5')) like '%Địa chỉ lắp: Địa chỉ riêng của B 601%',
    'đối chứng: lệnh lắp lập từ thẻ Sản xuất B bàn giao vẫn chép địa chỉ lắp vào mô tả';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601008');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('ld4'), 'xem') and not public.xem_duoc_doi_tac(pg_temp.v('kb')), 'fixture: QL A xem ld4, không đọc hồ sơ B';
  assert coalesce(public.thong_tin_lap(pg_temp.v('ld4')) ->> 'dia_chi_lap', '') not like '%riêng của B%',
    'CA8: QL A không nhận địa chỉ riêng của B qua lệnh lắp mình lập từ thẻ Sản xuất cũ sau lần đổi';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld4')) is null, 'CA8: QL A không nhận SĐT hồ sơ B qua lệnh lắp mình lập sau lần đổi';
  assert coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('ld4')), '') not like '%riêng của B%', 'CA8: QL A đọc mô tả ld4 không thấy địa chỉ của B';
  assert coalesce(public.thong_tin_lap(pg_temp.v('sx4')) ->> 'dia_chi_lap', '') not like '%riêng của B%', 'CA7 (giữ): thẻ Sản xuất cũ sx4 vẫn che với QL A';
  -- đối chứng: B bàn giao (sx5) → lệnh lắp QL A lập từ đó nhận địa chỉ / SĐT như cũ
  assert public.thong_tin_lap(pg_temp.v('ld5')) ->> 'dia_chi_lap' = 'Địa chỉ riêng của B 601', 'đối chứng: lệnh lắp từ thẻ Sản xuất B bàn giao trả địa chỉ';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld5')) = '0900000601', 'đối chứng: lệnh lắp từ thẻ Sản xuất B bàn giao trả SĐT';
  assert public.thong_tin_lap(pg_temp.v('sx5')) ->> 'dia_chi_lap' = 'Địa chỉ riêng của B 601', 'đối chứng: thẻ Sản xuất B bàn giao trả địa chỉ cho xưởng A';
end $$;
-- người đổi (SALE, chỉ làm ở A) xem được thẻ nào ở A thì cũng không nhận hồ sơ B qua ld4
select pg_temp.la('00000000-0000-0000-0000-000000601001');
do $$ begin
  if public.co_quyen_ban_ghi(pg_temp.v('ld4'), 'xem') then
    assert coalesce(public.thong_tin_lap(pg_temp.v('ld4')) ->> 'dia_chi_lap', '') not like '%riêng của B%', 'CA8: SALE không nhận địa chỉ của B qua ld4';
    assert public.xem_sdt_lenh_lap(pg_temp.v('ld4')) is null, 'CA8: SALE không nhận SĐT của B qua ld4';
  end if;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin
  assert public.thong_tin_lap(pg_temp.v('ld4')) ->> 'dia_chi_lap' = 'Địa chỉ riêng của B 601', 'đối chứng: quản trị HST (đọc được hồ sơ B) nhận địa chỉ qua ld4';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld4')) = '0900000601', 'đối chứng: quản trị HST nhận SĐT qua ld4';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601004');
do $$ begin
  begin perform public.thong_tin_lap(pg_temp.v('ld4')); assert false, 'chéo công ty: NV C gọi thong_tin_lap lệnh lắp của A phải bị chặn';
  exception when insufficient_privilege then null; end;
  begin perform public.xem_sdt_lenh_lap(pg_temp.v('ld5')); assert false, 'chéo công ty: NV C gọi xem_sdt_lenh_lap lệnh lắp của A phải bị chặn';
  exception when insufficient_privilege then null; end;
  begin perform public.tao_the_ldvc(pg_temp.v('sx4'), null, jsonb_build_object('ngay_giao', current_date::text));
    assert false, 'chéo công ty: NV C lập lệnh lắp từ thẻ Sản xuất của A phải bị chặn';
  exception when insufficient_privilege then null; end;
end $$;

-- ── 8b. Soát vòng 1 PR-4 — các đường khác CHÉP hồ sơ khách của công ty nhận vào thẻ / tin (cùng họ CHẶN Codex vòng 2):
--        CA11 (Codex, 497): QL B sửa địa chỉ hồ sơ khách kb (luu_doi_tac) → trigger dia_chi_khach_doi → doi_dia_chi_the_lap không chép địa chỉ mới
--        vào mô tả ld3 / ld4 (lệnh lắp ở A, không phải bàn giao của B) và không báo địa chỉ cũ / mới; QL B đặt rồi bỏ địa chỉ lắp riêng của d3
--        (dat_thong_tin_lap) → ld3 nhận đúng trường của deal / "chưa có", không nhận địa chỉ hồ sơ B. Đối chứng: ld5 (từ thẻ Sản xuất B bàn giao)
--        nhận địa chỉ mới như cũ.
--        CA10 (kiem-duyet + Codex, 520 / 568): QL A (quản trị A, thêm làm quản trị C; không đọc được hồ sơ B) đặt xưởng khác C từ sx4 (tao_sx_con) và
--        đổi xưởng d4 sang C (doi_ban_giao_sx) → mô tả thẻ ở C không có tên / địa chỉ hồ sơ B. Đối chứng: QL A đặt xưởng khác C từ sx5 (B bàn giao)
--        và QL B (Sale B) đổi xưởng d5 sang C → vẫn chép. Chéo công ty: NV C không xem đơn đặt xưởng khác ở C ──
reset role;
create temp table tb0 as select id from public.thong_bao;   -- tin có trước bước này
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.luu_doi_tac(pg_temp.v('b'), pg_temp.v('kb'), jsonb_build_object('dia_chi', 'Địa chỉ MỚI của B 999')); end $$;
reset role;
do $$ begin
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('ld5')) like '%Địa chỉ lắp: Địa chỉ MỚI của B 999%',
    'đối chứng: lệnh lắp từ thẻ Sản xuất B bàn giao (ld5) nhận địa chỉ mới của hồ sơ B';
end $$;
-- @CA11
do $$ begin
  assert coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('ld3')), '') not like '%MỚI của B%'
     and coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('ld4')), '') not like '%MỚI của B%',
    'CA11: B sửa địa chỉ hồ sơ khách — mô tả lệnh lắp ở A (ld3 lập trước lần đổi, ld4 lập từ thẻ Sản xuất cũ) không nhận địa chỉ của B';
end $$;
-- @CA11
do $$ begin
  assert not exists (select 1 from public.thong_bao n where n.id not in (select id from tb0) and n.ban_ghi_id in (pg_temp.v('ld3'), pg_temp.v('ld4'))
                     and (n.noi_dung like '%MỚI của B%' or n.noi_dung like '%riêng của B%')),
    'CA11: B sửa địa chỉ hồ sơ khách — không tin nào của ld3 / ld4 (LAP phụ trách ld3) mang địa chỉ cũ / mới của B';
end $$;
-- B đặt rồi bỏ địa chỉ lắp riêng của d3 (trường deal): ld3 (LAP phụ trách, ở A) nhận đúng trường deal / "chưa có" — tin có thật (không rỗng)
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.dat_thong_tin_lap(pg_temp.v('d3'), jsonb_build_object('dia_chi_lap', 'Địa chỉ lắp riêng d3 601'), 'Khách đổi chỗ lắp'); end $$;
reset role;
do $$ begin
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('ld3')) like '%Địa chỉ lắp: Địa chỉ lắp riêng d3 601%',
    'không siết quá: địa chỉ lắp riêng của deal (trường deal) vẫn vào mô tả ld3';
  assert exists (select 1 from public.thong_bao n where n.id not in (select id from tb0) and n.ban_ghi_id = pg_temp.v('ld3')
                 and n.nhan_vien_id = pg_temp.v('lap') and n.noi_dung like '%Địa chỉ lắp riêng d3 601%'),
    'không siết quá: LAP (phụ trách ld3) nhận tin địa chỉ lắp riêng của deal';
end $$;
-- @CA11
do $$ begin
  assert not exists (select 1 from public.thong_bao n where n.id not in (select id from tb0) and n.ban_ghi_id = pg_temp.v('ld3')
                     and (n.noi_dung like '%MỚI của B%' or n.noi_dung like '%riêng của B%')),
    'CA11: đặt địa chỉ lắp riêng của d3 — tin cho ld3 không mang địa chỉ cũ của hồ sơ B';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.dat_thong_tin_lap(pg_temp.v('d3'), jsonb_build_object('dia_chi_lap', ''), 'Bỏ địa chỉ lắp riêng'); end $$;
reset role;
-- @CA11
do $$ begin
  assert coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('ld3')), '') not like '%MỚI của B%'
     and (select mo_ta from public.ban_ghi where id = pg_temp.v('ld3')) like '%Địa chỉ lắp: chưa có%'
     and not exists (select 1 from public.thong_bao n where n.id not in (select id from tb0) and n.ban_ghi_id = pg_temp.v('ld3')
                     and (n.noi_dung like '%MỚI của B%' or n.noi_dung like '%riêng của B%')),
    'CA11: bỏ địa chỉ lắp riêng của d3 — ld3 ghi "chưa có", không nhận địa chỉ hồ sơ B (mô tả lẫn tin)';
end $$;
-- CA10: C dùng Sản xuất; QL A làm thêm quản trị C
insert into public.cong_ty_module (cong_ty_id, module_id, he_sinh_thai_id)
select pg_temp.v('c'), m.id, m.he_sinh_thai_id from public.module m where m.he_sinh_thai_id = pg_temp.v('hst') and m.ma = 'san_xuat' on conflict do nothing;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values (pg_temp.v('qla'), pg_temp.v('c'), 'quan_tri', '2024-01-01');
select pg_temp.la('00000000-0000-0000-0000-000000601008');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('sx4'), 'dat_xuong') and public.co_quyen_ban_ghi(pg_temp.v('sx5'), 'dat_xuong')
     and not public.xem_duoc_doi_tac(pg_temp.v('kb')), 'fixture: QL A đặt xưởng khác được từ sx4 / sx5, không đọc hồ sơ B';
  insert into t values ('sxc4', public.tao_sx_con(pg_temp.v('sx4'), 'xuong_khac', jsonb_build_object('cong_ty_id', pg_temp.v('c'))));
  insert into t values ('sxc5', public.tao_sx_con(pg_temp.v('sx5'), 'xuong_khac', jsonb_build_object('cong_ty_id', pg_temp.v('c'))));
end $$;
reset role;
do $$ begin
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sxc4')) = pg_temp.v('c')
     and (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sxc5')) = pg_temp.v('c'), 'fixture: hai đơn đặt xưởng khác ở C';
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('sxc5')) like '%Khách: Khách sẵn có của B — Địa chỉ lắp: Địa chỉ MỚI của B 999%',
    'đối chứng: đặt xưởng khác từ thẻ Sản xuất B bàn giao (sx5) vẫn chép khách vào mô tả';
end $$;
-- @CA10a
do $$ begin
  assert coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('sxc4')), '') not like '%của B%',
    'CA10: QL A đặt xưởng khác C từ thẻ Sản xuất cũ sx4 — mô tả đơn ở C không có tên / địa chỉ hồ sơ B';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601004');
do $$ begin assert not public.co_quyen_ban_ghi(pg_temp.v('sxc4'), 'xem'), 'chéo công ty: NV C (không được giao) không xem đơn đặt xưởng khác ở C'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601008');
do $$ begin
  assert public.quan_ly_thanh_vien_the(pg_temp.v('sx4')), 'fixture: QL A quản lý thẻ Sản xuất sx4';
  perform public.doi_ban_giao_sx(pg_temp.v('d4'), pg_temp.v('c'), null, 'Đổi xưởng sang C');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601003');
do $$ begin perform public.doi_ban_giao_sx(pg_temp.v('d5'), pg_temp.v('c'), null, 'Đổi xưởng sang C'); end $$;
reset role;
do $$ begin
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sx4')) = pg_temp.v('c')
     and (select cong_ty_id from public.ban_ghi where id = pg_temp.v('sx5')) = pg_temp.v('c'), 'fixture: sx4 / sx5 sang C';
  assert (select mo_ta from public.ban_ghi where id = pg_temp.v('sx5')) like '%Khách: Khách sẵn có của B — Địa chỉ lắp: Địa chỉ MỚI của B 999%',
    'đối chứng: Sale B đổi xưởng d5 sang C — vẫn chép khách vào mô tả';
end $$;
-- @CA10b
do $$ begin
  assert coalesce((select mo_ta from public.ban_ghi where id = pg_temp.v('sx4')), '') not like '%của B%',
    'CA10: QL A đổi xưởng d4 sang C — mô tả thẻ Sản xuất ở C không có tên / địa chỉ hồ sơ B';
end $$;

-- ── 9. GHI CHÚ kiem-duyet vòng 2 PR-2 cũ (ẩn thừa): quản trị HST đổi d3 từ B về lại A (lần đổi thứ hai, đến A, chưa khôi phục; khách được chép ở A).
--        Lệnh lắp ld3 thuộc chính A (công ty đang giữ deal), LAP làm ở A, không xem deal: nhận SĐT / địa chỉ hồ sơ khách — hồ sơ của chính A.
--        Chéo công ty: NV C vẫn không gọi được; người đã rời B vẫn không đọc hồ sơ B ──
select pg_temp.la('00000000-0000-0000-0000-000000601005');
do $$ begin perform public.doi_cong_ty_crm(pg_temp.v('d3'), pg_temp.v('a'), null, 'Đổi về lại A'); end $$;
reset role;
insert into t select 've3', doi_tac_id from public.ban_ghi where id = pg_temp.v('d3');
-- SĐT / địa chỉ hồ sơ khách của d3 sau khi về A (đọc bằng quyền chủ CSDL, để so khi đăng nhập LAP — RLS doi_tac ẩn với LAP)
create temp table t2 (k text primary key, v text);
grant all on t2 to authenticated;
insert into t2 select 'sdt', sdt from public.doi_tac where id = pg_temp.v('ve3');
insert into t2 select 'dc', dia_chi from public.doi_tac where id = pg_temp.v('ve3');
do $$ begin
  assert (select cong_ty_id from public.ban_ghi where id = pg_temp.v('d3')) = pg_temp.v('a')
     and (select cong_ty_id from public.doi_tac where id = pg_temp.v('ve3')) = pg_temp.v('a')
     and exists (select 1 from public.ban_ghi_chuyen_ct where ban_ghi_id = pg_temp.v('d3') and den_cong_ty_id = pg_temp.v('a') and khoi_phuc_luc is null)
     and (select v from t2 where k = 'sdt') is not null,
    'fixture: d3 về A, khách của d3 là hồ sơ ở A, lần đổi về A chưa khôi phục';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601007');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('ld3'), 'xem') and not public.co_quyen_ban_ghi(pg_temp.v('d3'), 'xem')
     and not public.xem_duoc_doi_tac(pg_temp.v('ve3')), 'fixture: LAP xem ld3, không xem deal, không đọc hồ sơ khách qua thẻ';
  assert public.xem_sdt_lenh_lap(pg_temp.v('ld3')) = (select v from t2 where k = 'sdt'),
    'CA9: deal về lại A — LAP (làm ở A) nhận SĐT hồ sơ khách của A qua lệnh lắp của A lập trước lần đổi';
  assert public.thong_tin_lap(pg_temp.v('ld3')) ->> 'dia_chi_lap' is not distinct from (select v from t2 where k = 'dc'),
    'CA9: LAP nhận địa chỉ hồ sơ khách của A qua lệnh lắp của A';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601004');
do $$ begin
  begin perform public.xem_sdt_lenh_lap(pg_temp.v('ld3')); assert false, 'chéo công ty: NV C gọi xem_sdt_lenh_lap ld3 phải bị chặn';
  exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000601006');
do $$ begin assert not pg_temp.doc('kb'), 'chéo công ty: người đã rời B vẫn không đọc hồ sơ B'; end $$;

rollback;
