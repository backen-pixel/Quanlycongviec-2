-- 507: SỰ CỐ CÔNG TRÌNH — Ô "CẦN XƯỞNG XỬ LÝ" (danh-muc.md C-23 phần ô; Đợt 1 "làm được ngay"; ca 6, 7, 21, 24, 26, 28).
--   Trước (471/495): xưởng chỉ biết sự cố mức "thiếu / sai hàng"; trầy, lắp sai do xưởng làm, cần làm lại… ở mức khác thì xưởng không được báo,
--   không thấy trong danh sách "sự cố chờ xưởng" để tạo đơn làm lại.
--   Nay: cột ban_ghi_phat_sinh.can_xuong (tách khỏi mức). bao_su_co nhận thêm can_xuong (true/false):
--     · can_xuong = true mà thẻ Lắp đặt không nối thẻ Sản xuất nào → lỗi (không ghi), để người báo bỏ chọn.
--     · can_xuong = true → báo phụ trách thẻ Sản xuất nguồn + vai quan_doc_xuong của công ty xưởng (như 471 đã báo khi thiếu hàng;
--       mức "thiếu / sai hàng" đã báo xưởng thì không báo lần hai). Tin gắn thẻ Sản xuất, không số tiền, không báo chính mình.
--     · dong_su_co báo lại cả xưởng khi sự cố có can_xuong (giữ "báo lại đúng những người đã được báo" của 471).
--     · su_co_cho_xuong (thân 495): thêm sự cố can_xuong chưa đóng, chưa có đơn → xưởng bấm "Tạo đơn làm lại" như sự cố thiếu hàng.
--     · trang_thai_su_co (thân 471): trả thêm can_xuong.
--   Ảnh: đính vào Tệp của thẻ Lắp đặt (nhóm Hình ảnh, ghi chú "Ảnh sự cố: …") qua đường tải tệp có sẵn — không cột mới, không bắt buộc ảnh.
--   KHÔNG làm: ô "bên gây ra / bên chịu" (C-17, TRÌNH anh Hùng); bắt ≥ 1 ảnh khi hư hại tài sản; hạn xưởng xác nhận / phản bác 4 giờ.
--   SIẾT (thêm tin cho người đã thấy thẻ Sản xuất tương ứng — như 471). Không sửa ghi_phat_sinh, su_co_truoc_them, 5 hàm chung, gui_thong_bao.
--   Hoàn tác: 507_su_co_can_xuong_rollback.sql.
begin;

alter table public.ban_ghi_phat_sinh add column can_xuong boolean not null default false;

-- Báo xưởng của thẻ Lắp đặt b: phụ trách thẻ SX nguồn + quản đốc công ty xưởng. Nội bộ.
create function public.bao_xuong_su_co(b public.ban_ghi, p_tin text) returns void
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  for r in
    select distinct on (y.nv) y.nv, s.id the, s.he_sinh_thai_id hst from public.ban_ghi s join public.module m on m.id = s.module_id and m.ma = 'san_xuat'
      cross join lateral (select s.phu_trach_id nv union select v from public.nguoi_theo_vai(s.cong_ty_id, 'quan_doc_xuong') v) y
    where s.id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = b.id) and s.da_xoa_luc is null
      and y.nv is not null and y.nv is distinct from public.toi()
    order by y.nv
  loop
    perform public.gui_thong_bao(r.hst, r.nv, left(p_tin, 500), r.the);
  end loop;
end $$;

-- Báo sự cố công trình (thân 471): + can_xuong
create or replace function public.bao_su_co(p_ban_ghi uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_muc text := p_du_lieu ->> 'muc'; v_id uuid; l public.ban_ghi;
        v_xuong boolean := coalesce((p_du_lieu ->> 'can_xuong')::boolean, false);
begin
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then
    raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501';
  end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_ban_ghi) <> 'ldvc' then
    raise exception 'Sự cố công trình ghi ở thẻ Lắp đặt';
  end if;
  if v_muc is null or v_muc not in ('tai_cho', 'anh_huong', 'thieu_hang') then raise exception 'Chọn mức sự cố'; end if;
  if length(trim(coalesce(p_du_lieu ->> 'ghi_chu', ''))) < 3 then raise exception 'Ghi rõ sự cố (ít nhất 3 ký tự)'; end if;
  if v_xuong and public.the_sx_cua_ld(p_ban_ghi) is null then
    raise exception 'Thẻ Lắp đặt này không nối thẻ Sản xuất nào — bỏ chọn "Cần xưởng xử lý"';
  end if;
  perform set_config('app.su_co', v_muc, true);
  v_id := public.ghi_phat_sinh(p_ban_ghi, p_du_lieu - 'muc' - 'can_xuong');
  perform set_config('app.su_co', '', true);
  if v_xuong then
    update public.ban_ghi_phat_sinh set can_xuong = true where id = v_id;
    if v_muc <> 'thieu_hang' then   -- thiếu / sai hàng: 471 đã báo xưởng
      select * into l from public.ban_ghi where id = p_ban_ghi;
      perform public.bao_xuong_su_co(l, 'Sự cố cần xưởng xử lý ở ' || public.nhan_ban_ghi(l) || ': ' || trim(p_du_lieu ->> 'ghi_chu'));
    end if;
  end if;
  return v_id;
end $$;

-- Đóng sự cố (thân 471): + báo lại xưởng khi sự cố cần xưởng
create or replace function public.dong_su_co(p_id uuid, p_cach text) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi; v text := trim(coalesce(p_cach, ''));
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có sự cố này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để đóng sự cố' using errcode = '42501'; end if;
  if p.su_co is null then raise exception 'Chỉ đóng được sự cố'; end if;
  if p.dong_luc is not null then raise exception 'Sự cố đã đóng'; end if;
  if length(v) < 3 then raise exception 'Ghi cách xử lý (ít nhất 3 ký tự)'; end if;
  if length(v) > 1000 then raise exception 'Cách xử lý tối đa 1000 ký tự'; end if;
  update public.ban_ghi_phat_sinh set dong_luc = now(), dong_boi = public.toi(), cach_xu_ly = v where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'UPDATE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'su_co', p.su_co),
          jsonb_build_object('id', p_id, 'dong', true, 'cach_xu_ly', v), b.cong_ty_id, b.he_sinh_thai_id);
  perform public.bao_tin_su_co(b, p.su_co, 'Đã đóng sự cố ở ' || public.nhan_ban_ghi(b) || ': ' || coalesce(p.ghi_chu, p.loai_ten) || ' — cách xử lý: ' || v);
  if p.can_xuong and p.su_co <> 'thieu_hang' then   -- 507
    perform public.bao_xuong_su_co(b, 'Đã đóng sự cố ở ' || public.nhan_ban_ghi(b) || ': ' || coalesce(p.ghi_chu, p.loai_ten) || ' — cách xử lý: ' || v);
  end if;
end $$;

-- Trạng thái sự cố của thẻ (thân 471): + can_xuong
create or replace function public.trang_thai_su_co(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then
    raise exception 'Không có quyền xem bản ghi này' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'muc', p.su_co, 'dong_luc', p.dong_luc, 'dong_boi', nv.ho_ten, 'cach_xu_ly', p.cach_xu_ly,
                                                       'can_xuong', p.can_xuong) order by p.tao_luc)
                   from public.ban_ghi_phat_sinh p left join public.nhan_vien nv on nv.id = p.dong_boi
                   where p.ban_ghi_id = p_ban_ghi and p.su_co is not null), '[]');
end $$;

-- Sự cố chờ xưởng (thân 495): + sự cố "cần xưởng xử lý"
create or replace function public.su_co_cho_xuong(p_sx uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ban_ghi where id = p_sx) or not public.co_quyen_ban_ghi(p_sx, 'xem') then
    raise exception 'Không có quyền xem thẻ này' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'ghi_chu', coalesce(p.ghi_chu, p.loai_ten), 'tao_luc', p.tao_luc,
                                                       'the', public.nhan_ban_ghi(l), 'sau_han_nhan', p.sau_han_nhan,
                                                       'tao_duoc', public.co_quyen_ban_ghi(p_sx, 'dat_xuong')) order by p.tao_luc)
    from public.ban_ghi_lien_ket lk join public.ban_ghi l on l.id = lk.dich_id and l.da_xoa_luc is null
    join public.module m on m.id = l.module_id and m.ma = 'ldvc'
    join public.ban_ghi_phat_sinh p on p.ban_ghi_id = l.id
    where lk.nguon_id = p_sx and (p.su_co = 'thieu_hang' or (p.su_co is not null and p.can_xuong))
      and p.dong_luc is null and p.don_lam_lai_id is null), '[]');
end $$;

revoke execute on function public.bao_xuong_su_co(public.ban_ghi, text) from public, anon, authenticated;

commit;
