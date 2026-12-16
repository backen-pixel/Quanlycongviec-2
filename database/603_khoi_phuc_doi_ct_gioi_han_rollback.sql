-- DOI-AI
-- Lui 603: trả 2 hàm về đúng thân bản mới nhất trước 603 (chép nguyên từ file chủ), bỏ hàm mới, xoá dòng schema_migrations.
-- Chạy SAU khi lui các file số lớn hơn (nếu có). Quyền ghi lại tường minh như bản gốc.
begin;

-- doi_cong_ty_crm_gan_nhat: thân 572_doi_cong_ty_crm.sql
create or replace function public.doi_cong_ty_crm_gan_nhat(p_the uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', h.id, 'tu', (select ten from public.cong_ty where id = h.tu_cong_ty_id),
    'den', (select ten from public.cong_ty where id = h.den_cong_ty_id), 'ly_do', h.ly_do, 'luc', h.luc,
    'nguoi', (select ho_ten from public.nhan_vien where id = h.nguoi_id), 'chung_tu_huy', jsonb_array_length(h.chung_tu),
    'khoi_phuc_duoc', h.nguoi_id = public.toi() or public.duoc_doi_cong_ty_crm(p_the))
  from public.ban_ghi b join lateral (select * from public.ban_ghi_chuyen_ct x where x.ban_ghi_id = b.id order by x.luc desc limit 1) h on true
  where b.id = p_the and h.khoi_phuc_luc is null and b.cong_ty_id = h.den_cong_ty_id and public.co_quyen_ban_ghi(p_the, 'xem')
$$;
revoke execute on function public.doi_cong_ty_crm_gan_nhat(uuid) from public, anon;
grant execute on function public.doi_cong_ty_crm_gan_nhat(uuid) to authenticated;

-- khoi_phuc_doi_cong_ty_crm: thân 578_doi_cong_ty_crm_sua_soat.sql
CREATE OR REPLACE FUNCTION public.khoi_phuc_doi_cong_ty_crm(p_the uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; h public.ban_ghi_chuyen_ct; cu public.cong_ty; moi public.cong_ty; v_ly text := trim(coalesce(p_ly_do, ''));
  v_toi uuid := public.toi(); v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_so int; v_pt uuid; v_pb uuid; v_kv uuid; v_dt uuid; v_buoc uuid; x jsonb; n uuid; v_tra jsonb := '[]';
begin
  select * into b from public.ban_ghi where id = p_the for update;
  select * into h from public.ban_ghi_chuyen_ct where ban_ghi_id = p_the order by luc desc limit 1;
  if b.id is null or h.id is null or not (h.nguoi_id = v_toi or public.duoc_doi_cong_ty_crm(p_the)) then
    raise exception 'Chỉ người đã đổi, người quản lý thẻ hoặc quản trị mới khôi phục' using errcode = '42501';
  end if;
  if h.khoi_phuc_luc is not null or b.cong_ty_id <> h.den_cong_ty_id or b.da_xoa_luc is not null then
    raise exception 'Không có lần đổi công ty nào để khôi phục';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do khôi phục'; end if;
  select * into cu from public.cong_ty where id = h.tu_cong_ty_id;
  select * into moi from public.cong_ty where id = h.den_cong_ty_id;
  if exists (select 1 from public.chung_tu where ban_ghi_id = p_the and cong_ty_id = h.den_cong_ty_id and trang_thai not in ('tu_choi', 'huy')) then
    raise exception 'Công ty "%" đã lập báo giá / đơn / hoá đơn cho thẻ — huỷ trước khi khôi phục', moi.ten;
  end if;
  if public.da_thu_cua_the(p_the) > 0 then raise exception 'Thẻ đã có khoản thu ở công ty "%" — đảo trước khi khôi phục', moi.ten; end if;
  if exists (select 1 from public.luong_cho_duyet where ban_ghi_id = p_the and trang_thai = 'cho') then
    raise exception 'Thẻ đang chờ duyệt quy trình — duyệt hoặc từ chối xong rồi khôi phục';
  end if;

  v_kv := (h.truoc ->> 'khu_vuc_id')::uuid;
  if v_kv is not null and not exists (select 1 from public.khu_vuc where id = v_kv and dang_hoat_dong) then v_kv := null; end if;
  -- phụ trách cũ còn làm ở công ty cũ thì trả lại
  select tv.nhan_vien_id, coalesce((h.truoc ->> 'phong_ban_id')::uuid, tv.phong_ban_id) into v_pt, v_pb from public.thanh_vien tv
  where tv.nhan_vien_id = (h.truoc ->> 'phu_trach_id')::uuid and tv.cong_ty_id = cu.id and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)
  order by tv.tu_ngay desc limit 1;
  select id into v_dt from public.doi_tac where id = (h.truoc ->> 'doi_tac_id')::uuid;
  v_buoc := public.buoc_o_pipeline(b.buoc_id, public.pipeline_cua_loai(b.module_id, cu.id, v_kv, null));
  if v_buoc is null then raise exception 'Pipeline CRM của công ty "%" chưa có giai đoạn', cu.ten; end if;
  perform pg_advisory_xact_lock(hashtext(cu.id::text || b.module_id::text));
  v_so := case when not exists (select 1 from public.ban_ghi where cong_ty_id = cu.id and module_id = b.module_id and so = (h.truoc ->> 'so')::int)
               then (h.truoc ->> 'so')::int
               else coalesce((select max(so) from public.ban_ghi where cong_ty_id = cu.id and module_id = b.module_id), 0) + 1 end;

  -- chứng từ về trạng thái cũ (chỉ dòng còn đúng trạng thái 572 đặt); báo giá hết hạn về "Chấp nhận": cờ 515 cho đúng dòng đó
  for x in select * from jsonb_array_elements(h.chung_tu) loop
    perform set_config('app.bg_het_han', x ->> 'id', true);
    update public.chung_tu set trang_thai = x ->> 'trang_thai', cap_nhat_luc = now()
    where id = (x ->> 'id')::uuid and trang_thai = case loai when 'bao_gia' then 'tu_choi' else 'huy' end;
    if found then v_tra := v_tra || jsonb_build_array(x); end if;   -- 578 (M7)
  end loop;
  perform set_config('app.bg_het_han', '', true);
  -- 578 (M7): lý do (tab Lịch sử) kèm từng chứng từ được trả lại
  perform set_config('app.ly_do', left('Khôi phục đổi công ty ' || moi.ten || ' → ' || cu.ten || ': ' || v_ly
    || coalesce(' — chứng từ: ' || public.mo_ta_chung_tu_doi(v_tra, true), ''), 500), true);
  update public.ban_ghi set cong_ty_id = cu.id, so = v_so, khu_vuc_id = v_kv, phong_ban_id = v_pb, phu_trach_id = v_pt,
    buoc_id = v_buoc, doi_tac_id = v_dt, cap_nhat_luc = now()
  where id = p_the;
  -- dòng Theo dõi 572 thêm cho người đổi: bỏ (trigger 282 đã bỏ cờ chéo khi thẻ đổi công ty); 578 (C1): dòng sẵn có trả vai cũ
  if coalesce((h.truoc ->> 'them_cheo')::boolean, false) then
    delete from public.ban_ghi_nguoi where ban_ghi_id = p_the and nhan_vien_id = h.nguoi_id and vai = 'theo_doi';
  elsif h.truoc ->> 'vai_cu' is not null then
    update public.ban_ghi_nguoi set vai = h.truoc ->> 'vai_cu' where ban_ghi_id = p_the and nhan_vien_id = h.nguoi_id and vai = 'theo_doi';
  end if;
  update public.ban_ghi_chuyen_ct set khoi_phuc_luc = now(), khoi_phuc_boi = v_toi, ly_do_khoi_phuc = left(v_ly, 500) where id = h.id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ban_ghi_chuyen_cong_ty', p_the::text, 'UPDATE',
    jsonb_build_object('cong_ty_id', moi.id, 'so', b.so, 'doi_tac_id', b.doi_tac_id, 'phu_trach_id', b.phu_trach_id),
    jsonb_build_object('cong_ty_id', cu.id, 'so', v_so, 'doi_tac_id', v_dt, 'phu_trach_id', v_pt, 'khoi_phuc', h.id),
    moi.id, b.he_sinh_thai_id, left(v_ly, 500));
  foreach n in array array(select distinct y from unnest(array[h.nguoi_id, v_pt, b.phu_trach_id]) y where y is not null) loop
    continue when n = v_toi;
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, left('Thẻ về lại ' || cu.ten || ' (khôi phục đổi công ty từ ' || moi.ten || '): '
      || b.tieu_de || ' — lý do: ' || v_ly, 500), p_the);
  end loop;
end $$;
revoke execute on function public.khoi_phuc_doi_cong_ty_crm(uuid, text) from public, anon;
grant execute on function public.khoi_phuc_doi_cong_ty_crm(uuid, text) to authenticated;

drop function public.chan_khoi_phuc_doi_ct_crm(uuid);
drop trigger doi_ct_lam_viec on public.ban_ghi_viec;
drop trigger doi_ct_sua_viec on public.ban_ghi_viec;
drop trigger doi_ct_lam_tep on public.ban_ghi_tep;
drop trigger doi_ct_sua_tep on public.ban_ghi_tep;
drop trigger doi_ct_lam_binh_luan on public.ban_ghi_binh_luan;
drop trigger doi_ct_sua_binh_luan on public.ban_ghi_binh_luan;
drop trigger doi_ct_lam_cham_soc on public.ban_ghi_cham_soc;
drop trigger doi_ct_sua_cham_soc on public.ban_ghi_cham_soc;
drop trigger doi_ct_lam_phat_sinh on public.ban_ghi_phat_sinh;
drop trigger doi_ct_sua_phat_sinh on public.ban_ghi_phat_sinh;
drop trigger doi_ct_lam_dong on public.ban_ghi_dong;
drop trigger doi_ct_sua_dong on public.ban_ghi_dong;
drop function public.danh_dau_lam_sau_doi_ct();
drop table public.ban_ghi_chuyen_ct_da_lam;

delete from public.schema_migrations where ten = '603_khoi_phuc_doi_ct_gioi_han';

commit;
