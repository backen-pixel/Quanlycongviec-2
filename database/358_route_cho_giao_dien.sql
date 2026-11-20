-- 358 (T-447, đợt 358): hộp thư trả thêm 2 khoá cho khách để giao diện hiện cờ "Trùng SĐT với khách có sẵn" và "Khách đã ẩn danh".
--   hop_thu (bản 044) và hop_thu_chi_tiet (bản 043): chỉ THÊM khach.trung_voi_doi_tac_id (cột 352, chỉ uuid, không đọc khách kia)
--   và khach.an_danh_luc (cột 356). Chữ ký, quyền EXECUTE (create or replace giữ nguyên), mọi khoá cũ không đổi. Không sửa 001–357.
begin;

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
    order by h.tin_cuoi_luc desc nulls last limit 100) s
$$;

create or replace function public.hop_thu_chi_tiet(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh;
begin
  select * into h from public.kh_hoi_thoai where id = p_id;
  if not found or not public.quyen_hoi_thoai(h.id, 'xem') then raise exception 'Không có quyền xem hội thoại này' using errcode = '42501'; end if;
  select * into k from public.ket_noi_kenh where id = h.ket_noi_id;
  return jsonb_build_object(
    'id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ban_ghi_id', h.ban_ghi_id,
    'khach', (select jsonb_build_object('id', d.id, 'ten', d.ten, 'sdt', d.sdt,
                              'trung_voi_doi_tac_id', d.trung_voi_doi_tac_id, 'an_danh_luc', d.an_danh_luc) from public.doi_tac d where d.id = h.doi_tac_id),
    'het_han_tra_loi', public.han_tra_loi(k.kenh, h.tin_cuoi_khach),
    'duoc_tra_loi', public.quyen_hoi_thoai(h.id, 'sua') and k.dang_bat and k.trang_thai = 'tot',
    'ly_do_khoa', case when not k.dang_bat or k.trang_thai <> 'tot' then 'Kết nối Trang đang tắt hoặc cần kết nối lại'
                       when not public.quyen_hoi_thoai(h.id, 'sua') then 'Cần quyền sửa thẻ lead để trả lời' end,
    'tin', (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
      select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
               'trang_thai', t.trang_thai, 'loi', t.loi, 'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui)) x
      from public.kh_tin_nhan t
      where t.hoi_thoai_id = h.id and (t.ban_ghi_id is null or t.ban_ghi_id = h.ban_ghi_id or public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
      order by t.luc desc limit 500) s));
end $$;

insert into public.schema_migrations (ten) values ('358_route_cho_giao_dien');
commit;
