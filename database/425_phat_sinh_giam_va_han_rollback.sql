-- Hoàn tác 425: trả thân 130 của ghi_phat_sinh, ds_phat_sinh_ban_ghi; bỏ cột so_ngay_han; ràng buộc so_tien > 0.
--   Còn phát sinh giảm (so_tien âm) thì dừng: xoá các phát sinh giảm đó trước (xoa_phat_sinh huỷ hoá đơn giảm), không tự xoá dữ liệu tiền.
begin;

do $$ begin
  if exists (select 1 from public.ban_ghi_phat_sinh where so_tien < 0) then
    raise exception 'Còn phát sinh giảm — xoá các phát sinh giảm trước khi hoàn tác 425';
  end if;
end $$;

alter table public.ban_ghi_phat_sinh drop constraint ban_ghi_phat_sinh_so_tien;
alter table public.ban_ghi_phat_sinh add constraint ban_ghi_phat_sinh_check check (case when co_phi then so_tien > 0 else so_tien is null end);
alter table public.ban_ghi_phat_sinh drop column so_ngay_han;

create or replace function public.ghi_phat_sinh(p_ban_ghi uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; l public.module_phat_sinh_loai; v_phi boolean := coalesce((p_du_lieu ->> 'co_phi')::boolean, false);
        v_tien numeric; v_ngay date; v_gc text := nullif(trim(p_du_lieu ->> 'ghi_chu'), ''); v_so int; v_hd uuid; v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501'; end if;
  if v_phi then perform public.kiem_quyen_tien(p_ban_ghi, 'chot'); end if;   -- có phí = lập hoá đơn
  select * into l from public.module_phat_sinh_loai where id = nullif(p_du_lieu ->> 'loai_id', '')::uuid and module_id = b.module_id and dang_dung;
  if not found then raise exception 'Chọn loại phát sinh (Cài đặt → Phát sinh)'; end if;
  begin
    v_tien := case when v_phi then (p_du_lieu ->> 'so_tien')::numeric end;
    v_ngay := coalesce((p_du_lieu ->> 'ngay')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date);
  exception when invalid_text_representation or invalid_datetime_format or datetime_field_overflow then
    raise exception 'Số tiền hoặc ngày không hợp lệ';
  end;
  if v_phi and (v_tien is null or v_tien <= 0 or v_tien >= 1e16) then raise exception 'Phát sinh có phí cần số tiền lớn hơn 0'; end if;
  if length(v_gc) > 1000 then raise exception 'Ghi chú tối đa 1000 ký tự'; end if;

  if v_phi then
    perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || 'hoa_don'));   -- cùng khoá đánh số với tao_chung_tu (086)
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = 'hoa_don'), 0) + 1;
    insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, ngay, ghi_chu,
                                 tong_truoc_thue, tien_thue, tong_tien, nguoi_tao)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, 'hoa_don', v_so, 'chua_thu', v_ngay, left('Phát sinh: ' || l.ten || coalesce(' — ' || v_gc, ''), 2000),
            v_tien, 0, v_tien, public.toi())
    returning id into v_hd;
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
    values (v_hd, 1, 'Phát sinh: ' || l.ten, 'lần', 1, v_tien, 0, 0);
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'chung_tu', v_hd::text, 'INSERT', jsonb_build_object('loai', 'hoa_don', 'ma', public.ma_chung_tu('hoa_don', v_so, 1), 'the', b.id, 'tu', 'phat_sinh'),
            b.cong_ty_id, b.he_sinh_thai_id);
  end if;

  insert into public.ban_ghi_phat_sinh (ban_ghi_id, loai_id, loai_ten, co_phi, so_tien, ngay, ghi_chu, hoa_don_id, nguoi_tao)
  values (p_ban_ghi, l.id, l.ten, v_phi, v_tien, v_ngay, v_gc, v_hd, public.toi())
  returning id into v_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', p_ban_ghi::text, 'INSERT', jsonb_build_object('id', v_id, 'loai', l.ten, 'co_phi', v_phi),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $$;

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
              'nguoi', nv.ho_ten, 'tao_luc', p.tao_luc)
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

delete from public.schema_migrations where ten = '425_phat_sinh_giam_va_han';

commit;
