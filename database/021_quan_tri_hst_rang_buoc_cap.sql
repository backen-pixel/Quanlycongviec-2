-- 021: hoàn thiện cấu trúc quản lý 6 cấp (020).
--   • Quản lý HST thêm / bỏ được trên giao diện: chỉ quản trị HST làm; không bỏ được người cuối cùng (HST không mất chủ).
--   • Vai trò cấp quản lý phải khớp vị trí: Quản lý phòng ban cần phòng ban, Quản lý khu vực cần khu vực —
--     thiếu thì phạm vi rỗng, người được gán tưởng có quyền mà không thấy gì.
begin;

create function public.kiem_vai_tro_vi_tri() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.vai_tro = 'quan_ly_phong_ban' and new.phong_ban_id is null then
    raise exception 'Quản lý phòng ban cần chọn phòng ban';
  end if;
  if new.vai_tro = 'quan_ly_khu_vuc' and new.khu_vuc_id is null then
    raise exception 'Quản lý khu vực cần chọn khu vực';
  end if;
  return new;
end $$;
create trigger kiem_vai_tro_vi_tri before insert or update of vai_tro, phong_ban_id, khu_vuc_id on public.thanh_vien
  for each row execute function public.kiem_vai_tro_vi_tri();

-- Người được thêm phải đang làm ở một công ty của HST và chưa bị ẩn danh. Nhật ký: trigger nhat_ky_quan_tri_hst (002).
create function public.them_quan_tri_hst(p_hst uuid, p_nv uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if not exists (
    select 1 from public.thanh_vien tv join public.nhan_vien nv on nv.id = tv.nhan_vien_id
    where tv.nhan_vien_id = p_nv and tv.he_sinh_thai_id = p_hst and nv.da_an_danh_luc is null
      and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
  ) then
    raise exception 'Người này không đang làm việc trong hệ sinh thái';
  end if;
  insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values (p_hst, p_nv) on conflict do nothing;
end $$;

create function public.bo_quan_tri_hst(p_hst uuid, p_nv uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  perform 1 from public.quan_tri_he_sinh_thai where he_sinh_thai_id = p_hst for update;
  if (select count(*) from public.quan_tri_he_sinh_thai where he_sinh_thai_id = p_hst and nhan_vien_id <> p_nv) = 0 then
    raise exception 'Hệ sinh thái phải còn ít nhất một quản lý';
  end if;
  delete from public.quan_tri_he_sinh_thai where he_sinh_thai_id = p_hst and nhan_vien_id = p_nv;
end $$;

revoke execute on function public.them_quan_tri_hst(uuid, uuid), public.bo_quan_tri_hst(uuid, uuid) from public, anon;
grant execute on function public.them_quan_tri_hst(uuid, uuid), public.bo_quan_tri_hst(uuid, uuid) to authenticated;

commit;
