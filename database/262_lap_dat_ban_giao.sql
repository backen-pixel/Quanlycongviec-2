-- 262: ERP ĐỢT 2 — VẬN CHUYỂN – LẮP ĐẶT (docs/18 §4 Đợt 2) + hai cờ dời từ đợt 1.
--   · module_buoc.tao_ldvc (Sản xuất): thẻ vào cột này phải có thẻ Lắp đặt — chuyen_buoc chặn, giao diện mở hộp bàn giao (tao_the_ldvc).
--   · module_buoc.cong_giao_hang (Lắp đặt): các đợt thanh toán đã tới hạn của deal gốc phải thu đủ (thieu_thanh_toan, fail-closed);
--     ghi_de_cong_giao: quyền chốt + lý do ≥ 10 ký tự, lý do vào nhật ký.
--   · module_buoc.dong_het_viec / dong_bo_crm (Sản xuất, Lắp đặt): trigger erp_vao_buoc — đóng hết việc / kéo deal gốc tới giai đoạn CRM
--     cùng mã chuẩn (chỉ đi tiếp). dat_co_buoc_erp lưu, giai_doan_crm_dong_bo liệt kê lựa chọn.
--   · ban_ghi.ngay_giao (thẻ Lắp đặt, dat_ngay_giao báo xưởng + deal). dat_ngay_lap đẩy cả thẻ Lắp đặt. tiep_nhan_the nhận cả thẻ Lắp đặt.
--   · hanh_trinh_ban_ghi: thẻ Sản xuất / Lắp đặt xem từ deal gốc; tao_ld. ds_ban_ghi: ngay_giao, viec + tu_crm cho Lắp đặt.
--   · tra_lap_dat: lịch giao / lắp cho công cụ AI / MCP. trang_thai_cong: cổng cho chi tiết thẻ.
--   Cần 260. Hoàn tác: 262_lap_dat_ban_giao_rollback.sql.
begin;

alter table public.module_buoc
  add column tao_ldvc boolean not null default false,
  add column cong_giao_hang boolean not null default false,
  add column dong_het_viec boolean not null default false,
  add column dong_bo_crm text constraint module_buoc_dong_bo_crm_check check (dong_bo_crm ~ '^[a-z0-9_]{1,40}$');
alter table public.ban_ghi add column ngay_giao date;

-- ═════════════ Tra cứu chuỗi thẻ ═════════════
-- Deal CRM gốc của một thẻ (đi ngược liên kết tối đa 3 bước: Lắp đặt ← Sản xuất ← deal); thẻ CRM thì chính nó.
create function public.the_deal_goc(p_id uuid) returns uuid
language sql stable security definer set search_path to '' as $function$
  with recursive c(id, sau) as (select p_id, 0 union all
    select lk.nguon_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.dich_id = c.id where c.sau < 3)
  select c.id from c join public.ban_ghi b on b.id = c.id join public.module m on m.id = b.module_id where m.ma = 'crm' order by c.sau limit 1
$function$;
-- Thẻ Lắp đặt của một thẻ Sản xuất
create function public.the_ldvc_cua(p_sx uuid) returns uuid
language sql stable security definer set search_path to '' as $function$
  select d.id from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module m on m.id = d.module_id
  where lk.nguon_id = p_sx and m.ma = 'ldvc' and d.da_xoa_luc is null order by lk.tao_luc limit 1
$function$;
-- Cổng giao hàng: null = đạt; còn lại là lý do (không lộ số tiền). Tổng đã thu trên hoá đơn chưa huỷ của deal phải ≥ tổng các đợt
-- đã tới hạn (khoản thu không bắt buộc chọn đợt). Không có deal gốc / chưa có lịch thanh toán → chặn (fail-closed).
create function public.thieu_thanh_toan(p_id uuid) returns text
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid; v_thu numeric; v_ton numeric := 0; r record; v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  v_deal := public.the_deal_goc(p_id);
  if v_deal is null then return 'không tìm thấy deal gốc để kiểm thanh toán'; end if;
  if not exists (select 1 from public.ban_ghi_dot_tt where ban_ghi_id = v_deal) then return 'deal chưa có lịch thanh toán (đợt cọc)'; end if;
  select coalesce(sum(k.so_tien), 0) into v_thu from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
  where c.ban_ghi_id = v_deal and c.trang_thai <> 'huy';
  for r in select ten, so_tien, han from public.ban_ghi_dot_tt where ban_ghi_id = v_deal and han <= v_hom order by han, thu_tu loop
    v_ton := v_ton + r.so_tien;
    if v_ton > v_thu then return format('đợt "%s" (hạn %s) chưa thu đủ', r.ten, to_char(r.han, 'DD/MM/YYYY')); end if;
  end loop;
  return null;
end $function$;

CREATE OR REPLACE FUNCTION public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text; cu public.module_buoc; v_chan text; v_thieu text[];
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong
    and (b.buoc_id is null or pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id));   -- 110: cùng pipeline
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  -- 180: tiến lên / chốt mà còn việc chặn chưa xong của giai đoạn đang đứng → không cho đi
  select * into cu from public.module_buoc where id = b.buoc_id;
  if d.loai <> 'huy' and (d.loai = 'thang' or d.thu_tu > cu.thu_tu) then
    select string_agg('"' || v.tieu_de || '"', ', ' order by v.tao_luc) into v_chan from public.ban_ghi_viec v
    where v.ban_ghi_id = p_id and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan;
    if v_chan is not null then
      raise exception 'Chưa chuyển được sang "%": cần làm xong việc %', d.ten, v_chan;
    end if;
  end if;
  -- 241: trả thẻ về pipeline đứng trước (Deal → Lead, Khách → Deal) chỉ từ giai đoạn bật "Cho trả về"
  if cu.nhom is not null and d.nhom is not null and not cu.cho_tra_ve
     and (case d.nhom when 'lead' then 1 when 'deal' then 2 else 3 end) < (case cu.nhom when 'lead' then 1 when 'deal' then 2 else 3 end) then
    raise exception 'Giai đoạn "%" không cho trả thẻ về %', cu.ten, case d.nhom when 'lead' then 'Lead' else 'Deal' end;
  end if;
  -- 241: giai đoạn "Bắt đặt hạn khi vào" — thẻ chưa có hạn chót (và giai đoạn không tự đặt hạn theo số ngày) thì không cho vào
  if d.bat_han and b.han_chot is null and d.han_ngay is null and (d.so_ngay_truoc_lap is null or b.ngay_lap is null) then
    raise exception 'Giai đoạn "%" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', d.ten;
  end if;
  if d.chuyen_sang is not null then
    select * into t from public.module_buoc where pipeline_id = d.pipeline_id and dang_hoat_dong and nhom = d.chuyen_sang and loai <> 'huy'
    order by thu_tu limit 1;
    if t.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Cần quyền "Chốt / thắng" để chuyển sang %', t.ten using errcode = '42501';
    end if;
    if t.bat_han and b.han_chot is null and coalesce(d.han_ngay, t.han_ngay) is null then
      raise exception 'Giai đoạn "%" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', t.ten;
    end if;
  end if;
  -- 260: cột "Bàn giao Sản xuất" — deal phải có thẻ Sản xuất trước (hộp bàn giao: chọn xưởng, phân loại, ngày lắp → tao_the_san_xuat)
  if (d.tao_san_xuat or coalesce(t.tao_san_xuat, false)) and public.the_sx_cua_deal(p_id) is null then
    raise exception 'Cần bàn giao Sản xuất trước khi vào "%": chọn xưởng, phân loại và ngày lắp', d.ten;
  end if;
  -- 262: cột "Bàn giao Lắp đặt" của Sản xuất — phải có thẻ Lắp đặt trước (hộp bàn giao: đơn vị lắp đặt, ngày giao)
  if d.tao_ldvc and public.the_ldvc_cua(p_id) is null then
    raise exception 'Cần bàn giao Lắp đặt trước khi vào "%": chọn đơn vị lắp đặt và ngày giao', d.ten;
  end if;
  -- 262: cổng giao hàng — các đợt thanh toán đã tới hạn của deal gốc phải thu đủ (fail-closed: thiếu lịch thanh toán cũng chặn).
  --      Ghi đè: ghi_de_cong_giao (quyền chốt + lý do) đặt app.ghi_de_cong = id thẻ rồi gọi lại hàm này.
  if d.cong_giao_hang and coalesce(current_setting('app.ghi_de_cong', true), '') <> p_id::text then
    v_chan := public.thieu_thanh_toan(p_id);
    if v_chan is not null then
      raise exception 'Chưa qua cổng giao hàng "%": %. Người có quyền chốt ghi đè được (nhập lý do)', d.ten, v_chan;
    end if;
  end if;
  -- 244: thẻ từ Lead sang Deal / Khách (thẳng, hoặc qua cột có cờ chuyển) phải đủ điều kiện module đặt (module.dieu_kien_deal)
  if cu.nhom = 'lead' and coalesce(t.nhom, d.nhom) in ('deal', 'khach') then
    v_thieu := public.thieu_dieu_kien_deal(p_id);
    if cardinality(v_thieu) > 0 then
      raise exception 'Chưa đủ điều kiện sang Deal — còn thiếu: %', public.ten_dieu_kien_deal(v_thieu);
    end if;
  end if;
  select loai into v_loai_cu from public.module_buoc where id = b.buoc_id;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ly_do_ket_thuc = case when d.loai = 'huy' then left(trim(p_ly_do), 500) end,   -- 181: mở lại / sang cột khác thì xoá
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then
      case when d.loai = 'thang' and v_loai_cu = 'thang' and b.ket_thuc_luc is not null then b.ket_thuc_luc else now() end end,
    -- 260: giai đoạn đặt hạn theo ngày lắp → hạn = ngày lắp − số ngày (ghi đè hạn cũ: lịch xưởng chạy theo ngày lắp)
    han_chot = case when d.so_ngay_truoc_lap is not null and b.ngay_lap is not null then b.ngay_lap - d.so_ngay_truoc_lap
                    when b.han_chot is null and d.han_ngay is not null
                    then (now() at time zone 'Asia/Ho_Chi_Minh')::date + d.han_ngay else b.han_chot end,
    chuyen_deal_luc = case when d.nhom in ('deal', 'khach') then coalesce(b.chuyen_deal_luc, now()) else b.chuyen_deal_luc end,
    chuyen_khach_luc = case when d.nhom = 'khach' then coalesce(b.chuyen_khach_luc, now()) else b.chuyen_khach_luc end
  where id = p_id;
  if t.id is not null then
    perform set_config('app.ly_do', 'Tự chuyển sang ' || case d.chuyen_sang when 'deal' then 'Deal' else 'Khách hàng' end
      || ' khi tới cột "' || d.ten || '"', true);
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(), ly_do_ket_thuc = null,
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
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
  select coalesce(jsonb_agg(jsonb_build_object(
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
      'viec', case when v_ma in ('san_xuat', 'ldvc') then (select jsonb_build_array(count(*) filter (where x.xong_luc is not null), count(*)) from public.ban_ghi_viec x where x.ban_ghi_id = b.id) end,
      -- 262: tu_crm = thẻ nhận bàn giao từ khâu trước (Sản xuất ← deal, Lắp đặt ← Sản xuất) — chưa tiếp nhận thì nổi bật
      'tu_crm', case when v_ma in ('san_xuat', 'ldvc') then exists (select 1 from public.ban_ghi_lien_ket lk where lk.dich_id = b.id) end) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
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
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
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

CREATE OR REPLACE FUNCTION public.tiep_nhan_the(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; s public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then
    raise exception 'Cần quyền sửa thẻ để tiếp nhận' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) not in ('san_xuat', 'ldvc') then raise exception 'Chỉ tiếp nhận thẻ Sản xuất / Lắp đặt'; end if;   -- 262
  if b.tiep_nhan_luc is not null then raise exception 'Thẻ đã được tiếp nhận'; end if;
  update public.ban_ghi set tiep_nhan_luc = now(), tiep_nhan_boi = public.toi(), cap_nhat_luc = now(),
    phu_trach_id = coalesce(phu_trach_id, (select t.nhan_vien_id from public.thanh_vien t where t.nhan_vien_id = public.toi() and t.cong_ty_id = b.cong_ty_id
                     and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date) limit 1))
  where id = p_id;
  for s in select x.* from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id where lk.dich_id = p_id loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, s.phu_trach_id,
      (select ten from public.cong_ty where id = b.cong_ty_id) || ' đã tiếp nhận ' || public.nhan_ban_ghi(b) || ' của ' || public.nhan_ban_ghi(s), s.id);
  end loop;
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
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then
    raise exception 'Cần quyền sửa deal để đổi ngày lắp' using errcode = '42501';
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
    'tao_sx', v_ma = 'crm' and public.the_sx_cua_deal(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy')
      and exists (select 1 from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
                  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong),
    -- 262: thẻ Sản xuất chưa bàn giao Lắp đặt, người hỏi sửa được → nút Bàn giao Lắp đặt
    'tao_ld', v_ma = 'san_xuat' and public.the_ldvc_cua(p_id) is null and public.co_quyen_ban_ghi(p_id, 'sua')
      and not exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy'));
end $function$;

-- ═════════════ Cờ giai đoạn ERP (Cài đặt Sản xuất / Lắp đặt → Bàn giao & đồng bộ) ═════════════
-- p_ds = [{ buoc_id, tao_ldvc?, cong_giao_hang?, dong_het_viec?, dong_bo_crm? }] — thiếu khoá = giữ. Chỉ quản trị HST.
create function public.dat_co_buoc_erp(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path to '' as $function$
declare m public.module; v_b jsonb;
begin
  select * into m from public.module where id = p_module;
  if not found then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(m.he_sinh_thai_id);
  if m.ma not in ('san_xuat', 'ldvc') then raise exception 'Cờ bàn giao / đồng bộ chỉ cho module Sản xuất, Lắp đặt'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách không hợp lệ'; end if;
  for v_b in select * from jsonb_array_elements(p_ds) loop
    if (v_b ->> 'tao_ldvc')::boolean and m.ma <> 'san_xuat' then raise exception 'Cờ "Bàn giao Lắp đặt" chỉ ở module Sản xuất'; end if;
    if (v_b ->> 'cong_giao_hang')::boolean and m.ma <> 'ldvc' then raise exception 'Cổng giao hàng chỉ ở module Lắp đặt'; end if;
    if nullif(v_b ->> 'dong_bo_crm', '') is not null and not exists (select 1 from public.module_buoc g join public.module c on c.id = g.module_id
         where c.he_sinh_thai_id = m.he_sinh_thai_id and c.ma = 'crm' and g.dang_hoat_dong and g.ma_chuan = v_b ->> 'dong_bo_crm') then
      raise exception 'Giai đoạn CRM để đồng bộ không có (mã "%")', v_b ->> 'dong_bo_crm';
    end if;
    update public.module_buoc set
      tao_ldvc = coalesce((v_b ->> 'tao_ldvc')::boolean, tao_ldvc),
      cong_giao_hang = coalesce((v_b ->> 'cong_giao_hang')::boolean, cong_giao_hang),
      dong_het_viec = coalesce((v_b ->> 'dong_het_viec')::boolean, dong_het_viec),
      dong_bo_crm = case when v_b ? 'dong_bo_crm' then nullif(v_b ->> 'dong_bo_crm', '') else dong_bo_crm end
    where id = (v_b ->> 'buoc_id')::uuid and module_id = p_module;
    if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  end loop;
end $function$;

-- Giai đoạn CRM (mã chuẩn) chọn được để đồng bộ — mọi pipeline CRM của HST, gộp theo mã
create function public.giai_doan_crm_dong_bo(p_module uuid) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(jsonb_build_object('ma', x.ma_chuan, 'ten', x.ten, 'nhom', x.nhom) order by x.nh, x.tt), '[]') from (
    select distinct on (g.ma_chuan) g.ma_chuan, g.ten, g.nhom, case g.nhom when 'deal' then 1 else 2 end nh, g.thu_tu tt
    from public.module_buoc g join public.module c on c.id = g.module_id
    where c.he_sinh_thai_id = (select he_sinh_thai_id from public.module where id = p_module) and c.ma = 'crm' and g.dang_hoat_dong
      and g.nhom in ('deal', 'khach') and g.loai <> 'huy'
      and exists (select 1 from public.thanh_vien t join public.cong_ty ct on ct.id = t.cong_ty_id where t.nhan_vien_id = public.toi() and ct.he_sinh_thai_id = c.he_sinh_thai_id
                  union select 1 where c.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
    order by g.ma_chuan, g.pipeline_id) x
$function$;

-- Thẻ vào giai đoạn có cờ: đóng hết việc / kéo deal gốc tới giai đoạn CRM tương ứng (chỉ đi tiếp). Trigger — chạy với mọi đường đổi giai đoạn.
create function public.dong_bo_deal(p_the uuid, p_ma text, p_ten text) returns void
language plpgsql security definer set search_path to '' as $function$
declare v_deal uuid; d public.ban_ghi; cu public.module_buoc; t public.module_buoc; v_ld text := current_setting('app.ly_do', true);
begin
  v_deal := public.the_deal_goc(p_the);
  if v_deal is null or v_deal = p_the then return; end if;
  select * into d from public.ban_ghi where id = v_deal for update;
  select * into cu from public.module_buoc where id = d.buoc_id;
  select * into t from public.module_buoc where pipeline_id = cu.pipeline_id and ma_chuan = p_ma and dang_hoat_dong;
  -- không có giai đoạn cùng mã ở pipeline của deal / đã ở đó / đi lùi / deal đã huỷ → thôi
  if t.id is null or t.id = cu.id or cu.loai = 'huy' or t.thu_tu <= cu.thu_tu then return; end if;
  perform set_config('app.ly_do', 'Tự chuyển theo ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = p_the)) || ' tới "' || p_ten || '"', true);
  update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(), ly_do_ket_thuc = null,
    ket_thuc_luc = case when t.loai in ('thang', 'huy') then coalesce(case when cu.loai = 'thang' then d.ket_thuc_luc end, now()) end,
    chuyen_deal_luc = case when t.nhom in ('deal', 'khach') then coalesce(d.chuyen_deal_luc, now()) else d.chuyen_deal_luc end,
    chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(d.chuyen_khach_luc, now()) else d.chuyen_khach_luc end
  where id = v_deal;
  perform set_config('app.ly_do', coalesce(v_ld, ''), true);   -- trả lý do cũ cho nhật ký của chính thẻ nguồn
  perform public.gui_thong_bao(d.he_sinh_thai_id, d.phu_trach_id,
    public.nhan_ban_ghi(d) || ' tự sang "' || t.ten || '" theo ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = p_the)), v_deal);
end $function$;

create function public.erp_vao_buoc() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare g public.module_buoc;
begin
  if new.buoc_id is not distinct from old.buoc_id then return null; end if;
  select * into g from public.module_buoc where id = new.buoc_id;
  if g.dong_het_viec then
    update public.ban_ghi_viec set xong_luc = now(), xong_boi = public.toi() where ban_ghi_id = new.id and xong_luc is null;
  end if;
  if g.dong_bo_crm is not null then perform public.dong_bo_deal(new.id, g.dong_bo_crm, g.ten); end if;
  return null;
end $function$;
create trigger erp_vao_buoc after update of buoc_id on public.ban_ghi for each row execute function public.erp_vao_buoc();

-- ═════════════ Bàn giao Sản xuất → Lắp đặt ═════════════
create function public.ds_cong_ty_ldvc(p_sx uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_ld uuid;
begin
  select * into b from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'sua') then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  select id into v_ld from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'ldvc' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_ld where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'ngay_lap', b.ngay_lap, 'co_ldvc', public.the_ldvc_cua(p_sx) is not null);
end $function$;

-- Tạo thẻ Lắp đặt từ thẻ Sản xuất ở công ty lắp đặt (khác công ty được). p_du_lieu { ngay_giao (bắt buộc), buoc_id? }.
--   Ngày lắp theo deal; hạn = ngày lắp − số ngày của cột bắt đầu, không có thì = ngày giao. Hạng mục chép từ thẻ Sản xuất (không giá).
--   Khách: cùng công ty với deal thì gắn hồ sơ khách; khác công ty thì ghi tên + SĐT + địa chỉ lắp vào mô tả (đội lắp cần gọi khách).
create function public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid default null, p_du_lieu jsonb default '{}') returns uuid
language plpgsql security definer set search_path to '' as $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid;
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'sua') then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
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
  v_deal := public.the_deal_goc(p_sx);
  select * into dl from public.ban_ghi where id = v_deal;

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
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao)
  values (s.he_sinh_thai_id, v_ct, v_ld, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_ld), 0) + 1,
          s.tieu_de,
          case when dl.id is not null and v_ct = dl.cong_ty_id then dl.mo_ta
               else nullif(concat_ws(E'\n\n', (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'SĐT: ' || nullif(d.sdt, ''), 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '')
                                               from public.doi_tac d where d.id = dl.doi_tac_id),
                                     case when dl.id is null then s.mo_ta end), '') end,
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(s.ngay_lap - v_so_ngay, v_giao), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end, coalesce(dl.ngay_lap, s.ngay_lap), v_giao)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where d.ban_ghi_id = p_sx;
  foreach n in array coalesce(v_nguoi, '{}') loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh lắp đặt mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
      || ' — giao ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.', v_id);
  end loop;
  if dl.id is not null then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, public.nhan_ban_ghi(dl) || ' đã bàn giao lắp đặt cho '
      || (select ten from public.cong_ty where id = v_ct) || ', giao ngày ' || to_char(v_giao, 'DD/MM/YYYY'), dl.id);
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then perform public.chuyen_buoc(p_sx, (p_du_lieu ->> 'buoc_id')::uuid, null); end if;
  return v_id;
end $function$;

-- Ngày giao: đặt ở thẻ Lắp đặt; báo xưởng (thẻ Sản xuất nguồn) và người phụ trách deal.
create function public.dat_ngay_giao(p_id uuid, p_ngay date) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; s public.ban_ghi; v_deal uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi ngày giao' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Ngày giao đặt ở thẻ Lắp đặt'; end if;
  if p_ngay is null then raise exception 'Chọn ngày giao hàng'; end if;
  if b.ngay_giao is not distinct from p_ngay then return; end if;
  update public.ban_ghi set ngay_giao = p_ngay, cap_nhat_luc = now() where id = p_id;
  v_deal := public.the_deal_goc(p_id);
  for s in select x.* from public.ban_ghi x where x.id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_id) or x.id = v_deal loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, s.phu_trach_id, 'Ngày giao của ' || public.nhan_ban_ghi(b) || ' đổi: '
      || coalesce(to_char(b.ngay_giao, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY'), s.id);
  end loop;
end $function$;

-- Trạng thái cổng giao hàng cho chi tiết thẻ Lắp đặt (không tiền)
create function public.trang_thai_cong(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v text;
begin
  if not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  v := public.thieu_thanh_toan(p_id);
  return jsonb_build_object('dat', v is null, 'ly_do', v, 'ghi_de', public.co_quyen_ban_ghi(p_id, 'chot'));
end $function$;

-- Ghi đè cổng giao hàng: quyền chốt của thẻ Lắp đặt + lý do ≥ 10 ký tự; lý do vào nhật ký lần chuyển giai đoạn.
create function public.ghi_de_cong_giao(p_id uuid, p_buoc uuid, p_ly_do text) returns void
language plpgsql security definer set search_path to '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_id, 'chot') then raise exception 'Cần quyền "Chốt / thắng" để ghi đè cổng giao hàng' using errcode = '42501'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 10 then raise exception 'Ghi lý do ghi đè (ít nhất 10 ký tự)'; end if;
  perform set_config('app.ghi_de_cong', p_id::text, true);
  perform public.chuyen_buoc(p_id, p_buoc, 'Ghi đè cổng giao hàng: ' || trim(p_ly_do));
  perform set_config('app.ghi_de_cong', '', true);
end $function$;

-- ═════════════ Đọc cho AI / MCP: lịch giao / lắp ═════════════
create function public.tra_lap_dat(p_tu date, p_den date) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(j order by k), '[]') from (
    select least(coalesce(b.ngay_giao, b.ngay_lap), coalesce(b.ngay_lap, b.ngay_giao)) k, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de,
      'cong_ty', c.ten, 'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
      'phu_trach', nv.ho_ten, 'da_tiep_nhan', b.tiep_nhan_luc is not null,
      'nguoi_tham_gia', (select jsonb_agg(x.ho_ten) from public.ban_ghi_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.ban_ghi_id = b.id)) j
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'ldvc'
    join public.cong_ty c on c.id = b.cong_ty_id
    join public.module_buoc g on g.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.da_xoa_luc is null and (b.ngay_giao between p_tu and p_den or b.ngay_lap between p_tu and p_den)
      and b.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                           union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      and public.pham_vi_ban_ghi(b.cong_ty_id, 'ldvc.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    limit 200) x
$function$;

revoke execute on function public.the_deal_goc(uuid), public.the_ldvc_cua(uuid), public.thieu_thanh_toan(uuid), public.dong_bo_deal(uuid, text, text),
  public.erp_vao_buoc() from public, anon, authenticated;
revoke execute on function public.dat_co_buoc_erp(uuid, jsonb), public.giai_doan_crm_dong_bo(uuid), public.ds_cong_ty_ldvc(uuid),
  public.tao_the_ldvc(uuid, uuid, jsonb), public.dat_ngay_giao(uuid, date), public.trang_thai_cong(uuid), public.ghi_de_cong_giao(uuid, uuid, text),
  public.tra_lap_dat(date, date) from public, anon;
grant execute on function public.dat_co_buoc_erp(uuid, jsonb), public.giai_doan_crm_dong_bo(uuid), public.ds_cong_ty_ldvc(uuid),
  public.tao_the_ldvc(uuid, uuid, jsonb), public.dat_ngay_giao(uuid, date), public.trang_thai_cong(uuid), public.ghi_de_cong_giao(uuid, uuid, text),
  public.tra_lap_dat(date, date) to authenticated;

commit;
