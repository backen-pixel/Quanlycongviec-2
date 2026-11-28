-- 266: TỔNG QUAN DỰ ÁN (docs/19 D2) — nhìn mọi dự án đang chạy của công ty từ trên xuống.
--   Dự án = deal CRM của công ty + chuỗi thẻ liên kết (ban_ghi_lien_ket, tối đa 4 cấp như hanh_trinh_ban_ghi) — không bảng riêng.
--   ds_du_an(p_cong_ty): deal (không huỷ, chưa xoá, người xem xem được) CÓ ít nhất một thẻ liên kết. Mỗi dự án: deal (tom_tat_the + khách, ngày lắp)
--     + the[] = thẻ liên kết (tom_tat_the + ngày giao / lắp, đã tiếp nhận; thẻ qua cạnh tom_tat hoặc mình xem được — cùng quy tắc Hành trình;
--     mo_duoc = false thì giao diện chỉ hiện tóm tắt, không mở) + phat_sinh_mo (việc phát sinh chưa xong trên deal và các thẻ mình xem được)
--     + dang_chay (deal hoặc thẻ nào còn mở) + tre (deal hoặc thẻ nào quá hạn). Đang chạy trước, trễ trước, ngày lắp gần trước; tối đa 300.
--   Không có tiền. Hoàn tác: 266_tong_quan_du_an_rollback.sql.
begin;

create function public.ds_du_an(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x.j order by x.dang_chay desc, x.tre desc, x.ngay_lap nulls last, x.so desc), '[]') from (
    select d.so, d.ngay_lap, (t.dang_chay or d.ket_thuc_luc is null) as dang_chay, (t.tre or d.qua_han) as tre,
      public.tom_tat_the(d.id) || jsonb_build_object('khach', dt.ten, 'ngay_lap', d.ngay_lap, 'dang_chay', t.dang_chay or d.ket_thuc_luc is null,
        'tre', t.tre or d.qua_han, 'the', t.the, 'phat_sinh_mo', t.ps + (select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = d.id and v.ps_nguon is not null and v.xong_luc is null)) as j
    from (select b.*, b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date as qua_han
          from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
          left join public.module_buoc g on g.id = b.buoc_id
          where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and coalesce(g.loai, '') <> 'huy'
            and exists (select 1 from public.ban_ghi_lien_ket lk where lk.nguon_id = b.id)
            and public.co_quyen_ban_ghi(b.id, 'xem')
          order by b.cap_nhat_luc desc limit 300) d
    left join public.doi_tac dt on dt.id = d.doi_tac_id
    cross join lateral (
      with recursive c(id, sau, duong, tao_luc) as (
        select lk.dich_id, 1, array[d.id, lk.dich_id], lk.tao_luc from public.ban_ghi_lien_ket lk
        where lk.nguon_id = d.id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
        union all
        select lk.dich_id, c.sau + 1, c.duong || lk.dich_id, lk.tao_luc from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
        where c.sau < 4 and lk.dich_id <> all (c.duong) and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(lk.dich_id, 'xem'))
      ), the as (select distinct on (id) id, sau, tao_luc from c order by id, sau)
      select coalesce(jsonb_agg(public.tom_tat_the(b.id) || jsonb_build_object('ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
               'da_tiep_nhan', b.tiep_nhan_luc is not null, 'sau', the.sau) order by the.sau, the.tao_luc), '[]') as the,
             coalesce(bool_or(b.ket_thuc_luc is null), false) as dang_chay,
             coalesce(bool_or(b.ket_thuc_luc is null and b.han_chot < (now() at time zone 'Asia/Ho_Chi_Minh')::date), false) as tre,
             coalesce(sum((select count(*) from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.ps_nguon is not null and v.xong_luc is null
                           and public.co_quyen_ban_ghi(b.id, 'xem'))), 0)::int as ps
      from the join public.ban_ghi b on b.id = the.id and b.da_xoa_luc is null) t) x);
end $$;

revoke execute on function public.ds_du_an(uuid) from public, anon;
grant execute on function public.ds_du_an(uuid) to authenticated;

commit;
