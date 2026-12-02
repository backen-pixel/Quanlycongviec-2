-- 425: PHÁT SINH GIẢM TIỀN (2.5) + PHÁT SINH ẢNH HƯỞNG HẠN (2.7) — docs/nghien-cuu/reports/Chức năng quản lý dự án ERP.md nhóm 2.
--   2.5 [đề xuất — cách ghi sổ chờ anh Hùng chốt]: khách bớt hạng mục → ghi phát sinh GIẢM, bắt lý do.
--     · Ghi thành MỘT hoá đơn điều chỉnh giảm (chung_tu loại hoa_don, tổng ÂM, một dòng "Giảm trừ: …"). Hoá đơn cũ giữ nguyên, không xoá,
--       không sửa. Mọi chỗ đang cộng hoá đơn chưa huỷ của thẻ (tien_du_an, tien_cac_du_an, công nợ 086 / 192, cổng 287) tự trừ phần giảm:
--       doanh thu giảm, còn phải thu giảm — không sửa hàm nào trong số đó.
--     · Hoá đơn giảm không nhận khoản thu (ghi_khoan_thu chặn vì "còn nợ" âm); trạng thái "da_thu" đúng công thức cap_nhat_tt_hoa_don
--       (đã thu 0 ≥ tổng âm). Huỷ: xoá phát sinh giảm (xoa_phat_sinh 130 huỷ hoá đơn) như phát sinh có phí.
--     · Chặn giảm vượt số còn phải thu của thẻ (hoá đơn chưa huỷ − đã thu): khách đã trả đủ thì giảm = hoàn tiền, chưa có luồng, trình anh.
--     · ban_ghi_phat_sinh.so_tien lưu ÂM cho phát sinh giảm → tổng phát sinh có phí của thẻ và nguồn "phát sinh" của tien_du_an
--       (phát sinh trên thẻ Sản xuất / Lắp đặt là chi phí) tự trừ.
--     · Quyền: y như phát sinh có phí — "sua" + kiem_quyen_tien(…, 'chot') ("xem_nhay_cam" + "chot"). Số tiền chỉ đọc qua ds_phat_sinh_ban_ghi
--       khi có "xem_nhay_cam" (như 130). KHÔNG NỚI: không ai thấy hay làm thêm gì.
--   2.7: phát sinh ghi được "ảnh hưởng hạn N ngày" (so_ngay_han 1–365, ai xem được thẻ thì thấy — không phải tiền). Hàm KHÔNG dời hạn nào:
--     giao diện gợi ý gia hạn các thẻ trong chuỗi, người dùng bấm đồng ý thì gia hạn qua sua_ban_ghi (405: lý do "Phát sinh: …", bên trễ "khach").
--   Thay thân: ghi_phat_sinh, ds_phat_sinh_ban_ghi (thân 130 — chỉ 130 định nghĩa). Không đụng 5 hàm chung, gop_doi_tac, sua_ban_ghi.
--   Hoàn tác: 425_phat_sinh_giam_va_han_rollback.sql.
begin;

alter table public.ban_ghi_phat_sinh add column so_ngay_han smallint check (so_ngay_han between 1 and 365);

-- ràng buộc 130 "có phí thì so_tien > 0" → "có phí thì so_tien khác 0" (âm = giảm). Tên tự sinh nên dò theo thân.
do $$ declare v text; begin
  select conname into v from pg_constraint
  where conrelid = 'public.ban_ghi_phat_sinh'::regclass and contype = 'c' and pg_get_constraintdef(oid) like '%so_tien > %';
  if v is null then raise exception '425: không thấy ràng buộc so_tien của ban_ghi_phat_sinh'; end if;
  execute format('alter table public.ban_ghi_phat_sinh drop constraint %I', v);
end $$;
alter table public.ban_ghi_phat_sinh add constraint ban_ghi_phat_sinh_so_tien
  check (case when co_phi then so_tien <> 0 else so_tien is null end);


-- Ghi phát sinh. p_du_lieu: {loai_id, co_phi, so_tien?, ngay?, ghi_chu?, giam?, so_ngay_han?}.
--   Có phí → hoá đơn một dòng (vào công nợ 086). giam = true → luôn có phí, so_tien > 0 là số GIẢM, ghi_chu là lý do (bắt buộc),
--   hoá đơn điều chỉnh tổng âm. Trả id phát sinh.
create or replace function public.ghi_phat_sinh(p_ban_ghi uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; l public.module_phat_sinh_loai; v_giam boolean := coalesce((p_du_lieu ->> 'giam')::boolean, false);
        v_phi boolean := v_giam or coalesce((p_du_lieu ->> 'co_phi')::boolean, false);
        v_tien numeric; v_ngay date; v_gc text := nullif(trim(p_du_lieu ->> 'ghi_chu'), ''); v_so int; v_hd uuid; v_id uuid;
        v_han int; v_con numeric; v_dau text;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501'; end if;
  if v_phi then perform public.kiem_quyen_tien(p_ban_ghi, 'chot'); end if;   -- có phí / giảm = lập hoá đơn
  select * into l from public.module_phat_sinh_loai where id = nullif(p_du_lieu ->> 'loai_id', '')::uuid and module_id = b.module_id and dang_dung;
  if not found then raise exception 'Chọn loại phát sinh (Cài đặt → Phát sinh)'; end if;
  begin
    v_tien := case when v_phi then (p_du_lieu ->> 'so_tien')::numeric end;
    v_ngay := coalesce((p_du_lieu ->> 'ngay')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date);
    v_han := nullif(p_du_lieu ->> 'so_ngay_han', '')::int;
  exception when invalid_text_representation or invalid_datetime_format or datetime_field_overflow or numeric_value_out_of_range then
    raise exception 'Số tiền hoặc ngày (kể cả số ngày ảnh hưởng hạn) không hợp lệ';
  end;
  if v_phi and (v_tien is null or v_tien <= 0 or v_tien >= 1e16) then
    raise exception '%', case when v_giam then 'Phát sinh giảm cần số tiền giảm lớn hơn 0' else 'Phát sinh có phí cần số tiền lớn hơn 0' end;
  end if;
  if v_han is not null and v_han not between 1 and 365 then raise exception 'Số ngày ảnh hưởng hạn từ 1 đến 365'; end if;
  if length(v_gc) > 1000 then raise exception 'Ghi chú tối đa 1000 ký tự'; end if;

  if v_giam then
    if coalesce(length(v_gc), 0) < 3 then raise exception 'Phát sinh giảm cần lý do (ít nhất 3 ký tự)'; end if;
    -- còn phải thu của thẻ = hoá đơn chưa huỷ − đã thu (cùng cách tính tien_du_an / công nợ 086)
    select coalesce(sum(c.tong_tien), 0) - coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0) into v_con
    from public.chung_tu c where c.ban_ghi_id = b.id and c.loai = 'hoa_don' and c.trang_thai <> 'huy';
    if v_tien > v_con then
      raise exception 'Giảm vượt số còn phải thu của thẻ (còn % đ). Khách đã trả thì phần giảm là hoàn tiền — trình duyệt, chưa ghi ở đây',
        to_char(greatest(v_con, 0), 'FM999G999G999G999');
    end if;
    v_tien := -v_tien;
  end if;

  if v_phi then
    v_dau := case when v_giam then 'Giảm trừ: ' else 'Phát sinh: ' end;
    perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || 'hoa_don'));   -- cùng khoá đánh số với tao_chung_tu (086)
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = 'hoa_don'), 0) + 1;
    insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, ngay, ghi_chu,
                                 tong_truoc_thue, tien_thue, tong_tien, nguoi_tao)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, 'hoa_don', v_so, case when v_giam then 'da_thu' else 'chua_thu' end, v_ngay,
            left(v_dau || l.ten || coalesce(' — ' || v_gc, ''), 2000), v_tien, 0, v_tien, public.toi())
    returning id into v_hd;
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
    values (v_hd, 1, v_dau || l.ten, 'lần', 1, v_tien, 0, 0);
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', v_hd::text, 'INSERT', jsonb_build_object('loai', 'hoa_don', 'ma', public.ma_chung_tu('hoa_don', v_so, 1), 'the', b.id,
              'tu', case when v_giam then 'phat_sinh_giam' else 'phat_sinh' end), b.cong_ty_id, b.he_sinh_thai_id);
  end if;

  insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_id, loai_ten, co_phi, so_tien, ngay, ghi_chu, hoa_don_id, nguoi_tao, so_ngay_han)
  values (p_ban_ghi, l.id, l.ten, v_phi, v_tien, v_ngay, v_gc, v_hd, public.toi(), v_han)
  returning id into v_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', p_ban_ghi::text, 'INSERT',
          jsonb_build_object('id', v_id, 'loai', l.ten, 'co_phi', v_phi) || case when v_giam then '{"giam": true}'::jsonb else '{}'::jsonb end
            || case when v_han is not null then jsonb_build_object('so_ngay_han', v_han) else '{}'::jsonb end,
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $$;

-- Phát sinh của thẻ (thân 130 + so_ngay_han). Người không xem được tiền thấy loại / có phí / ghi chú / số ngày ảnh hưởng hạn,
-- không thấy số tiền (giảm hay tăng) và hoá đơn.
create or replace function public.ds_phat_sinh_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_tien boolean;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  v_tien := public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam');
  if v_tien and exists (select 1 from public.ban_ghi_phat_sinh where ban_ghi_id = p_ban_ghi and co_phi) then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_phat_sinh', p_ban_ghi::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return jsonb_build_object(
    'ds', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'loai', p.loai_ten, 'co_phi', p.co_phi, 'ngay', p.ngay, 'ghi_chu', p.ghi_chu,
              'nguoi', nv.ho_ten, 'tao_luc', p.tao_luc, 'so_ngay_han', p.so_ngay_han)
            || case when v_tien then jsonb_build_object('so_tien', p.so_tien, 'hoa_don', case when c.id is not null then jsonb_build_object(
                 'id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai,
                 'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0)) end) else '{}' end
            order by p.ngay desc, p.tao_luc desc)
          from public.ban_ghi_phat_sinh p left join public.chung_tu c on c.id = p.hoa_don_id left join public.nhan_vien nv on nv.id = p.nguoi_tao
          where p.ban_ghi_id = p_ban_ghi), '[]'),
    'tong_co_phi', case when v_tien then coalesce((select sum(p.so_tien) from public.ban_ghi_phat_sinh p
                     left join public.chung_tu c on c.id = p.hoa_don_id where p.ban_ghi_id = p_ban_ghi and p.co_phi and c.trang_thai is distinct from 'huy'), 0) end,
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'), 'xem_tien', v_tien));
end $$;

revoke execute on function public.ghi_phat_sinh(uuid, jsonb), public.ds_phat_sinh_ban_ghi(uuid) from public, anon;
grant execute on function public.ghi_phat_sinh(uuid, jsonb), public.ds_phat_sinh_ban_ghi(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('425_phat_sinh_giam_va_han');

commit;
