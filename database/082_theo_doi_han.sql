-- 082: THEO DÕI HẠN theo giai đoạn (docs/14 #6, phiên E; như CrmSlaWatchlistPage của QLCV1)
--   theo_doi_han(p_cong_ty, p_module, p_sap): thẻ đang mở người xem thấy, có hạn rơi vào trước hôm nay + p_sap ngày (giờ VN).
--   Mỗi thẻ có hai mốc:
--     · han_chot — hạn của thẻ (054 tự đặt lần đầu vào giai đoạn có han_ngay; người dùng sửa được);
--     · han_buoc — hạn của GIAI ĐOẠN hiện tại = ngày vào giai đoạn (nhật ký đổi buoc_id, không có thì ngày tạo) + module_buoc.han_ngay.
--   han = mốc sớm hơn. Không trả tiền. Chưa gửi nhắc tự động (để luồng làm sau).
--   Hoàn tác: 082_theo_doi_han_rollback.sql.
begin;

create function public.theo_doi_han(p_cong_ty uuid, p_module uuid, p_sap int default 7) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  if p_sap is null or p_sap not between 0 and 60 then raise exception 'Số ngày sắp hạn từ 0 đến 60'; end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'buoc', mb.ten, 'nhom', mb.nhom, 'han_ngay', mb.han_ngay,
        'phu_trach_id', b.phu_trach_id, 'phu_trach', nv.ho_ten, 'khu_vuc_id', b.khu_vuc_id, 'uu_tien', b.uu_tien,
        'han_chot', b.han_chot, 'vao_buoc_luc', v.luc, 'han_buoc', h.han_buoc, 'han', h.han, 'tre', v_nay - h.han)
      order by h.han, b.so), '[]')
    from public.ban_ghi b
    join public.module_buoc mb on mb.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
      where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) v
    cross join lateral (select (v.luc at time zone 'Asia/Ho_Chi_Minh')::date + mb.han_ngay as han_buoc) hb
    cross join lateral (select hb.han_buoc, least(b.han_chot, hb.han_buoc) as han) h
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and b.ket_thuc_luc is null
      and h.han <= v_nay + p_sap
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id));
end $$;

revoke execute on function public.theo_doi_han(uuid, uuid, int) from public, anon;
grant execute on function public.theo_doi_han(uuid, uuid, int) to authenticated;

insert into public.schema_migrations (ten) values ('082_theo_doi_han');
commit;
