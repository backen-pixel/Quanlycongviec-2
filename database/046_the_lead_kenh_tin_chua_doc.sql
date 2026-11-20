-- 046: THẺ KANBAN BIẾT KÊNH + SỐ TIN KHÁCH CHƯA ĐỌC
--   ds_ban_ghi trả thêm cho mỗi thẻ:
--     · kenh: mảng kênh của các hội thoại gắn thẻ (['facebook'], ['zalo'], cả hai, hoặc []) — thẻ không phải lead thì []
--     · tin_chua_doc: số tin khách gửi (chiều 'vao') sau lần đọc cuối của hội thoại, cộng mọi hội thoại của thẻ (tối đa 99)
--   Quyền: chỉ lấy hội thoại có kh_hoi_thoai.ban_ghi_id = thẻ → quyen_hoi_thoai(h, 'xem') = co_quyen_ban_ghi(thẻ, 'xem'),
--     đúng điều kiện thẻ đã hiện trong danh sách; không lộ thêm nội dung tin (chỉ tên kênh + con số).
--   Hiệu năng: dùng kh_hoi_thoai_ban_ghi_idx; chỉ đếm tin khi tin_cuoi_khach > doc_luc (hội thoại đã đọc → 0, không quét tin).
--   Phần còn lại của hàm giữ nguyên như 015. Frontend cũ bỏ qua 2 trường mới; frontend mới thiếu 2 trường thì không hiện chip.
--   Hoàn tác: 046_the_lead_kenh_tin_chua_doc_rollback.sql (đặt lại thân hàm như 015).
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
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc,
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc) order by b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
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

commit;
