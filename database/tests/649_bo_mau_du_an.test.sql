-- Kiểm 649 (docs/modules/bo-mau-luoi-truc.md đợt 1): bộ mẫu dự án theo ô luồng × chặng, luồng Hứa và Công nợ. ROLLBACK.
--   Tiêu chí: [BM-X1] chỉ quản trị HST soạn mẫu · [BM-X2] deal vào pipeline Deal → sinh mọi việc mẫu dạng chờ, kích hoạt chặng đã tới ·
--   [BM-X3] đổi cột / có thẻ Sản xuất → kích hoạt tiếp, đúng vai · [BM-X4] lưới xếp đúng ô, có cờ chờ · [BM-X5] công ty khác / lead / mẫu đã xoá · [BM-X6] (650) thêm việc vào ô.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

-- 01 quản trị HST · 02 SALE (bán) · 03 quản trị công ty bán (người chốt tiền) · 04 nhân viên công ty khác
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000006490' || x)::uuid, 'u649' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000649a01', 'h-649', 'H649');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000649c01', '30000000-0000-0000-0000-000000649a01', 'ban649', 'Bán 649'),
  ('10000000-0000-0000-0000-000000649c02', '30000000-0000-0000-0000-000000649a01', 'khac649', 'Khác 649');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000649c01'::uuid, 'kinh_doanh'),
  ('10000000-0000-0000-0000-000000649c01'::uuid, 'san_xuat'), ('10000000-0000-0000-0000-000000649c02'::uuid, 'kinh_doanh')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000649a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000006490' || x)::uuid, '30000000-0000-0000-0000-000000649a01', ('00000000-0000-0000-0000-0000006490' || x)::uuid, 'NV 649-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000649a01', '20000000-0000-0000-0000-000000649001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000649002', '10000000-0000-0000-0000-000000649c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000649003', '10000000-0000-0000-0000-000000649c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000649004', '10000000-0000-0000-0000-000000649c02', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
-- việc mẫu của deal k: "luồng:chặng:chờ:người" theo tên mẫu
create function pg_temp.viec(k text, p_ten text) returns text language sql security definer as $$
  select v.luong || ':' || v.chang_truc || ':' || case when v.cho_giai_doan then 'cho' else 'mo' end || ':' || coalesce(n.ho_ten, '-')
         || case when v.han is not null then ':han' else '' end
  from public.ban_ghi_viec v left join public.nhan_vien n on n.id = v.nguoi_lam_id
  where v.ban_ghi_id = pg_temp.v(k) and v.tieu_de = p_ten $$;
grant execute on function pg_temp.viec(text, text) to authenticated;
insert into t values ('hst', '30000000-0000-0000-0000-000000649a01'), ('ban', '10000000-0000-0000-0000-000000649c01'), ('khac', '10000000-0000-0000-0000-000000649c02'),
  ('sale', '20000000-0000-0000-0000-000000649002'), ('qt', '20000000-0000-0000-0000-000000649003');
insert into t select ma, id from public.module where he_sinh_thai_id = pg_temp.v('hst') and ma in ('crm', 'san_xuat');
insert into t select 'pl', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
insert into t select 'lead', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'lead' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd1', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'd2', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai <> 'huy' and dang_hoat_dong order by thu_tu offset 1 limit 1;
insert into t select 'thang', id from public.module_buoc where pipeline_id = pg_temp.v('pl') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
-- cờ chặng trục (610): cột Deal đầu = Cọc, cột Deal thứ hai = Hợp đồng
update public.module_buoc set chang_truc = 'coc' where id = pg_temp.v('d1');
update public.module_buoc set chang_truc = 'hop_dong' where id = pg_temp.v('d2');
do $$ begin assert pg_temp.v('d1') is not null and pg_temp.v('d2') is not null and pg_temp.v('thang') is not null and pg_temp.v('lead') is not null, 'fixture: đủ cột'; end $$;

create function pg_temp.the(k text, p_buoc text, p_ct text default 'ban') returns void language sql as $$
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao)
  values (pg_temp.v('hst'), pg_temp.v(p_ct), pg_temp.v('crm'), pg_temp.v(p_buoc),
          coalesce((select max(so) from public.ban_ghi where module_id = pg_temp.v('crm')), 0) + 1, 'Deal 649 ' || k, pg_temp.v('sale'), pg_temp.v('sale'));
  insert into t select k, id from public.ban_ghi where tieu_de = 'Deal 649 ' || k;
$$;
create function pg_temp.mau(p_luong text, p_chang text, p_ten text, p_vai text default 'phu_trach', p_ct text default 'ban') returns uuid language sql as $$
  select public.luu_du_an_viec_mau(null, jsonb_build_object('cong_ty_id', pg_temp.v(p_ct), 'luong', p_luong, 'chang', p_chang, 'tieu_de', p_ten, 'han_ngay', 2, 'vai', p_vai))
$$;
grant execute on function pg_temp.mau(text, text, text, text, text) to authenticated;

-- ══ 1. [BM-X1] Chỉ quản trị HST soạn mẫu ══
select pg_temp.la('00000000-0000-0000-0000-000000649003');   -- quản trị công ty, không quản trị HST
do $$ begin
  assert pg_temp.loi('select pg_temp.mau(''hua'', ''coc'', ''X'')') like 'Chỉ quản trị hệ sinh thái%', 'quản trị công ty không soạn được mẫu';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000649001');
do $$ begin
  assert pg_temp.loi('select pg_temp.mau(''lam'', ''coc'', ''X'')') = 'Chọn luồng Hứa hoặc Công nợ', 'luồng Thực hiện hứa chưa mở ở đợt 1';
  assert pg_temp.loi('select pg_temp.mau(''hua'', ''abc'', ''X'')') = 'Chọn chặng', 'chặng phải thuộc 10 chặng';
  insert into t values ('m_coc', pg_temp.mau('hua', 'coc', 'Gọi khách hẹn khảo sát'));
  insert into t values ('m_hd', pg_temp.mau('hua', 'hop_dong', 'Gửi hợp đồng'));
  insert into t values ('m_kt', pg_temp.mau('tien', 'chot_ban_ve', 'Kiểm tiền cọc trước khi đặt xưởng', 'ke_toan'));
  insert into t values ('m_sx', pg_temp.mau('hua', 'san_xuat', 'Báo khách lịch sản xuất'));
  insert into t values ('m_thu', pg_temp.mau('tien', 'cho_thu_tien', 'Thu đợt cuối', 'ke_toan'));
  insert into t values ('m_khac', pg_temp.mau('hua', 'coc', 'Mẫu của công ty khác', 'phu_trach', 'khac'));
end $$;
reset role;

-- ══ 2. [BM-X2] Deal vào cột Cọc → sinh 5 việc, chỉ việc chặng Cọc mở ══
select pg_temp.the('a', 'd1');
do $$ begin
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('a') and du_an_mau_id is not null) = 5, 'sinh đủ 5 việc mẫu của công ty bán';
  assert pg_temp.viec('a', 'Gọi khách hẹn khảo sát') = 'hua:coc:mo:NV 649-02:han', 'chặng Cọc: mở, giao Sale, có hạn: ' || coalesce(pg_temp.viec('a', 'Gọi khách hẹn khảo sát'), 'null');
  assert pg_temp.viec('a', 'Gửi hợp đồng') = 'hua:hop_dong:cho:-', 'chặng chưa tới: chờ, chưa người, chưa hạn';
  assert pg_temp.viec('a', 'Mẫu của công ty khác') is null, '[BM-X5] mẫu công ty khác không áp';
  assert (select han from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('a') and tieu_de = 'Gọi khách hẹn khảo sát') = pg_temp.ngay(2), 'hạn = hôm nay + 2';
end $$;

-- ══ 3. [BM-X3] Sang cột Hợp đồng → mở việc Hợp đồng; Sale nhận tin ══
update public.ban_ghi set buoc_id = pg_temp.v('d2') where id = pg_temp.v('a');
do $$ begin
  assert pg_temp.viec('a', 'Gửi hợp đồng') = 'hua:hop_dong:mo:NV 649-02:han', 'tới chặng Hợp đồng: mở';
  assert pg_temp.viec('a', 'Kiểm tiền cọc trước khi đặt xưởng') = 'tien:chot_ban_ve:cho:-', 'Chốt bản vẽ chưa tới';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('sale') and noi_dung like 'Bạn có việc mới: Gửi hợp đồng%') = 1, 'Sale được báo việc vừa mở';
end $$;
-- đi lùi chặng: việc đã mở giữ nguyên
update public.ban_ghi set buoc_id = pg_temp.v('d1') where id = pg_temp.v('a');
do $$ begin assert pg_temp.viec('a', 'Gửi hợp đồng') like 'hua:hop_dong:mo:%', 'đi lùi không thu hồi việc'; end $$;

-- Chốt rồi bàn giao Sản xuất (xưởng cùng công ty) → chặng Sản xuất: mở Chốt bản vẽ (kế toán) và Sản xuất; Chờ thu tiền vẫn chờ
update public.ban_ghi set buoc_id = pg_temp.v('thang'), ket_thuc_luc = now() where id = pg_temp.v('a');
select pg_temp.la('00000000-0000-0000-0000-000000649002');
do $$ begin
  insert into t values ('sx_a', public.tao_the_san_xuat(pg_temp.v('a'), pg_temp.v('ban'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(20), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
do $$ begin
  assert pg_temp.v('sx_a') is not null, 'fixture: có thẻ Sản xuất';
  assert public.chang_du_an(pg_temp.v('a')) = 'san_xuat', 'chặng dự án = Sản xuất';
  assert pg_temp.viec('a', 'Báo khách lịch sản xuất') = 'hua:san_xuat:mo:NV 649-02:han', 'tới Sản xuất: mở việc Sản xuất';
  assert pg_temp.viec('a', 'Kiểm tiền cọc trước khi đặt xưởng') = 'tien:chot_ban_ve:mo:NV 649-03:han', 'chặng đã qua cũng mở; vai kế toán = người chốt tiền';
  assert pg_temp.viec('a', 'Thu đợt cuối') = 'tien:cho_thu_tien:cho:-', 'Chờ thu tiền chưa tới';
  assert exists (select 1 from public.ban_ghi_nguoi where ban_ghi_id = pg_temp.v('a') and nhan_vien_id = pg_temp.v('qt') and vai = 'tham_gia'), 'kế toán vào tham gia deal';
end $$;

-- ══ 4. [BM-X4] Lưới: việc mẫu đúng ô, có cờ chờ ══
select pg_temp.la('00000000-0000-0000-0000-000000649002');
do $$ declare l jsonb := public.luoi_truc_du_an(pg_temp.v('a')) -> 'viec'; v_thu uuid; v_kt uuid; begin
  select id into v_thu from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('a') and tieu_de = 'Thu đợt cuối';
  select id into v_kt from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('a') and tieu_de = 'Kiểm tiền cọc trước khi đặt xưởng';
  assert l -> v_thu::text = jsonb_build_object('chang', 'cho_thu_tien', 'luong', 'tien', 'cho', true), 'ô Công nợ × Chờ thu tiền, đang chờ: ' || coalesce((l -> v_thu::text)::text, 'null');
  assert l -> v_kt::text = jsonb_build_object('chang', 'chot_ban_ve', 'luong', 'tien'), 'ô Công nợ × Chốt bản vẽ, đã mở (không có cờ cho)';
end $$;

-- ══ 5. [BM-X5] Lead không sinh; công ty không có mẫu không sinh; xoá mẫu giữ việc ══
reset role;
select pg_temp.the('lead1', 'lead');
select pg_temp.the('k', 'd1', 'khac');
do $$ begin
  assert not exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('lead1') and du_an_mau_id is not null), 'lead: không sinh';
  assert (select count(*) from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('k') and du_an_mau_id is not null) = 1, 'công ty khác: chỉ mẫu của nó';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000649004');
do $$ begin
  assert not exists (select 1 from public.du_an_viec_mau where cong_ty_id = pg_temp.v('ban')), 'người công ty khác không đọc mẫu của công ty bán';
  assert pg_temp.loi(format('select public.xoa_du_an_viec_mau(%L)', pg_temp.v('m_thu'))) like 'Chỉ quản trị hệ sinh thái%', 'không phải quản trị HST: không xoá';
  assert pg_temp.loi('select public.chay_viec_mau_du_an(gen_random_uuid())') like 'permission denied%', 'hàm chạy là nội bộ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000649002');
do $$ begin assert (select count(*) from public.du_an_viec_mau) = 5, 'Sale đọc đủ 5 mẫu của công ty mình'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000649001');
do $$ begin perform public.xoa_du_an_viec_mau(pg_temp.v('m_thu')); end $$;
reset role;
do $$ begin
  assert (select du_an_mau_id is null and cho_giai_doan from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('a') and tieu_de = 'Thu đợt cuối'), 'xoá mẫu: việc đã sinh giữ nguyên';
  assert (select relrowsecurity from pg_class where oid = 'public.du_an_viec_mau'::regclass), 'RLS bật';
end $$;

-- ══ 6. [BM-X6] (650) Thêm việc vào ô: đúng luồng theo thẻ, chặng chưa tới thì chờ, dự án tới chặng thì mở; công ty khác không thêm được ══
select pg_temp.the('b', 'd1');   -- deal mới ở chặng Cọc
select pg_temp.la('00000000-0000-0000-0000-000000649002');
do $$ declare v uuid; begin
  insert into t values ('o_hd', public.them_viec_o(pg_temp.v('b'), 'hop_dong', 'hua', jsonb_build_object('tieu_de', 'Hẹn ký hợp đồng')));
  insert into t values ('o_coc', public.them_viec_o(pg_temp.v('b'), 'coc', 'tien', jsonb_build_object('tieu_de', 'Gửi số tài khoản cọc', 'han', pg_temp.ngay(1))));
  assert pg_temp.loi(format('select public.them_viec_o(%L, %L, %L, %L)', pg_temp.v('b'), 'san_xuat', 'lam', '{"tieu_de": "X"}')) like 'Luồng không hợp với thẻ%', 'deal không nhận luồng Thực hiện hứa';
  assert pg_temp.loi(format('select public.them_viec_o(%L, %L, %L, %L)', pg_temp.v('b'), 'abc', 'hua', '{"tieu_de": "X"}')) = 'Chặng không hợp lệ', 'chặng phải thuộc 10 chặng';
  assert pg_temp.loi(format('select public.them_viec_o(%L, %L, %L, %L)', pg_temp.v('b'), 'coc', 'hua', '{"tieu_de": ""}')) = 'Nhập tên việc', 'kiểm dữ liệu như luu_viec_ban_ghi';
end $$;
reset role;
do $$ begin
  assert pg_temp.viec('b', 'Hẹn ký hợp đồng') = 'hua:hop_dong:cho:NV 649-02', 'chặng chưa tới: chờ, người làm = phụ trách: ' || coalesce(pg_temp.viec('b', 'Hẹn ký hợp đồng'), 'null');
  assert pg_temp.viec('b', 'Gửi số tài khoản cọc') = 'tien:coc:mo:NV 649-02:han', 'chặng đã tới: mở, giữ hạn đã nhập';
end $$;
update public.ban_ghi set buoc_id = pg_temp.v('d2') where id = pg_temp.v('b');   -- tới chặng Hợp đồng
do $$ begin
  assert pg_temp.viec('b', 'Hẹn ký hợp đồng') = 'hua:hop_dong:mo:NV 649-02', 'dự án tới chặng: việc thêm tay được mở';
end $$;
-- thẻ Sản xuất cùng công ty: quản trị công ty thêm việc Thực hiện hứa; người công ty khác không thêm được
select pg_temp.la('00000000-0000-0000-0000-000000649003');
do $$ begin
  insert into t values ('o_sx', public.them_viec_o(pg_temp.v('sx_a'), 'cho_giao', 'lam', jsonb_build_object('tieu_de', 'Đóng gói giao hàng')));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000649004');
do $$ begin
  assert pg_temp.loi(format('select public.them_viec_o(%L, %L, %L, %L)', pg_temp.v('sx_a'), 'cho_giao', 'lam', '{"tieu_de": "X"}')) like 'Không có quyền%', 'công ty khác: không thêm việc vào thẻ của công ty bán';
  assert pg_temp.loi(format('select public.kich_hoat_viec_o(%L)', pg_temp.v('a'))) like 'permission denied%', 'hàm mở việc là nội bộ';
end $$;
reset role;
do $$ begin
  assert (select ban_ghi_id = pg_temp.v('sx_a') and luong = 'lam' and chang_truc = 'cho_giao' and cho_giai_doan from public.ban_ghi_viec where id = pg_temp.v('o_sx')),
    'việc nằm trên thẻ Sản xuất, luồng lam, chặng Chờ giao chưa tới → chờ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000649002');
do $$ declare l jsonb; begin
  l := public.luoi_truc_du_an(pg_temp.v('a')) -> 'viec';
  assert l -> pg_temp.v('o_sx')::text = jsonb_build_object('chang', 'cho_giao', 'luong', 'lam', 'cho', true), 'lưới xếp việc thêm tay đúng ô: ' || coalesce((l -> pg_temp.v('o_sx')::text)::text, 'null');
end $$;

rollback;
