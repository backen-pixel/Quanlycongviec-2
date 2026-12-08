-- 549: SỬA CHẶN C1 CỦA SOÁT 545 (docs/soat/quyen-545.md) — người Tham gia tự đặt mình làm Phụ trách rồi quản lý thành viên.
--   545 chỉ cho phụ trách / Chịu trách nhiệm / quản lý thêm, bỏ, đổi vai thành viên thẻ. Nhưng sua_ban_ghi cho người có quyền sửa (kể cả
--   chỉ Tham gia — phạm vi tham_gia đúng với người có tên trên thẻ) đổi phu_trach_id về chính mình, sau đó qua được quan_ly_thanh_vien_the.
--   · sua_ban_ghi (thân 405): phu_trach_id đổi → cần quan_ly_thanh_vien_the(thẻ), xét trên thẻ TRƯỚC khi đổi. Thao tác hàng loạt "phu_trach"
--     (120) đi qua hàm này nên cũng chặn. Các hàm gọi sua_ban_ghi chỉ để đổi hạn (415, 465, 493) không bị ảnh hưởng.
--   · chuyen_cong_ty_the (thân 282): chuyển công ty luôn đổi phụ trách → cũng cần quan_ly_thanh_vien_the (quản trị HST như cũ).
--   SIẾT: người chỉ Tham gia / Giám sát / Xem không còn đổi người phụ trách hay chuyển công ty thẻ. Ai xem / sửa thẻ không đổi.
--   Không sửa 5 hàm chung. Hoàn tác: 549_doi_phu_trach_can_quan_ly_rollback.sql (thân 405, 282).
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
  -- 549 (soát 545, C1): giao lại người phụ trách = quyền quản lý thành viên thẻ — người chỉ Tham gia / Giám sát / Xem không tự nhận thẻ
  if r.phu_trach_id is distinct from b.phu_trach_id and not public.quan_ly_thanh_vien_the(p_id) then
    raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới đổi người phụ trách' using errcode = '42501';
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

CREATE OR REPLACE FUNCTION public.chuyen_cong_ty_the(p_the uuid, p_cong_ty uuid, p_khu_vuc uuid, p_phu_trach uuid, p_ly_do text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; m public.module; cu public.cong_ty; dich public.cong_ty; o public.module_buoc; d public.doi_tac;
  v_qt boolean; v_ly text := trim(coalesce(p_ly_do, '')); v_nv uuid; v_pb uuid; v_kv uuid; v_pl uuid; v_buoc uuid; v_dt uuid; v_khach text; v_so int;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- không có thẻ và không có quyền báo cùng một câu: người ngoài không dò được thẻ có tồn tại không
  if b.id is null then raise exception 'Không có quyền chuyển thẻ này' using errcode = '42501'; end if;
  v_qt := b.he_sinh_thai_id in (select public.hst_toi_quan_tri());
  -- 282: thành viên chéo (người ngoài công ty có quyền sửa nhờ vai trên thẻ) không được kéo thẻ sang công ty khác
  if not v_qt and (not public.co_quyen_ban_ghi(p_the, 'sua') or public.vai_thanh_vien_cheo(p_the, public.toi()) is not null) then
    raise exception 'Không có quyền chuyển thẻ này' using errcode = '42501';
  end if;
  -- 549 (soát 545, C1 / N3): chuyển công ty luôn đổi người phụ trách → cần quyền quản lý thành viên thẻ (quản trị HST như cũ)
  if not v_qt and not public.quan_ly_thanh_vien_the(p_the) then
    raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới chuyển thẻ sang công ty khác' using errcode = '42501';
  end if;
  if b.da_xoa_luc is not null then raise exception 'Thẻ đã xoá — khôi phục rồi mới chuyển'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do chuyển công ty'; end if;
  select * into m from public.module where id = b.module_id;
  select * into cu from public.cong_ty where id = b.cong_ty_id;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and dang_hoat_dong;
  if dich.id is null then raise exception 'Công ty nhận không hợp lệ'; end if;
  if dich.id = b.cong_ty_id then raise exception 'Thẻ đang ở công ty này'; end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = b.module_id) then
    raise exception 'Công ty "%" chưa dùng module %', dich.ten, m.ten;
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty "%"', dich.ten;
  end if;
  -- phụ trách phải đang làm ở công ty nhận; khu vực / phòng ban bỏ trống thì lấy theo người đó (như tạo thẻ)
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into v_nv, v_pb, v_kv
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, p_phu_trach, null, p_khu_vuc, true) p;
  -- cách ly công ty: ngoài quản trị HST, phải có quyền sửa thẻ TẠI vị trí mới của công ty nhận
  if not v_qt and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.sua', p_the, v_nv, v_pb, v_kv) then
    raise exception 'Bạn không có quyền sửa thẻ ở công ty "%"', dich.ten using errcode = '42501';
  end if;
  if exists (select 1 from public.chung_tu where ban_ghi_id = p_the) then
    raise exception 'Thẻ đã có báo giá / đơn hàng / hoá đơn của công ty "%" — không chuyển công ty được', cu.ten;
  end if;
  if exists (select 1 from public.luong_cho_duyet where ban_ghi_id = p_the and trang_thai = 'cho') then
    raise exception 'Thẻ đang chờ duyệt quy trình — duyệt hoặc từ chối xong rồi chuyển';
  end if;
  -- giai đoạn ở pipeline của chỗ mới, như dua_the_ve_pipeline (238)
  v_pl := public.pipeline_cua(b.module_id, p_cong_ty, v_kv);
  select * into o from public.module_buoc where id = b.buoc_id;
  v_buoc := case when o.pipeline_id = v_pl then o.id else coalesce(
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.ma_chuan = o.ma_chuan limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.nhom is not distinct from o.nhom and n.loai = o.loai order by n.thu_tu limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.nhom is not distinct from o.nhom and n.loai <> 'huy' order by n.thu_tu limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.loai = 'bat_dau' order by n.thu_tu limit 1)) end;
  if v_buoc is null then raise exception 'Pipeline của công ty "%" chưa có giai đoạn', dich.ten; end if;
  -- khách: gắn khách cùng SĐT (9 số cuối) ở công ty nhận, không có thì chép thông tin liên hệ; khách cũ ở lại công ty cũ
  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null then
      select x.id into v_dt from public.doi_tac x
      where x.cong_ty_id = p_cong_ty and x.loai = d.loai and x.sdt is not null and public.sdt9(x.sdt) = public.sdt9(d.sdt)
      order by x.tao_luc limit 1;
    end if;
    if v_dt is not null then v_khach := 'gan';
    else
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, nguon, ma_so_thue, ten_cong_ty, tao_boi)
      values (b.he_sinh_thai_id, p_cong_ty, d.loai, d.ten, d.sdt, d.email, d.dia_chi, d.nguon, d.ma_so_thue, d.ten_cong_ty, public.toi())
      returning id into v_dt;
      v_khach := 'chep';
    end if;
  end if;
  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || b.module_id::text));
  v_so := coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = b.module_id), 0) + 1;
  perform set_config('app.ly_do', left('Chuyển từ ' || cu.ten || ' sang ' || dich.ten || ': ' || v_ly, 500), true);
  update public.ban_ghi set cong_ty_id = p_cong_ty, so = v_so, khu_vuc_id = v_kv, phong_ban_id = v_pb, phu_trach_id = v_nv,
    buoc_id = v_buoc, doi_tac_id = v_dt, cap_nhat_luc = now()
  where id = p_the;
  -- dòng nhật ký cho công ty cũ (dòng UPDATE của trigger ghi theo công ty mới)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ban_ghi_chuyen_cong_ty', p_the::text, 'UPDATE',
    jsonb_build_object('cong_ty_id', b.cong_ty_id, 'so', b.so, 'doi_tac_id', b.doi_tac_id, 'phu_trach_id', b.phu_trach_id),
    jsonb_build_object('cong_ty_id', p_cong_ty, 'so', v_so, 'doi_tac_id', v_dt, 'phu_trach_id', v_nv, 'khach', v_khach),
    b.cong_ty_id, b.he_sinh_thai_id, left(v_ly, 500));
  -- chưa giao ai: báo quản lý công ty nhận (giao người thì trigger bao_doi_phu_trach đã báo người đó)
  if v_nv is null then
    perform public.gui_thong_bao(b.he_sinh_thai_id, y, 'Thẻ chuyển từ ' || cu.ten || ': ' || left(b.tieu_de, 200), p_the)
    from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y;
  end if;
  return jsonb_build_object('id', p_the, 'so', v_so, 'buoc_id', v_buoc, 'khach', v_khach);
end $function$;

commit;
