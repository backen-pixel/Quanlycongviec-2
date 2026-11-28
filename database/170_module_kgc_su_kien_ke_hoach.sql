-- 170: BA MODULE MẪU THAY KHÔNG GIAN CHUNG / SỰ KIỆN / KẾ HOẠCH PHÒNG BAN CỦA QLCV1 (docs/14 #16) — dùng lại khung module, không bảng riêng.
--   QLCV1 mỗi thứ một bộ bảng (crm_assignments* 6 bảng, shared_workspace_error_types, crm_events*, crm_dept_plan_*). Ở đây:
--     · khong_gian_chung — hộp việc giao chéo: giai đoạn = cột kanban (quản trị tự sửa), bình luận / người tham gia có sẵn,
--       tệp + việc bật bằng chuc_nang, trường "Loại lỗi" (chọn một) thay shared_workspace_error_types, hạn chót = lịch hẹn.
--     · su_kien — sự kiện / lịch lắp đặt: hạn chót = ngày sự kiện, người tham gia = ban_ghi_nguoi, trường giờ / địa điểm / loại.
--     · ke_hoach — việc kế hoạch tuần của phòng ban: thẻ = một việc, phòng ban = ban_ghi.phong_ban_id, trường tuần / ngày bắt đầu /
--       KPI / tiến độ; hạn chót = ngày kết thúc. (Nhập Excel kế hoạch để sau.)
--   Khung thêm: module_mau.truong (trường mẫu, chep_module_mau chép khi module chưa có trường); khoá chuc_nang "lich" (kiểu xem Lịch tháng).
--   Gán công ty: ba module vào Khối Kinh doanh (su_kien thêm Khối Vận chuyển – Lắp đặt) — công ty trong khối tự có (031).
--   tao_viec_giao_cheo(thẻ nguồn, dữ liệu): tạo thẻ Không gian chung cùng công ty + ban_ghi_lien_ket (nguồn → thẻ mới, tóm tắt).
--     Quyền: xem được thẻ nguồn + quyền khong_gian_chung.tao ở vị trí thẻ mới (tao_ban_ghi kiểm). Nhân viên được TẠO thẻ giao cho
--     người khác trong công ty (phạm vi công ty) — đó là việc của hộp giao chéo; xem / sửa vẫn chỉ thẻ mình tham gia.
--   Hoàn tác: 170_module_kgc_su_kien_ke_hoach_rollback.sql.
begin;

-- ═════════════ 1. Khung: trường mẫu + khoá "lich" ═════════════
alter table public.module_mau add column truong jsonb not null default '[]' check (jsonb_typeof(truong) = 'array');

-- thân hiện tại (110) + chép trường mẫu cho module chưa có trường nào
CREATE OR REPLACE FUNCTION public.chep_module_mau(p_hst uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu, nhom, chuyen_sang)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu, b.nhom, b.chuyen_sang
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
  insert into public.module_nguon (module_id, he_sinh_thai_id, ma, ten, thu_tu)
    select m.id, p_hst, n.ma, n.ten, n.thu_tu
    from public.module m cross join (values ('facebook', 'Facebook', 1), ('zalo', 'Zalo', 2), ('nhap_tay', 'Nhập tay', 3), ('khac', 'Khác', 4)) n(ma, ten, thu_tu)
    where m.he_sinh_thai_id = p_hst and m.ma in ('crm', 'marketing') on conflict do nothing;
  insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, thu_tu)
    select m.id, p_hst, f.x ->> 'ten', f.x ->> 'kieu', coalesce(f.x -> 'lua_chon', '[]'), f.i::int
    from public.module_mau mm join public.module m on m.he_sinh_thai_id = p_hst and m.ma = mm.ma
    cross join lateral jsonb_array_elements(mm.truong) with ordinality f(x, i)
    where not exists (select 1 from public.module_truong t where t.module_id = m.id);
$function$;

CREATE OR REPLACE FUNCTION public.dat_chuc_nang_module(p_module uuid, p_chuc_nang jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hst uuid; v_k text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_chuc_nang is null or jsonb_typeof(p_chuc_nang) <> 'object' then raise exception 'Dữ liệu chức năng không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_chuc_nang) loop
    -- khoá chỉ thêm vào đây khi khối đó đã có thật
    if v_k <> all (array['doi_tac', 'hoi_thoai', 'tep', 'viec', 'chung_tu', 'hanh_trinh', 'phat_sinh', 'lich']) then raise exception 'Không có chức năng "%"', v_k; end if;
    if jsonb_typeof(p_chuc_nang -> v_k) <> 'boolean' then raise exception 'Chức năng "%" chỉ bật hoặc tắt', v_k; end if;
  end loop;
  update public.module set chuc_nang = chuc_nang || p_chuc_nang where id = p_module;
end $function$;

-- ═════════════ 2. Ba module mẫu ═════════════
insert into public.module_mau (ma, ten, mo_ta, mau, thu_tu, chuc_nang, truong) values
  ('khong_gian_chung', 'Không gian chung', 'Việc giao chéo giữa phòng ban, gắn được với deal CRM', 'tim', 40,
   '{"tep": true, "viec": true, "lich": true}',
   '[{"ten": "Loại lỗi", "kieu": "chon_mot", "lua_chon": ["Yêu cầu của khách", "Lỗi nhân viên", "Lỗi sản xuất", "Lỗi lắp đặt", "Khác"]}]'),
  ('su_kien', 'Sự kiện – Lịch lắp đặt', 'Lịch lắp đặt, khảo sát, bàn giao; người tham gia theo từng sự kiện', 'luc', 50,
   '{"tep": true, "viec": true, "lich": true}',
   '[{"ten": "Loại sự kiện", "kieu": "chon_mot", "lua_chon": ["Lắp đặt", "Khảo sát", "Bàn giao", "Bảo hành", "Gặp khách"]},
     {"ten": "Giờ bắt đầu", "kieu": "chu"}, {"ten": "Địa điểm", "kieu": "chu"}]'),
  ('ke_hoach', 'Kế hoạch phòng ban', 'Việc kế hoạch tuần theo phòng ban, theo dõi tiến độ', 'xam', 60,
   '{"tep": true, "viec": true, "lich": true}',
   '[{"ten": "Tuần (thứ Hai)", "kieu": "ngay"}, {"ten": "Ngày bắt đầu", "kieu": "ngay"}, {"ten": "Nhóm đầu việc", "kieu": "chu"},
     {"ten": "KPI", "kieu": "chu"}, {"ten": "Nơi thực hiện", "kieu": "chu"}, {"ten": "Tiến độ (%)", "kieu": "so"}]');
insert into public.module_buoc_mau (module_ma, ten, loai, thu_tu) values
  ('khong_gian_chung', 'Mới giao', 'bat_dau', 1), ('khong_gian_chung', 'Đang xử lý', 'thuong', 2),
  ('khong_gian_chung', 'Chờ phản hồi', 'thuong', 3), ('khong_gian_chung', 'Hoàn thành', 'thang', 4), ('khong_gian_chung', 'Huỷ', 'huy', 5),
  ('su_kien', 'Lên lịch', 'bat_dau', 1), ('su_kien', 'Đã xác nhận', 'thuong', 2), ('su_kien', 'Đang thực hiện', 'thuong', 3),
  ('su_kien', 'Hoàn thành', 'thang', 4), ('su_kien', 'Huỷ', 'huy', 5),
  ('ke_hoach', 'Kế hoạch', 'bat_dau', 1), ('ke_hoach', 'Đang làm', 'thuong', 2), ('ke_hoach', 'Hoàn thành', 'thang', 3), ('ke_hoach', 'Huỷ', 'huy', 4);
select public.tao_quyen_module('khong_gian_chung', 'Không gian chung', 600);
select public.tao_quyen_module('su_kien', 'Sự kiện – Lịch lắp đặt', 610);
select public.tao_quyen_module('ke_hoach', 'Kế hoạch phòng ban', 620);

-- quyền mặc định theo vai trò, cùng công thức 029 (Marketing); riêng Không gian chung: nhân viên TẠO được ở phạm vi công ty (giao cho người khác)
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi)
select 'quan_tri', q.ma, 'cong_ty' from public.quyen q where q.module in ('khong_gian_chung', 'su_kien', 'ke_hoach')
union all
select 'nhan_vien', q.ma, case when q.ma ~ '\.(xem|sua|chuyen_buoc)$' then 'tham_gia'
                               when q.ma = 'khong_gian_chung.tao' then 'cong_ty' else 'ca_nhan' end
from public.quyen q where q.module in ('khong_gian_chung', 'su_kien', 'ke_hoach')
union all
select c.vai_tro, q.ma, c.pham_vi
from (values ('quan_ly_phong_ban', 'phong_ban'), ('quan_ly_khu_vuc', 'khu_vuc'), ('quan_ly_nhom', 'tham_gia')) c(vai_tro, pham_vi)
cross join public.quyen q where q.module in ('khong_gian_chung', 'su_kien', 'ke_hoach')
on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select v.he_sinh_thai_id, v.ma, m.quyen, m.pham_vi
from public.vai_tro v join public.vai_tro_quyen_mau m on m.vai_tro = v.ma
where m.quyen ~ '^(khong_gian_chung|su_kien|ke_hoach)\.'
on conflict do nothing;

-- ═════════════ 3. Gán khối: Kinh doanh dùng cả ba, Vận chuyển – Lắp đặt dùng Sự kiện ═════════════
CREATE OR REPLACE FUNCTION public.tao_khoi_mac_dinh(p_hst uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_khoi uuid; v_ct uuid;
begin
  insert into public.khoi (he_sinh_thai_id, ma, ten, loai, thu_tu) values
    (p_hst, 'marketing', 'Marketing (chung)', 'chung', 5), (p_hst, 'kinh_doanh', 'Khối Kinh doanh', 'chuc_nang', 10),
    (p_hst, 'san_xuat', 'Khối Sản xuất', 'chuc_nang', 20), (p_hst, 'vc_lap_dat', 'Khối Vận chuyển – Lắp đặt', 'chuc_nang', 30)
  on conflict (he_sinh_thai_id, ma) do nothing;
  -- 170: một khối dùng nhiều module
  insert into public.khoi_module (khoi_id, module_id, he_sinh_thai_id)
  select k.id, m.id, p_hst from public.khoi k
  join public.module m on m.he_sinh_thai_id = p_hst and m.ma = any (case k.ma when 'marketing' then array['marketing']
                                                                         when 'kinh_doanh' then array['crm', 'khong_gian_chung', 'su_kien', 'ke_hoach']
                                                                         when 'san_xuat' then array['san_xuat'] when 'vc_lap_dat' then array['ldvc', 'su_kien'] end)
  where k.he_sinh_thai_id = p_hst
  on conflict do nothing;
  -- đơn vị Marketing chung: nơi nối Trang / OA, nơi thẻ lead nằm trước khi chia cho công ty
  select id into v_khoi from public.khoi where he_sinh_thai_id = p_hst and loai = 'chung';
  select id into v_ct from public.cong_ty where he_sinh_thai_id = p_hst and loai = 'chung';
  if v_ct is null then
    insert into public.cong_ty (he_sinh_thai_id, ma, ten, loai) values (p_hst, 'MKT-CHUNG', 'Marketing chung', 'chung') returning id into v_ct;
  end if;
  insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id) values (v_ct, v_khoi, p_hst) on conflict do nothing;
end $function$;

-- HST đang có: chép module + giai đoạn + trường, rồi gắn vào khối (tạo khối nếu thiếu; trigger 031 tính lại cong_ty_module)
select public.chep_module_mau(id) from public.he_sinh_thai;
select public.tao_khoi_mac_dinh(id) from public.he_sinh_thai;

-- ═════════════ 4. Việc giao chéo từ một thẻ ═════════════
create function public.tao_viec_giao_cheo(p_nguon uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_m uuid; v_id uuid; v_pt uuid;
begin
  select * into b from public.ban_ghi where id = p_nguon;
  if not found or not public.co_quyen_ban_ghi(p_nguon, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) = 'khong_gian_chung' then raise exception 'Thẻ này đã là việc giao chéo'; end if;
  select m.id into v_m from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'khong_gian_chung' and m.dang_hoat_dong;
  if v_m is null then raise exception 'Công ty chưa dùng module Không gian chung'; end if;
  -- chỉ nhận các cột của thẻ mới; tao_ban_ghi kiểm quyền tạo ở vị trí người nhận, trường, hạn
  v_id := public.tao_ban_ghi(b.cong_ty_id, v_m, coalesce(p_du_lieu, '{}') - array['gia_tri', 'buoc_id', 'he_sinh_thai_id', 'cong_ty_id', 'module_id']);
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
  values (p_nguon, v_id, 'tay:khong_gian_chung:' || v_id, null, 'tom_tat');
  select phu_trach_id into v_pt from public.ban_ghi where id = v_id;
  if v_pt is distinct from public.toi() and v_pt is not null then
    perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
      'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b), v_id);
  end if;
  return v_id;
end $$;
revoke execute on function public.tao_viec_giao_cheo(uuid, jsonb) from public, anon;
grant execute on function public.tao_viec_giao_cheo(uuid, jsonb) to authenticated;

insert into public.schema_migrations (ten) values ('170_module_kgc_su_kien_ke_hoach');
commit;
