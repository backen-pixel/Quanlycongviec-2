-- 019: Lập nhóm chat → báo realtime cho mọi thành viên (trước đây người được thêm chỉ thấy nhóm khi có tin đầu tiên),
--      kèm tin hệ thống "A đã tạo nhóm".
begin;

create or replace function public.tao_nhom_chat(p_ten text, p_thanh_vien uuid[]) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_hst uuid; v_id uuid;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if length(trim(coalesce(p_ten, ''))) = 0 then raise exception 'Đặt tên nhóm'; end if;
  if coalesce(array_length(p_thanh_vien, 1), 0) not between 1 and 200 then raise exception 'Nhóm cần 1–200 người (ngoài bạn)'; end if;
  select he_sinh_thai_id into v_hst from public.nhan_vien where id = v_toi;
  if exists (select 1 from unnest(p_thanh_vien) x where x <> v_toi and (
       not exists (select 1 from public.nhan_vien n where n.id = x and n.he_sinh_thai_id = v_hst and n.da_an_danh_luc is null)
       or not public.co_quyen_tren_nv(x, 'nhan_vien.xem'))) then
    raise exception 'Có người không thêm được vào nhóm' using errcode = '42501';
  end if;
  insert into public.hoi_thoai (he_sinh_thai_id, loai, ten, tao_boi) values (v_hst, 'nhom', trim(p_ten), v_toi) returning id into v_id;
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id, vai) values (v_id, v_toi, 'truong');
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id) select distinct v_id, x from unnest(p_thanh_vien) x where x <> v_toi;
  perform public.ghi_tin(v_id, 'he_thong', (select ho_ten from public.nhan_vien where id = v_toi) || ' đã tạo nhóm "' || trim(p_ten) || '"', null, '[]', '{}', false);
  return v_id;
end $$;

insert into public.schema_migrations (ten) values ('019_chat_bao_nhom_moi');
commit;
