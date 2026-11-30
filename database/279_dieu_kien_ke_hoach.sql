-- 279: ĐIỀU KIỆN CỦA KẾ HOẠCH SX & VC/LĐ (đối chiếu QLCV1 + docs/18).
--   1. Lắp đặt tạm: thẻ Lắp đặt lập sẵn từ kế hoạch không rời cột bắt đầu (trừ huỷ) khi xưởng chưa bàn giao — thẻ Sản xuất nguồn chưa tới cột
--      có cờ "Bàn giao Lắp đặt" và chưa thắng (trigger ldvc_cho_xuong; QLCV1 khoá dự án ở cột "Lắp đặt tạm").
--   2. Ngày: ngày lắp không ở quá khứ (tao_the_san_xuat, dat_ngay_lap) và không trước ngày lấy hàng của thẻ Lắp đặt đang mở;
--      ngày lấy hàng không ở quá khứ khi bàn giao (tao_the_ldvc) và không sau ngày lắp (tao_the_ldvc, dat_ngay_giao).
--   3. Chỉ bàn giao Sản xuất khi deal đã chốt: đang ở / qua cột có cờ "Bàn giao Sản xuất", cột thắng, hoặc đã sang Khách
--      (da_chot_de_ban_giao). Hộp kéo vào cột có cờ (gửi buoc_id) giữ như cũ — chuyen_buoc kiểm bước đó.
--   4. Lịch hẹn Sự kiện "Lắp đặt — …" / "Lấy hàng — …" tự tạo / dời theo ngày lắp, giờ, số ngày, ngày lấy hàng (dong_bo_lich_hen_ke_hoach;
--      bỏ qua khi công ty chưa dùng Sự kiện hoặc người làm không có quyền tạo). Người lắp vào thành viên deal nếu thuộc công ty của deal.
--   5. ban_ghi.gio_lap (giờ lắp) + so_ngay_lap (lắp nhiều ngày liền, 1–30) trên deal, thẻ SX / LĐ nhận theo; dat_lich_lap.
--   Thân hàm = bản đang chạy (260–278) + đổi đúng chỗ; không sửa chuyen_buoc / sinh_viec_tu_mau. Hoàn tác: 279_dieu_kien_ke_hoach_rollback.sql.
begin;

alter table public.ban_ghi add column gio_lap time, add column so_ngay_lap smallint constraint ban_ghi_so_ngay_lap_check check (so_ngay_lap between 1 and 30);

-- cột có cờ "Bàn giao Sản xuất" trong pipeline của deal (tên, cho lời báo)
create function public.cot_ban_giao(p_deal uuid) returns text
language sql stable security definer set search_path to '' as $function$
  select f.ten from public.ban_ghi b join public.module_buoc g on g.id = b.buoc_id
  join public.module_buoc f on f.pipeline_id = g.pipeline_id and f.tao_san_xuat and f.dang_hoat_dong
  where b.id = p_deal order by f.thu_tu limit 1
$function$;

-- deal đã chốt để bàn giao: sang Khách, đang ở cột thắng, hoặc đang ở / qua cột có cờ "Bàn giao Sản xuất"
create function public.da_chot_de_ban_giao(p_deal uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select coalesce((select g.nhom = 'khach' or g.loai = 'thang'
      or exists (select 1 from public.module_buoc f where f.pipeline_id = g.pipeline_id and f.tao_san_xuat and f.dang_hoat_dong and f.thu_tu <= g.thu_tu)
    from public.ban_ghi b join public.module_buoc g on g.id = b.buoc_id where b.id = p_deal), false)
$function$;

-- xưởng đã bàn giao lắp đặt: thẻ SX thắng, hoặc đang ở / qua cột có cờ "Bàn giao Lắp đặt"
create function public.xuong_da_ban_giao(p_sx uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select coalesce((select (s.ket_thuc_luc is not null and g.loai = 'thang')
      or exists (select 1 from public.module_buoc f where f.pipeline_id = g.pipeline_id and f.tao_ldvc and f.dang_hoat_dong and f.thu_tu <= g.thu_tu)
    from public.ban_ghi s join public.module_buoc g on g.id = s.buoc_id where s.id = p_sx), false)
$function$;

-- Lịch hẹn ở module Sự kiện theo kế hoạch: "Lắp đặt — <deal>" (ngày lắp, giờ, số ngày) và "Lấy hàng — <deal>" (ngày giao thẻ Lắp đặt).
-- Đã có (nối từ deal, cùng tiền tố) thì dời; chưa có thì tạo bằng tao_su_kien_tu_the — không tạo được (chưa dùng Sự kiện / không quyền) thì bỏ qua.
create function public.dong_bo_lich_hen_ke_hoach(p_deal uuid) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_giao date; v_e uuid; k record; v_ten text;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found then return; end if;
  select ngay_giao into v_giao from public.ban_ghi where id = public.the_ldvc_cua(public.the_sx_cua_deal(p_deal));
  for k in select * from (values
      ('Lắp đặt — ', b.ngay_lap, b.gio_lap, case when coalesce(b.so_ngay_lap, 1) > 1 then ' (' || b.so_ngay_lap || ' ngày)' else '' end),
      ('Lấy hàng — ', v_giao, null::time, '')) v(tien_to, ngay, gio, duoi) loop
    continue when k.ngay is null;
    v_ten := left(k.tien_to || b.tieu_de || k.duoi, 300);
    select e.id into v_e from public.ban_ghi_lien_ket lk join public.ban_ghi e on e.id = lk.dich_id
    where lk.nguon_id = p_deal and lk.canh_id like 'tay:su_kien:%' and e.da_xoa_luc is null and e.tieu_de like k.tien_to || '%'
    order by lk.tao_luc limit 1;
    if v_e is not null then
      update public.ban_ghi set han_chot = k.ngay, han_gio = k.gio, tieu_de = v_ten, cap_nhat_luc = now()
      where id = v_e and (han_chot, han_gio, tieu_de) is distinct from (k.ngay, k.gio, v_ten);
    else
      begin
        v_e := public.tao_su_kien_tu_the(p_deal, jsonb_build_object('tieu_de', v_ten, 'han_chot', k.ngay));
        if k.gio is not null then update public.ban_ghi set han_gio = k.gio where id = v_e; end if;
      exception when others then null;   -- công ty chưa dùng Sự kiện / người làm không có quyền tạo lịch hẹn: kế hoạch vẫn lưu
      end;
    end if;
  end loop;
end $function$;

CREATE OR REPLACE FUNCTION public.tao_the_san_xuat(p_deal uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_ct uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
        v_ngay date; v_gio time; v_so_ngay_lap int; v_truong jsonb; v_so_ngay int; v_dh uuid; v_nguoi uuid[]; n uuid; v_tay boolean := true;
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
  -- 279: ngày lắp không ở quá khứ; giờ lắp + số ngày lắp (nhiều ngày liền)
  if v_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(v_ngay, 'DD/MM/YYYY'); end if;
  begin
    v_gio := nullif(p_du_lieu ->> 'gio_lap', '')::time; v_so_ngay_lap := nullif(p_du_lieu ->> 'so_ngay_lap', '')::int;
  exception when others then raise exception 'Giờ / số ngày lắp không hợp lệ';
  end;
  if v_so_ngay_lap is not null and (v_so_ngay_lap < 1 or v_so_ngay_lap > 30) then raise exception 'Số ngày lắp 1–30'; end if;
  v_truong := public.chuan_truong(v_sx, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);
  -- 279: chỉ bàn giao khi deal đã chốt (hộp kéo vào cột có cờ gửi buoc_id — chuyen_buoc kiểm bước đó)
  if nullif(p_du_lieu ->> 'buoc_id', '') is null and not public.da_chot_de_ban_giao(p_deal) then
    raise exception 'Deal chưa chốt — bàn giao Sản xuất khi deal tới cột "%"', coalesce(public.cot_ban_giao(p_deal), 'Thắng');
  end if;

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
  if v_ngay is not null then
    update public.ban_ghi set ngay_lap = v_ngay, gio_lap = coalesce(v_gio, gio_lap), so_ngay_lap = coalesce(v_so_ngay_lap, so_ngay_lap) where id = p_deal;
  end if;
  update public.ban_ghi x set gio_lap = d.gio_lap, so_ngay_lap = d.so_ngay_lap from public.ban_ghi d where d.id = p_deal and x.id = v_id;   -- 279: thẻ SX nhận theo deal   -- deal giữ ngày lắp (lời hứa với khách)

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
  perform public.dong_bo_lich_hen_ke_hoach(p_deal);   -- 279
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.dat_ngay_lap(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.ban_ghi; v_giao date;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  if b.ngay_lap is not distinct from p_ngay then return; end if;
  -- 279: ngày lắp không ở quá khứ, không trước ngày lấy hàng của thẻ Lắp đặt đang mở
  if p_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(p_ngay, 'DD/MM/YYYY'); end if;
  select max(x.ngay_giao) into v_giao from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);
  if p_ngay < v_giao then
    raise exception 'Ngày lắp % trước ngày lấy hàng % của thẻ Lắp đặt — đổi ngày lấy hàng trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(v_giao, 'DD/MM/YYYY');
  end if;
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
  perform public.dong_bo_lich_hen_ke_hoach(p_id);   -- 279
end $function$;

CREATE OR REPLACE FUNCTION public.dat_ngay_giao(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; s public.ban_ghi; v_deal uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi ngày giao' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Ngày giao đặt ở thẻ Lắp đặt'; end if;
  if p_ngay is null then raise exception 'Chọn ngày giao hàng'; end if;
  if b.ngay_giao is not distinct from p_ngay then return; end if;
  if p_ngay > b.ngay_lap then   -- 279
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(b.ngay_lap, 'DD/MM/YYYY');
  end if;
  update public.ban_ghi set ngay_giao = p_ngay, cap_nhat_luc = now() where id = p_id;
  v_deal := public.the_deal_goc(p_id);
  for s in select x.* from public.ban_ghi x where x.id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_id) or x.id = v_deal loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, s.phu_trach_id, 'Ngày giao của ' || public.nhan_ban_ghi(b) || ' đổi: '
      || coalesce(to_char(b.ngay_giao, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY'), s.id);
  end loop;
  if v_deal is not null then perform public.dong_bo_lich_hen_ke_hoach(v_deal); end if;   -- 279
end $function$;

CREATE OR REPLACE FUNCTION public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean;
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  -- 271: ke_hoach_ldvc đã kiểm quyền sửa deal rồi đặt cờ phiên = id thẻ Sản xuất (không gọi được qua API: chỉ hàm public lộ ra)
  -- coalesce: cờ chưa đặt thì current_setting trả null — so sánh null làm lệnh kiểm quyền dưới bị bỏ qua
  v_tu_deal := found and coalesce(current_setting('app.ldvc_tu_deal', true) = p_sx::text, false);
  if not found or not (v_tu_deal or public.co_quyen_ban_ghi(p_sx, 'sua')) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ bàn giao Lắp đặt từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if public.the_ldvc_cua(p_sx) is not null then raise exception 'Thẻ Sản xuất này đã bàn giao Lắp đặt'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  select m.id into v_ld from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'ldvc' and m.dang_hoat_dong;
  if v_ld is null then raise exception 'Công ty này chưa dùng module Lắp đặt – Vận chuyển'; end if;
  begin v_giao := nullif(p_du_lieu ->> 'ngay_giao', '')::date; exception when others then raise exception 'Ngày giao không hợp lệ'; end;
  if v_giao is null then raise exception 'Chọn ngày giao hàng'; end if;
  v_ghi_chu := nullif(left(trim(coalesce(p_du_lieu ->> 'ghi_chu', '')), 1000), '');
  v_deal := public.the_deal_goc(p_sx);
  select * into dl from public.ban_ghi where id = v_deal;
  -- 279: lấy hàng không ở quá khứ, không sau ngày lắp
  if v_giao < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(v_giao, 'DD/MM/YYYY'); end if;
  if v_giao > coalesce(dl.ngay_lap, s.ngay_lap) then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(v_giao, 'DD/MM/YYYY'), to_char(coalesce(dl.ngay_lap, s.ngay_lap), 'DD/MM/YYYY');
  end if;

  v_buoc := public.buoc_bat_dau(v_ld, v_ct, null);
  if v_buoc is null then raise exception 'Module Lắp đặt chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  v_pt := v_nguoi[1];
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_ld::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao, gio_lap, so_ngay_lap)
  values (s.he_sinh_thai_id, v_ct, v_ld, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_ld), 0) + 1,
          s.tieu_de,
          nullif(concat_ws(E'\n\n',
            case when dl.id is not null and v_ct = dl.cong_ty_id then dl.mo_ta
                 else nullif(concat_ws(E'\n\n', (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'SĐT: ' || nullif(d.sdt, ''), 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '')
                                                 from public.doi_tac d where d.id = dl.doi_tac_id),
                                       case when dl.id is null then s.mo_ta end), '') end,
            'Ghi chú VC: ' || v_ghi_chu), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(s.ngay_lap - v_so_ngay, v_giao), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end, coalesce(dl.ngay_lap, s.ngay_lap), v_giao, coalesce(dl.gio_lap, s.gio_lap), coalesce(dl.so_ngay_lap, s.so_ngay_lap))
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  -- 279: người lắp (phụ trách + người mặc định) vào thành viên deal nếu thuộc công ty của deal (như QLCV1 thêm người VC vào deal)
  if dl.id is not null then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct dl.id, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}') || v_pt) x
    where x is not null and x is distinct from dl.phu_trach_id and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x and t.cong_ty_id = dl.cong_ty_id
      and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where d.ban_ghi_id = p_sx;
  foreach n in array coalesce(v_nguoi, '{}') loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, n,
      case when v_tu_deal
        then 'Kế hoạch lắp đặt ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — xưởng đang sản xuất, dự kiến lấy hàng ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.'
        else 'Lệnh lắp đặt mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — giao ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.' end, v_id);
  end loop;
  -- tạo từ kế hoạch deal: người lập là Sale của deal — không tự báo cho mình
  if dl.id is not null and not v_tu_deal then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, public.nhan_ban_ghi(dl) || ' đã bàn giao lắp đặt cho '
      || (select ten from public.cong_ty where id = v_ct) || ', giao ngày ' || to_char(v_giao, 'DD/MM/YYYY'), dl.id);
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then perform public.chuyen_buoc(p_sx, (p_du_lieu ->> 'buoc_id')::uuid, null); end if;
  if dl.id is not null then perform public.dong_bo_lich_hen_ke_hoach(dl.id); end if;   -- 279
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.thong_tin_lenh(p_the uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_goc uuid; v_canh text;
begin
  select * into b from public.ban_ghi where id = p_the;
  if not found or not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  if v_ma not in ('san_xuat', 'ldvc') then raise exception 'Thông tin lệnh chỉ có ở thẻ Sản xuất / Lắp đặt'; end if;
  v_deal := public.the_deal_goc(p_the);
  -- thẻ nguồn trực tiếp là thẻ Sản xuất: đơn gốc (thẻ SX) hoặc thẻ SX của thẻ Lắp đặt
  select lk.nguon_id, lk.canh_id into v_goc, v_canh from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id
  join public.module m on m.id = s.module_id where lk.dich_id = p_the and m.ma = 'san_xuat' order by lk.tao_luc limit 1;
  return jsonb_build_object(
    'deal', (select jsonb_build_object('id', d.id, 'so', d.so, 'tieu_de', d.tieu_de, 'cong_ty', c.ten, 'sale', nv.ho_ten, 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem'))
             from public.ban_ghi d join public.cong_ty c on c.id = d.cong_ty_id left join public.nhan_vien nv on nv.id = d.phu_trach_id where d.id = v_deal),
    'goc', case when v_goc is not null then public.tom_tat_the(v_goc) || jsonb_build_object('kieu', case split_part(v_canh, ':', 2) when 'phat_sinh' then 'phat_sinh'
             when 'xuong_khac' then 'xuong_khac' when 'ldvc' then 'lap_dat' else 'khac' end) end,
    'lap_dat', case when v_ma = 'san_xuat' then (select public.tom_tat_the(x) from (select public.the_ldvc_cua(p_the) x) y where x is not null) end,
    'con', (select coalesce(jsonb_agg(public.tom_tat_the(lk.dich_id) || jsonb_build_object('kieu', split_part(lk.canh_id, ':', 2)) order by lk.tao_luc), '[]')
            from public.ban_ghi_lien_ket lk where lk.nguon_id = p_the and (lk.canh_id like 'tay:phat_sinh:%' or lk.canh_id like 'tay:xuong_khac:%')),
    'ngay_xong_kh', b.ngay_xong_kh,
    'cho_xuong', v_ma = 'ldvc' and v_goc is not null and not public.xuong_da_ban_giao(v_goc));   -- 279: Lắp đặt tạm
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
    'co_san_xuat', public.the_sx_cua_deal(p_deal) is not null,
    'da_chot', public.da_chot_de_ban_giao(p_deal), 'cot_ban_giao', public.cot_ban_giao(p_deal));   -- 279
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
    'tao_sx', v_ma = 'crm' and public.the_sx_cua_deal(p_id) is null and public.co_quyen_ban_ghi(p_id, 'ban_giao') and public.da_chot_de_ban_giao(p_id)
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy')
      and exists (select 1 from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
                  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong),
    -- 262: thẻ Sản xuất chưa bàn giao Lắp đặt, người hỏi sửa được → nút Bàn giao Lắp đặt
    'tao_ld', v_ma = 'san_xuat' and public.the_ldvc_cua(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy'));
end $function$;

-- Lắp đặt tạm: thẻ Lắp đặt rời cột bắt đầu (trừ sang huỷ) khi xưởng chưa bàn giao → chặn. Mọi đường đổi cột đều qua đây.
create function public.ldvc_cho_xuong() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare v_sx uuid; s public.ban_ghi;
begin
  if new.buoc_id is not distinct from old.buoc_id then return new; end if;
  if (select ma from public.module where id = new.module_id) is distinct from 'ldvc' then return new; end if;
  if (select loai from public.module_buoc where id = old.buoc_id) is distinct from 'bat_dau'
     or (select loai from public.module_buoc where id = new.buoc_id) = 'huy' then return new; end if;
  select lk.nguon_id into v_sx from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id join public.module m on m.id = x.module_id
  where lk.dich_id = new.id and m.ma = 'san_xuat' order by lk.tao_luc limit 1;
  if v_sx is null or public.xuong_da_ban_giao(v_sx) then return new; end if;
  select * into s from public.ban_ghi where id = v_sx;
  raise exception 'Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất % đang ở "%"). Chờ xưởng tới cột "Bàn giao Lắp đặt" rồi mới chuyển cột',
    public.nhan_ban_ghi(s), (select ten from public.module_buoc where id = s.buoc_id);
end $function$;
create trigger ldvc_cho_xuong before update of buoc_id on public.ban_ghi for each row execute function public.ldvc_cho_xuong();

-- Giờ lắp + số ngày lắp: đặt ở deal (quyền Bàn giao), thẻ SX / LĐ đang mở nhận theo, lịch hẹn dời theo
create function public.dat_lich_lap(p_id uuid, p_gio time, p_so_ngay int) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi giờ / số ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Giờ lắp đặt ở deal; thẻ Sản xuất / Lắp đặt nhận theo'; end if;
  if p_so_ngay is not null and (p_so_ngay < 1 or p_so_ngay > 30) then raise exception 'Số ngày lắp 1–30'; end if;
  if (b.gio_lap, b.so_ngay_lap) is not distinct from (p_gio, p_so_ngay::smallint) then return; end if;
  update public.ban_ghi set gio_lap = p_gio, so_ngay_lap = p_so_ngay, cap_nhat_luc = now() where id = p_id;
  update public.ban_ghi x set gio_lap = p_gio, so_ngay_lap = p_so_ngay, cap_nhat_luc = now()
  from public.module m
  where m.id = x.module_id and m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
    and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                 union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);
  perform public.dong_bo_lich_hen_ke_hoach(p_id);
end $function$;

revoke execute on function public.cot_ban_giao(uuid), public.da_chot_de_ban_giao(uuid), public.xuong_da_ban_giao(uuid),
  public.dong_bo_lich_hen_ke_hoach(uuid), public.ldvc_cho_xuong() from public, anon, authenticated;
revoke execute on function public.dat_lich_lap(uuid, time, int) from public, anon;
grant execute on function public.dat_lich_lap(uuid, time, int) to authenticated;

commit;
