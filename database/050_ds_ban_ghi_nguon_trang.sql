-- 050: DANH SÁCH THẺ BIẾT NGUỒN VÀ TRANG / OA
--   ds_ban_ghi trả thêm cho mỗi thẻ (nối tiếp 046):
--     · nguon: nguồn của khách gắn thẻ ('facebook', 'zalo', 'nhap_tay'…), null khi thẻ chưa gắn khách
--     · trang: tên các Trang / OA của hội thoại gắn thẻ (['Bếp Vạn Phú Thành'…]), [] khi không phải lead từ kênh
--     · tin_cuoi_khach: lần cuối khách nhắn (mọi hội thoại của thẻ), null khi chưa có tin
--   Dùng cho CRM: hiện lead đến từ Trang nào, lọc theo kênh / Trang / khách đang chờ.
--   Quyền: không mở thêm gì — khách và hội thoại đã nối sẵn với thẻ, ai xem được thẻ thì xem được (như 046).
--     Không trả SĐT ở đây (màn danh sách không cần; SĐT vẫn ở khối Khách của thẻ).
--   Hiệu năng: thêm một left join doi_tac theo khoá chính, và 2 cột gộp trong lateral hội thoại đã có.
--   Frontend cũ bỏ qua 3 trường mới; frontend mới thiếu trường thì chỉ không hiện chip / ô lọc.
--   Hoàn tác: 050_ds_ban_ghi_nguon_trang_rollback.sql (đặt lại thân hàm như 046).
begin;

create or replace function public.ds_ban_ghi(p_cong_ty uuid, p_module uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_ma text; v_co_tien boolean;
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon,
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc) order by b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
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
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

insert into public.schema_migrations (ten) values ('050_ds_ban_ghi_nguon_trang');
commit;
