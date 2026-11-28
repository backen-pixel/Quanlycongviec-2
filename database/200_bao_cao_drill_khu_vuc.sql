-- 200: drill bảng "Tổng quan tổ chức" (160) — công ty → theo khu vực → danh sách thẻ.
--   · bao_cao_khu_vuc(công ty, module, kỳ): mỗi khu vực của thẻ một dòng, cùng chỉ số như bao_cao_nhan_vien (lead nhận, chuyển Deal / Khách,
--     chốt, thua, giá trị, đang mở, tỉ lệ). Khu vực lấy từ ban_ghi.khu_vuc_id (bqt_the chỉ trả tên, không đổi kiểu trả về của nó).
--   · bao_cao_ds_the thêm p_khu_vuc (id khu vực | 'chua_co' | null = mọi khu vực). Đổi chữ ký → bỏ bản 6 tham số, tạo bản 7 tham số
--     (thân dựng lại từ bản đang chạy trên DB dev). Quyền / phạm vi như cũ: bqt_kiem + bqt_the.
-- Hoàn tác: 200_bao_cao_drill_khu_vuc_rollback.sql.
begin;

drop function public.bao_cao_ds_the(uuid, uuid, date, date, text, text);
create function public.bao_cao_ds_the(p_cong_ty uuid, p_module uuid, p_tu date, p_den date, p_chi_so text,
                                      p_nguoi text default null, p_khu_vuc text default null)
returns jsonb language plpgsql security definer set search_path = '' as $function$
declare v_ma text := public.bqt_kiem(p_cong_ty, p_module, p_tu, p_den); kq jsonb;
begin
  if p_chi_so is null or p_chi_so not in ('lead_nhan', 'chuyen_deal', 'chuyen_khach', 'chot', 'thua', 'dang_mo', 'len_deal', 'len_khach') then
    raise exception 'Chỉ số không hợp lệ'; end if;
  with t as materialized (
    select x.* from public.bqt_the(p_cong_ty, p_module, v_ma, p_tu, p_den) x
    join public.ban_ghi b on b.id = x.id
    where case p_chi_so when 'lead_nhan' then x.lead_nhan when 'chuyen_deal' then x.chuyen_deal when 'chuyen_khach' then x.chuyen_khach
            when 'chot' then x.chot when 'thua' then x.thua when 'dang_mo' then x.dang_mo when 'len_deal' then x.len_deal else x.len_khach end
      and (p_nguoi is null or (p_nguoi = 'chua_giao' and x.phu_trach_id is null) or x.phu_trach_id::text = p_nguoi)
      and (p_khu_vuc is null or (p_khu_vuc = 'chua_co' and b.khu_vuc_id is null) or b.khu_vuc_id::text = p_khu_vuc))
  select jsonb_build_object('so_the', (select count(*) from t),
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'the', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'so', so, 'tieu_de', tieu_de, 'buoc', buoc, 'nhom', nhom,
                       'phu_trach', ho_ten, 'khu_vuc', khu_vuc, 'tao_luc', tao_luc, 'ket_thuc_luc', ket_thuc_luc, 'gia_tri', gia_tri)
                     order by tao_luc desc), '[]')
            from (select * from t order by tao_luc desc limit 500) y))
  into kq;
  if (kq ->> 'xem_tien')::boolean then perform public.bqt_ghi_xem(p_cong_ty, v_ma, 'bao_cao'); end if;
  return kq;
end $function$;

create function public.bao_cao_khu_vuc(p_cong_ty uuid, p_module uuid, p_tu date, p_den date)
returns jsonb language plpgsql security definer set search_path = '' as $function$
declare v_ma text := public.bqt_kiem(p_cong_ty, p_module, p_tu, p_den); kq jsonb;
begin
  with t as materialized (select x.*, b.khu_vuc_id from public.bqt_the(p_cong_ty, p_module, v_ma, p_tu, p_den) x join public.ban_ghi b on b.id = x.id),
  n as (
    select grouping(t.khu_vuc_id) = 1 la_tong, t.khu_vuc_id id, coalesce(min(t.khu_vuc), 'Chưa có khu vực') ten,
           count(*) filter (where t.lead_nhan) lead_nhan, count(*) filter (where t.chuyen_deal) chuyen_deal,
           count(*) filter (where t.chuyen_khach) chuyen_khach, count(*) filter (where t.chot) chot, count(*) filter (where t.thua) thua,
           sum(t.gia_tri) filter (where t.chot) gia_tri, count(*) filter (where t.dang_mo) dang_mo,
           round(100.0 * count(*) filter (where t.len_deal) / nullif(count(*) filter (where t.lead_nhan), 0)) ti_le_deal,
           round(100.0 * count(*) filter (where t.len_khach) / nullif(count(*) filter (where t.len_deal), 0)) ti_le_khach
    from t group by grouping sets ((t.khu_vuc_id), ()))
  select jsonb_build_object('tu', p_tu, 'den', p_den,
    'xem_tien', (select coalesce(bool_or(duoc_tien), false) from t),
    'tien_mot_phan', (select coalesce(bool_or(duoc_tien) and bool_or(not duoc_tien), false) from t),
    'tong', coalesce((select to_jsonb(n) - 'la_tong' - 'id' - 'ten' from n where la_tong),
                     '{"lead_nhan":0,"chuyen_deal":0,"chuyen_khach":0,"chot":0,"thua":0,"dang_mo":0}'),
    'khu_vuc', (select coalesce(jsonb_agg(to_jsonb(n) - 'la_tong' order by n.chot desc, n.lead_nhan desc, n.ten), '[]') from n where not la_tong))
  into kq;
  if (kq ->> 'xem_tien')::boolean then perform public.bqt_ghi_xem(p_cong_ty, v_ma, 'bao_cao'); end if;
  return kq;
end $function$;

revoke execute on function public.bao_cao_ds_the(uuid, uuid, date, date, text, text, text), public.bao_cao_khu_vuc(uuid, uuid, date, date) from public, anon;
grant execute on function public.bao_cao_ds_the(uuid, uuid, date, date, text, text, text), public.bao_cao_khu_vuc(uuid, uuid, date, date) to authenticated;

commit;
