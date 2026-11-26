-- HOÀN TÁC 225: bỏ loại / kết quả / tệp / "đã sửa" của bình luận và hai hàm sửa, xoá (MẤT các cột đó; nội dung bình luận giữ nguyên).
--   Chạy rollback 226 TRƯỚC (chi_tiet_ban_ghi bản 226 đọc các cột này). binh_luan_ban_ghi về thân trước 225 (lấy trên DB dev 25/11/2026).
--   Dòng nhat_ky bang 'ban_ghi_binh_luan' đã ghi thì giữ lại.
begin;

drop function public.xoa_binh_luan_ban_ghi(uuid);
drop function public.sua_binh_luan_ban_ghi(uuid, text, text);
drop function public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean);

CREATE OR REPLACE FUNCTION public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_nhac uuid[] DEFAULT '{}'::uuid[])
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$;
revoke execute on function public.binh_luan_ban_ghi(uuid, text, uuid[]) from public, anon;
grant execute on function public.binh_luan_ban_ghi(uuid, text, uuid[]) to authenticated;

alter table public.ban_ghi_binh_luan drop column loai, drop column ket_qua, drop column sua_luc, drop column tep;

delete from public.schema_migrations where ten = '225_binh_luan_hoat_dong';
commit;
