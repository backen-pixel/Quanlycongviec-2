-- 362 (T-454, K11 — Bước 1 — Móng — ADR-QLCV2-02 §5.1; T-452 NG-15): danh sách không cắt âm thầm.
--   Hàm SQL trả tối đa TRẦN + 1 dòng để route biết có bị cắt: route cắt về trần và báo header X-Da-Cat.
--   - ds_ban_ghi(uuid, uuid): trước đây KHÔNG giới hạn dòng (T-426 B4); nay tối đa 5001 dòng (mới nhất trước). Chữ ký, quyền, khoá trả về không đổi.
--   - hop_thu(...): trước đây cắt im ở 100; nay trả 101 để route báo "đã cắt". Chữ ký, quyền, khoá không đổi.
--   Không sửa 001–358. Lui lại: chạy lại thân hàm bản 015 (ds_ban_ghi) và 358 (hop_thu).
begin;

create or replace function public.ds_ban_ghi(p_cong_ty uuid, p_module uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_ma text; v_co_tien boolean;
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(s.j order by s.cap_nhat_luc desc), '[]'), coalesce(bool_or(s.co_tien), false)
  into v, v_co_tien
  from (
    select b.cap_nhat_luc, (t.duoc and nc.gia_tri is not null) as co_tien, jsonb_build_object(
        'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
        'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
        'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
        'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
        'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc) as j
    from public.ban_ghi b
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
    cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    order by b.cap_nhat_luc desc, b.id
    limit 5001   -- trần 5000 + 1 dòng để route biết đã cắt (route báo X-Da-Cat)
  ) s;
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

create or replace function public.hop_thu(p_cong_ty uuid, p_tim text default null, p_chua_doc boolean default false, p_kenh text default null,
                               p_ket_noi uuid default null, p_cong_ty_nhan uuid default null, p_lead text default null) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x order by x ->> 'luc' desc nulls last), '[]') from (
    select jsonb_build_object(
      'id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ket_noi_id', k.id, 'luc', h.tin_cuoi_luc,
      'khach', jsonb_build_object('id', d.id, 'ten', d.ten, 'sdt', coalesce(d.sdt, public.sdt_ban_chep(d.id)),
                                'trung_voi_doi_tac_id', d.trung_voi_doi_tac_id, 'an_danh_luc', d.an_danh_luc),
      'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'ket_thuc', b.ket_thuc_luc is not null,
                                'module_ma', (select m.ma from public.module m where m.id = b.module_id)),   -- đường dẫn mở thẻ
      'cong_ty', (select jsonb_build_object('id', c.id, 'ten', c.ten) from public.cong_ty c where c.id = l.cong_ty_nhan_id),
      'chua_doc', l.chua_doc,
      'het_han_tra_loi', public.han_tra_loi(k.kenh, h.tin_cuoi_khach),
      'tin_cuoi', (select jsonb_build_object('chieu', t.chieu, 'noi_dung', t.noi_dung, 'co_tep', jsonb_array_length(t.tep) > 0, 'trang_thai', t.trang_thai)
                   from public.kh_tin_nhan t where t.hoi_thoai_id = h.id order by t.luc desc limit 1)) x
    from public.hop_thu_loc(p_cong_ty, p_kenh, p_ket_noi, p_cong_ty_nhan) l
    join public.kh_hoi_thoai h on h.id = l.hoi_thoai_id
    join public.ket_noi_kenh k on k.id = h.ket_noi_id
    join public.doi_tac d on d.id = h.doi_tac_id
    left join public.ban_ghi b on b.id = h.ban_ghi_id
    where (coalesce(trim(p_tim), '') = '' or d.ten ilike '%' || trim(p_tim) || '%'
           or coalesce(d.sdt, public.sdt_ban_chep(d.id)) like '%' || public.chuan_sdt(p_tim) || '%')   -- tìm đúng số đang hiện
      and (not coalesce(p_chua_doc, false) or l.chua_doc)
      and (p_lead is null or (p_lead = 'co') = l.co_lead)
    order by h.tin_cuoi_luc desc nulls last limit 101) s   -- trần 100 + 1 dòng để route báo đã cắt (X-Da-Cat)
$$;

insert into public.schema_migrations (ten) values ('362_danh_sach_co_tran');
commit;
