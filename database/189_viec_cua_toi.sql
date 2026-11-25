-- 189: TRANG "VIỆC CỦA TÔI" (docs/16 nhánh II). viec_cua_toi(p_cong_ty): việc ban_ghi_viec chưa xong mà tôi là người làm, trên thẻ
--   còn mở của công ty đang chọn, mọi module tôi xem được thẻ (co_quyen_ban_ghi 'xem'). Trả kèm số / tiêu đề thẻ, module, giai đoạn để
--   mở thẻ; nhóm Quá hạn / Hôm nay / Sắp tới / Không hạn làm ở giao diện. Tích xong dùng route việc sẵn có (luu_viec_ban_ghi).
--   Tối đa 500 việc, xếp theo hạn. Hoàn tác: 189_viec_cua_toi_rollback.sql.
begin;

create function public.viec_cua_toi(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'han', x.han, 'mo_ta', x.mo_ta, 'checklist', x.checklist,
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'module_ma', x.module_ma, 'module', x.module, 'buoc', x.buoc)
      order by x.han nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.mo_ta, v.checklist, v.tao_luc, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      join public.module m on m.id = b.module_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      where v.nguoi_lam_id = public.toi() and v.xong_luc is null and b.ket_thuc_luc is null and b.cong_ty_id = p_cong_ty
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.han nulls last, v.tao_luc
      limit 500) x);
end $$;

revoke execute on function public.viec_cua_toi(uuid) from public, anon;
grant execute on function public.viec_cua_toi(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('189_viec_cua_toi');
commit;
