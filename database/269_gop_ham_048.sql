-- 269: GỘP THÂN HÀM VỚI 048 (main, đội AI) — chuyen_buoc, sua_ban_ghi (CLAUDE.md 2.2: "trùng hàm nguy hiểm hơn trùng số").
--   048 viết lại hai hàm từ bản trước 054, chỉ thêm luật B7 (thẻ đã kết thúc). Áp theo tên file thì 054…262 đè 048 → mất B7; áp 048 lên CSDL đã có
--   054…268 thì mất pipeline (110), việc chặn (180), cờ chuyển (056), bắt hạn (241), điều kiện Deal (244), bàn giao Sản xuất / Lắp đặt,
--   cổng giao hàng (260, 262). File này = thân hiện hành (sau 262) + B7, nên chạy SAU 048 là đúng ở mọi CSDL.
--   · chuyen_buoc: thẻ đã kết thúc ra khỏi giai đoạn hiện tại → cần quyền chốt (nguyên văn 048).
--   · sua_ban_ghi: thẻ đã kết thúc → không sửa (nguyên văn 048); ngoại lệ thẻ ở pipeline Khách sửa được, giá trị cần quyền chốt.
--   Hoàn tác: 269_gop_ham_048_rollback.sql (trả thân sau 262, không B7).
begin;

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
  -- 048 B7 (gộp ở 269): đưa thẻ ra khỏi giai đoạn kết thúc (thắng / huỷ) = mở lại / đổi kết quả / trả Khách về Deal → cần quyền chốt
  if b.ket_thuc_luc is not null and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Thẻ đã kết thúc — cần quyền "Chốt / thắng" để mở lại hoặc đổi kết quả' using errcode = '42501';
  end if;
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

CREATE OR REPLACE FUNCTION public.sua_ban_ghi(p_id uuid, p_du_lieu jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; r public.ban_ghi; m public.module; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  -- 048 B7 (gộp ở 269): thẻ đã kết thúc (thắng / huỷ) không sửa — người có quyền chốt mở lại giai đoạn trước (nguyên văn 048).
  -- Ngoại lệ: thẻ ở pipeline Khách (056 — toàn giai đoạn "thắng" mà thẻ khách vẫn đang làm: sản xuất, lắp, hoá đơn, chăm sóc) sửa như thường,
  -- riêng giá trị (doanh thu đã chốt) cần quyền chốt.
  if b.ket_thuc_luc is not null then
    if (select nhom from public.module_buoc where id = b.buoc_id) is distinct from 'khach' then
      raise exception 'Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa';
    elsif p_du_lieu ? 'gia_tri' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Thẻ khách đã chốt — cần quyền "Chốt / thắng" để sửa giá trị' using errcode = '42501';
    end if;
  end if;
  select * into m from public.module where id = b.module_id;
  r := jsonb_populate_record(b, p_du_lieu - 'id' - 'cong_ty_id' - 'module_id' - 'buoc_id' - 'so' - 'nguoi_tao' - 'he_sinh_thai_id');
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(b.cong_ty_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, false) p;
  if (r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) is distinct from (b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
     and not public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.sua', p_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Vị trí mới nằm ngoài phạm vi của bạn' using errcode = '42501';
  end if;
  update public.ban_ghi set tieu_de = r.tieu_de, mo_ta = r.mo_ta, phu_trach_id = r.phu_trach_id, phong_ban_id = r.phong_ban_id,
    khu_vuc_id = r.khu_vuc_id, han_chot = r.han_chot, uu_tien = r.uu_tien, cap_nhat_luc = now(),
    han_gio = case when r.han_chot is not null then r.han_gio end   -- 241: bỏ hạn thì bỏ cả giờ
  where id = p_id;
  if p_du_lieu ? 'gia_tri' then
    if not public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam') then raise exception 'Không có quyền sửa giá trị tiền' using errcode = '42501'; end if;
    v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
    insert into public.ban_ghi_nhay_cam values (p_id, v_gia) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri')), b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $function$;

commit;
