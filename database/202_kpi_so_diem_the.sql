-- 202: sổ điểm KPI của một thẻ (khối nhỏ trên chi tiết thẻ).
--   kpi_so_diem_the(thẻ) → { bat: module có quy tắc KPI đang dùng, dong: [{ luc, su_kien, buoc, nguoi, diem }] } (mới nhất trước, tối đa 100).
--   Quyền như trang KPI (kpi_ma_module: xem được module ở công ty của thẻ) cộng thấy được chính thẻ đó (pham_vi_ban_ghi .xem).
-- Hoàn tác: 202_kpi_so_diem_the_rollback.sql.
begin;

create index if not exists kpi_so_diem_the_idx on public.kpi_so_diem (ban_ghi_id);   -- mở chi tiết thẻ không quét cả sổ

create function public.kpi_so_diem_the(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_ma text;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if b.id is null then raise exception 'Không tìm thấy thẻ' using errcode = '42501'; end if;
  v_ma := public.kpi_ma_module(b.cong_ty_id, b.module_id);
  if not public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) then
    raise exception 'Không tìm thấy thẻ' using errcode = '42501'; end if;
  return jsonb_build_object(
    'bat', exists (select 1 from public.kpi_quy_tac q where q.module_id = b.module_id and q.dang_dung),
    'dong', (select coalesce(jsonb_agg(x order by x.luc desc), '[]') from (
               select s.luc, s.su_kien, mb.ten buoc, nv.ho_ten nguoi, s.diem
               from public.kpi_so_diem s
               left join public.module_buoc mb on mb.id = s.buoc_id
               left join public.nhan_vien nv on nv.id = s.nhan_vien_id
               where s.ban_ghi_id = b.id order by s.luc desc limit 100) x));
end $$;

revoke execute on function public.kpi_so_diem_the(uuid) from public, anon;
grant execute on function public.kpi_so_diem_the(uuid) to authenticated;

commit;
