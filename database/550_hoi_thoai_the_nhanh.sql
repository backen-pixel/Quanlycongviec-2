-- 550: HỘI THOẠI CỦA THẺ NHANH LẠI (đo trên dev 09/12/2026: 9–10 giây mỗi lần mở thẻ, kể cả thẻ không có tin; trung bình 3,3 giây
--   trong pg_stat_statements, hay chạm statement_timeout 8 giây → "Máy chủ đang bận" khi nhiều người cùng mở thẻ).
--   Nguyên nhân: hoi_thoai_cua_the (thân 282) lọc ba nguồn tin bằng OR — tin của thẻ, tin của thẻ nguồn khi chuyển công ty, tin cùng khách
--   mà người xem được thẻ chứa tin — nên Postgres quét cả kh_tin_nhan (8.357 dòng) và gọi co_quyen_ban_ghi cho TỪNG tin.
--   Sửa: cùng ba nguồn, cùng quyền, cùng kết quả; mỗi nguồn một nhánh UNION theo chỉ mục (kh_tin_nhan_ban_ghi_idx, ban_ghi_lien_ket_dich_idx,
--   chỉ mục mới kh_hoi_thoai(doi_tac_id)); co_quyen_ban_ghi chỉ chạy trên tin của đúng khách của thẻ. Thẻ chưa gắn khách thì bỏ nhánh 3.
--   Không đổi quyền ai, không đổi dữ liệu trả về. Hoàn tác: 550_hoi_thoai_the_nhanh_rollback.sql (thân 282).
begin;

create index if not exists kh_hoi_thoai_doi_tac_idx on public.kh_hoi_thoai (doi_tac_id);

CREATE OR REPLACE FUNCTION public.hoi_thoai_cua_the(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_dt uuid;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  if public.toi_la_thanh_vien_cheo(p_ban_ghi) then return '[]'::jsonb; end if;   -- 282: thành viên chéo không đọc tin nhắn với khách
  select doi_tac_id into v_dt from public.ban_ghi where id = p_ban_ghi;
  -- 550: ba nguồn tin như 282, mỗi nguồn một nhánh đi theo chỉ mục (trước: OR → quét cả kh_tin_nhan, gọi co_quyen_ban_ghi từng tin)
  return (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
    select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
             'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui), 'kenh', k.kenh, 'trang', k.ten,
             'trang_thai', t.trang_thai, 'hoi_thoai_id', h.id, 'cua_the', h.ban_ghi_id = p_ban_ghi) x
    from (select t.id from public.kh_tin_nhan t where t.ban_ghi_id = p_ban_ghi
          union
          select t.id from public.ban_ghi_lien_ket lk join public.kh_tin_nhan t on t.ban_ghi_id = lk.nguon_id
          where lk.dich_id = p_ban_ghi and lk.canh_id = 'chuyen_cong_ty'
          union
          select t.id from public.kh_hoi_thoai h2 join public.kh_tin_nhan t on t.hoi_thoai_id = h2.id
          where v_dt is not null and h2.doi_tac_id = v_dt and public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem')) ids
    join public.kh_tin_nhan t on t.id = ids.id
    join public.kh_hoi_thoai h on h.id = t.hoi_thoai_id join public.ket_noi_kenh k on k.id = h.ket_noi_id
    order by t.luc desc limit 500) s);
end $function$;

commit;
