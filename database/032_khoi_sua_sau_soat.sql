-- 032: sửa sau soát rủi ro 031 (031 đã áp lên DB thật nên sửa bằng migration mới, không sửa 031)
--   1. dat_khoi: khoá theo HST (hai quản trị sửa cùng lúc không để lại module thừa); không gỡ được đơn vị Marketing chung
--      hay module Marketing khỏi khối chung (webhook / thẻ lead sẽ hỏng).
--   2. cong_ty_nhan_lead: chỉ trả danh sách khi thẻ nguồn thuộc đơn vị chung (khỏi lộ tên mọi công ty cho người ở công ty thường).
--   3. chuyen_lead_cong_ty: dùng lại khách theo SĐT chỉ khi là KHÁCH (không gắn nhầm vào nhà cung cấp).
begin;

create or replace function public.dat_khoi(p_khoi uuid, p_module uuid[], p_cong_ty uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.khoi;
begin
  select * into k from public.khoi where id = p_khoi;
  if not found then raise exception 'Không có khối này'; end if;
  perform public.kiem_quan_tri_hst(k.he_sinh_thai_id);
  perform pg_advisory_xact_lock(hashtext('khoi:' || k.he_sinh_thai_id::text));
  if k.loai = 'chung' then
    if p_module is not null and not exists (select 1 from unnest(p_module) x join public.module m on m.id = x and m.ma = 'marketing') then
      raise exception 'Khối chung phải giữ module Marketing (Trang Facebook / Zalo đổ lead vào đây)';
    end if;
    if p_cong_ty is not null and not exists (select 1 from unnest(p_cong_ty) x join public.cong_ty c on c.id = x and c.loai = 'chung') then
      raise exception 'Khối chung phải giữ đơn vị Marketing chung';
    end if;
  end if;
  if p_module is not null then
    if exists (select 1 from unnest(p_module) x where not exists (select 1 from public.module m where m.id = x and m.he_sinh_thai_id = k.he_sinh_thai_id)) then
      raise exception 'Module không thuộc hệ sinh thái này';
    end if;
    delete from public.khoi_module where khoi_id = p_khoi and not (module_id = any (p_module));
    insert into public.khoi_module select p_khoi, x, k.he_sinh_thai_id from unnest(p_module) x on conflict do nothing;
  end if;
  if p_cong_ty is not null then
    if exists (select 1 from unnest(p_cong_ty) x where not exists (
        select 1 from public.cong_ty c where c.id = x and c.he_sinh_thai_id = k.he_sinh_thai_id
          and (c.loai = 'cong_ty') = (k.loai = 'chuc_nang'))) then
      raise exception '%', case when k.loai = 'chung' then 'Khối chung chỉ gồm đơn vị Marketing chung — lead chia cho công ty bằng "Chuyển cho công ty"'
                                else 'Công ty không thuộc hệ sinh thái này (hoặc là đơn vị chung)' end;
    end if;
    delete from public.cong_ty_khoi where khoi_id = p_khoi and not (cong_ty_id = any (p_cong_ty));
    insert into public.cong_ty_khoi select x, p_khoi, k.he_sinh_thai_id from unnest(p_cong_ty) x on conflict do nothing;
  end if;
end $$;

create or replace function public.cong_ty_nhan_lead(p_ban_ghi uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
  from public.ban_ghi b
  join public.cong_ty nguon on nguon.id = b.cong_ty_id and nguon.loai = 'chung'
  join public.cong_ty c on c.he_sinh_thai_id = b.he_sinh_thai_id and c.loai = 'cong_ty' and c.dang_hoat_dong
  where b.id = p_ban_ghi and public.co_quyen_ban_ghi(p_ban_ghi, 'chot')
    and exists (select 1 from public.cong_ty_module cm join public.module m on m.id = cm.module_id and m.ma = 'crm' where cm.cong_ty_id = c.id)
$$;

-- như 031, sửa đúng một chỗ: tìm khách cũ theo SĐT có thêm loai = 'khach'
create or replace function public.chuyen_lead_cong_ty(p_ban_ghi uuid, p_cong_ty uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; nguon public.cong_ty; dich public.cong_ty; v_crm uuid; v_buoc uuid; v_thang uuid; v_dt uuid; d public.doi_tac; v_id uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'chot') then raise exception 'Cần quyền chốt thẻ này' using errcode = '42501'; end if;
  select * into nguon from public.cong_ty where id = b.cong_ty_id;
  if nguon.loai <> 'chung' then raise exception 'Chỉ chuyển được thẻ của đơn vị Marketing chung'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = p_ban_ghi and canh_id = 'chuyen_cong_ty') then
    raise exception 'Thẻ này đã chuyển cho công ty rồi';
  end if;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and loai = 'cong_ty' and dang_hoat_dong;
  if not found then raise exception 'Công ty nhận không hợp lệ'; end if;
  select m.id into v_crm from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = p_cong_ty
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'crm' and m.dang_hoat_dong;
  if v_crm is null then raise exception 'Công ty "%" không thuộc khối có CRM', dich.ten; end if;
  select id into v_buoc from public.module_buoc where module_id = v_crm and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  select id into v_thang from public.module_buoc where module_id = b.module_id and dang_hoat_dong and loai = 'thang' order by thu_tu limit 1;
  if v_thang is null then raise exception 'Module của thẻ chưa có giai đoạn thắng'; end if;

  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null then select id into v_dt from public.doi_tac where cong_ty_id = p_cong_ty and sdt = d.sdt and loai = 'khach' limit 1; end if;
    if v_dt is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi)
      values (dich.he_sinh_thai_id, p_cong_ty, 'khach', d.ten, d.sdt, d.email, d.dia_chi, d.ghi_chu, d.nguon, public.toi())
      returning id into v_dt;
    end if;
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || v_crm::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, han_chot, uu_tien, nguoi_tao, doi_tac_id)
  values (b.he_sinh_thai_id, p_cong_ty, v_crm, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = v_crm), 0) + 1,
          b.tieu_de, b.mo_ta, b.han_chot, b.uu_tien, public.toi(), v_dt)
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_ban_ghi, v_id, 'chuyen_cong_ty', null, 'tom_tat');
  perform public.chuyen_buoc(p_ban_ghi, v_thang, 'Chuyển cho ' || dich.ten);
  perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Lead mới từ Marketing: ' || left(b.tieu_de, 200), v_id)
  from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') x;
  return v_id;
end $$;

commit;
