-- 405: ĐỔI HẠN PHẢI CÓ LÝ DO VÀ BÊN GÂY TRỄ Ở MỌI ĐƯỜNG (chức năng 3.4 — docs/nghien-cuu/reports/Chức năng quản lý dự án ERP.md).
--   sua_ban_ghi (thân 296) — đường duy nhất người dùng đổi hạn chót của thẻ (chi tiết thẻ, API, trợ lý; kéo thẻ sang cột khác là hạn cột mới
--   của chuyen_buoc, không qua đây): thẻ CRM / Sản xuất / Lắp đặt ĐÃ có hạn mà
--     · dời muộn hơn hoặc bỏ hạn → bắt lý do (≥ 3 ký tự) + bên gây trễ (khách / nội bộ / bên thứ ba);
--     · kéo sớm hơn → bắt lý do.
--   Nhật ký thẻ ghi "Gia hạn / Kéo sớm hạn / Bỏ hạn (bên): lý do". Đặt hạn lần đầu, đổi giờ trong ngày, thẻ phần khác (lịch hẹn, kế hoạch…) như cũ.
--   SIẾT (không ai thấy thêm gì). Không sửa 5 hàm chung. Hoàn tác: 405_bat_ly_do_doi_han_rollback.sql (trả thân 296).
begin;

CREATE OR REPLACE FUNCTION public.sua_ban_ghi(p_id uuid, p_du_lieu jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; r public.ban_ghi; m public.module; v_gia numeric; v_ly text; v_ly_cu text;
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
  r := jsonb_populate_record(b, p_du_lieu - 'id' - 'cong_ty_id' - 'module_id' - 'buoc_id' - 'so' - 'nguoi_tao' - 'he_sinh_thai_id' - 'ly_do' - 'ben_tre');
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(b.cong_ty_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, false) p;
  if (r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) is distinct from (b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
     and not public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.sua', p_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Vị trí mới nằm ngoài phạm vi của bạn' using errcode = '42501';
  end if;
  -- 296: lý do gia hạn (chỉ khi hạn chót đổi) vào nhật ký thẻ; trả lại lý do cũ của giao dịch sau khi ghi
  v_ly := nullif(trim(coalesce(p_du_lieu ->> 'ly_do', '')), '');
  -- 405 (3.4): thẻ CRM / Sản xuất / Lắp đặt đã có hạn mà dời muộn hơn hoặc bỏ hạn → bắt lý do + bên gây trễ; kéo sớm hạn → bắt lý do.
  --   Đặt hạn lần đầu, chỉ đổi giờ trong cùng ngày: không hỏi. Hạn cột mới khi chuyển giai đoạn (chuyen_buoc) không đi qua hàm này.
  if b.han_chot is not null and r.han_chot is distinct from b.han_chot and m.ma in ('crm', 'san_xuat', 'ldvc') then
    if length(coalesce(v_ly, '')) < 3 then raise exception 'Đổi hạn đã đặt cần ghi lý do (từ 3 ký tự)'; end if;
    if (r.han_chot is null or r.han_chot > b.han_chot) and p_du_lieu ->> 'ben_tre' is null then raise exception 'Gia hạn cần chọn bên gây trễ'; end if;
  end if;
  if v_ly is not null and r.han_chot is distinct from b.han_chot then
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    if coalesce(p_du_lieu ->> 'ben_tre', 'khach') not in ('khach', 'noi_bo', 'ben_thu_ba') then raise exception 'Bên gây trễ không hợp lệ'; end if;
    v_ly_cu := current_setting('app.ly_do', true);
    perform set_config('app.ly_do', case when r.han_chot is null then 'Bỏ hạn' when r.han_chot < b.han_chot then 'Kéo sớm hạn' else 'Gia hạn' end   -- 405
      || case p_du_lieu ->> 'ben_tre' when 'khach' then ' (khách)' when 'noi_bo' then ' (nội bộ)'
      when 'ben_thu_ba' then ' (bên thứ ba)' else '' end || ': ' || v_ly, true);
  end if;
  update public.ban_ghi set tieu_de = r.tieu_de, mo_ta = r.mo_ta, phu_trach_id = r.phu_trach_id, phong_ban_id = r.phong_ban_id,
    khu_vuc_id = r.khu_vuc_id, han_chot = r.han_chot, uu_tien = r.uu_tien, cap_nhat_luc = now(),
    han_gio = case when r.han_chot is not null then r.han_gio end   -- 241: bỏ hạn thì bỏ cả giờ
  where id = p_id;
  if v_ly is not null and r.han_chot is distinct from b.han_chot then perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true); end if;
  if p_du_lieu ? 'gia_tri' then
    if not public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam') then raise exception 'Không có quyền sửa giá trị tiền' using errcode = '42501'; end if;
    v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
    insert into public.ban_ghi_nhay_cam values (p_id, v_gia) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri')), b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $function$;

commit;
