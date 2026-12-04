-- 520: ĐƠN LÀM LẠI CÓ "NGÀY LẮP RIÊNG" KHÔNG BỊ DỜI THEO NGÀY LẮP DEAL (soát Sản xuất 04/12/2026, docs/soat/san-xuat.md CHẶN-1).
--   Lỗi: 491 cho đơn phát sinh / đơn làm lại một ngày lắp lần 2 riêng; dat_ngay_lap (475) dời MỌI thẻ Sản xuất / Lắp đặt cách deal 1–3 bước
--   về ngày lắp deal → ngày lắp lần 2 mất không báo, hạn xưởng (tính theo lần 2) thành SAU ngày lắp, đội lắp đơn làm lại bị dời theo,
--   tin gửi xưởng ghi sai ("20/07 → 18/06 — Dời ngày lắp").
--   Sửa (đề xuất (b) của phiên soát):
--     · cột ban_ghi.lap_rieng (null = theo deal): tao_sx_con đặt true khi nhận ngay_lap riêng, hoặc khi tạo đơn con từ một thẻ đã có ngày riêng
--       (đơn con đó lấy ngày lắp của thẻ gốc thay vì của deal). Cột chỉ ghi qua hàm (authenticated chỉ có SELECT trên ban_ghi — 015).
--     · the_lap_rieng(thẻ): thẻ có ngày riêng, hoặc là con trực tiếp của thẻ có ngày riêng (thẻ Lắp đặt của đơn làm lại). Hàm nội bộ.
--     · dat_ngay_lap / xem_truoc_ngay_lap (thân 475): bỏ các thẻ đó khỏi tập dời, khỏi tập kiểm ngày lấy hàng và khỏi xem trước. Thẻ khác như 475.
--     · Dữ liệu cũ: đơn con Sản xuất đang mở, tạo bằng tay (canh "tay:phat_sinh:" / "tay:xuong_khac:") mà ngày lắp khác ngày lắp deal gốc
--       → đánh dấu ngày riêng (trước 475 mọi đơn con Sản xuất đều dời theo deal, nên lệch chỉ có thể do ngày riêng 491).
--   Không làm: sửa ngày lắp riêng sau khi tạo (chưa có đường — mô hình nhiều lần lắp là TRÌNH anh Hùng, bai-hoc-2 5.2 D). Không đổi quyền
--   (cùng kiểm quyền như 475 / 491). Không sửa 5 hàm chung. Hoàn tác: 520_ngay_lap_rieng_rollback.sql.
begin;

alter table public.ban_ghi add column lap_rieng boolean;
comment on column public.ban_ghi.lap_rieng is '520: true = đơn con có ngày lắp riêng (491), dat_ngay_lap không dời theo deal';

update public.ban_ghi x set lap_rieng = true
from public.module m
where m.id = x.module_id and m.ma = 'san_xuat' and x.ket_thuc_luc is null and x.da_xoa_luc is null and x.ngay_lap is not null
  and exists (select 1 from public.ban_ghi_lien_ket lk where lk.dich_id = x.id and (lk.canh_id like 'tay:phat_sinh:%' or lk.canh_id like 'tay:xuong_khac:%'))
  and x.ngay_lap is distinct from (select d.ngay_lap from public.ban_ghi d where d.id = public.the_deal_goc(x.id));

-- Thẻ không đi theo ngày lắp deal: chính nó có ngày riêng, hoặc thẻ cha trực tiếp có (thẻ Lắp đặt của đơn làm lại). Hàm nội bộ.
create function public.the_lap_rieng(p_id uuid) returns boolean
language sql stable set search_path = '' as $$
  select exists (select 1 from public.ban_ghi where id = p_id and lap_rieng)
      or exists (select 1 from public.ban_ghi_lien_ket lk join public.ban_ghi p on p.id = lk.nguon_id where lk.dich_id = p_id and p.lap_rieng)
$$;
revoke execute on function public.the_lap_rieng(uuid) from public, anon, authenticated;

-- tao_sx_con: thân 491; 520 đổi v_lap và ghi lap_rieng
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
  -- 296: ngày lắp theo deal; 491: đơn làm lại có ngày lắp lần 2 riêng; 520: đơn con của thẻ có ngày riêng lấy ngày của thẻ đó
  v_lap := coalesce(v_lap_rieng, case when s.lap_rieng then s.ngay_lap end, dl.ngay_lap, s.ngay_lap);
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
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong, lap_rieng)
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
          v_lap, s.truong, case when v_lap_rieng is not null or s.lap_rieng then true end)   -- 520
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

-- dat_ngay_lap / xem_truoc_ngay_lap: thân 475; 520 thêm "not the_lap_rieng(x.id)" ở 4 tập thẻ (dời, kiểm ngày lấy hàng, xem trước)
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
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and not public.the_lap_rieng(x.id) and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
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
           where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null and not public.the_lap_rieng(x.id)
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
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and not public.the_lap_rieng(x.id) and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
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
  where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null and not public.the_lap_rieng(x.id)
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
