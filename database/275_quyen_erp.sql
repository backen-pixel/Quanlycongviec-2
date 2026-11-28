-- 275: QUYỀN RIÊNG cho chức năng ERP mới (260–274) — trước đây mượn quyền chung, có chỗ quá rộng (thợ xưởng "Sửa" thẻ mình tham gia
--   thì đặt được xưởng khác, xếp lại lịch xưởng). Bốn quyền mới, hiện ở ma trận quyền (Phân quyền vai trò / quyền riêng từng người):
--   · crm.ban_giao "Bàn giao Sản xuất / Lắp đặt" (thay crm.sua): tao_the_san_xuat, ds_cong_ty_xuong, ke_hoach_ldvc, dat_ngay_lap, chia_se_tep, cờ tao_sx của hành trình.
--   · san_xuat.ke_hoach "Xếp kế hoạch sản xuất" (thay sửa / chốt): dat_ngay_xong_kh, dat_suc_lam (cả công ty), cột sua + sua_suc_lam của ke_hoach_xuong.
--   · san_xuat.dat_xuong "Đơn phát sinh / Đặt xưởng khác" (thay sửa): tao_sx_con, ds_xuong_khac.
--   · ldvc.ghi_de_cong "Ghi đè cổng giao hàng" (thay chốt): ghi_de_cong_giao, cờ ghi_de của trang_thai_cong.
--   Mỗi quyền mới chép vai trò + phạm vi từ quyền đang dùng (crm.sua, san_xuat.chot, san_xuat.tao, ldvc.chot) — SIẾT thợ xưởng
--   (tạo đơn con, xếp lịch), không ai khác mất việc đang làm được; quản trị bớt / thêm ở ma trận quyền.
--   Thân hàm = bản đang chạy (260–274) + đổi đúng chỗ kiểm quyền. chuyen_buoc không đổi. Hoàn tác: 275_quyen_erp_rollback.sql.
begin;

insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu, ap_pham_vi, module) values
  ('crm.ban_giao', 'CRM — Kinh doanh', 'Bàn giao Sản xuất / Lắp đặt', 'Lập kế hoạch SX & VC/LĐ: bàn giao xưởng, đổi ngày lắp, chọn đơn vị lắp + ngày lấy hàng, chia sẻ tài liệu deal cho xưởng', 308, true, 'crm'),
  ('san_xuat.ke_hoach', 'Sản xuất', 'Xếp kế hoạch sản xuất', 'Xếp ngày xưởng dự kiến xong (trang Kế hoạch sản xuất); phạm vi cả công ty thì đặt được sức làm', 408, true, 'san_xuat'),
  ('san_xuat.dat_xuong', 'Sản xuất', 'Đơn phát sinh / Đặt xưởng khác', 'Tạo đơn phát sinh cùng xưởng, tách hạng mục sang xưởng khác (thẻ Sản xuất mới)', 409, true, 'san_xuat'),
  ('ldvc.ghi_de_cong', 'Lắp đặt – Vận chuyển', 'Ghi đè cổng giao hàng', 'Cho giao / lắp khi deal chưa thu đủ các đợt tới hạn — bắt lý do, ghi nhật ký', 508, true, 'ldvc')
on conflict (ma) do nothing;

-- quyền mới chép đúng vai trò + phạm vi (cả quyền riêng từng người, kể cả dòng "bớt") của quyền đang dùng cho việc đó — không ai mất việc đang làm được
create temp table q275 (moi text, cu text) on commit drop;
insert into q275 values ('crm.ban_giao', 'crm.sua'), ('san_xuat.ke_hoach', 'san_xuat.chot'), ('san_xuat.dat_xuong', 'san_xuat.tao'), ('ldvc.ghi_de_cong', 'ldvc.chot');
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi) select m.vai_tro, q.moi, m.pham_vi from public.vai_tro_quyen_mau m join q275 q on q.cu = m.quyen on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi) select v.he_sinh_thai_id, v.vai_tro, q.moi, v.pham_vi from public.vai_tro_quyen v join q275 q on q.cu = v.quyen on conflict do nothing;
insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi) select r.he_sinh_thai_id, r.nhan_vien_id, r.cong_ty_id, q.moi, r.pham_vi
from public.quyen_rieng r join q275 q on q.cu = r.quyen on conflict do nothing;

CREATE OR REPLACE FUNCTION public.tao_the_san_xuat(p_deal uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_ct uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
        v_ngay date; v_truong jsonb; v_so_ngay int; v_dh uuid; v_nguoi uuid[]; n uuid; v_tay boolean := true;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, b.cong_ty_id);
  select m.id into v_sx from public.module m
  join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = b.he_sinh_thai_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  begin
    v_ngay := nullif(p_du_lieu ->> 'ngay_lap', '')::date;
  exception when others then raise exception 'Ngày lắp không hợp lệ';
  end;
  v_truong := public.chuan_truong(v_sx, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);

  -- Quy trình đang chạy có đường nối CRM → Sản xuất (cùng công ty): đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  if v_ct = b.cong_ty_id then
    select pb.id, c into v_pb, v_canh
    from public.luong l
    join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                  order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
    cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
    where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
      and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
      and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
      -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
      and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
    order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
    limit 1;
  end if;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    v_tay := false;
    if v_id is null then return null; end if;   -- đường có nút duyệt: thẻ sinh sau khi duyệt (deal chưa chuyển cột)
  end if;

  if v_tay then
    select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if found then v_pt := b.phu_trach_id; end if;   -- người phụ trách deal không thuộc xưởng / đã nghỉ → theo người mặc định
    -- 111: cột bắt đầu theo pipeline của công ty / khu vực thẻ Sản xuất (110)
    v_buoc := public.buoc_bat_dau(v_sx, v_ct, tv.khu_vuc_id);
    if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
    select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
    where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
      and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
    if v_pt is null and v_nguoi is not null then
      v_pt := v_nguoi[1];
      select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    end if;
    select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
    values (b.he_sinh_thai_id, v_ct, v_sx, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
            b.tieu_de,
            -- khách thuộc công ty bán (FK doi_tac theo công ty): xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
            case when v_ct = b.cong_ty_id then b.mo_ta else nullif(concat_ws(E'\n\n',
              (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '') from public.doi_tac d where d.id = b.doi_tac_id),
              b.mo_ta), '') end,
            v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(v_ngay - v_so_ngay, b.han_chot), b.uu_tien, coalesce(public.toi(), b.nguoi_tao),
            case when v_ct = b.cong_ty_id then b.doi_tac_id end,
            v_ngay, v_truong)
    returning id into v_id;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
    on conflict do nothing;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
    foreach n in array (select coalesce(array_agg(distinct x), '{}') from unnest(coalesce(v_nguoi, '{}') || v_pt) x) loop
      continue when n is null;   -- như trước 260: người tự giao cho mình vẫn có thông báo (mở thẻ từ chuông)
      perform public.gui_thong_bao(b.he_sinh_thai_id, n,
        'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
        || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || '). Bấm "Tiếp nhận" khi xưởng nhận lệnh.', v_id);
    end loop;
  else
    -- luồng đã tạo thẻ: chỉ bổ sung ngày lắp + trường
    update public.ban_ghi set ngay_lap = v_ngay, truong = coalesce(truong, '{}') || v_truong where id = v_id;
  end if;
  if v_ngay is not null then update public.ban_ghi set ngay_lap = v_ngay where id = p_deal; end if;   -- deal giữ ngày lắp (lời hứa với khách)

  -- Hạng mục cho xưởng: chụp đơn hàng mới nhất chưa huỷ, chưa có đơn thì dòng hàng deal. Giá = 0 (xưởng không thấy giá).
  select c.id into v_dh from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'don_hang' and c.trang_thai <> 'huy' order by c.tao_luc desc limit 1;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.chung_tu_dong d where v_dh is not null and d.chung_tu_id = v_dh
  union all
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where v_dh is null and d.ban_ghi_id = p_deal;

  -- 268: phụ kiện / đá trong hạng mục (báo giá / đơn hàng) → yêu cầu mua cho xưởng, người mua hàng được báo
  perform public.yc_mua_tu_hang_muc(v_id, false);

  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then
    perform public.chuyen_buoc(p_deal, (p_du_lieu ->> 'buoc_id')::uuid, null);
  end if;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_cong_ty_xuong(p_deal uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  select id into v_sx from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'san_xuat' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten,
                  -- 270: cột (trừ huỷ) của pipeline chứa cột bắt đầu ở xưởng này, kèm số ngày trước lắp
                  'buoc', (select coalesce(jsonb_agg(jsonb_build_object('ten', g.ten, 'loai', g.loai, 'so_ngay_truoc_lap', g.so_ngay_truoc_lap) order by g.thu_tu), '[]')
                           from public.module_buoc g
                           where g.pipeline_id = (select pipeline_id from public.module_buoc where id = public.buoc_bat_dau(v_sx, c.id, null))
                             and g.dang_hoat_dong and g.loai <> 'huy'))
                  order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_sx
                where c.he_sinh_thai_id = b.he_sinh_thai_id),
    -- 271: đơn vị lắp đặt chọn được khi lập kế hoạch
    'cong_ty_ld', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
                   from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id
                   join public.module m on m.id = cm.module_id and m.ma = 'ldvc' and m.dang_hoat_dong and m.he_sinh_thai_id = b.he_sinh_thai_id
                   where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'truong', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'kieu', t.kieu, 'lua_chon', t.lua_chon, 'bat_buoc', t.bat_buoc) order by t.thu_tu), '[]')
               from public.module_truong t where t.module_id = v_sx),
    'ngay_lap', b.ngay_lap,
    'co_san_xuat', public.the_sx_cua_deal(p_deal) is not null);
end $function$;

CREATE OR REPLACE FUNCTION public.ke_hoach_ldvc(p_deal uuid, p_cong_ty uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_sx uuid; v_id uuid;
begin
  if not exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_deal and m.ma = 'crm') then
    raise exception 'Kế hoạch lắp đặt lập từ deal CRM';
  end if;
  if not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501'; end if;
  v_sx := public.the_sx_cua_deal(p_deal);
  if v_sx is null then raise exception 'Deal chưa bàn giao Sản xuất — bàn giao xưởng trước'; end if;
  if p_cong_ty is null then raise exception 'Chọn đơn vị lắp đặt'; end if;
  perform set_config('app.ldvc_tu_deal', v_sx::text, true);
  v_id := public.tao_the_ldvc(v_sx, p_cong_ty, coalesce(p_du_lieu, '{}') - 'buoc_id');
  perform set_config('app.ldvc_tu_deal', '', true);
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.dat_ngay_lap(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  if b.ngay_lap is not distinct from p_ngay then return; end if;
  update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now() where id = p_id;
  -- 262: cả thẻ Lắp đặt (con của thẻ Sản xuất — hai bước)
  for d in select x.* from public.ban_ghi x join public.module m on m.id = x.module_id
           where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
             and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                          union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id) loop
    update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now(),
      han_chot = coalesce((select p_ngay - g.so_ngay_truoc_lap from public.module_buoc g where g.id = d.buoc_id and g.so_ngay_truoc_lap is not null), han_chot)
    where id = d.id;
    perform public.gui_thong_bao(d.he_sinh_thai_id, d.phu_trach_id, 'Ngày lắp của ' || public.nhan_ban_ghi(d) || ' đổi: '
      || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || coalesce(to_char(p_ngay, 'DD/MM/YYYY'), 'bỏ ngày'), d.id);
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.chia_se_tep(p_id uuid, p_chia_se boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.ban_ghi_tep;
begin
  select * into t from public.ban_ghi_tep where id = p_id;
  if not found or not public.co_quyen_ban_ghi(t.ban_ghi_id, 'sua') then raise exception 'Cần quyền sửa thẻ để chia sẻ tệp' using errcode = '42501'; end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = t.ban_ghi_id) <> 'crm' then
    raise exception 'Chỉ chia sẻ tệp của thẻ CRM sang xưởng / lắp đặt';
  end if;
  if not public.co_quyen_ban_ghi(t.ban_ghi_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để chia sẻ tệp cho xưởng' using errcode = '42501';
  end if;
  update public.ban_ghi_tep set chia_se_xuong = coalesce(p_chia_se, false) where id = p_id;
end $function$;

CREATE OR REPLACE FUNCTION public.hanh_trinh_ban_ghi(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_goc uuid;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  -- 262: thẻ Sản xuất / Lắp đặt xem hành trình từ deal gốc (tóm tắt, không tiền) — như deal thấy xưởng
  v_goc := coalesce(public.the_deal_goc(p_id), p_id);
  return jsonb_build_object(
    'goc', public.tom_tat_the(v_goc),
    'the', (with recursive c(id, cha, sau, duong, tao_luc) as (
        select lk.dich_id, lk.nguon_id, 1, array[v_goc, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        where lk.nguon_id = v_goc and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, lk.nguon_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem')))
      select coalesce(jsonb_agg(public.tom_tat_the(x.id) || jsonb_build_object('cha_id', x.cha, 'sau', x.sau) order by x.sau, x.tao_luc), '[]')
      from (select distinct on (id) * from c order by id, sau) x),
    'tao_sx', v_ma = 'crm' and public.the_sx_cua_deal(p_id) is null and public.co_quyen_ban_ghi(p_id, 'ban_giao')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy')
      and exists (select 1 from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
                  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong),
    -- 262: thẻ Sản xuất chưa bàn giao Lắp đặt, người hỏi sửa được → nút Bàn giao Lắp đặt
    'tao_ld', v_ma = 'san_xuat' and public.the_ldvc_cua(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy'));
end $function$;

CREATE OR REPLACE FUNCTION public.tao_sx_con(p_sx uuid, p_kieu text, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_sx uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_ten text; v_ghi text;
        v_dong uuid[]; v_nguoi uuid[]; n uuid; v_so_ngay int; d jsonb := coalesce(p_du_lieu, '{}');
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'dat_xuong') then raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ Sản xuất' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ tạo đơn phát sinh / đặt xưởng khác từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if p_kieu is null or p_kieu not in ('phat_sinh', 'xuong_khac') then raise exception 'Kiểu không hợp lệ'; end if;
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  v_ten := nullif(trim(coalesce(d ->> 'tieu_de', '')), '');
  v_ghi := nullif(left(trim(coalesce(d ->> 'ghi_chu', '')), 1000), '');
  if p_kieu = 'phat_sinh' then
    v_ct := s.cong_ty_id; v_ten := coalesce(v_ten, 'Phát sinh — ' || s.tieu_de);
  else
    v_ct := nullif(d ->> 'cong_ty_id', '')::uuid; v_ten := coalesce(v_ten, s.tieu_de);
    if v_ct is null or v_ct = s.cong_ty_id then raise exception 'Chọn xưởng khác với xưởng đang làm'; end if;
    if jsonb_typeof(coalesce(d -> 'dong_ids', '[]')) <> 'array' then raise exception 'Hạng mục không hợp lệ'; end if;
    select array_agg(x::uuid) into v_dong from jsonb_array_elements_text(coalesce(d -> 'dong_ids', '[]')) x;
  end if;
  if length(v_ten) > 300 then raise exception 'Tên tối đa 300 ký tự'; end if;
  select m.id into v_sx from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(p_sx);

  v_buoc := public.buoc_bat_dau(v_sx, v_ct, null);
  if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  v_pt := case when p_kieu = 'phat_sinh' then coalesce(s.phu_trach_id, v_nguoi[1]) else v_nguoi[1] end;
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
  values (s.he_sinh_thai_id, v_ct, v_sx, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
          v_ten,
          nullif(concat_ws(E'\n\n',
            case when p_kieu = 'phat_sinh' or dl.id is null then s.mo_ta
                 when v_ct = dl.cong_ty_id then dl.mo_ta
                 else (select nullif(concat_ws(' — ', 'Khách: ' || dt.ten, 'Địa chỉ lắp: ' || nullif(dt.dia_chi, '')), '') from public.doi_tac dt where dt.id = dl.doi_tac_id) end,
            'Ghi chú: ' || v_ghi), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, s.ngay_lap - v_so_ngay, s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when p_kieu = 'phat_sinh' then s.doi_tac_id when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end,
          s.ngay_lap, s.truong)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  -- khoá chính liên kết là (nguồn, canh_id): mỗi đơn con một canh riêng để một đơn có nhiều phát sinh / nhiều xưởng khác
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:' || p_kieu || ':' || v_id, null, 'tom_tat');
  if p_kieu = 'xuong_khac' then
    insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
    select v_id, x.thu_tu, x.hang_hoa_id, x.ten, x.don_vi, x.so_luong, 0, 0, 0, x.mo_ta, x.nhom, x.quy_cach, x.he_so, x.tang
    from public.ban_ghi_dong x where x.ban_ghi_id = p_sx and (v_dong is null or x.id = any (v_dong));
  end if;
  foreach n in array (coalesce(v_nguoi, '{}') || case when v_pt is not null and not v_pt = any (coalesce(v_nguoi, '{}')) then array[v_pt] else '{}'::uuid[] end) loop
    continue when n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
      || case when p_kieu = 'phat_sinh' then ' — đơn phát sinh của ' else ' — đặt từ xưởng ' || (select ten from public.cong_ty where id = s.cong_ty_id) || ', đơn ' end
      || public.nhan_ban_ghi(s) || '. Bấm "Tiếp nhận" khi nhận lệnh.', v_id);
  end loop;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_xuong_khac(p_sx uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi;
begin
  select * into s from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'dat_xuong') then raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ Sản xuất' using errcode = '42501'; end if;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id
                join public.module m on m.id = cm.module_id and m.ma = 'san_xuat' and m.dang_hoat_dong and m.he_sinh_thai_id = s.he_sinh_thai_id
                where c.he_sinh_thai_id = s.he_sinh_thai_id and c.id <> s.cong_ty_id),
    'hang_muc', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'nhom', d.nhom, 'don_vi', d.don_vi, 'so_luong', d.so_luong,
                  'quy_cach', d.quy_cach) order by d.thu_tu), '[]') from public.ban_ghi_dong d where d.ban_ghi_id = p_sx));
end $function$;

CREATE OR REPLACE FUNCTION public.dat_ngay_xong_kh(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_han date;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ke_hoach') then raise exception 'Cần quyền "Xếp kế hoạch sản xuất" để xếp lịch' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Chỉ xếp lịch cho thẻ Sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc — không xếp lịch nữa'; end if;
  v_han := public.han_xuong(p_id);
  if p_ngay > v_han then
    raise exception 'Ngày xong % sau ngày % (%) — lùi ngày lắp ở deal trước', to_char(p_ngay, 'DD/MM/YYYY'),
      case when public.the_ldvc_cua(p_id) is not null then 'lấy hàng' else 'lắp' end, to_char(v_han, 'DD/MM/YYYY');
  end if;
  if b.ngay_xong_kh is not distinct from p_ngay then return; end if;
  update public.ban_ghi set ngay_xong_kh = p_ngay, cap_nhat_luc = now() where id = p_id;
end $function$;

CREATE OR REPLACE FUNCTION public.dat_suc_lam(p_cong_ty uuid, p_so integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  -- pham_vi_ban_ghi với thẻ / người null: chỉ đúng khi phạm vi "cả công ty" hoặc quản trị HST
  if not public.pham_vi_ban_ghi(p_cong_ty, 'san_xuat.ke_hoach', null, null, null, null) then
    raise exception 'Cần quyền "Xếp kế hoạch sản xuất" cả công ty để đặt sức làm' using errcode = '42501';
  end if;
  if p_so is not null and (p_so < 1 or p_so > 999) then raise exception 'Sức làm 1–999 đơn / ngày'; end if;
  update public.cong_ty_module cm set suc_lam_ngay = p_so from public.module m
  where cm.cong_ty_id = p_cong_ty and m.id = cm.module_id and m.ma = 'san_xuat';
  if not found then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
end $function$;

CREATE OR REPLACE FUNCTION public.ke_hoach_xuong(p_cong_ty uuid, p_tu date, p_den date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_ct uuid[];
begin
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 92 then raise exception 'Khoảng ngày không hợp lệ (tối đa 93 ngày)'; end if;
  select array_agg(c.id) into v_ct from public.cong_ty c
  where (p_cong_ty is null or c.id = p_cong_ty)
    and (c.id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi() and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
         or c.he_sinh_thai_id in (select public.hst_toi_quan_tri()));
  return jsonb_build_object(
    'suc_lam', (select coalesce(jsonb_object_agg(cm.cong_ty_id, cm.suc_lam_ngay), '{}') from public.cong_ty_module cm
                join public.module m on m.id = cm.module_id and m.ma = 'san_xuat' where cm.cong_ty_id = any (v_ct) and cm.suc_lam_ngay is not null),
    'sua_suc_lam', p_cong_ty is not null and public.pham_vi_ban_ghi(p_cong_ty, 'san_xuat.ke_hoach', null, null, null, null),
    'the', (select coalesce(jsonb_agg(x.j order by x.k nulls first, x.so), '[]') from (
      select b.ngay_xong_kh k, b.so, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'cong_ty_id', b.cong_ty_id, 'cong_ty', c.ten,
        'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'han_chot', b.han_chot,
        'tre', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
        'ngay_lap', b.ngay_lap, 'ngay_giao', (select l.ngay_giao from public.ban_ghi l where l.id = public.the_ldvc_cua(b.id)),
        'ngay_xong_kh', b.ngay_xong_kh, 'da_tiep_nhan', b.tiep_nhan_luc is not null, 'phu_trach', nv.ho_ten,
        'phan_loai', (select string_agg(b.truong ->> t.id::text, ', ') from public.module_truong t where t.module_id = b.module_id and t.ten = 'Phân loại'),
        'sua', public.co_quyen_ban_ghi(b.id, 'ke_hoach')) j
      from public.ban_ghi b
      join public.module m on m.id = b.module_id and m.ma = 'san_xuat'
      join public.cong_ty c on c.id = b.cong_ty_id
      join public.module_buoc g on g.id = b.buoc_id
      left join public.nhan_vien nv on nv.id = b.phu_trach_id
      where b.cong_ty_id = any (v_ct) and b.da_xoa_luc is null and g.loai <> 'huy'
        and ((b.ket_thuc_luc is null and (b.ngay_xong_kh is null or b.ngay_xong_kh <= p_den)) or b.ngay_xong_kh between p_tu and p_den)
        and public.pham_vi_ban_ghi(b.cong_ty_id, 'san_xuat.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
      limit 500) x));
end $function$;

CREATE OR REPLACE FUNCTION public.ghi_de_cong_giao(p_id uuid, p_buoc uuid, p_ly_do text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_id, 'ghi_de_cong') then raise exception 'Cần quyền "Ghi đè cổng giao hàng"' using errcode = '42501'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 10 then raise exception 'Ghi lý do ghi đè (ít nhất 10 ký tự)'; end if;
  perform set_config('app.ghi_de_cong', p_id::text, true);
  perform public.chuyen_buoc(p_id, p_buoc, 'Ghi đè cổng giao hàng: ' || trim(p_ly_do));
  perform set_config('app.ghi_de_cong', '', true);
end $function$;

CREATE OR REPLACE FUNCTION public.trang_thai_cong(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v text;
begin
  if not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  v := public.thieu_thanh_toan(p_id);
  return jsonb_build_object('dat', v is null, 'ly_do', v, 'ghi_de', public.co_quyen_ban_ghi(p_id, 'ghi_de_cong'));
end $function$;

commit;
