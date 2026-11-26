-- Kiểm 031: khối mặc định + đơn vị Marketing chung khi tạo HST, công ty mới vào khối chức năng, cong_ty_module tự tính,
-- quản lý khối (quyền, khối chung không nhận công ty thường), chuyển lead Marketing → CRM công ty (khách, liên kết, hội thoại). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · MK = đội Marketing (quản lý đơn vị Marketing chung) · SA = quản lý công ty A · NA = nhân viên A
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000310' || x)::uuid, 'u31' || x || '@t.local'
from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000031a01', 'h-031', 'H31');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000031a01', '30000000-0000-0000-0000-000000031a01', 'A31', 'A31');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000310' || x)::uuid, '30000000-0000-0000-0000-000000031a01', ('00000000-0000-0000-0000-0000000310' || x)::uuid, '31-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000031a01', '20000000-0000-0000-0000-000000031001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000031a01' and loai = 'chung';
insert into t select 'k_' || ma, id from public.khoi where he_sinh_thai_id = '30000000-0000-0000-0000-000000031a01';
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000031a01';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000031002', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000031003', '10000000-0000-0000-0000-000000031a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000031004', '10000000-0000-0000-0000-000000031a01', 'nhan_vien', '2024-01-01');

-- ── HST mới: 4 khối, đơn vị Marketing chung chỉ có Marketing; công ty mới có CRM / SX / LĐVC, không có Marketing ──
do $$ begin
  assert (select count(*) from public.khoi where he_sinh_thai_id = '30000000-0000-0000-0000-000000031a01') = 4, '4 khối mặc định';
  assert (select loai from public.khoi where id = pg_temp.v('k_marketing')) = 'chung', 'Marketing là khối chung';
  assert pg_temp.v('mkt_ct') is not null, 'có đơn vị Marketing chung';
  assert (select array_agg(m.ma order by m.ma) from public.cong_ty_module cm join public.module m on m.id = cm.module_id
          where cm.cong_ty_id = pg_temp.v('mkt_ct')) = array['marketing'], 'đơn vị chung chỉ dùng Marketing';
  assert (select array_agg(m.ma order by m.ma) from public.cong_ty_module cm join public.module m on m.id = cm.module_id
          where cm.cong_ty_id = '10000000-0000-0000-0000-000000031a01') = array['crm', 'ke_hoach', 'khong_gian_chung', 'ldvc', 'san_xuat', 'su_kien'], 'công ty mới: CRM, SX, LĐVC + ba module 170';
  assert (select chuc_nang ->> 'hoi_thoai' from public.module where id = pg_temp.v('m_crm')) = 'true', 'CRM xem được hội thoại lead nhận về';
end $$;

-- ── Quản lý khối: chỉ quản trị HST; khối chung không nhận công ty thường; khối chức năng không nhận đơn vị chung ──
select pg_temp.la('00000000-0000-0000-0000-000000031003');
do $$ begin
  begin perform public.dat_khoi(pg_temp.v('k_kinh_doanh'), null, '{}'); raise exception 'LỖI: quản lý công ty đổi khối'; exception when insufficient_privilege then null; end;
  begin perform public.luu_khoi('30000000-0000-0000-0000-000000031a01', null, 'Khối lạ'); raise exception 'LỖI: quản lý công ty tạo khối'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000031001');
do $$ declare v uuid; begin
  begin perform public.dat_khoi(pg_temp.v('k_marketing'), null, array['10000000-0000-0000-0000-000000031a01'::uuid]);
    raise exception 'LỖI: khối chung nhận công ty thường'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_khoi(pg_temp.v('k_kinh_doanh'), null, array[pg_temp.v('mkt_ct')]);
    raise exception 'LỖI: khối chức năng nhận đơn vị chung'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.xoa_khoi(pg_temp.v('k_marketing')); raise exception 'LỖI: xoá được khối chung';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- 032: khối chung phải giữ module Marketing và đơn vị Marketing chung
  begin perform public.dat_khoi(pg_temp.v('k_marketing'), '{}', null); raise exception 'LỖI: gỡ Marketing khỏi khối chung';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_khoi(pg_temp.v('k_marketing'), null, '{}'); raise exception 'LỖI: gỡ đơn vị chung khỏi khối chung';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  -- khối mới dùng CRM + LĐVC; A rời Khối VC–LĐ nhưng vào khối mới → vẫn có LĐVC (hợp các khối)
  v := public.luu_khoi('30000000-0000-0000-0000-000000031a01', null, 'Khối Dịch vụ');
  perform public.dat_khoi(v, array[pg_temp.v('m_ldvc')], array['10000000-0000-0000-0000-000000031a01'::uuid]);
  perform public.dat_khoi(pg_temp.v('k_vc_lap_dat'), null, '{}');
  assert exists (select 1 from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000031a01' and module_id = pg_temp.v('m_ldvc')),
    'còn LĐVC nhờ khối khác';
  perform public.xoa_khoi(v);
  assert not exists (select 1 from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000031a01' and module_id = pg_temp.v('m_ldvc')),
    'xoá khối → mất LĐVC';
end $$;

-- ── Lead ở Marketing chung: MK tạo thẻ + khách; có tin nhắn Facebook ──
select pg_temp.la('00000000-0000-0000-0000-000000031002');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi(pg_temp.v('mkt_ct'), pg_temp.v('m_marketing'), '{"tieu_de": "Chị Hoa hỏi tủ bếp", "mo_ta": "Cần báo giá"}');
  insert into t values ('the', v);
  insert into t values ('kh', public.luu_doi_tac(pg_temp.v('mkt_ct'), null, '{"ten": "Chị Hoa", "sdt": "0911222333"}'));
  perform public.gan_doi_tac(v, pg_temp.v('kh'));
end $$;
reset role;
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000031a01', '30000000-0000-0000-0000-000000031a01', (select v from t where k = 'mkt_ct'), 'facebook', '31313131', 'Trang chung',
        (select v from t where k = 'm_marketing'));
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id)
values ('71000000-0000-0000-0000-000000031a01', '30000000-0000-0000-0000-000000031a01', (select v from t where k = 'mkt_ct'),
        '70000000-0000-0000-0000-000000031a01', (select v from t where k = 'kh'), (select v from t where k = 'the'));
insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc)
values ('71000000-0000-0000-0000-000000031a01', (select v from t where k = 'the'), 'vao', 'm1', 'Tủ bếp chữ L 3m giá bao nhiêu?', now());

-- ── Chuyển lead: người không có quyền chốt thẻ Marketing bị chặn ──
-- 032: nhà cung cấp trùng SĐT ở công ty A không bị gắn nhầm làm khách của lead
insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt) values
  ('30000000-0000-0000-0000-000000031a01', '10000000-0000-0000-0000-000000031a01', 'ncc', 'NCC trùng số', '0911222333');
select pg_temp.la('00000000-0000-0000-0000-000000031003');
do $$ declare v uuid; begin
  -- 032: thẻ ở công ty thường (dù có quyền chốt) không lấy được danh sách công ty nhận — khỏi lộ tên mọi công ty
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000031a01', pg_temp.v('m_crm'), '{"tieu_de": "Deal A"}');
  assert public.cong_ty_nhan_lead(v) = '[]'::jsonb, 'thẻ công ty thường: rỗng';
  begin perform public.chuyen_lead_cong_ty(pg_temp.v('the'), '10000000-0000-0000-0000-000000031a01');
    raise exception 'LỖI: quản lý công ty A tự kéo lead Marketing'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000031002');
do $$ declare v uuid; begin
  assert (select jsonb_agg(x ->> 'id') from jsonb_array_elements(public.cong_ty_nhan_lead(pg_temp.v('the'))) x)
         = jsonb_build_array('10000000-0000-0000-0000-000000031a01'), 'chỉ công ty kinh doanh có CRM';
  begin perform public.chuyen_lead_cong_ty(pg_temp.v('the'), pg_temp.v('mkt_ct'));
    raise exception 'LỖI: chuyển cho chính đơn vị chung'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  v := public.chuyen_lead_cong_ty(pg_temp.v('the'), '10000000-0000-0000-0000-000000031a01');
  insert into t values ('crm', v);
  begin perform public.chuyen_lead_cong_ty(pg_temp.v('the'), '10000000-0000-0000-0000-000000031a01');
    raise exception 'LỖI: chuyển một lead hai lần'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;
do $$ begin
  assert (select b.cong_ty_id = '10000000-0000-0000-0000-000000031a01' and b.module_id = pg_temp.v('m_crm') and mb.loai = 'bat_dau'
                 and b.tieu_de = 'Chị Hoa hỏi tủ bếp' and b.mo_ta = 'Cần báo giá'
          from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id where b.id = pg_temp.v('crm')), 'thẻ CRM ở bước bắt đầu của công ty A';
  assert (select d.cong_ty_id = '10000000-0000-0000-0000-000000031a01' and d.sdt = '0911222333' and d.id <> pg_temp.v('kh') and d.loai = 'khach'
          from public.ban_ghi b join public.doi_tac d on d.id = b.doi_tac_id where b.id = pg_temp.v('crm')), 'chép khách sang công ty A (không lấy NCC trùng số)';
  assert (select mb.loai = 'thang' and b.ket_thuc_luc is not null from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id
          where b.id = pg_temp.v('the')), 'thẻ Marketing sang giai đoạn thắng';
  assert exists (select 1 from public.ban_ghi_lien_ket where nguon_id = pg_temp.v('the') and dich_id = pg_temp.v('crm') and canh_id = 'chuyen_cong_ty'), 'nối liên kết';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000031003' and noi_dung like 'Lead mới từ Marketing:%'), 'báo quản lý công ty A';
end $$;

-- ── Công ty nhận: thấy thẻ CRM + hội thoại khách đã nói với Marketing, KHÔNG thấy thẻ Marketing gốc ──
select pg_temp.la('00000000-0000-0000-0000-000000031003');
do $$ begin
  assert jsonb_array_length(public.hoi_thoai_cua_the(pg_temp.v('crm'))) = 1, 'thấy hội thoại của lead';
  assert public.hoi_thoai_cua_the(pg_temp.v('crm')) -> 0 ->> 'noi_dung' = 'Tủ bếp chữ L 3m giá bao nhiêu?', 'đúng tin';
  assert not exists (select 1 from public.ban_ghi where id = pg_temp.v('the')), 'không thấy thẻ Marketing gốc';
end $$;
-- nhân viên A chưa được giao thẻ thì chưa thấy (như mọi thẻ chưa giao)
select pg_temp.la('00000000-0000-0000-0000-000000031004');
do $$ begin
  begin perform public.hoi_thoai_cua_the(pg_temp.v('crm')); raise exception 'LỖI: NV chưa giao thấy hội thoại'; exception when insufficient_privilege then null; end;
end $$;

reset role;
rollback;
