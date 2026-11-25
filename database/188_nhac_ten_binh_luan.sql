-- 188: @NHẮC TÊN TRONG BÌNH LUẬN THẺ (docs/16 nhánh II; cách làm như chat 018: client gửi kèm danh sách id được nhắc).
--   · ban_ghi_binh_luan.nhac_ten uuid[] — người được nhắc.
--   · nv_xem_ban_ghi(p_nv, p_id): MỘT NGƯỜI BẤT KỲ có xem được thẻ không — chép đúng luật pham_vi_ban_ghi (đang chạy) nhưng thay toi()
--     bằng p_nv, thêm điều kiện tài khoản còn dùng được. Nội bộ (không cấp cho authenticated). Sửa pham_vi_ban_ghi thì sửa cả hàm này
--     (test 188 so hai hàm trên cùng dữ liệu).
--   · nguoi_nhac_ban_ghi(p_id): danh sách gợi ý khi gõ @ — người trong công ty của thẻ, xem được thẻ, trừ chính mình. Cần quyền xem thẻ.
--   · binh_luan_ban_ghi(p_id, p_noi_dung, p_nhac default '{}'): dựng lại từ thân đang chạy; lọc p_nhac còn người xem được thẻ (≤ 20),
--     lưu vào nhac_ten, gửi mỗi người một thông báo trỏ về thẻ. Id không hợp lệ / không xem được thì bỏ qua (không lộ ai xem được gì).
--   Hoàn tác: 188_nhac_ten_binh_luan_rollback.sql.
begin;

alter table public.ban_ghi_binh_luan add column nhac_ten uuid[] not null default '{}';

create function public.nv_xem_ban_ghi(p_nv uuid, p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.nhan_vien n
                 where n.id = p_nv and n.auth_user_id is not null and n.trang_thai <> 'nghi_viec' and not n.tai_khoan_bi_khoa)
  and exists (
    select 1 from public.ban_ghi b join public.module m on m.id = b.module_id
    where b.id = p_id and (
      exists (select 1 from public.cong_ty c join public.quan_tri_he_sinh_thai q on q.he_sinh_thai_id = c.he_sinh_thai_id
              where c.id = b.cong_ty_id and q.nhan_vien_id = p_nv)
      or exists (
        select 1 from public.thanh_vien tv
        cross join lateral (select public.pham_vi_hieu_luc(tv.he_sinh_thai_id, tv.vai_tro, tv.nhan_vien_id, tv.cong_ty_id, m.ma || '.xem') pv) h
        where tv.nhan_vien_id = p_nv and tv.cong_ty_id = b.cong_ty_id
          and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
          and h.pv is not null
          and (b.phu_trach_id = p_nv or case h.pv
            when 'cong_ty'   then true
            when 'phong_ban' then b.phong_ban_id = tv.phong_ban_id
            when 'khu_vuc'   then b.khu_vuc_id = tv.khu_vuc_id and (tv.phong_ban_id is null or b.phong_ban_id = tv.phong_ban_id)
            when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = b.id and n.nhan_vien_id = p_nv)
                               or exists (select 1 from public.thanh_vien d
                                          where d.nhan_vien_id = b.phu_trach_id and d.cong_ty_id = b.cong_ty_id and d.quan_ly_id = p_nv
                                            and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
            else false end))))
$$;

create function public.nguoi_nhac_ban_ghi(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ho_ten', n.ho_ten) order by n.ho_ten), '[]')
    from public.nhan_vien n
    where n.id <> public.toi()
      and n.id in (select tv.nhan_vien_id from public.thanh_vien tv join public.ban_ghi b on b.cong_ty_id = tv.cong_ty_id
                   where b.id = p_id and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date))
      and public.nv_xem_ban_ghi(n.id, p_id));
end $$;

drop function public.binh_luan_ban_ghi(uuid, text);
create function public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_nhac uuid[] default '{}') returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_nhac uuid[]; v_nv uuid; b public.ban_ghi;
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  select coalesce(array_agg(x), '{}') into v_nhac from (
    select distinct x from unnest(coalesce(p_nhac, '{}')) x
    where x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id) limit 20) s;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung, nhac_ten) values (p_id, public.toi(), trim(p_noi_dung), v_nhac) returning id into v_id;
  if cardinality(v_nhac) > 0 then
    select * into b from public.ban_ghi where id = p_id;
    foreach v_nv in array v_nhac loop
      perform public.gui_thong_bao(b.he_sinh_thai_id, v_nv,
        (select ho_ten from public.nhan_vien where id = public.toi()) || ' nhắc bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
    end loop;
  end if;
  return v_id;
end $$;

revoke execute on function public.nv_xem_ban_ghi(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.nguoi_nhac_ban_ghi(uuid), public.binh_luan_ban_ghi(uuid, text, uuid[]) from public, anon;
grant execute on function public.nguoi_nhac_ban_ghi(uuid), public.binh_luan_ban_ghi(uuid, text, uuid[]) to authenticated;

insert into public.schema_migrations (ten) values ('188_nhac_ten_binh_luan');
commit;
