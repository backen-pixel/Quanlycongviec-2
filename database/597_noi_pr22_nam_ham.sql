-- 597 v2 (T-454 nối #22, nền main 17a3d6b): các hàm mà dải pkmax-bit (046–299) và dải đội AI (579–596) cùng viết lại.
--   LUẬT (PM, 28/11): không file 3xx nào create or replace một hàm có bản mới nhất ≤299 của pkmax-bit, trừ NGOẠI LỆ có lý do và có pkmax-bit xác nhận
--   (test backend/tests/luatChuHamPkmax.test.js giữ danh sách). Phần việc của đội AI làm bằng TRIGGER / hàm riêng, không sửa thân hàm của pkmax-bit.
--   Đã chuyển ra khỏi 3xx (nhóm A): chuyen_buoc (585 → trigger huy_yeu_cau_khi_ket_thuc, 585), sua_ban_ghi (597 bỏ, 269 đủ),
--   luu_dong_ban_ghi (597 → trigger khoa_dong_hang_the_ket_thuc, mục 9).
--   Còn giữ ở 597 — NGOẠI LỆ nhóm C (chờ pkmax-bit xác nhận):
--   - ds_ban_ghi (gốc 264): bỏ bản (uuid, uuid) do 590 tạo; giữ (uuid, uuid, boolean default false); chèn trần limit 5001 (590; route cắt 5000). Lý do: trần 5000 dòng (K11) buộc sửa thân hàm.
--   - chuyen_lead_noi_bo (gốc 110 + 580/584), luong_den (110 + 584), tao_the_khach (110 + 072 + 584): 5 tham số p_chuyen_tay (KENH-2), thông báo chỉ mã (PII-4), không ghép khách theo SĐT tin nhắn.
--     Thông báo: nhánh gửi cho NGƯỜI phụ trách / người được giao mang tiêu đề (gui_thong_bao 584 tự thay bằng mã khi người nhận không xem được thẻ); nhánh gửi theo VAI TRÒ chỉ mang mã.
--   - gop_doi_tac (gốc 071): N1 — tu_dong_nhat_ky bất biến (587) nên gộp khách phải đổi CỘT TRỎ của dòng nhật ký cũ trong một ngữ cảnh gộp có kiểm soát: cờ dấu giao dịch public._cho_sua_nhat_ky
--     chỉ bật quanh đúng 2 câu UPDATE trong hàm gộp (doi_tac_id → khách giữ; hoi_thoai_id → hội thoại đích vì hội thoại bị gộp bị xoá, khoá ngoại cascade), thêm 1 dòng nhật ký GOP.
--     KHÔNG nới trigger 587 (nới sẽ cho service_role chuyển nhật ký sang khách công ty khác / đặt NULL). Là hàm thứ 5 bật cờ; test 597_gop_doi_tac_nhat_ky (có ca âm).
--   (duoc_vao_kenh: nhóm A — 589 dùng hàm duoc_vao_hop_thu + policy permissive riêng, không viết lại hàm 246.)
--   - nhac_viec_phat_sinh (gốc 255; HQ-12): chống lặp 10 phút theo (việc, người nhận) qua cột mới thong_bao.viec_id, vì 584 thay nội dung thông báo bằng mã thẻ làm so khớp nội dung hỏng.
--   Mục 0: LƯU định nghĩa + TOÀN BỘ ACL (proacl) của 7 hàm vào sao_luu_369.ham; lui bằng 597_noi_pr22_nam_ham_rollback.sql (sao_luu_369.lui()), không phụ thuộc thứ tự chạy số.
--   Mục 6: revoke anon thay_hang_hoa (065) và kpi_nhat_ky_moi (100, trigger) — lỗ quyền của #22.
begin;

-- 0. LƯU trạng thái THỰC TẾ của 7 hàm sắp đổi (mọi bản chữ ký: định nghĩa đầy đủ + TOÀN BỘ ACL proacl, kể cả quyền cấp riêng cho vai khác) để file lui phục hồi ĐÚNG bản đó,
--    không phụ thuộc thứ tự chạy số (vd CSDL đã chạy 195 rồi mới 183). Schema sao_luu_369 không nằm trong public / không lộ qua API; lui xong thì bị xoá.
create schema sao_luu_369;
revoke all on schema sao_luu_369 from public, anon, authenticated;
create table sao_luu_369.ham (
  ten text not null, chu_ky text not null primary key, dinh_nghia text not null, acl aclitem[] not null
);
set local search_path = public, pg_catalog;   -- chu_ky (regprocedure::text) viết theo đường tìm kiếm này, lui() dùng cùng đường
insert into sao_luu_369.ham
select p.proname, p.oid::regprocedure::text, pg_get_functiondef(p.oid), coalesce(p.proacl, acldefault('f', p.proowner))
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname in ('ds_ban_ghi', 'chuyen_lead_noi_bo', 'luong_den', 'tao_the_khach', 'gop_doi_tac', 'nhac_viec_phat_sinh');

-- Phục hồi: bỏ bản chữ ký mới (không có trong bản lưu), dựng lại đúng định nghĩa, rồi đặt ACL đúng bản lưu (thu mọi quyền hiện có, cấp lại từng quyền đã lưu,
-- gồm vai ngoài PUBLIC / anon / authenticated; vai đã bị xoá thì bỏ qua). Gọi từ 597_noi_pr22_nam_ham_rollback.sql (và test lui).
create function sao_luu_369.lui() returns void language plpgsql set search_path = public, pg_catalog as $f$
declare r record; a record; v_chu oid; v_vai text;
begin
  for r in select p.oid::regprocedure::text as sig from pg_proc p
           where p.pronamespace = 'public'::regnamespace
             and p.proname in ('ds_ban_ghi', 'chuyen_lead_noi_bo', 'luong_den', 'tao_the_khach', 'gop_doi_tac', 'nhac_viec_phat_sinh')
             and p.oid::regprocedure::text not in (select chu_ky from sao_luu_369.ham) loop
    execute 'drop function ' || r.sig;
  end loop;
  for r in select * from sao_luu_369.ham loop
    execute r.dinh_nghia;
    select proowner into v_chu from pg_proc where oid = r.chu_ky::regprocedure;
    execute format('revoke all on function %s from public', r.chu_ky);
    for a in select distinct x.grantee from pg_proc p, aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) x
             where p.oid = r.chu_ky::regprocedure and x.grantee <> 0 and x.grantee <> p.proowner loop
      select rolname into v_vai from pg_roles where oid = a.grantee;
      if v_vai is not null then execute format('revoke all on function %s from %I', r.chu_ky, v_vai); end if;
    end loop;
    for a in select x.grantee, x.privilege_type, x.is_grantable from aclexplode(r.acl) x where x.grantee <> v_chu loop
      if a.grantee = 0 then
        execute format('grant %s on function %s to public%s', a.privilege_type, r.chu_ky, case when a.is_grantable then ' with grant option' else '' end);
      else
        select rolname into v_vai from pg_roles where oid = a.grantee;
        if v_vai is not null then
          execute format('grant %s on function %s to %I%s', a.privilege_type, r.chu_ky, v_vai, case when a.is_grantable then ' with grant option' else '' end);
        end if;
      end if;
    end loop;
  end loop;
end $f$;
reset search_path;
revoke execute on function sao_luu_369.lui() from public, anon, authenticated;


-- 1. ds_ban_ghi (gốc: bản 264 của main; chèn trần limit 5001 của 590)
-- (bản (uuid, uuid) nếu có)
drop function if exists public.ds_ban_ghi(uuid, uuid);
create or replace function public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean; v_an int;
  v_dau_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(s.j order by s.ghim desc, s.g_luc desc, s.cap_nhat_luc desc, s.id), '[]'), coalesce(bool_or(s.co_tien), false)
  into v, v_co_tien
  from (
  select b.id, b.cap_nhat_luc, g.luc as g_luc, (g.ban_ghi_id is not null) as ghim, (t.duoc and nc.gia_tri is not null) as co_tien, jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'han_gio', to_char(b.han_gio, 'HH24:MI'), 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', case when v_ma = 'san_xuat' then null else d.sdt end, 'dia_chi', d.dia_chi,
      'ly_do_ket_thuc', b.ly_do_ket_thuc, 'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null, 'vao_buoc_luc', vb.luc,
      -- 260: ngày lắp, tiếp nhận; thẻ Sản xuất: [việc xong, tổng việc] cho % tiến độ, tu_crm = sinh từ deal (chưa tiếp nhận thì nổi bật)
      'ngay_lap', b.ngay_lap, 'ngay_giao', b.ngay_giao, 'tiep_nhan_luc', b.tiep_nhan_luc,   -- 262: ngày giao (Lắp đặt)
      -- 264: số yêu cầu vật tư chưa về (chờ mua / đã đặt) — Tổng quan xưởng đếm "chờ vật tư"
      'cho_vat_tu', case when v_ma = 'san_xuat' then (select count(*) from public.yeu_cau_vat_tu y where y.ban_ghi_id = b.id and y.trang_thai in ('cho_mua', 'da_dat')) end,
      'viec', case when v_ma in ('san_xuat', 'ldvc') then (select jsonb_build_array(count(*) filter (where x.xong_luc is not null), count(*)) from public.ban_ghi_viec x where x.ban_ghi_id = b.id) end,
      -- 262: tu_crm = thẻ nhận bàn giao từ khâu trước (Sản xuất ← deal, Lắp đặt ← Sản xuất) — chưa tiếp nhận thì nổi bật
      'tu_crm', case when v_ma in ('san_xuat', 'ldvc') then exists (select 1 from public.ban_ghi_lien_ket lk where lk.dich_id = b.id) end) as j
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
    where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) vb
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
           coalesce(jsonb_agg(distinct k.ten), '[]') as trang,
           max(h.tin_cuoi_khach) as tin_cuoi,
           least(coalesce(sum(case when h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity') then
             (select count(*) from (select 1 from public.kh_tin_nhan m
                where m.hoi_thoai_id = h.id and m.chieu = 'vao' and m.luc > coalesce(h.doc_luc, '-infinity') limit 99) z)
           else 0 end), 0), 99) as chua_doc
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where h.ban_ghi_id = b.id) kh
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and (not p_chi_mo or public.giu_khi_chi_mo(b, v_dau_thang))
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
  order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc, b.id
  limit 5001) s;   -- K11 (590): trần 5000 + 1 dòng để route biết đã cắt (route báo X-Da-Cat)
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  if p_chi_mo then
    select count(*) into v_an from public.ban_ghi b
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and not public.giu_khi_chi_mo(b, v_dau_thang)
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
    return jsonb_build_object('ds', v, 'so_an', v_an);
  end if;
  return v;
end $function$;
revoke execute on function public.ds_ban_ghi(uuid, uuid, boolean) from public, anon;
grant execute on function public.ds_ban_ghi(uuid, uuid, boolean) to authenticated;

-- 2. chuyen_lead_noi_bo (nội bộ: client không gọi)
drop function if exists public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid);
CREATE OR REPLACE FUNCTION public.chuyen_lead_noi_bo(p_ban_ghi uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid, p_chuyen_tay boolean default false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; nguon public.cong_ty; dich public.cong_ty; v_crm uuid; v_buoc uuid; v_thang uuid; v_dt uuid; d public.doi_tac; v_id uuid;
        v_nv uuid; v_trung uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found then raise exception 'Không có thẻ này'; end if;
  select * into nguon from public.cong_ty where id = b.cong_ty_id;
  if nguon.loai <> 'chung' then raise exception 'Chỉ chuyển được thẻ của đơn vị Marketing chung'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = p_ban_ghi and canh_id = 'chuyen_cong_ty') then
    raise exception 'Thẻ này đã chuyển cho công ty rồi';
  end if;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and loai = 'cong_ty' and dang_hoat_dong;
  if not found then raise exception 'Công ty nhận không hợp lệ'; end if;
  select m.id into v_crm from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = p_cong_ty
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'crm' and m.dang_hoat_dong;
  if v_crm is null then raise exception 'Công ty "%" không thuộc khối có CRM', dich.ten; end if;
  -- 110: bắt đầu ở pipeline của (công ty nhận, khu vực nhận); thẻ nguồn đóng ở cột thắng của CHÍNH pipeline nó đang đứng
  v_buoc := public.buoc_bat_dau(v_crm, p_cong_ty, (select id from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong));
  select id into v_thang from public.module_buoc where pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id)
    and dang_hoat_dong and loai = 'thang' order by thu_tu limit 1;
  if v_thang is null then raise exception 'Module của thẻ chưa có giai đoạn thắng'; end if;
  v_nv := case when public.la_thanh_vien_dang_lam(p_phu_trach, p_cong_ty) then p_phu_trach end;   -- đã nghỉ / chuyển đi → để trống

  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    -- (1) đã có bản chép từ đúng khách nguồn này (cùng người nhắn qua kênh) → dùng lại
    select id into v_dt from public.doi_tac where cong_ty_id = p_cong_ty and nguon_doi_tac_id = d.id order by tao_luc limit 1;
    if v_dt is null and d.sdt is not null then
      -- (2) khách có sẵn cùng SĐT: SĐT lấy từ tin nhắn chưa ai xác minh → KHÔNG tự ghép. Chỉ ghép khi nhân viên nhập SĐT
      --     (nguon = 'nhap_tay') hoặc người chuyển tay xem được khách đó; còn lại tạo bản mới và đánh dấu trùng.
      select x.id into v_trung from public.doi_tac x where x.cong_ty_id = p_cong_ty and x.sdt = d.sdt and x.loai = 'khach'
        and (d.nguon = 'nhap_tay' or not p_chuyen_tay or public.xem_duoc_doi_tac(x.id)) order by x.tao_luc limit 1;
      if v_trung is not null and (d.nguon = 'nhap_tay' or p_chuyen_tay) then v_dt := v_trung; v_trung := null; end if;
      if v_dt is null and v_trung is null then
        select x.id into v_trung from public.doi_tac x where x.cong_ty_id = p_cong_ty and x.sdt = d.sdt and x.loai = 'khach' order by x.tao_luc limit 1;
      end if;
    end if;
    if v_dt is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi, nguon_doi_tac_id, trung_voi_doi_tac_id)
      values (dich.he_sinh_thai_id, p_cong_ty, 'khach', d.ten, d.sdt, d.email, d.dia_chi, d.ghi_chu, d.nguon, public.toi(), d.id, v_trung)
      returning id into v_dt;
    end if;
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || v_crm::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, han_chot, uu_tien, nguoi_tao, doi_tac_id,
                              phu_trach_id, khu_vuc_id)
  values (b.he_sinh_thai_id, p_cong_ty, v_crm, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = v_crm), 0) + 1,
          b.tieu_de, b.mo_ta, b.han_chot, b.uu_tien, public.toi(), v_dt, v_nv,
          (select id from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong))
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_ban_ghi, v_id, 'chuyen_cong_ty', null, 'tom_tat');
  perform set_config('app.ly_do', 'Chuyển cho ' || dich.ten, true);
  update public.ban_ghi set buoc_id = v_thang, cap_nhat_luc = now(), ket_thuc_luc = now() where id = p_ban_ghi;
  -- tin sau của khách vào thẳng thẻ CRM, người của công ty nhận trả lời được
  update public.kh_hoi_thoai set ban_ghi_id = v_id where ban_ghi_id = p_ban_ghi;
  -- báo người được giao; chưa giao ai thì báo quản lý công ty nhận
  perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Lead mới từ Marketing: '
    || case when v_nv is not null then left(b.tieu_de, 200) else public.ma_ban_ghi((select z from public.ban_ghi z where z.id = v_id)) end, v_id)
  from (select v_nv x where v_nv is not null union select y from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y where v_nv is null) s;
  return v_id;
end $function$;
revoke execute on function public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid, boolean) from public, anon, authenticated;

-- 4. luong_den
CREATE OR REPLACE FUNCTION public.luong_den(p_bg uuid, p_pb uuid, p_canh jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  b public.ban_ghi; v_dt jsonb; n jsonb; ch jsonb := coalesce(p_canh -> 'cau_hinh', '{}'); nch jsonb;
  v_sau int := coalesce(nullif(current_setting('app.luong_sau', true), ''), '0')::int;
  v_ct uuid; m public.module; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao text;
  v_nhanh jsonb; v_cong text; v_nd text; v_ds uuid[]; v_luc timestamptz; v_so int; v_doi text[] := '{}';
  v_uu text; v_han date;
begin
  if v_sau >= 50 then raise exception 'Quy trình lặp quá nhiều bước trong một lần chuyển — kiểm tra lại các đường nối vòng'; end if;
  perform set_config('app.luong_sau', (v_sau + 1)::text, true);
  select * into b from public.ban_ghi where id = p_bg;
  select do_thi into v_dt from public.luong_phien_ban where id = p_pb;
  select x into n from jsonb_array_elements(v_dt -> 'nut') x where x ->> 'id' = p_canh ->> 'den';
  if n is null then return; end if;
  nch := coalesce(n -> 'cau_hinh', '{}');

  if n ->> 'loai' = 'module' then
    if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = b.id and canh_id = p_canh ->> 'id') then
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã bàn giao ở lần trước — không tạo trùng');
      return;
    end if;
    v_ct := case when ch ->> 'cong_ty_dich' ~ '^[0-9a-f-]{36}$' then (ch ->> 'cong_ty_dich')::uuid else b.cong_ty_id end;
    -- shortcut: "người bàn giao chọn lúc chuyển" chưa có màn chọn → tạm giao cùng công ty; làm khi có nhu cầu bàn giao liên công ty
    if not exists (select 1 from public.cong_ty where id = v_ct and he_sinh_thai_id = b.he_sinh_thai_id) then
      raise exception 'Quy trình bàn giao sang công ty không thuộc hệ sinh thái';
    end if;
    select * into m from public.module where id = (n ->> 'module_id')::uuid and he_sinh_thai_id = b.he_sinh_thai_id and dang_hoat_dong;
    if not found then raise exception 'Quy trình trỏ tới module đã ngừng — sửa và phát hành lại quy trình'; end if;
    if not exists (select 1 from public.cong_ty_module where cong_ty_id = v_ct and module_id = m.id) then
      raise exception 'Quy trình bàn giao sang "%" nhưng công ty % chưa dùng module này', m.ten, (select ten from public.cong_ty where id = v_ct);
    end if;
    v_giao := coalesce(ch ->> 'giao_cho', 'nguoi_phu_trach_nguon');
    v_pt := case when v_giao like 'vai_tro:%' then public.luong_nguoi_it_viec(v_ct, substr(v_giao, 9), m.id) else b.phu_trach_id end;
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if not found then v_pt := null; end if; -- người nhận không làm ở công ty đích → để "chưa giao"
    v_buoc := public.buoc_bat_dau(m.id, v_ct, tv.khu_vuc_id);   -- 110: pipeline theo công ty đích + khu vực người nhận
    perform pg_advisory_xact_lock(hashtext(v_ct::text || m.id::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, luong_phien_ban_id, luong_nut)
    values (b.he_sinh_thai_id, v_ct, m.id, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = m.id), 0) + 1,
            b.tieu_de, b.mo_ta, v_pt, tv.phong_ban_id, tv.khu_vuc_id, b.han_chot, b.uu_tien, coalesce(public.toi(), b.nguoi_tao), p_pb, n ->> 'id')
    returning id, so into v_id, v_so;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
    values (b.id, v_id, p_canh ->> 'id', p_pb, coalesce(nullif(ch ->> 'nguon_duoc_xem', ''), 'tom_tat'));
    perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
      case when v_giao like 'vai_tro:%'
        then 'Bạn được giao ' || public.ma_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.ma_ban_ghi(b)
        else 'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.nhan_ban_ghi(b) end, v_id);
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Bàn giao sang ' || m.ten || ' #' || v_so || ', giao '
      || coalesce((select ho_ten from public.nhan_vien where id = v_pt), 'chưa có người'));

  elsif n ->> 'loai' = 'duyet' then
    insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_pb, n ->> 'id', nch ->> 'vai_tro')
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) do nothing
    returning id into v_id;
    if v_id is not null then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Cần bạn duyệt: ' || public.ma_ban_ghi(b), b.id)
      from public.nguoi_theo_vai(b.cong_ty_id, nch ->> 'vai_tro') x;
      perform public.luong_ghi(b.id, p_pb, n, 'cho', 'Chờ '
        || coalesce((select ten from public.vai_tro v where v.he_sinh_thai_id = b.he_sinh_thai_id and v.ma = nch ->> 'vai_tro'), nch ->> 'vai_tro') || ' duyệt');
    else
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã có yêu cầu duyệt từ trước');
    end if;

  elsif n ->> 'loai' = 'thong_bao' then
    v_nd := coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — '
      || case when nch ->> 'gui_cho' like 'vai_tro:%' then public.ma_ban_ghi(b) else public.nhan_ban_ghi(b) end;
    v_ds := case when nch ->> 'gui_cho' like 'vai_tro:%'
                 then array(select public.nguoi_theo_vai(b.cong_ty_id, substr(nch ->> 'gui_cho', 9)))
                 else array_remove(array[b.phu_trach_id], null) end;
    perform public.gui_thong_bao(b.he_sinh_thai_id, x, v_nd, b.id) from unnest(v_ds) x;
    if coalesce((nch ->> 'kenh_email')::boolean, false) and cardinality(v_ds) > 0 then
      insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu)
      -- email ra hộp thư ngoài chỉ mang mã việc, không tiêu đề: người nhận theo vai trò chưa chắc có quyền xem việc (mở link phải đăng nhập)
      values (b.he_sinh_thai_id, b.id, p_pb, n ->> 'id', 'email', jsonb_build_object('nguoi', to_jsonb(v_ds), 'noi_dung',
        coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — ['
        || (select md.ten from public.module md where md.id = b.module_id) || ' #' || b.so || ']'));
    end if;
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Báo ' || cardinality(v_ds) || ' người'
      || case when coalesce((nch ->> 'kenh_email')::boolean, false) and cardinality(v_ds) > 0 then ' (kèm email, đang gửi)' else '' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');

  elsif n ->> 'loai' = 're_nhanh' then
    v_cong := 'con_lai';
    for v_nhanh in select x from jsonb_array_elements(coalesce(nch -> 'nhanh', '[]')) x loop
      if public.luong_nhanh_khop(b, v_nhanh) then v_cong := v_nhanh ->> 'id'; exit; end if;
    end loop;
    perform public.luong_ghi(b.id, p_pb, n, 'xong', case when v_cong = 'con_lai' then 'Không khớp điều kiện nào → Còn lại'
      else 'Khớp nhánh ' || (select o from jsonb_array_elements(nch -> 'nhanh') with ordinality e(x, o) where x ->> 'id' = v_cong) end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', v_cong);

  elsif n ->> 'loai' = 'cho' then
    if nch ->> 'kieu' = 'truoc_han' then
      if b.han_chot is null then
        perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Việc chưa có hạn chót — không hẹn được');
        return;
      end if;
      v_luc := ((b.han_chot - coalesce((nch ->> 'so')::int, 1)) + time '08:00') at time zone 'Asia/Ho_Chi_Minh';
    else
      v_luc := now() + make_interval(mins => coalesce((nch ->> 'so')::int, 1)
        * case nch ->> 'don_vi' when 'phut' then 1 when 'gio' then 60 else 1440 end);
    end if;
    insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu, chay_luc)
    values (b.he_sinh_thai_id, b.id, p_pb, n ->> 'id', 'cho',
            jsonb_build_object('bo_neu_ket_thuc', coalesce((nch ->> 'bo_neu_ket_thuc')::boolean, true)), greatest(v_luc, now()))
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) where loai = 'cho' and trang_thai = 'cho' do nothing
    returning id into v_id;
    perform public.luong_ghi(b.id, p_pb, n, case when v_id is null then 'bo_qua' else 'cho' end,
      case when v_id is null then 'Đang chờ từ lần trước' else 'Chờ tới ' || to_char(greatest(v_luc, now()) at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY') end);

  elsif n ->> 'loai' = 'cap_nhat' then
    v_uu := nullif(nch ->> 'uu_tien', '');
    v_han := case when nch ->> 'han_chot_sau' ~ '^\d+$' then (now() at time zone 'Asia/Ho_Chi_Minh')::date + (nch ->> 'han_chot_sau')::int end;
    v_pt := case when nch ->> 'giao_cho' like 'vai_tro:%' then public.luong_nguoi_it_viec(b.cong_ty_id, substr(nch ->> 'giao_cho', 9), b.module_id) end;
    if v_uu in ('thap', 'thuong', 'cao') and v_uu is distinct from b.uu_tien then v_doi := v_doi || ('ưu tiên ' || v_uu); else v_uu := null; end if;
    if v_han is not null and v_han is distinct from b.han_chot then v_doi := v_doi || ('hạn ' || to_char(v_han, 'DD/MM/YYYY')); else v_han := null; end if;
    if v_pt is not null and v_pt is distinct from b.phu_trach_id then
      v_doi := v_doi || ('giao ' || (select ho_ten from public.nhan_vien where id = v_pt));
    else v_pt := null; end if;
    if cardinality(v_doi) > 0 then
      update public.ban_ghi set uu_tien = coalesce(v_uu, uu_tien), han_chot = coalesce(v_han, han_chot),
        phu_trach_id = coalesce(v_pt, phu_trach_id), cap_nhat_luc = now()
      where id = b.id;
      if v_pt is not null then
        perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt, 'Bạn được giao ' || public.ma_ban_ghi(b) || ' (quy trình tự giao)', b.id);
      end if;
    end if;
    perform public.luong_ghi(b.id, p_pb, n, case when cardinality(v_doi) > 0 then 'xong' else 'bo_qua' end,
      case when cardinality(v_doi) > 0 then 'Đổi ' || array_to_string(v_doi, ', ')
           else 'Không có gì cần đổi (giá trị đã đúng, hoặc không ai giữ vai trò cần giao)' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');
  end if;
end $function$;

-- 5. tao_the_khach
CREATE OR REPLACE FUNCTION public.tao_the_khach(k public.ket_noi_kenh, p_hoi_thoai uuid, p_noi_dung text, p_tat boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare h public.kh_hoi_thoai; v_dt uuid; v_buoc uuid; v_bg uuid; v_chuyen boolean := false; v_nv uuid;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  v_dt := h.doi_tac_id;
  if h.ban_ghi_id is not null and exists (select 1 from public.ban_ghi where id = h.ban_ghi_id and ket_thuc_luc is null) then
    return jsonb_build_object('ban_ghi_id', h.ban_ghi_id, 'moi', false, 'chuyen', false);
  end if;
  select public.buoc_bat_dau(m.id, k.cong_ty_id, null) into v_buoc from public.module m where m.id = k.module_id and m.dang_hoat_dong;   -- 110
  if v_buoc is null then raise exception 'Module nhận thẻ của kết nối "%" đã ngừng dùng', k.ten; end if;
  update public.doi_tac set sdt = public.sdt_ban_chep(id), cap_nhat_luc = now() where id = v_dt and sdt is null and public.sdt_ban_chep(id) is not null;
  -- 072: SĐT nằm trong danh sách chặn của HST → không tạo thẻ (tin vẫn ghi, hội thoại về hộp thư của đơn vị nhận lead)
  if public.sdt_bi_chan(k.he_sinh_thai_id, (select coalesce(sdt, public.sdt_ban_chep(id)) from public.doi_tac where id = v_dt)) then
    if h.ban_ghi_id is not null then update public.kh_hoi_thoai set ban_ghi_id = null where id = h.id; end if;
    if (select n.chi_tiet from public.tu_dong_nhat_ky n where n.hoi_thoai_id = h.id and n.viec = 'tao_lead' order by n.id desc limit 1)
       is distinct from 'SĐT bị chặn' then
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'bo_qua', 'SĐT bị chặn');
    end if;
    return jsonb_build_object('ban_ghi_id', null, 'moi', false, 'chuyen', false);
  end if;
  perform pg_advisory_xact_lock(hashtext(k.cong_ty_id::text || k.module_id::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.module_id, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = k.cong_ty_id and module_id = k.module_id), 0) + 1,
          left((select ten from public.doi_tac where id = v_dt) || ' — ' || coalesce(nullif(trim(p_noi_dung), ''), '(tệp / ảnh)'), 300), v_dt)
  returning id into v_bg;
  update public.kh_hoi_thoai set ban_ghi_id = v_bg where id = h.id;
  perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'xong', null);
  if p_tat then perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chay', 'bo_qua', 'Trang đang tắt chạy tự động'); end if;
  -- Trang có công ty sở hữu (037): chuyển ngay sang CRM công ty đó; lỗi thì giữ ở Marketing chung
  if k.cong_ty_so_huu_id is not null and k.cong_ty_so_huu_id <> k.cong_ty_id
     and exists (select 1 from public.cong_ty where id = k.cong_ty_id and loai = 'chung') then
    begin
      v_bg := public.chuyen_lead_noi_bo(v_bg, k.cong_ty_so_huu_id, k.phu_trach_id, k.khu_vuc_id);
      v_chuyen := true;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chuyen_lead', 'xong', 'Chuyển sang ' || (select ten from public.cong_ty where id = k.cong_ty_so_huu_id));
    exception when others then
      raise warning 'Tự chuyển lead của Trang "%" về công ty sở hữu không được: %', k.ten, sqlerrm;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chuyen_lead', 'loi', sqlerrm);
    end;
  end if;
  -- tin lúc chờ đủ tên + SĐT gắn vào thẻ cuối (sau chuyển: thẻ CRM — người nhận thấy cả trong hộp thư)
  update public.kh_tin_nhan set ban_ghi_id = v_bg where hoi_thoai_id = h.id and ban_ghi_id is null;
  if not v_chuyen then
    -- giao người phụ trách của Trang (034); không có thì người ít việc nhất trong vai trò (033)
    v_nv := case when public.la_thanh_vien_dang_lam(k.phu_trach_id, k.cong_ty_id) then k.phu_trach_id end;
    if v_nv is null and coalesce((k.tu_dong -> 'giao_nguoi' ->> 'bat')::boolean, false) then
      v_nv := public.luong_nguoi_it_viec(k.cong_ty_id, k.tu_dong -> 'giao_nguoi' ->> 'vai_tro', k.module_id);
    end if;
    if v_nv is not null then
      update public.ban_ghi set phu_trach_id = v_nv where id = v_bg and phu_trach_id is null;  -- quy trình giao trước thì giữ
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'giao_nguoi', 'xong', 'Giao ' || (select ho_ten from public.nhan_vien where id = v_nv));
    end if;
    if coalesce((k.tu_dong ->> 'bao_lead_moi')::boolean, false) then
      select phu_trach_id into v_nv from public.ban_ghi where id = v_bg;
      -- lead mới: báo người được giao; chưa giao ai thì báo quản lý đơn vị (đã chuyển thì chuyen_lead_noi_bo đã báo)
      perform public.gui_thong_bao(k.he_sinh_thai_id, x, 'Lead mới từ ' || initcap(k.kenh) || ': '
        || case when v_nv is not null then left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200)
                else public.ma_ban_ghi((select z from public.ban_ghi z where z.id = v_bg)) end, v_bg)
      from (select v_nv x where v_nv is not null
            union select y from public.nguoi_theo_vai(k.cong_ty_id, 'quan_tri') y where v_nv is null) s;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'bao_lead', 'xong', null);
    end if;
  end if;
  return jsonb_build_object('ban_ghi_id', v_bg, 'moi', true, 'chuyen', v_chuyen);
end $function$;

-- 6a. gop_doi_tac (071, #22): thân 071 + mở lối ngoại lệ của 587 quanh 2 câu update tu_dong_nhat_ky (không thì gộp khách báo "Nhật ký không được sửa / xoá")
create or replace function public.gop_doi_tac(p_giu uuid, p_bo uuid[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_dau boolean := false; g public.doi_tac; r record; v_bo uuid[]; v_dich uuid; v_the int; v_ht int := 0; v_tin int := 0; n int;
begin
  v_bo := array(select distinct x from unnest(p_bo) x where x is not null and x <> p_giu);
  if cardinality(v_bo) = 0 then raise exception 'Chọn ít nhất một khách để gộp vào khách được giữ'; end if;
  if cardinality(v_bo) > 20 then raise exception 'Mỗi lần gộp tối đa 20 khách'; end if;
  perform 1 from public.doi_tac where id = p_giu or id = any(v_bo) order by id for update;   -- khoá theo thứ tự: hai lần gộp chéo không treo
  select * into g from public.doi_tac where id = p_giu;
  if not found or (select count(*) from public.doi_tac where id = any(v_bo)) <> cardinality(v_bo) then
    raise exception 'Không tìm thấy khách (có thể vừa bị gộp hoặc xoá)';
  end if;
  if not public.sua_duoc_doi_tac(p_giu) then raise exception 'Không có quyền sửa khách được giữ' using errcode = '42501'; end if;
  if public.sdt9(g.sdt) is null then raise exception 'Khách được giữ chưa có số điện thoại'; end if;
  for r in select d.id, d.ten, d.cong_ty_id, d.sdt from public.doi_tac d where d.id = any(v_bo) loop
    if r.cong_ty_id <> g.cong_ty_id then raise exception 'Chỉ gộp khách cùng công ty'; end if;
    if public.sdt9(r.sdt) is distinct from public.sdt9(g.sdt) then raise exception 'Khách "%" khác số điện thoại — chỉ gộp khách trùng SĐT', r.ten; end if;
    if not public.sua_duoc_doi_tac(r.id) then raise exception 'Không có quyền sửa khách "%"', r.ten using errcode = '42501'; end if;
    if exists (select 1 from public.ban_ghi b where b.doi_tac_id = r.id and not public.co_quyen_ban_ghi(b.id, 'sua')) then
      raise exception 'Khách "%" có thẻ bạn không được sửa — nhờ quản lý gộp', r.ten using errcode = '42501';
    end if;
    if exists (select 1 from public.kh_hoi_thoai h where h.doi_tac_id = r.id and not public.quyen_hoi_thoai(h.id, 'sua')) then
      raise exception 'Khách "%" có hội thoại bạn không được sửa — nhờ quản lý gộp', r.ten using errcode = '42501';
    end if;
  end loop;

  update public.doi_tac set
    email = coalesce(email, (select x.email from public.doi_tac x where x.id = any(v_bo) and x.email is not null order by x.cap_nhat_luc desc limit 1)),
    dia_chi = coalesce(dia_chi, (select x.dia_chi from public.doi_tac x where x.id = any(v_bo) and x.dia_chi is not null order by x.cap_nhat_luc desc limit 1)),
    ghi_chu = left(nullif(concat_ws(E'\n', ghi_chu,
      (select string_agg(x.ghi_chu, E'\n' order by x.tao_luc) from public.doi_tac x where x.id = any(v_bo) and x.ghi_chu is not null)), ''), 2000),
    cap_nhat_luc = now()
  where id = p_giu;
  update public.doi_tac_kenh set doi_tac_id = p_giu where doi_tac_id = any(v_bo);

  -- từng hội thoại một: bản giữ đã có hội thoại ở Trang đó (kể cả vừa nhận từ bản bỏ trước) thì dồn tin, chưa có thì đổi chủ
  for r in select h.* from public.kh_hoi_thoai h where h.doi_tac_id = any(v_bo) order by h.tao_luc loop
    select id into v_dich from public.kh_hoi_thoai where ket_noi_id = r.ket_noi_id and doi_tac_id = p_giu;
    if v_dich is null then
      update public.kh_hoi_thoai set doi_tac_id = p_giu where id = r.id;
    else
      delete from public.kh_tin_nhan t where t.hoi_thoai_id = r.id
        and exists (select 1 from public.kh_tin_nhan u where u.hoi_thoai_id = v_dich and u.ma_tin = t.ma_tin);
      update public.kh_tin_nhan set hoi_thoai_id = v_dich where hoi_thoai_id = r.id;
      get diagnostics n = row_count; v_tin := v_tin + n;
  v_dau := not exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current());   -- chỉ xoá dấu nếu CHÍNH lần gọi này tạo dấu (gọi lồng không xoá dấu của hàm ngoài)
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 597: dấu giao dịch (587) — chỉ quanh câu UPDATE cột trỏ dưới
      update public.tu_dong_nhat_ky set hoi_thoai_id = v_dich where hoi_thoai_id = r.id;
  if v_dau then delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current(); end if;
      update public.kh_hoi_thoai set ban_ghi_id = coalesce(ban_ghi_id, r.ban_ghi_id),
        tin_cuoi_luc = greatest(tin_cuoi_luc, r.tin_cuoi_luc), tin_cuoi_khach = greatest(tin_cuoi_khach, r.tin_cuoi_khach)
      where id = v_dich;
      delete from public.kh_hoi_thoai where id = r.id;
    end if;
    v_ht := v_ht + 1;
  end loop;

  -- 580: thẻ đã kết thúc vẫn được gộp khách (nhóm C) — dấu giao dịch miễn trigger chan_doi_khach_the_ket_thuc, chỉ quanh đúng câu UPDATE này
  v_dau := not exists (select 1 from public._cho_doi_khach_the_ket_thuc where txid = pg_catalog.txid_current());
  insert into public._cho_doi_khach_the_ket_thuc (txid) values (pg_catalog.txid_current()) on conflict do nothing;
  update public.ban_ghi set doi_tac_id = p_giu where doi_tac_id = any(v_bo);
  get diagnostics v_the = row_count;
  if v_dau then delete from public._cho_doi_khach_the_ket_thuc where txid = pg_catalog.txid_current(); end if;
  v_dau := not exists (select 1 from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current());   -- chỉ xoá dấu nếu CHÍNH lần gọi này tạo dấu (gọi lồng không xoá dấu của hàm ngoài)
  insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;   -- 597: dấu giao dịch (587) — chỉ quanh câu UPDATE cột trỏ dưới
  update public.tu_dong_nhat_ky set doi_tac_id = p_giu where doi_tac_id = any(v_bo);
  if v_dau then delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current(); end if;
  delete from public.doi_tac where id = any(v_bo);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id)
  values (auth.uid(), 'doi_tac', p_giu::text, 'GOP', jsonb_build_object('gop_tu', to_jsonb(v_bo), 'the', v_the, 'hoi_thoai', v_ht), g.cong_ty_id);
  return jsonb_build_object('khach', cardinality(v_bo), 'the', v_the, 'hoi_thoai', v_ht, 'tin', v_tin);
end $$;

-- 9. Khoá dòng hàng của thẻ đã kết thúc (HQ-03) bằng TRIGGER trên ban_ghi_dong — không viết lại luu_dong_ban_ghi (085, hàm của pkmax-bit).
--   Cùng cách 269 xử lý B7 / Khách: thẻ đã kết thúc NGOÀI nhóm Khách không sửa được dòng hàng; thẻ ở nhóm Khách (056, toàn cột thắng) sửa được nhưng cần quyền chốt
--   (dòng hàng quyết định giá trị = doanh thu đã chốt, như sửa giá trị ở 269). Xoá cascade khi thẻ bị xoá cứng: thẻ không còn thấy được → bỏ qua.
create function public.khoa_dong_hang_the_ket_thuc() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := coalesce(new.ban_ghi_id, old.ban_ghi_id); b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = v_id;
  if found and b.ket_thuc_luc is not null then
    if (select nhom from public.module_buoc where id = b.buoc_id) is distinct from 'khach' then
      raise exception 'Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa';
    elsif not public.co_quyen_ban_ghi(v_id, 'chot') then
      raise exception 'Thẻ khách đã chốt — cần quyền "Chốt / thắng" để sửa dòng hàng' using errcode = '42501';
    end if;
  end if;
  return coalesce(new, old);
end $$;
revoke execute on function public.khoa_dong_hang_the_ket_thuc() from public, anon, authenticated;
create trigger khoa_dong_hang_the_ket_thuc before insert or update or delete on public.ban_ghi_dong
  for each row execute function public.khoa_dong_hang_the_ket_thuc();

-- 10. nhac_viec_phat_sinh (gốc: bản 255 của main; chống lặp theo (việc, người nhận), HQ-12) + cột thong_bao.viec_id
alter table public.thong_bao add column if not exists viec_id uuid;
create index if not exists thong_bao_viec_idx on public.thong_bao (nhan_vien_id, viec_id, tao_luc desc) where viec_id is not null;
create or replace function public.nhac_viec_phat_sinh(p_viec uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ids uuid[]; v_toi uuid := public.toi(); v_ten text; v_loai text; v public.ban_ghi_viec; b public.ban_ghi; v_nd text; v_so int := 0; n uuid;
  v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select * into v from public.ban_ghi_viec where id = p_viec;
  if v.id is null then raise exception 'Không có việc này'; end if;
  v_loai := case when v.ps_nguon is not null then 'việc phát sinh' else 'việc' end;   -- 255: nhắc được mọi việc (trang Giao việc)
  if not public.co_quyen_ban_ghi(v.ban_ghi_id, 'xem') then raise exception 'Không có quyền với thẻ này' using errcode = '42501'; end if;
  if v.xong_luc is not null then raise exception 'Việc đã xong, không cần nhắc'; end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  v_nd := v_ten || ' nhắc ' || v_loai || ' «' || v.tieu_de || '» — ' || public.nhan_ban_ghi(b)
    || case when v.han < v_nay then ' — quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
            when v.han is not null then ' — hạn ' || to_char(v.han, 'DD/MM/YYYY') || coalesce(' ' || to_char(v.han_gio, 'HH24:MI'), '') else '' end;
  for n in select distinct x from unnest(array[v.nguoi_lam_id] || array(select vn.nhan_vien_id from public.ban_ghi_viec_nguoi vn where vn.viec_id = v.id)) x
           where x is not null and x <> v_toi loop
    -- mỗi người một lần / 10 phút cho cùng việc (bấm liên tục không dội thông báo)
    -- 597 (HQ-12): chống lặp theo (id việc, người nhận, 10 phút) qua thong_bao.viec_id — không phụ thuộc nội dung hiển thị (584 thay bằng mã thẻ khi người nhận không xem được thẻ,
    --   vd vừa bị gỡ khỏi thẻ nhưng vẫn được giao việc). Vẫn nhận dạng thông báo cũ chưa có viec_id bằng nội dung.
    if not exists (select 1 from public.thong_bao t where t.nhan_vien_id = n and t.tao_luc > now() - interval '10 minutes'
                   and (t.viec_id = p_viec or (t.ban_ghi_id = b.id and t.noi_dung like '% nhắc ' || v_loai || ' «' || replace(replace(v.tieu_de, '%', '\%'), '_', '\_') || '»%'))) then
      select coalesce(array_agg(t.id), '{}') into v_ids from public.thong_bao t where t.nhan_vien_id = n and t.ban_ghi_id = b.id and t.tao_luc = now();
      perform public.gui_thong_bao(b.he_sinh_thai_id, n, v_nd, b.id);
      -- đánh dấu CHÍNH thông báo vừa gửi (dòng mới của giao dịch này, không có trong v_ids) thuộc việc này
      update public.thong_bao set viec_id = p_viec where nhan_vien_id = n and ban_ghi_id = b.id and viec_id is null and tao_luc = now() and not (id = any(v_ids));
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $function$;

-- 6. Quyền thực thi hàm của #22 mà test quét toàn CSDL (049 / 595 / 596) bắt được (lỗ của #22, vá ở đây vì không sửa file của pkmax-bit):
--    thay_hang_hoa (065, hàm chính sách RLS: anon gọi được) và kpi_nhat_ky_moi (100, trigger: client gọi được).
--    (tao_the_san_xuat: 260 đã tự revoke / grant đúng chữ ký mới — không cần ở đây.)
revoke execute on function public.thay_hang_hoa(uuid, uuid) from public, anon;
grant execute on function public.thay_hang_hoa(uuid, uuid) to authenticated;
revoke execute on function public.kpi_nhat_ky_moi() from public, anon, authenticated;


insert into public.schema_migrations (ten) values ('597_noi_pr22_nam_ham');
commit;
