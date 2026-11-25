-- Hoàn tác 075: tao_ban_ghi về bản 054; bỏ hàm, cột ban_ghi.truong (MẤT giá trị trường của thẻ), bảng module_truong.
begin;

-- như 015, thêm: chưa có hạn + giai đoạn có han_ngay → han_chot = hôm nay VN + han_ngay
create or replace function public.tao_ban_ghi(p_cong_ty uuid, p_module uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  m public.module; c public.cong_ty; r public.ban_ghi; v_buoc public.module_buoc; v_gia numeric; v_id uuid;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  select * into m from public.module where id = p_module and he_sinh_thai_id = c.he_sinh_thai_id and dang_hoat_dong;
  if not found or not exists (select 1 from public.quyen where module = m.ma) then raise exception 'Không có module này'; end if;
  r := jsonb_populate_record(null::public.ban_ghi, p_du_lieu);
  if (p_du_lieu ->> 'buoc_id') is not null then
    select * into v_buoc from public.module_buoc where id = r.buoc_id and module_id = m.id and dang_hoat_dong and loai in ('bat_dau', 'thuong');
  else
    select * into v_buoc from public.module_buoc where module_id = m.id and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  end if;
  if v_buoc.id is null then raise exception 'Giai đoạn không hợp lệ (không tạo thẳng vào giai đoạn kết thúc)'; end if;
  if r.han_chot is null and v_buoc.han_ngay is not null then
    r.han_chot := (now() at time zone 'Asia/Ho_Chi_Minh')::date + v_buoc.han_ngay;
  end if;

  r.phu_trach_id := case when p_du_lieu ? 'phu_trach_id' then r.phu_trach_id else public.toi() end;
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, true) p;
  if not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.tao', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền tạo bản ghi ở vị trí này' using errcode = '42501';
  end if;
  v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
  if v_gia is not null and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.xem_nhay_cam', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền nhập giá trị tiền' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || p_module::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao)
  values (c.he_sinh_thai_id, p_cong_ty, m.id, v_buoc.id,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = m.id), 0) + 1,
          r.tieu_de, r.mo_ta, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, r.han_chot, coalesce(r.uu_tien, 'thuong'), public.toi())
  returning id into v_id;
  -- người tạo khác người phụ trách vẫn theo dõi được (phạm vi "tham_gia")
  if public.toi() is distinct from r.phu_trach_id and public.toi() is not null then
    insert into public.ban_ghi_nguoi values (v_id, public.toi(), 'theo_doi');
  end if;
  if v_gia is not null then insert into public.ban_ghi_nhay_cam values (v_id, v_gia); end if;
  return v_id;
end $$;

drop function public.dat_truong_ban_ghi(uuid, jsonb);
drop function public.luu_module_truong(uuid, jsonb);
drop function public.chuan_truong(uuid, jsonb, jsonb, boolean);
alter table public.ban_ghi drop column truong;
drop table public.module_truong;

delete from public.schema_migrations where ten = '075_truong_tu_them';
commit;
