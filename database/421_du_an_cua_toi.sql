-- 421: DỰ ÁN CỦA TÔI lọc ở máy chủ theo id người (báo cáo PM ERP 5.3). Trước đây giao diện lọc theo HỌ TÊN phụ trách deal → hai người trùng tên lẫn nhau.
--   · ds_du_an_cua_toi(p_cong_ty) = các dòng của ds_du_an(p_cong_ty) mà deal gốc có phu_trach_id = toi().
--     Dựng TRÊN ds_du_an nên cùng quyền (chỉ dự án mình xem được, thẻ công ty khác chỉ tóm tắt) và không phải chép thân ds_du_an (287).
--   Không mở thêm dữ liệu, không đổi quyền ai. Hoàn tác: 421_du_an_cua_toi_rollback.sql.
begin;

create function public.ds_du_an_cua_toi(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ds jsonb := public.ds_du_an(p_cong_ty);   -- kiểm đăng nhập + quyền xem từng dự án ở đây
begin
  return (select coalesce(jsonb_agg(x order by o), '[]') from jsonb_array_elements(v_ds) with ordinality e(x, o)
          where exists (select 1 from public.ban_ghi b where b.id = (x ->> 'id')::uuid and b.phu_trach_id = public.toi()));
end $$;
revoke execute on function public.ds_du_an_cua_toi(uuid) from public, anon;
grant execute on function public.ds_du_an_cua_toi(uuid) to authenticated;

commit;
