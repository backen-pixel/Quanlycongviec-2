-- 042: SỬA NHẬT KÝ TỰ ĐỘNG (041) SAU SOÁT
--   1. Không lộ khách ngoài quyền xem: nhật ký chỉ cần "Quản lý kết nối kênh" — người có quyền đó nhưng không xem được khách
--      (hoặc khách đã xoá) thì không thấy tên khách, SĐT lấy được, tên lấy được. SĐT lưu dạng che (091****678), kể cả dòng cũ.
--   2. Lọc kênh trong DB (trước lọc ở máy sau giới hạn 100 dòng → Zalo có thể đẩy hết dòng Facebook); sắp theo thời gian (dùng chỉ mục).
--   3. Quét lại tin cũ khi bật "Tìm SĐT": 100 hội thoại khách nhắn gần nhất, 20 tin mỗi hội thoại (chạy trong lần bấm Lưu — giữ nhanh);
--      Trang đang tắt chạy tự động thì không quét.
begin;

-- SĐT trong chữ → 3 số đầu + **** + 3 số cuối
create function public.che_sdt(p text) returns text
language sql immutable set search_path = '' as $$
  select regexp_replace(p, '(0[0-9]{2})[0-9]{4}([0-9]{3})', '\1****\2', 'g')
$$;

create or replace function public.ghi_nk_tu_dong(k public.ket_noi_kenh, p_hoi_thoai uuid, p_doi_tac uuid, p_viec text, p_kq text, p_chi_tiet text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.id, p_hoi_thoai, p_doi_tac, p_viec, p_kq,
          left(case when p_viec = 'tim_sdt' then public.che_sdt(p_chi_tiet) else p_chi_tiet end, 300));   -- không lưu số đầy đủ
  if random() < 0.01 then delete from public.tu_dong_nhat_ky where cong_ty_id = k.cong_ty_id and luc < now() - interval '30 days'; end if;
end $$;
update public.tu_dong_nhat_ky set chi_tiet = public.che_sdt(chi_tiet) where viec = 'tim_sdt' and chi_tiet ~ '0[0-9]{9}';

drop function public.nhat_ky_tu_dong(uuid, uuid, int);
create function public.nhat_ky_tu_dong(p_cong_ty uuid, p_ket_noi uuid default null, p_kenh text default null, p_toi_da int default 100)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.quan_ly_ket_noi(p_cong_ty) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x order by luc desc, id desc), '[]') from (
    select n.luc, n.id, jsonb_build_object('id', n.id, 'luc', n.luc, 'viec', n.viec, 'ket_qua', n.ket_qua,
             -- xem được khách (như Hộp thư / Danh bạ) mới thấy tên khách và kết quả lấy SĐT / tên
             'chi_tiet', case when v.xem or n.viec not in ('tim_sdt', 'lay_ten') or n.ket_qua <> 'xong' then n.chi_tiet end,
             'khach', case when v.xem then d.ten end,
             'kenh', k.kenh, 'trang', k.ten, 'ket_noi_id', k.id, 'hoi_thoai_id', n.hoi_thoai_id) x
    from public.tu_dong_nhat_ky n join public.ket_noi_kenh k on k.id = n.ket_noi_id
    left join public.doi_tac d on d.id = n.doi_tac_id
    cross join lateral (select n.doi_tac_id is not null and public.xem_duoc_doi_tac(n.doi_tac_id) xem) v
    where n.cong_ty_id = p_cong_ty and (p_ket_noi is null or n.ket_noi_id = p_ket_noi) and (p_kenh is null or k.kenh = p_kenh)
    order by n.luc desc, n.id desc limit least(greatest(coalesce(p_toi_da, 100), 1), 300)) s);
end $$;

create or replace function public.quet_lai_sdt(p_ket_noi uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; r record; v_sdt text; v_so int := 0;
begin
  select * into k from public.ket_noi_kenh where id = p_ket_noi;
  if not found or (k.tu_dong ->> 'chay') = 'false' then return 0; end if;
  -- shortcut: chạy trong lần bấm Lưu nên chỉ 100 hội thoại khách nhắn gần nhất; khách cũ hơn có số khi nhắn lại. Nhiều hơn → chuyển sang thợ chạy nền.
  for r in select h.id hoi_thoai_id, h.doi_tac_id, (select doi_tac_id from public.ban_ghi where id = h.ban_ghi_id) dt_the
           from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id
           where h.ket_noi_id = k.id and d.sdt is null order by h.tin_cuoi_khach desc nulls last limit 100 loop
    select x into v_sdt from (
      select public.sdt_khach(k, r.hoi_thoai_id, t.noi_dung) x, t.luc from public.kh_tin_nhan t
      where t.hoi_thoai_id = r.hoi_thoai_id and t.chieu = 'vao' and t.noi_dung ~ '[0-9]'
      order by t.luc limit 20) s where x is not null order by luc limit 1;
    if v_sdt is not null then
      update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now() where id in (r.doi_tac_id, r.dt_the) and sdt is null;
      perform public.ghi_nk_tu_dong(k, r.hoi_thoai_id, r.doi_tac_id, 'tim_sdt', 'xong', v_sdt || ' (quét lại tin cũ)');
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $$;

revoke execute on function public.nhat_ky_tu_dong(uuid, uuid, text, int), public.che_sdt(text) from public, anon;
grant execute on function public.nhat_ky_tu_dong(uuid, uuid, text, int) to authenticated;

commit;
