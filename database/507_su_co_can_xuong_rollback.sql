-- Hoàn tác 507: bỏ ô "cần xưởng xử lý"; trả thân bao_su_co / dong_su_co / trang_thai_su_co (471), su_co_cho_xuong (495). Chạy trước 506, 505 rollback.
begin;

create or replace function public.bao_su_co(p_ban_ghi uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_muc text := p_du_lieu ->> 'muc'; v_id uuid;
begin
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then
    raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501';
  end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_ban_ghi) <> 'ldvc' then
    raise exception 'Sự cố công trình ghi ở thẻ Lắp đặt';
  end if;
  if v_muc is null or v_muc not in ('tai_cho', 'anh_huong', 'thieu_hang') then raise exception 'Chọn mức sự cố'; end if;
  if length(trim(coalesce(p_du_lieu ->> 'ghi_chu', ''))) < 3 then raise exception 'Ghi rõ sự cố (ít nhất 3 ký tự)'; end if;
  perform set_config('app.su_co', v_muc, true);
  v_id := public.ghi_phat_sinh(p_ban_ghi, p_du_lieu - 'muc');
  perform set_config('app.su_co', '', true);
  return v_id;
end $$;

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
end $$;

create or replace function public.trang_thai_su_co(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then
    raise exception 'Không có quyền xem bản ghi này' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'muc', p.su_co, 'dong_luc', p.dong_luc, 'dong_boi', nv.ho_ten, 'cach_xu_ly', p.cach_xu_ly)
                                    order by p.tao_luc)
                   from public.ban_ghi_phat_sinh p left join public.nhan_vien nv on nv.id = p.dong_boi
                   where p.ban_ghi_id = p_ban_ghi and p.su_co is not null), '[]');
end $$;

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
    where lk.nguon_id = p_sx and p.su_co = 'thieu_hang' and p.dong_luc is null and p.don_lam_lai_id is null), '[]');
end $$;

drop function public.bao_xuong_su_co(public.ban_ghi, text);
alter table public.ban_ghi_phat_sinh drop column can_xuong;

commit;
