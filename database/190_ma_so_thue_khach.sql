-- 190: MÃ SỐ THUẾ + TÊN CÔNG TY CỦA KHÁCH (docs/16 nhánh III) — doi_tac.ma_so_thue, doi_tac.ten_cong_ty; sửa ở trang Khách hàng,
--   in trên báo giá / đơn / hoá đơn (191). MST: 10 số, 10 số-3 số (chi nhánh) hoặc 12 số (MST cá nhân = số định danh).
--   luu_doi_tac, chi_tiet_doi_tac: dựng lại từ thân đang chạy (029 / 070), chỉ thêm hai cột. Quyền giữ nguyên (sua_duoc_doi_tac).
--   Hoàn tác: 190_ma_so_thue_khach_rollback.sql.
begin;

alter table public.doi_tac
  add column ma_so_thue text check (ma_so_thue ~ '^([0-9]{10}(-[0-9]{3})?|[0-9]{12})$'),
  add column ten_cong_ty text check (length(trim(ten_cong_ty)) between 1 and 200);

CREATE OR REPLACE FUNCTION public.luu_doi_tac(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare c public.cong_ty; d public.doi_tac; v_id uuid := p_id;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  if not found then raise exception 'Không có công ty này'; end if;
  d := jsonb_populate_record(null::public.doi_tac, p_du_lieu);
  if v_id is null then
    if not (c.he_sinh_thai_id in (select public.hst_toi_quan_tri()) or public.dang_lam_o(p_cong_ty)) then
      raise exception 'Không thuộc công ty này' using errcode = '42501';
    end if;
    insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi, ma_so_thue, ten_cong_ty)
    values (c.he_sinh_thai_id, p_cong_ty, coalesce(d.loai, 'khach'), d.ten, public.chuan_sdt(d.sdt), d.email, d.dia_chi, d.ghi_chu,
            coalesce(d.nguon, 'nhap_tay'), public.toi(), nullif(trim(d.ma_so_thue), ''), nullif(trim(d.ten_cong_ty), ''))
    returning id into v_id;
  else
    if not public.sua_duoc_doi_tac(v_id) then raise exception 'Không có quyền sửa khách này' using errcode = '42501'; end if;
    update public.doi_tac set loai = coalesce(d.loai, loai), ten = coalesce(d.ten, ten),
      sdt = case when p_du_lieu ? 'sdt' then public.chuan_sdt(d.sdt) else sdt end,
      email = case when p_du_lieu ? 'email' then d.email else email end,
      dia_chi = case when p_du_lieu ? 'dia_chi' then d.dia_chi else dia_chi end,
      ghi_chu = case when p_du_lieu ? 'ghi_chu' then d.ghi_chu else ghi_chu end,
      ma_so_thue = case when p_du_lieu ? 'ma_so_thue' then nullif(trim(d.ma_so_thue), '') else ma_so_thue end,
      ten_cong_ty = case when p_du_lieu ? 'ten_cong_ty' then nullif(trim(d.ten_cong_ty), '') else ten_cong_ty end,
      cap_nhat_luc = now()
    where id = v_id and cong_ty_id = p_cong_ty;
    if not found then raise exception 'Khách không thuộc công ty này'; end if;
  end if;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.chi_tiet_doi_tac(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare d public.doi_tac;
begin
  select * into d from public.doi_tac where id = p_id;
  if not found or not public.xem_duoc_doi_tac(p_id) then return null; end if;
  return jsonb_build_object(
    'khach', jsonb_build_object('id', d.id, 'cong_ty_id', d.cong_ty_id, 'loai', d.loai, 'ten', d.ten, 'sdt', d.sdt, 'email', d.email,
      'dia_chi', d.dia_chi, 'ghi_chu', d.ghi_chu, 'ma_so_thue', d.ma_so_thue, 'ten_cong_ty', d.ten_cong_ty, 'nguon', d.nguon, 'tao_luc', d.tao_luc, 'cap_nhat_luc', d.cap_nhat_luc,
      'kenh', coalesce((select jsonb_agg(jsonb_build_object('kenh', k.kenh, 'ten_hien_thi', k.ten_hien_thi)) from public.doi_tac_kenh k where k.doi_tac_id = d.id), '[]')),
    'duoc_sua', public.sua_duoc_doi_tac(d.id),
    'the', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'module_ma', m.ma, 'module_ten', m.ten,
              'buoc', bu.ten, 'loai', bu.loai, 'nhom', bu.nhom, 'phu_trach', nv.ho_ten, 'tao_luc', b.tao_luc, 'ket_thuc_luc', b.ket_thuc_luc)
              order by b.tao_luc desc)
            from public.ban_ghi b join public.module m on m.id = b.module_id
            left join public.module_buoc bu on bu.id = b.buoc_id left join public.nhan_vien nv on nv.id = b.phu_trach_id
            where b.doi_tac_id = d.id and public.co_quyen_ban_ghi(b.id, 'xem')), '[]'),
    'an_the', (select count(*) from public.ban_ghi b where b.doi_tac_id = d.id and not public.co_quyen_ban_ghi(b.id, 'xem')),
    'hoi_thoai', coalesce((select jsonb_agg(jsonb_build_object('id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ban_ghi_id', h.ban_ghi_id,
              'module_ma', (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = h.ban_ghi_id),
              'tin_cuoi_luc', h.tin_cuoi_luc, 'tin_cuoi_khach', h.tin_cuoi_khach,
              'so_tin', (select count(*) from public.kh_tin_nhan t where t.hoi_thoai_id = h.id)) order by h.tin_cuoi_luc desc nulls last)
            from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
            where (h.doi_tac_id = d.id or h.ban_ghi_id in (select b.id from public.ban_ghi b where b.doi_tac_id = d.id))
              and public.quyen_hoi_thoai(h.id, 'xem')), '[]'),
    'trung', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'ten', x.ten, 'sdt', x.sdt, 'nguon', x.nguon, 'tao_luc', x.tao_luc,
              'so_the', (select count(*) from public.ban_ghi b where b.doi_tac_id = x.id and public.co_quyen_ban_ghi(b.id, 'xem'))) order by x.tao_luc)
            from public.doi_tac x
            where x.cong_ty_id = d.cong_ty_id and x.id <> d.id and public.sdt9(x.sdt) = public.sdt9(d.sdt) and public.xem_duoc_doi_tac(x.id)), '[]'));
end $function$;

insert into public.schema_migrations (ten) values ('190_ma_so_thue_khach');
commit;
