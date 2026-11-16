-- 003 — Hai thứ web cần, không đổi nghiệp vụ:
--   quyen_cua_toi(): danh sách (công ty, quyền) để web ẩn/hiện nút — GỌI LẠI co_quyen(), không viết luật thứ hai (B3).
--   v_nhan_vien: mỗi (nhân viên, công ty) một dòng = dòng thành viên mới nhất → danh sách không trùng người đã chuyển phòng ban.

begin;

create function public.quyen_cua_toi() returns table (cong_ty_id uuid, quyen text)
language sql stable security definer set search_path = '' as $$
  select c.id, q.quyen
  from public.cong_ty c
  cross join (select distinct quyen from public.vai_tro_quyen) q
  where c.id in (select public.cong_ty_cua_toi()) and public.co_quyen(c.id, q.quyen)
$$;
grant execute on function public.quyen_cua_toi() to authenticated;

-- security_invoker: view chạy bằng quyền người gọi → RLS của các bảng gốc vẫn áp.
create view public.v_nhan_vien with (security_invoker = true) as
select distinct on (tv.nhan_vien_id, tv.cong_ty_id)
  nv.id, nv.ma_nv, nv.ho_ten, nv.email, nv.so_dien_thoai, nv.trang_thai, nv.ngay_vao, nv.ngay_nghi,
  tv.he_sinh_thai_id, tv.cong_ty_id,
  tv.phong_ban_id, pb.ten as phong_ban,
  tv.khu_vuc_id,   kv.ten as khu_vuc,
  tv.chuc_danh_id, cd.ten as chuc_danh,
  tv.vai_tro, tv.tu_ngay, tv.den_ngay,
  (tv.den_ngay is null or tv.den_ngay >= current_date) as con_lam
from public.thanh_vien tv
join public.nhan_vien nv on nv.id = tv.nhan_vien_id
left join public.phong_ban pb on pb.id = tv.phong_ban_id
left join public.khu_vuc kv on kv.id = tv.khu_vuc_id
left join public.chuc_danh cd on cd.id = tv.chuc_danh_id
order by tv.nhan_vien_id, tv.cong_ty_id, tv.tu_ngay desc;

grant select on public.v_nhan_vien to authenticated;

insert into public.schema_migrations (ten) values ('003_view_quyen_web');

commit;
