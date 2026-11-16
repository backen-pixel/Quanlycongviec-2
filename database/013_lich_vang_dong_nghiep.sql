-- 013: Lịch vắng của đồng nghiệp — mọi thành viên công ty thấy AI vắng NGÀY NÀO (đơn đã duyệt),
-- không thấy loại nghỉ, lý do, trạng thái hay người duyệt (ốm đau / thai sản / không lương là thông tin riêng).
-- Bảng don_nghi vẫn giữ RLS cũ; hàm này chỉ trả 5 cột.
begin;

create function public.lich_vang(p_cong_ty uuid, p_tu date, p_den date)
returns table (nhan_vien_id uuid, ho_ten text, tu_ngay date, den_ngay date, nua_ngay text)
language plpgsql stable security definer set search_path = '' as $$
#variable_conflict use_column
begin
  if p_cong_ty is null or p_cong_ty not in (select public.cong_ty_cua_toi()) then
    raise exception 'Bạn không thuộc công ty này' using errcode = '42501';
  end if;
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 62 then
    raise exception 'Khoảng xem tối đa 2 tháng';
  end if;
  return query
    select d.nhan_vien_id, n.ho_ten, d.tu_ngay, d.den_ngay, d.nua_ngay
    from public.don_nghi d join public.nhan_vien n on n.id = d.nhan_vien_id
    where d.cong_ty_id = p_cong_ty and d.trang_thai = 'da_duyet'
      and d.tu_ngay <= p_den and d.den_ngay >= p_tu
      and d.nhan_vien_id is distinct from public.toi()
    order by n.ho_ten, d.tu_ngay;
end $$;

revoke execute on function public.lich_vang(uuid, date, date) from public, anon;
grant execute on function public.lich_vang(uuid, date, date) to authenticated;

insert into public.schema_migrations (ten) values ('013_lich_vang_dong_nghiep');
commit;
