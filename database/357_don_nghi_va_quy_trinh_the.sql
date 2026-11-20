-- 357 (T-447): PHEP-1 + LUONG-5 trong báo cáo rà soát QLCV-2. Không sửa 001–353.
--   PHEP-1: gui_don_nghi khoá theo người (pg_advisory_xact_lock 'don_nghi:<nv>') nên hai lần gửi song song không còn cùng đọc quỹ phép;
--           duyet_don_nghi (bản 050 + phần mới) khi đồng ý lấy CÙNG khoá rồi kiểm lại: trùng ngày với đơn da_duyet khác của người đó,
--           và quỹ phép năm (chỉ tính đơn đã duyệt) đủ cho đơn phep_nam. Thiếu thì lỗi rõ, đơn vẫn 'cho_duyet'.
--   LUONG-5: duyet_luong khoá ban_ghi (trước yêu cầu — cùng thứ tự khoá với chuyen_buoc); yêu cầu SINH TRƯỚC khi thẻ kết thúc
--           (tao_luc < ket_thuc_luc) thì đặt 'tu_choi' "thẻ đã kết thúc", không gọi luong_di_tiep. Yêu cầu sinh CÙNG LÚC thẻ vào
--           giai đoạn thắng / huỷ (luồng "chốt → duyệt" của 023) vẫn duyệt bình thường.
--           chuyen_buoc (bản 048): thẻ đang mở vào giai đoạn thắng / huỷ → huỷ (tu_choi) các yêu cầu 'cho' cũ, TRƯỚC khi cập nhật
--           để yêu cầu do chính bước kết thúc sinh ra (trigger) không bị huỷ. ds_cho_duyet không liệt kê yêu cầu của thẻ đã kết thúc từ trước.
begin;

-- ═════════════ 1. gui_don_nghi: bản 011 + khoá theo người ═════════════
create or replace function public.gui_don_nghi(p_cong_ty uuid, p_loai text, p_tu date, p_den date, p_nua_ngay text default null, p_ly_do text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_nv uuid := public.toi(); v_so numeric; v_con numeric; v_id uuid;
begin
  if v_nv is null or not exists (select 1 from public.thanh_vien where nhan_vien_id = v_nv and cong_ty_id = p_cong_ty
                                  and tu_ngay <= p_den and (den_ngay is null or den_ngay >= p_tu)) then
    raise exception 'Bạn không thuộc công ty này trong thời gian xin nghỉ' using errcode = '42501';
  end if;
  -- 357: tuần tự hoá mọi lần gửi / duyệt đơn của cùng một người (quỹ phép, trùng ngày)
  perform pg_advisory_xact_lock(hashtext('don_nghi:' || v_nv::text));
  if p_den < p_tu then raise exception 'Ngày kết thúc trước ngày bắt đầu'; end if;
  if p_den - p_tu > 366 then raise exception 'Mỗi đơn tối đa một năm'; end if;
  if p_nua_ngay is not null and p_tu <> p_den then raise exception 'Nghỉ nửa ngày chỉ chọn một ngày'; end if;
  if public.thang_da_chot(p_cong_ty, p_tu, p_den) then raise exception 'Tháng này đã chốt lương — liên hệ nhân sự'; end if;

  v_so := public.cong_trong_khoang(p_cong_ty, p_tu, p_den, true);
  if p_nua_ngay is not null then v_so := least(v_so, 0.5); end if;
  if v_so <= 0 then raise exception 'Khoảng ngày này không có ngày làm việc (cuối tuần hoặc ngày lễ)'; end if;
  if exists (select 1 from public.don_nghi where nhan_vien_id = v_nv and trang_thai in ('cho_duyet', 'da_duyet')
             and tu_ngay <= p_den and den_ngay >= p_tu) then
    raise exception 'Trùng với một đơn nghỉ khác đang chờ hoặc đã duyệt';
  end if;
  if p_loai = 'viec_rieng' and v_so > 3 then
    raise exception 'Nghỉ việc riêng có lương tối đa 3 ngày mỗi lần (Điều 115) — phần còn lại chọn phép năm hoặc không lương';
  end if;
  if p_loai = 'phep_nam' then
    if extract(year from p_tu) <> extract(year from p_den) then raise exception 'Đơn phép năm qua hai năm: tách thành hai đơn'; end if;
    v_con := (public.so_du_phep(v_nv, extract(year from p_tu)::int) ->> 'con')::numeric;
    if v_so > v_con then raise exception 'Không đủ ngày phép năm (còn % ngày, xin % ngày)', v_con, v_so; end if;
  end if;

  insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, nua_ngay, so_ngay, ly_do)
  values (v_nv, p_cong_ty, p_loai, p_tu, p_den, p_nua_ngay, v_so, nullif(trim(p_ly_do), ''))
  returning id into v_id;
  return v_id;
end $$;
revoke execute on function public.gui_don_nghi(uuid, text, date, date, text, text) from public, anon;
grant execute on function public.gui_don_nghi(uuid, text, date, date, text, text) to authenticated;

-- ═════════════ 2. duyet_don_nghi: bản 050 + khoá theo người + kiểm lại khi đồng ý ═════════════
create or replace function public.duyet_don_nghi(p_id uuid, p_dong_y boolean, p_ghi_chu text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_nghi; v_quy numeric; v_da numeric;
begin
  select * into d from public.don_nghi where id = p_id for update;
  if not found or not public.co_quyen_tren_nv_tai(d.nhan_vien_id, d.cong_ty_id, 'nghi_phep.duyet') then
    raise exception 'Không có quyền duyệt đơn này' using errcode = '42501';
  end if;
  if d.nhan_vien_id = public.toi() and not exists (
       select 1 from public.cong_ty c where c.id = d.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    raise exception 'Không tự duyệt đơn nghỉ của mình' using errcode = '42501';
  end if;
  if d.trang_thai <> 'cho_duyet' then raise exception 'Đơn đã được xử lý'; end if;
  -- 357: cùng khoá với gui_don_nghi (khoá đơn trước, khoá người sau; gui_don_nghi chỉ giữ khoá người nên không vòng chờ)
  perform pg_advisory_xact_lock(hashtext('don_nghi:' || d.nhan_vien_id::text));
  -- 050: chờ chốt kỳ đang chạy xong (chốt giữ FOR UPDATE), và chốt chờ ta xong (FOR SHARE)
  perform 1 from public.ky_luong where cong_ty_id = d.cong_ty_id
    and thang between date_trunc('month', d.tu_ngay)::date and date_trunc('month', d.den_ngay)::date order by thang for share;
  if p_dong_y and public.thang_da_chot(d.cong_ty_id, d.tu_ngay, d.den_ngay) then raise exception 'Tháng này đã chốt lương'; end if;
  if p_dong_y then
    if exists (select 1 from public.don_nghi o where o.nhan_vien_id = d.nhan_vien_id and o.id <> d.id and o.trang_thai = 'da_duyet'
               and o.tu_ngay <= d.den_ngay and o.den_ngay >= d.tu_ngay) then
      raise exception 'Trùng ngày với đơn nghỉ đã duyệt của người này';
    end if;
    if d.loai = 'phep_nam' then
      v_quy := coalesce(public.phep_nam_quy(d.nhan_vien_id, extract(year from d.tu_ngay)::int), 0);
      select coalesce(sum(o.so_ngay), 0) into v_da from public.don_nghi o
        where o.nhan_vien_id = d.nhan_vien_id and o.loai = 'phep_nam' and o.trang_thai = 'da_duyet'
          and o.id <> d.id and extract(year from o.tu_ngay) = extract(year from d.tu_ngay);
      if d.so_ngay > v_quy - v_da then
        raise exception 'Không đủ phép năm: quỹ % ngày, đã duyệt % ngày, đơn này xin % ngày', v_quy, v_da, d.so_ngay;
      end if;
    end if;
  end if;
  update public.don_nghi set trang_thai = case when p_dong_y then 'da_duyet' else 'tu_choi' end,
    nguoi_duyet = public.toi(), duyet_luc = now(), ghi_chu_duyet = nullif(trim(p_ghi_chu), '')
  where id = p_id;
end $$;
revoke execute on function public.duyet_don_nghi(uuid, boolean, text) from public, anon;
grant execute on function public.duyet_don_nghi(uuid, boolean, text) to authenticated;

-- ═════════════ 3. duyet_luong: không chạy tiếp trên thẻ đã kết thúc ═════════════
create or replace function public.duyet_luong(p_id uuid, p_dong_y boolean, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.luong_cho_duyet; b public.ban_ghi;
begin
  -- 357: khoá ban_ghi TRƯỚC yêu cầu (chuyen_buoc cũng khoá ban_ghi rồi mới sửa yêu cầu)
  select * into r from public.luong_cho_duyet where id = p_id;
  if not found or not public.co_the_duyet(r.cong_ty_id, r.vai_tro) then
    raise exception 'Không có quyền duyệt yêu cầu này' using errcode = '42501';
  end if;
  select * into b from public.ban_ghi where id = r.ban_ghi_id for update;
  select * into r from public.luong_cho_duyet where id = p_id for update;
  if r.trang_thai <> 'cho' then raise exception 'Yêu cầu này đã được xử lý'; end if;
  if b.ket_thuc_luc is not null and r.tao_luc < b.ket_thuc_luc then
    -- yêu cầu sinh ra trước khi thẻ thắng / huỷ: đóng lại, không chạy tiếp luồng
    update public.luong_cho_duyet set trang_thai = 'tu_choi', ly_do = 'thẻ đã kết thúc', duyet_luc = now() where id = p_id;
    return;
  end if;
  if not p_dong_y and length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do từ chối'; end if;
  update public.luong_cho_duyet set trang_thai = case when p_dong_y then 'dong_y' else 'tu_choi' end,
    nguoi_duyet = public.toi(), ly_do = nullif(trim(coalesce(p_ly_do, '')), ''), duyet_luc = now()
  where id = p_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id,
    case when p_dong_y then 'Đã duyệt: ' else 'Bị từ chối (' || trim(p_ly_do) || '): ' end || public.nhan_ban_ghi(b), b.id);
  perform public.luong_di_tiep(r.ban_ghi_id, r.luong_phien_ban_id, r.nut_id, case when p_dong_y then 'dong_y' else 'tu_choi' end);
end $$;
revoke execute on function public.duyet_luong(uuid, boolean, text) from public, anon;
grant execute on function public.duyet_luong(uuid, boolean, text) to authenticated;

create or replace function public.ds_cho_duyet() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'tao_luc', r.tao_luc, 'ban_ghi_id', b.id, 'so', b.so, 'tieu_de', b.tieu_de,
           'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten, 'cong_ty_id', c.id, 'buoc', mb.ten,
           'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
           'vai_tro', (select ten from public.vai_tro v where v.he_sinh_thai_id = r.he_sinh_thai_id and v.ma = r.vai_tro))
         order by r.tao_luc), '[]')
  from public.luong_cho_duyet r
  join public.ban_ghi b on b.id = r.ban_ghi_id join public.module m on m.id = b.module_id
  join public.cong_ty c on c.id = r.cong_ty_id join public.module_buoc mb on mb.id = b.buoc_id
  where r.trang_thai = 'cho' and (b.ket_thuc_luc is null or r.tao_luc >= b.ket_thuc_luc)
    and public.co_the_duyet(r.cong_ty_id, r.vai_tro)
$$;
revoke execute on function public.ds_cho_duyet() from public, anon;
grant execute on function public.ds_cho_duyet() to authenticated;

-- ═════════════ 4. chuyen_buoc: bản 048 + huỷ yêu cầu duyệt cũ khi thẻ vào thắng / huỷ ═════════════
create or replace function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; d public.module_buoc;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong;
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  -- đưa thẻ ra khỏi giai đoạn kết thúc (thắng / huỷ) = mở lại: cần quyền chốt như khi chốt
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
  -- 357: thẻ đang mở sắp kết thúc → các yêu cầu duyệt đang chờ của nó không còn nghĩa (làm TRƯỚC khi cập nhật:
  -- yêu cầu do chính bước kết thúc sinh ra nhờ trigger được tạo sau, không bị huỷ)
  if d.loai in ('thang', 'huy') and b.ket_thuc_luc is null then
    update public.luong_cho_duyet set trang_thai = 'tu_choi', ly_do = 'thẻ đã kết thúc', duyet_luc = now()
    where ban_ghi_id = p_id and trang_thai = 'cho';
  end if;
  -- 357 sau soát vòng 1 (357-1, 357-2): MỞ LẠI thẻ (từ đã kết thúc về giai đoạn đang mở).
  --  • Thẻ có thể đã đóng bằng đường đặt ket_thuc_luc thẳng (037 / 352), không qua đây nên yêu cầu cũ chưa bị huỷ; ket_thuc_luc sắp về null
  --    thì duyet_luong không còn thấy dấu kết thúc → huỷ MỌI yêu cầu 'cho' chưa ai duyệt, kể cả cái sinh CÙNG lúc chốt
  --    (tao_luc = ket_thuc_luc; vòng 2 357-A: bỏ sót nó thì sống lại sau khi mở lại, và chốt lại lần hai bị unique của 023 chặn).
  --  • Yêu cầu do hệ thống huỷ vì thẻ kết thúc (chưa ai duyệt: nguoi_duyet null, lý do của 357) bị xoá để unique (ban_ghi, phiên bản, nút)
  --    của 023 không chặn thẻ sinh yêu cầu mới khi đi lại đúng bước (on conflict do nothing của luong_di_tiep). Lịch sử huỷ vẫn nằm trong
  --    nhat_ky (trigger update của luong_cho_duyet). Không đổi index / ràng buộc / luong_di_tiep.
  if b.ket_thuc_luc is not null and d.loai not in ('thang', 'huy') then
    update public.luong_cho_duyet set trang_thai = 'tu_choi', ly_do = 'thẻ đã kết thúc trước đó', duyet_luc = now()
    where ban_ghi_id = p_id and trang_thai = 'cho' and nguoi_duyet is null;
    delete from public.luong_cho_duyet
    where ban_ghi_id = p_id and trang_thai = 'tu_choi' and nguoi_duyet is null and ly_do in ('thẻ đã kết thúc', 'thẻ đã kết thúc trước đó');
  end if;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then now() end
  where id = p_id;
end $$;
revoke execute on function public.chuyen_buoc(uuid, uuid, text) from public, anon;
grant execute on function public.chuyen_buoc(uuid, uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('357_don_nghi_va_quy_trinh_the');
commit;
