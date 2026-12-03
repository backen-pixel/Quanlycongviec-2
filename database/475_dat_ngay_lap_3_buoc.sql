-- 475: dat_ngay_lap DỜI ĐỦ THẺ CÁCH DEAL 3 BƯỚC (báo cáo thử vai vòng 4, 03/12/2026, bai-hoc-2 mục 5.1 #1, lỗ M5; ca 14, 21, 25).
--   Lỗi: phần kiểm ngày lấy hàng xét thẻ Lắp đặt cách deal 2 VÀ 3 bước (deal → SX → đơn con → Lắp đặt), nhưng phần cập nhật chỉ dời
--   thẻ cách 1–2 bước. Thẻ Lắp đặt của đơn con (lắp đợt 2, bảo hành, làm lại) kẹt ngày lắp cũ → điều phối không đặt được ngày lấy hàng
--   sau ngày lắp cũ (470 chặn), Sale không sửa được thẻ Lắp đặt: ngõ cụt.
--   Sửa: dat_ngay_lap và xem_truoc_ngay_lap (thân 466) dời / xem trước thẻ Sản xuất + Lắp đặt cách deal 1, 2 HOẶC 3 bước — cùng tập
--   thẻ mà phần kiểm ngày lấy hàng dùng. Ngày hoàn thiện / hạn cột tính như cũ (moc_the_theo_lap). Thẻ đã kết thúc / đã xoá: như cũ, không dời.
--   Không làm: ngày lắp riêng cho từng đợt lắp (đổi mô hình — TRÌNH anh Hùng, ca 14 mục 5). Thẻ đã kẹt ngày cũ không sửa dữ liệu
--   (Sale dời ngày lắp lần nữa thì thẻ đó theo).
--   Không đổi quyền (cùng kiểm quyền "ban_giao" của deal; thẻ dời được là con cháu của chính deal đó). Người được báo: như cũ (phụ trách +
--   thành viên của từng thẻ được dời) — giờ gồm cả đội của thẻ Lắp đặt đơn con. Không sửa 5 hàm chung.
--   Hoàn tác: 475_dat_ngay_lap_3_buoc_rollback.sql.
begin;

CREATE OR REPLACE FUNCTION public.dat_ngay_lap(p_id uuid, p_ngay date, p_ly_do text default null, p_ben_tre text default null)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.ban_ghi; v_giao date; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_nhan text; v_ly_cu text; n uuid;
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
  -- 416 (3.7): đổi ngày lắp đã hẹn khách → lý do; dời muộn / bỏ ngày → thêm bên gây trễ
  if b.ngay_lap is not null then
    if length(coalesce(v_ly, '')) < 3 then raise exception 'Đổi ngày lắp đã hẹn cần ghi lý do (từ 3 ký tự)'; end if;
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    if p_ben_tre is not null and p_ben_tre not in ('khach', 'noi_bo', 'ben_thu_ba') then raise exception 'Bên gây trễ không hợp lệ'; end if;
    if (p_ngay is null or p_ngay > b.ngay_lap) and p_ben_tre is null then raise exception 'Dời ngày lắp cần chọn bên gây trễ'; end if;
    v_nhan := case when p_ngay is null then 'Bỏ ngày lắp' when p_ngay < b.ngay_lap then 'Lắp sớm hơn' else 'Dời ngày lắp' end
      || case when p_ngay is null or p_ngay > b.ngay_lap then public.ten_ben_tre(p_ben_tre) else '' end || ': ' || v_ly;
    v_ly_cu := current_setting('app.ly_do', true);
    perform set_config('app.ly_do', left(v_nhan, 500), true);
  end if;
  update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now() where id = p_id;
  -- 262: cả thẻ Lắp đặt (con của thẻ Sản xuất — hai bước); 475: cả thẻ cách 3 bước (Lắp đặt của đơn con) — cùng tập với phần kiểm ngày lấy hàng
  for d in select x.* from public.ban_ghi x join public.module m on m.id = x.module_id
           where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
             and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                          union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                          union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                                join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id) loop
    -- 280 / 466: ngày hoàn thiện + hạn cột mới (moc_the_theo_lap — cùng cách tính với xem_truoc_ngay_lap)
    update public.ban_ghi x set ngay_lap = p_ngay, cap_nhat_luc = now(), ngay_xong_kh = mm.ngay_xong, han_chot = mm.han
    from public.moc_the_theo_lap(d, b.ngay_lap, p_ngay) mm
    where x.id = d.id;
    -- 416: báo phụ trách + người tham gia thẻ (xưởng, đội lắp), kèm lý do
    foreach n in array array(select distinct x from unnest(array[d.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = d.id)) x
                             where x is not null and x is distinct from public.toi()) loop
      perform public.gui_thong_bao(d.he_sinh_thai_id, n, left('Ngày lắp của ' || public.nhan_ban_ghi(d) || ' đổi: '
        || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || coalesce(to_char(p_ngay, 'DD/MM/YYYY'), 'bỏ ngày') || coalesce(' — ' || v_nhan, ''), 500), d.id);
    end loop;
  end loop;
  perform public.dong_bo_lich_hen_ke_hoach(p_id);   -- 279
  if v_nhan is not null then perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true); end if;
end $function$;

-- Xem trước khi dời ngày lắp: cùng điều kiện và cách tính với dat_ngay_lap ở trên (sửa một bên thì sửa cả hai)
CREATE OR REPLACE FUNCTION public.xem_truoc_ngay_lap(p_id uuid, p_ngay date) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_giao date; v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_the jsonb;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  select max(x.ngay_giao) into v_giao from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'so', x.so, 'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten,
           'phu_trach', (select ho_ten from public.nhan_vien where id = x.phu_trach_id),
           'han_cu', x.han_chot, 'han_moi', mm.han,
           'ngay_xong_cu', x.ngay_xong_kh, 'ngay_xong_moi', mm.ngay_xong,
           -- 466 (C5): ngày lắp mới sớm hơn ngày xưởng hoàn thiện hiện tại + 2 (giao hàng) hoặc không sau hạn cột xưởng đang giữ → giao diện tô đỏ
           'som_hon_xuong', coalesce(m.ma = 'san_xuat' and p_ngay is not null and (x.ngay_xong_kh + 2 > p_ngay or x.han_chot >= p_ngay), false),
           'ngay_giao', x.ngay_giao) order by m.ma desc, x.so), '[]')
  into v_the
  from public.ban_ghi x join public.module m on m.id = x.module_id join public.cong_ty c on c.id = x.cong_ty_id
  cross join lateral public.moc_the_theo_lap(x, b.ngay_lap, p_ngay) mm
  where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
    and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                 union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);   -- 475: như dat_ngay_lap
  return jsonb_build_object('ngay_cu', b.ngay_lap, 'ngay_moi', p_ngay, 'ngay_giao', v_giao,
    'can_ly_do', b.ngay_lap is not null and p_ngay is distinct from b.ngay_lap,
    'can_ben', b.ngay_lap is not null and (p_ngay is null or p_ngay > b.ngay_lap),
    'duoi_7_ngay', p_ngay < v_hom + 6,
    'loi', case when p_ngay < v_hom then 'Ngày lắp ' || to_char(p_ngay, 'DD/MM/YYYY') || ' đã qua'
                when p_ngay < v_giao then 'Ngày lắp trước ngày lấy hàng ' || to_char(v_giao, 'DD/MM/YYYY') || ' — đổi ngày lấy hàng trước' end,
    'the', v_the);
end $function$;

revoke execute on function public.dat_ngay_lap(uuid, date, text, text), public.xem_truoc_ngay_lap(uuid, date) from public, anon;
grant execute on function public.dat_ngay_lap(uuid, date, text, text), public.xem_truoc_ngay_lap(uuid, date) to authenticated;

commit;
