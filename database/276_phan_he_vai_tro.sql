-- 276: PHÂN HỆ CỦA VAI TRÒ — trang Phân quyền & Vai trò chia vai trò theo phân hệ (Chung · Nhân sự · CRM · Marketing · Sản xuất · Lắp đặt · Thu mua – Kho · Kế toán).
--   · vai_tro_mau.phan_he + vai_tro.phan_he (null = Chung). Vai trò mặc định gán theo mã; vai trò tự tạo mã admin_kinh_doanh / kinh_doanh → CRM.
--   · Trigger: vai trò thêm vào HST mà chưa có phân hệ thì lấy theo vai trò mẫu cùng mã (HST mới chép mẫu qua chep_vai_tro_mau — không sửa hàm đó).
--   · dat_phan_he_vai_tro(hst, mã, phân hệ): chỉ quản trị HST (kiem_quan_tri_hst), như luu_vai_tro. Chỉ là cách xếp nhóm trên giao diện — không đổi quyền.
--   Hoàn tác: 276_phan_he_vai_tro_rollback.sql.
begin;

alter table public.vai_tro_mau add column phan_he text
  constraint vai_tro_mau_phan_he_check check (phan_he in ('chung', 'nhan_su', 'crm', 'marketing', 'san_xuat', 'ldvc', 'thu_mua', 'ke_toan'));
alter table public.vai_tro add column phan_he text
  constraint vai_tro_phan_he_check check (phan_he in ('chung', 'nhan_su', 'crm', 'marketing', 'san_xuat', 'ldvc', 'thu_mua', 'ke_toan'));

update public.vai_tro_mau set phan_he = case
  when ma in ('quan_tri', 'quan_ly_phong_ban', 'quan_ly_khu_vuc', 'quan_ly_nhom', 'nhan_vien') then 'chung'
  when ma = 'nhan_su' then 'nhan_su'
  when ma in ('quan_doc_xuong', 'tho_xuong') then 'san_xuat'
  when ma in ('dieu_phoi_vc', 'doi_lap') then 'ldvc'
  when ma in ('mua_hang', 'thu_kho') then 'thu_mua' end
where phan_he is null;
update public.vai_tro v set phan_he = m.phan_he from public.vai_tro_mau m where m.ma = v.ma and v.phan_he is null;
update public.vai_tro set phan_he = 'crm' where ma in ('admin_kinh_doanh', 'kinh_doanh') and phan_he is null;

create function public.vai_tro_phan_he_mac_dinh() returns trigger
language plpgsql security definer set search_path to '' as $function$
begin
  if new.phan_he is null then select m.phan_he into new.phan_he from public.vai_tro_mau m where m.ma = new.ma; end if;
  return new;
end $function$;
create trigger vai_tro_phan_he_mac_dinh before insert on public.vai_tro for each row execute function public.vai_tro_phan_he_mac_dinh();

create function public.dat_phan_he_vai_tro(p_hst uuid, p_ma text, p_phan_he text) returns void
language plpgsql security definer set search_path to '' as $function$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if p_phan_he is not null and p_phan_he not in ('chung', 'nhan_su', 'crm', 'marketing', 'san_xuat', 'ldvc', 'thu_mua', 'ke_toan') then
    raise exception 'Phân hệ không hợp lệ';
  end if;
  update public.vai_tro set phan_he = p_phan_he where he_sinh_thai_id = p_hst and ma = p_ma;
  if not found then raise exception 'Không có vai trò này'; end if;
end $function$;

revoke execute on function public.vai_tro_phan_he_mac_dinh() from public, anon, authenticated;
revoke execute on function public.dat_phan_he_vai_tro(uuid, text, text) from public, anon;
grant execute on function public.dat_phan_he_vai_tro(uuid, text, text) to authenticated;

commit;
