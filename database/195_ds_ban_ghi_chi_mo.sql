-- 195: DANH SÁCH / KANBAN KHÔNG TẢI THẺ ĐÃ ĐÓNG + SỐ NGÀY Ở GIAI ĐOẠN (docs/16 nhánh IV)
--   ds_ban_ghi(p_cong_ty, p_module, p_chi_mo default false) — dựng từ thân đang chạy (080: ghim, trường, nhãn):
--     · mỗi thẻ thêm 'vao_buoc_luc' = lần đổi buoc_id cuối trong nhật ký, không có thì ngày tạo (cùng cách 082 theo_doi_han).
--     · p_chi_mo = false (mặc định): trả mảng mọi thẻ như cũ — nơi khác không đổi.
--     · p_chi_mo = true: trả {"ds": [...], "so_an": n}. ds bỏ thẻ đã kết thúc, TRỪ thẻ ở pipeline Khách (tab Khách là thẻ đã chốt)
--       và thẻ kết thúc từ đầu tháng này (giờ VN) — dải số liệu "Đã chốt tháng này" vẫn đủ. so_an = số thẻ đã bỏ (để nút
--       "Xem … đã kết thúc" vẫn đếm đúng). Chỉ đếm thẻ người xem thấy.
--     · nhật ký xem tiền chỉ ghi khi phần trả về có tiền.
--   Đổi chữ ký: bỏ bản (uuid, uuid). Nơi gọi: backend/src/routes/banGhi.js (rpc theo tên tham số).
--   Hoàn tác: 195_ds_ban_ghi_chi_mo_rollback.sql.
begin;

drop function public.ds_ban_ghi(uuid, uuid);

-- thẻ còn tải khi chỉ lấy thẻ mở: đang mở, kết thúc từ đầu tháng (giờ VN), hoặc nằm ở pipeline Khách
create function public.giu_khi_chi_mo(b public.ban_ghi, p_dau_thang timestamptz) returns boolean
language sql stable set search_path = '' as $$
  select b.ket_thuc_luc is null or b.ket_thuc_luc >= p_dau_thang
    or exists (select 1 from public.module_buoc mb where mb.id = b.buoc_id and mb.nhom = 'khach')
$$;
revoke execute on function public.giu_khi_chi_mo(public.ban_ghi, timestamptz) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean; v_an int;
  v_dau_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', d.sdt, 'dia_chi', d.dia_chi,
      'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null, 'vao_buoc_luc', vb.luc) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
    where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) vb
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
           coalesce(jsonb_agg(distinct k.ten), '[]') as trang,
           max(h.tin_cuoi_khach) as tin_cuoi,
           least(coalesce(sum(case when h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity') then
             (select count(*) from (select 1 from public.kh_tin_nhan m
                where m.hoi_thoai_id = h.id and m.chieu = 'vao' and m.luc > coalesce(h.doc_luc, '-infinity') limit 99) z)
           else 0 end), 0), 99) as chua_doc
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where h.ban_ghi_id = b.id) kh
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and (not p_chi_mo or public.giu_khi_chi_mo(b, v_dau_thang))
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  if p_chi_mo then
    select count(*) into v_an from public.ban_ghi b
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and not public.giu_khi_chi_mo(b, v_dau_thang)
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
    return jsonb_build_object('ds', v, 'so_an', v_an);
  end if;
  return v;
end $function$
;

revoke execute on function public.ds_ban_ghi(uuid, uuid, boolean) from public, anon;
grant execute on function public.ds_ban_ghi(uuid, uuid, boolean) to authenticated;

insert into public.schema_migrations (ten) values ('195_ds_ban_ghi_chi_mo');
commit;
