-- 111: tao_the_san_xuat (130) chọn cột bắt đầu qua buoc_bat_dau (110) — đúng pipeline công ty / khu vực.
begin;

CREATE OR REPLACE FUNCTION public.tao_the_san_xuat(p_deal uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để tạo thẻ Sản xuất' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  select m.id into v_sx from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = b.cong_ty_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty chưa dùng module Sản xuất'; end if;

  -- Quy trình đang chạy có đường nối CRM → Sản xuất: đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  select pb.id, c into v_pb, v_canh
  from public.luong l
  join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
  cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
  cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
  cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
  where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
    and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
    and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
    -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
    and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
  order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
  limit 1;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    return v_id;
  end if;

  select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = b.cong_ty_id
    and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  if found then v_pt := b.phu_trach_id; end if;   -- người phụ trách deal đã nghỉ → "chưa giao"
  -- 111: cột bắt đầu theo pipeline của công ty / khu vực thẻ Sản xuất (110), không lấy bat_dau đầu tiên của module
  v_buoc := public.buoc_bat_dau(v_sx, b.cong_ty_id, tv.khu_vuc_id);
  if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
  perform pg_advisory_xact_lock(hashtext(b.cong_ty_id::text || v_sx::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id)
  values (b.he_sinh_thai_id, b.cong_ty_id, v_sx, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = b.cong_ty_id and module_id = v_sx), 0) + 1,
          b.tieu_de, b.mo_ta, v_pt, tv.phong_ban_id, tv.khu_vuc_id, b.han_chot, b.uu_tien, coalesce(public.toi(), b.nguoi_tao), b.doi_tac_id)
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
  perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
    'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — tạo từ ' || public.nhan_ban_ghi(b), v_id);
  return v_id;
end $function$;

insert into public.schema_migrations (ten) values ('111_the_san_xuat_theo_pipeline');
commit;
