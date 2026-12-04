-- 491: ĐƠN PHÁT SINH / ĐƠN LÀM LẠI MANG HẠNG MỤC, CÓ HẠN VÀ NGÀY LẮP RIÊNG + Ô "MÀU / MÃ VẬT LIỆU" CỦA HẠNG MỤC
--   (thử vai: bai-hoc.md 5.1 #14 — ca 4, 5, 21; bai-hoc-2.md 5.1 #8 phần "đơn phát sinh và đơn làm lại mang hạng mục" — ca 13, 21).
--   Trước (thân 296): đơn phát sinh (cả đơn làm lại, tạo qua "Đơn phát sinh") có Hạng mục trống, không hạn khi cột đầu không cài số ngày,
--   ngày lắp luôn theo deal (đơn làm lại mang ngày lắp cũ), thẻ chưa phụ trách thì không ai nhận tin.
--   Nay tao_sx_con nhận thêm (cả hai kiểu, cả khi Sale tạo từ deal — 296):
--     · dong_ids: chọn hạng mục của thẻ Sản xuất gốc (chép tên, số lượng, quy cách, màu — giá 0). Đặt xưởng khác không chọn = cả thẻ (như cũ).
--     · dong: dòng hạng mục mới [{ten, so_luong, don_vi, quy_cach, mau_vat_lieu}] ≤ 50 — KHÔNG nhận giá (đơn giá luôn 0).
--     · ngay_lap: ngày lắp lần 2 riêng (từ hôm nay); han_chot: hạn xưởng xong (≤ ngày lắp). Không nhập hạn → theo cột đầu, rồi
--       ngày hoàn thiện = lắp − 2 lùi ngày nghỉ (như 466); ngay_xong_kh = hạn đó.
--       LƯU Ý: deal vẫn chỉ có một ngày lắp — Sale đổi ngày lắp deal thì dat_ngay_lap (475) dời cả đơn này theo. Mô hình nhiều lần lắp
--       (ngày lắp theo từng thẻ, deal giữ danh sách đợt) là TRÌNH anh Hùng (bai-hoc-2 5.2 D); không sửa dat_ngay_lap.
--     · thẻ mới chưa có phụ trách → báo quản lý Sản xuất của xưởng (nguoi_quan_ly_module 466).
--   Cột mới ban_ghi_dong.mau_vat_lieu (≤ 100 ký tự): hạng mục thẻ Sản xuất / Lắp đặt; ds_hang_muc trả thêm id + màu;
--   sua_mau_hang_muc(dòng, màu): người sửa được thẻ (không phải thành viên chéo công ty) ghi màu / mã vật liệu cho từng hạng mục.
--   KHÔNG làm: màu trên dòng hàng deal / báo giá / hoá đơn (luu_dong_ban_ghi, chuỗi chứng từ — vùng CRM), thẻ Lắp đặt chép màu (298),
--   ảnh mẫu bắt buộc. Không đổi việc chép ghi chú sang mô tả thẻ (TRÌNH). Không sửa 5 hàm chung.
--   Quyền: không nới (cùng quyền tạo đơn như 296; ghi màu = quyền sửa thẻ). Hoàn tác: 491_don_con_hang_muc_rollback.sql.
begin;

alter table public.ban_ghi_dong add column mau_vat_lieu text constraint ban_ghi_dong_mau_vat_lieu_check check (length(mau_vat_lieu) <= 100);

-- Hạng mục thẻ Sản xuất / Lắp đặt (thân 260 + id, màu). Không giá.
CREATE OR REPLACE FUNCTION public.ds_hang_muc(p_ban_ghi uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_ban_ghi) = 'crm' then
    raise exception 'Thẻ CRM xem dòng hàng ở khối Báo giá';
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'ma', h.ma, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'quy_cach', d.quy_cach,
      'he_so', d.he_so, 'nhom', d.nhom, 'mo_ta', d.mo_ta, 'tang', d.tang, 'mau_vat_lieu', d.mau_vat_lieu) order by d.thu_tu), '[]')
    from public.ban_ghi_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.ban_ghi_id = p_ban_ghi);
end $function$;

-- Ghi màu / mã vật liệu cho một hạng mục của thẻ Sản xuất / Lắp đặt; p_mau trống = xoá. Ghi nhật ký.
create function public.sua_mau_hang_muc(p_dong uuid, p_mau text) returns void
language plpgsql security definer set search_path = '' as $$
declare g public.ban_ghi_dong; b public.ban_ghi; v_mau text := nullif(trim(coalesce(p_mau, '')), '');
begin
  select * into g from public.ban_ghi_dong where id = p_dong;
  if not found or not public.co_quyen_ban_ghi(g.ban_ghi_id, 'sua') or public.toi_la_thanh_vien_cheo(g.ban_ghi_id) then
    raise exception 'Cần quyền sửa thẻ để ghi màu / mã vật liệu' using errcode = '42501';
  end if;
  select * into b from public.ban_ghi where id = g.ban_ghi_id for update;
  if (select ma from public.module where id = b.module_id) not in ('san_xuat', 'ldvc') then raise exception 'Chỉ ghi màu cho hạng mục thẻ Sản xuất / Lắp đặt'; end if;
  if b.ket_thuc_luc is not null or b.da_xoa_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if length(v_mau) > 100 then raise exception 'Màu / mã vật liệu tối đa 100 ký tự'; end if;
  if g.mau_vat_lieu is not distinct from v_mau then return; end if;
  update public.ban_ghi_dong set mau_vat_lieu = v_mau where id = p_dong;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_dong', b.id::text, 'UPDATE', jsonb_build_object('dong', g.ten, 'mau_vat_lieu', g.mau_vat_lieu),
          jsonb_build_object('dong', g.ten, 'mau_vat_lieu', v_mau), b.cong_ty_id, b.he_sinh_thai_id);
end $$;
revoke execute on function public.sua_mau_hang_muc(uuid, text) from public, anon;
grant execute on function public.sua_mau_hang_muc(uuid, text) to authenticated;

CREATE OR REPLACE FUNCTION public.tao_sx_con(p_sx uuid, p_kieu text, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_sx uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_ten text; v_ghi text;
        v_dong uuid[]; v_nguoi uuid[]; n uuid; v_so_ngay int; d jsonb := coalesce(p_du_lieu, '{}'); v_lap date;
        v_lap_rieng date; v_han date; v jsonb; v_i int := 0; v_tt int;
begin
  select * into s from public.ban_ghi where id = p_sx;
  -- 296: từ deal — quyền bàn giao của deal, chỉ đơn phát sinh, trên thẻ Sản xuất của deal
  if found and (select ma from public.module where id = s.module_id) = 'crm' then
    if not public.co_quyen_ban_ghi(p_sx, 'ban_giao') then raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501'; end if;
    if p_kieu is distinct from 'phat_sinh' then raise exception 'Từ deal chỉ tạo được đơn phát sinh — đặt xưởng khác do xưởng làm'; end if;
    p_sx := public.the_sx_cua_deal(p_sx);
    if p_sx is null then raise exception 'Deal chưa bàn giao Sản xuất'; end if;
    select * into s from public.ban_ghi where id = p_sx for update;
  else
    perform 1 from public.ban_ghi where id = p_sx for update;
    if not found or not public.co_quyen_ban_ghi(p_sx, 'dat_xuong') then raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ Sản xuất' using errcode = '42501'; end if;
  end if;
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
  end if;
  -- 491: cả đơn phát sinh / làm lại chọn hạng mục của thẻ gốc (dong_ids) và thêm dòng mới (dong); ngày lắp + hạn riêng
  if jsonb_typeof(coalesce(d -> 'dong_ids', '[]')) <> 'array' or jsonb_typeof(coalesce(d -> 'dong', '[]')) <> 'array' then raise exception 'Hạng mục không hợp lệ'; end if;
  if jsonb_array_length(coalesce(d -> 'dong', '[]')) > 50 then raise exception 'Tối đa 50 dòng hạng mục mới'; end if;
  begin
    select array_agg(x::uuid) into v_dong from jsonb_array_elements_text(coalesce(d -> 'dong_ids', '[]')) x;
    v_lap_rieng := nullif(d ->> 'ngay_lap', '')::date;
    v_han := nullif(d ->> 'han_chot', '')::date;
  exception when invalid_text_representation or invalid_datetime_format or datetime_field_overflow then
    raise exception 'Hạng mục, ngày lắp hoặc hạn không hợp lệ';
  end;
  if exists (select 1 from unnest(v_dong) x where not exists (select 1 from public.ban_ghi_dong g where g.id = x and g.ban_ghi_id = p_sx)) then
    raise exception 'Hạng mục không thuộc thẻ Sản xuất này';
  end if;
  if v_lap_rieng < (now() at time zone 'Asia/Ho_Chi_Minh')::date or v_han < (now() at time zone 'Asia/Ho_Chi_Minh')::date then
    raise exception 'Ngày lắp / hạn đã qua — chọn từ hôm nay';
  end if;
  if length(v_ten) > 300 then raise exception 'Tên tối đa 300 ký tự'; end if;
  select m.id into v_sx from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(p_sx);
  v_lap := coalesce(v_lap_rieng, dl.ngay_lap, s.ngay_lap);   -- 296: ngày lắp theo deal; 491: đơn làm lại có ngày lắp lần 2 riêng
  if v_han > v_lap then raise exception 'Hạn xưởng xong phải trước hoặc bằng ngày lắp'; end if;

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
          -- 491: hạn = hạn nhập, hoặc theo cột đầu, hoặc ngày hoàn thiện (lắp − 2, lùi ngày nghỉ — như 466); trước: không hạn
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(v_han, v_lap - v_so_ngay, public.lui_ve_ngay_lam(v_ct, v_lap - 2)), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when p_kieu = 'phat_sinh' then s.doi_tac_id when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end,
          v_lap, s.truong)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  -- khoá chính liên kết là (nguồn, canh_id): mỗi đơn con một canh riêng để một đơn có nhiều phát sinh / nhiều xưởng khác
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:' || p_kieu || ':' || v_id, null, 'tom_tat');
  update public.ban_ghi set ngay_xong_kh = coalesce(v_han, public.lui_ve_ngay_lam(v_ct, v_lap - 2)) where id = v_id and v_lap is not null;   -- 491
  -- hạng mục (giá 0): đặt xưởng khác không chọn = cả thẻ gốc (như trước); đơn phát sinh / làm lại: dòng đã chọn (491)
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang, mau_vat_lieu)
  select v_id, x.thu_tu, x.hang_hoa_id, x.ten, x.don_vi, x.so_luong, 0, 0, 0, x.mo_ta, x.nhom, x.quy_cach, x.he_so, x.tang, x.mau_vat_lieu
  from public.ban_ghi_dong x where x.ban_ghi_id = p_sx
    and case when p_kieu = 'xuong_khac' then v_dong is null or x.id = any (v_dong) else x.id = any (coalesce(v_dong, '{}')) end;
  select coalesce(max(thu_tu), 0) into v_tt from public.ban_ghi_dong where ban_ghi_id = v_id;
  for v in select * from jsonb_array_elements(coalesce(d -> 'dong', '[]')) loop
    v_i := v_i + 1;
    begin
      insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, ten, don_vi, so_luong, don_gia, quy_cach, mau_vat_lieu)
      values (v_id, v_tt + v_i, trim(v ->> 'ten'), coalesce(nullif(trim(v ->> 'don_vi'), ''), 'cái'), coalesce((v ->> 'so_luong')::numeric, 1), 0,
              nullif(trim(v ->> 'quy_cach'), ''), nullif(trim(v ->> 'mau_vat_lieu'), ''));
    exception when check_violation or not_null_violation or invalid_text_representation or numeric_value_out_of_range then
      raise exception 'Dòng mới %: cần tên (≤ 255 ký tự), số lượng > 0, đơn vị ≤ 30, quy cách ≤ 200, màu / mã vật liệu ≤ 100 ký tự', v_i;
    end;
  end loop;
  foreach n in array (coalesce(v_nguoi, '{}') || case when v_pt is not null and not v_pt = any (coalesce(v_nguoi, '{}')) then array[v_pt] else '{}'::uuid[] end) loop
    continue when n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
      || case when p_kieu = 'phat_sinh' then ' — đơn phát sinh của ' else ' — đặt từ xưởng ' || (select ten from public.cong_ty where id = s.cong_ty_id) || ', đơn ' end
      || public.nhan_ban_ghi(s) || '. Bấm "Tiếp nhận" khi nhận lệnh.', v_id);
  end loop;
  -- 491 (#6): thẻ mới chưa có phụ trách → báo quản lý Sản xuất của xưởng (466) để giao người
  if v_pt is null then
    foreach n in array array(select public.nguoi_quan_ly_module(v_ct, 'san_xuat')) loop
      continue when n is not distinct from public.toi();
      perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
        || case when p_kieu = 'phat_sinh' then ' — đơn phát sinh của ' else ' — đặt từ xưởng ' || (select ten from public.cong_ty where id = s.cong_ty_id) || ', đơn ' end
        || public.nhan_ban_ghi(s) || ' chưa có người phụ trách. Giao người phụ trách để xưởng nhận lệnh.', v_id);
    end loop;
  end if;
  return v_id;
end $function$;


commit;
