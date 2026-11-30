-- 281: KẾ HOẠCH SX & VC/LĐ — phần còn lại theo QLCV1 (SxMultiTargetPicker):
--   · Đèn ưu tiên cho xưởng khi bàn giao: tao_the_san_xuat nhận p_du_lieu.uu_tien (cao = Đỏ "Quá gấp", thap = Xanh "Có thể chậm");
--     trống thì thẻ SX theo ưu tiên của deal như cũ.
--   · Giờ lấy hàng tại xưởng: cột ban_ghi.gio_giao; ke_hoach_ldvc nhận p_du_lieu.gio_giao; lịch hẹn "Lấy hàng — " có giờ; tom_tat_the trả gio_giao.
--   Không đổi quyền. Hoàn tác: 281_ke_hoach_den_gio_giao_rollback.sql.
begin;

alter table public.ban_ghi add column if not exists gio_giao time;
comment on column public.ban_ghi.gio_giao is '281: giờ lấy hàng tại xưởng (thẻ Lắp đặt), đi cùng ngay_giao';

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
  -- 280: quy định 7 ngày (QLCV1): kế hoạch ≥ 1 · gia công 2 · hoàn thiện 2 · giao hàng 1 · lắp → ngày lắp sớm nhất = hôm nay + 6
  if v_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date + 6 then
    raise exception 'Quy định 7 ngày: ngày lắp sớm nhất % (kế hoạch ≥ 1 ngày · gia công 2 · hoàn thiện 2 · giao hàng 1) — lùi ngày lắp', to_char((now() at time zone 'Asia/Ho_Chi_Minh')::date + 6, 'DD/MM/YYYY');
  end if;
  begin
    v_gio := nullif(p_du_lieu ->> 'gio_lap', '')::time; v_so_ngay_lap := nullif(p_du_lieu ->> 'so_ngay_lap', '')::int;
  exception when others then raise exception 'Giờ / số ngày lắp không hợp lệ';
  end;
  if v_so_ngay_lap is not null and (v_so_ngay_lap < 1 or v_so_ngay_lap > 30) then raise exception 'Số ngày lắp 1–30'; end if;
  -- 281: đèn ưu tiên cho xưởng (QLCV1): Đỏ = cao, Xanh = thấp; trống = theo deal
  if nullif(p_du_lieu ->> 'uu_tien', '') not in ('thap', 'thuong', 'cao') then raise exception 'Mức ưu tiên không hợp lệ'; end if;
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
  -- 279: thẻ SX nhận giờ / số ngày lắp theo deal; 280: ngày hoàn thành SX = ngày lắp − 2 (hạn tổng xưởng, như QLCV1) nếu xưởng chưa xếp
  update public.ban_ghi x set gio_lap = d.gio_lap, so_ngay_lap = d.so_ngay_lap, ngay_xong_kh = coalesce(x.ngay_xong_kh, x.ngay_lap - 2),
    uu_tien = coalesce(nullif(p_du_lieu ->> 'uu_tien', ''), x.uu_tien)   -- 281
  from public.ban_ghi d where d.id = p_deal and x.id = v_id;   -- deal giữ ngày lắp (lời hứa với khách)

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

CREATE OR REPLACE FUNCTION public.ke_hoach_ldvc(p_deal uuid, p_cong_ty uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_sx uuid; v_id uuid; v_gio time;
begin
  if not exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_deal and m.ma = 'crm') then
    raise exception 'Kế hoạch lắp đặt lập từ deal CRM';
  end if;
  if not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501'; end if;
  v_sx := public.the_sx_cua_deal(p_deal);
  if v_sx is null then raise exception 'Deal chưa bàn giao Sản xuất — bàn giao xưởng trước'; end if;
  if p_cong_ty is null then raise exception 'Chọn đơn vị lắp đặt'; end if;
  perform set_config('app.ldvc_tu_deal', v_sx::text, true);
  begin v_gio := nullif(p_du_lieu ->> 'gio_giao', '')::time; exception when others then raise exception 'Giờ lấy hàng không hợp lệ'; end;
  v_id := public.tao_the_ldvc(v_sx, p_cong_ty, coalesce(p_du_lieu, '{}') - 'buoc_id' - 'gio_giao');
  if v_gio is not null then   -- 281: giờ lấy hàng (Sáng / Chiều / giờ khác) → lịch hẹn Lấy hàng có giờ
    update public.ban_ghi set gio_giao = v_gio where id = v_id;
    perform public.dong_bo_lich_hen_ke_hoach(p_deal);
  end if;
  perform set_config('app.ldvc_tu_deal', '', true);
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.dong_bo_lich_hen_ke_hoach(p_deal uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_giao date; v_gio_giao time; v_xong date; v_e uuid; k record; v_ten text;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found then return; end if;
  select ngay_giao, gio_giao into v_giao, v_gio_giao from public.ban_ghi where id = public.the_ldvc_cua(public.the_sx_cua_deal(p_deal));
  select ngay_xong_kh into v_xong from public.ban_ghi where id = public.the_sx_cua_deal(p_deal) and ket_thuc_luc is null;   -- 280
  for k in select * from (values
      ('Lắp đặt — ', b.ngay_lap, b.gio_lap, case when coalesce(b.so_ngay_lap, 1) > 1 then ' (' || b.so_ngay_lap || ' ngày)' else '' end),
      ('Lấy hàng — ', v_giao, v_gio_giao, ''),
      ('Hoàn thiện SX — ', v_xong, null::time, '')) v(tien_to, ngay, gio, duoi) loop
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

CREATE OR REPLACE FUNCTION public.tom_tat_the(p_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten,
           'buoc', mb.ten, 'buoc_loai', mb.loai, 'han_chot', b.han_chot, 'ket_thuc_luc', b.ket_thuc_luc,
           'qua_han', b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date,
           'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
           'mo_duoc', public.co_quyen_ban_ghi(b.id, 'xem'),
           -- 270: kế hoạch SX & VC/LĐ
           'cong_ty_id', b.cong_ty_id, 'ngay_lap', b.ngay_lap, 'ngay_giao', b.ngay_giao, 'gio_giao', b.gio_giao, 'tiep_nhan_luc', b.tiep_nhan_luc)
  from public.ban_ghi b join public.module m on m.id = b.module_id join public.cong_ty c on c.id = b.cong_ty_id
  left join public.module_buoc mb on mb.id = b.buoc_id
  where b.id = p_id
$function$;

commit;
