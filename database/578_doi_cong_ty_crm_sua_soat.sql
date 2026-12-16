-- 578: SỬA 572 SAU SOÁT PR #29 (2 CHẶN) VÀ THỬ VAI VÒNG 16 (docs/nghien-cuu/thu-vai/vong-16/bao-cao-tong-hop.md M7).
--   C1: người Chịu trách nhiệm / Tham gia (đã có dòng thành viên) đổi công ty xong vẫn SỬA được thẻ ở công ty mới — 572 chỉ bật cờ chéo,
--       giữ nguyên vai. Sửa: dòng của người đổi về vai Theo dõi (chỉ xem); lưu vai cũ, khôi phục thì trả lại.
--   C2: công ty nhận có khách trùng SĐT → 572 gắn hồ sơ khách SẴN CÓ của công ty nhận, người đổi (Theo dõi chéo) đọc được hồ sơ đó.
--       Sửa: chỉ gắn khách sẵn có khi người đổi làm ở công ty nhận hoặc là quản trị HST; còn lại chép liên hệ khách thẻ đang mang
--       (người đổi chỉ thấy thứ mình đã có). Công ty nhận gộp khách trùng sau bằng chức năng gộp sẵn có.
--   M7: Lịch sử thẻ không ghi chứng từ bị huỷ / trả lại. Sửa: lý do của dòng đổi công ty / khôi phục (hiện ở tab Lịch sử) kèm từng chứng từ
--       "BG-00047 Đã gửi → Từ chối".
--   Thân doi_cong_ty_crm, khoi_phuc_doi_cong_ty_crm chép từ 572; các khối mới ghi "578". SIẾT (C1, C2), không mở thêm gì.
--   Không sửa 5 hàm chung, gop_doi_tac. Hoàn tác: 578_doi_cong_ty_crm_sua_soat_rollback.sql (về thân 572).
begin;

-- 578 (M7): "BG-00047 Đã gửi → Từ chối, HD-00012 Chưa thu → Huỷ" từ danh sách [{id, trang_thai}] đã lưu lúc đổi
create function public.mo_ta_chung_tu_doi(p_ds jsonb, p_khoi_phuc boolean) returns text
language sql stable security definer set search_path = '' as $$
  select string_agg(public.ma_chung_tu(c.loai, c.so, c.phien_ban) || ' '
    || case when p_khoi_phuc then t.huy else t.cu end || ' → ' || case when p_khoi_phuc then t.cu else t.huy end, ', ' order by c.loai, c.so)
  from jsonb_array_elements(p_ds) x join public.chung_tu c on c.id = (x ->> 'id')::uuid
  cross join lateral (select
    case x ->> 'trang_thai' when 'nhap' then 'Nháp' when 'da_gui' then 'Đã gửi' when 'chap_nhan' then 'Chấp nhận' when 'moi' then 'Mới'
      when 'dang_lam' then 'Đang làm' when 'hoan_thanh' then 'Hoàn thành' when 'chua_thu' then 'Chưa thu' when 'thu_mot_phan' then 'Thu một phần'
      when 'da_thu' then 'Đã thu' else x ->> 'trang_thai' end as cu,
    case c.loai when 'bao_gia' then 'Từ chối' else 'Huỷ' end as huy) t
$$;
revoke all on function public.mo_ta_chung_tu_doi(jsonb, boolean) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.doi_cong_ty_crm(p_the uuid, p_cong_ty uuid, p_khu_vuc uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; cu public.cong_ty; dich public.cong_ty; d public.doi_tac; v_ly text := trim(coalesce(p_ly_do, ''));
  v_toi uuid := public.toi(); v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_nv uuid; v_pb uuid; v_dt uuid; v_buoc uuid; v_so int; v_ct jsonb; v_cheo boolean := false; v_id uuid; n uuid; v_vai_cu text;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- không có thẻ và không có quyền báo cùng một câu: người ngoài không dò được thẻ
  if b.id is null or not public.duoc_doi_cong_ty_crm(p_the) then
    raise exception 'Chỉ người phụ trách, người Chịu trách nhiệm hoặc quản lý của thẻ mới đổi công ty' using errcode = '42501';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi công ty'; end if;
  select * into cu from public.cong_ty where id = b.cong_ty_id;
  select c.* into dich from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = b.module_id
  where c.id = p_cong_ty and c.he_sinh_thai_id = b.he_sinh_thai_id and c.dang_hoat_dong;
  if dich.id is null then raise exception 'Công ty nhận không hợp lệ hoặc chưa dùng CRM'; end if;
  if dich.id = b.cong_ty_id then raise exception 'Thẻ đang ở công ty này'; end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = dich.id and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty "%"', dich.ten;
  end if;
  if exists (select 1 from public.luong_cho_duyet where ban_ghi_id = p_the and trang_thai = 'cho') then
    raise exception 'Thẻ đang chờ duyệt quy trình — duyệt hoặc từ chối xong rồi đổi';
  end if;
  if public.da_thu_cua_the(p_the) > 0 then
    raise exception 'Deal đã thu tiền của khách ở "%" — đảo khoản thu (hoàn / chuyển tiền) trước khi đổi công ty', cu.ten;
  end if;

  -- phụ trách ở công ty nhận: chính người đổi nếu đang làm ở đó
  select tv.nhan_vien_id, tv.phong_ban_id into v_nv, v_pb from public.thanh_vien tv
  where tv.nhan_vien_id = v_toi and tv.cong_ty_id = dich.id and tv.tu_ngay <= v_hom and (tv.den_ngay is null or tv.den_ngay >= v_hom)
  order by tv.tu_ngay desc limit 1;
  -- khách: công ty nhận có khách cùng SĐT (9 số cuối) thì gắn, chưa có thì chép liên hệ; khách cũ ở lại (như chuyen_cong_ty_the)
  -- 578 (C2): chỉ gắn hồ sơ sẵn có khi người đổi làm ở công ty nhận / là quản trị HST — người ngoài không đọc được hồ sơ của công ty nhận
  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null and (v_nv is not null or b.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
      select x.id into v_dt from public.doi_tac x
      where x.cong_ty_id = dich.id and x.loai = d.loai and x.sdt is not null and public.sdt9(x.sdt) = public.sdt9(d.sdt) order by x.tao_luc limit 1;
    end if;
    if v_dt is null then
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, nguon, ma_so_thue, ten_cong_ty, tao_boi)
      values (b.he_sinh_thai_id, dich.id, d.loai, d.ten, d.sdt, d.email, d.dia_chi, d.nguon, d.ma_so_thue, d.ten_cong_ty, v_toi)
      returning id into v_dt;
    end if;
  end if;
  v_buoc := public.buoc_o_pipeline(b.buoc_id, public.pipeline_cua_loai(b.module_id, dich.id, p_khu_vuc, null));
  if v_buoc is null then raise exception 'Pipeline CRM của công ty "%" chưa có giai đoạn', dich.ten; end if;

  -- chứng từ của công ty cũ còn mở: huỷ (báo giá → Từ chối), lưu trạng thái cũ để khôi phục. Số chứng từ là của công ty cũ — ở lại đó.
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'trang_thai', trang_thai)), '[]') into v_ct from public.chung_tu
  where ban_ghi_id = p_the and cong_ty_id = b.cong_ty_id and trang_thai not in ('tu_choi', 'huy');
  -- 578 (M7): lý do (tab Lịch sử) kèm từng chứng từ bị huỷ
  perform set_config('app.ly_do', left('Đổi công ty ' || cu.ten || ' → ' || dich.ten || ': ' || v_ly
    || coalesce(' — chứng từ: ' || public.mo_ta_chung_tu_doi(v_ct, false), ''), 500), true);
  update public.chung_tu set trang_thai = case loai when 'bao_gia' then 'tu_choi' else 'huy' end, cap_nhat_luc = now()
  where id in (select (x ->> 'id')::uuid from jsonb_array_elements(v_ct) x);

  perform pg_advisory_xact_lock(hashtext(dich.id::text || b.module_id::text));
  v_so := coalesce((select max(so) from public.ban_ghi where cong_ty_id = dich.id and module_id = b.module_id), 0) + 1;
  update public.ban_ghi set cong_ty_id = dich.id, so = v_so, khu_vuc_id = p_khu_vuc, phong_ban_id = v_pb, phu_trach_id = v_nv,
    buoc_id = v_buoc, doi_tac_id = v_dt, cap_nhat_luc = now()
  where id = p_the;
  -- người đổi không làm ở công ty nhận: giữ xem thẻ (Theo dõi, dòng chéo 282) để còn khôi phục. Quản trị HST xem được sẵn.
  if v_nv is null and b.he_sinh_thai_id not in (select public.hst_toi_quan_tri()) then
    select vai into v_vai_cu from public.ban_ghi_nguoi where ban_ghi_id = p_the and nhan_vien_id = v_toi;
    v_cheo := v_vai_cu is null;
    -- 578 (C1): dòng sẵn có (Chịu trách nhiệm / Tham gia…) cũng hạ về Theo dõi — chỉ xem ở công ty nhận; vai cũ lưu để khôi phục
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, cheo) values (p_the, v_toi, 'theo_doi', true)
    on conflict (ban_ghi_id, nhan_vien_id) do update set cheo = true, vai = 'theo_doi';
  end if;

  insert into public.ban_ghi_chuyen_ct (he_sinh_thai_id, ban_ghi_id, tu_cong_ty_id, den_cong_ty_id, ly_do, truoc, chung_tu, nguoi_id)
  values (b.he_sinh_thai_id, p_the, b.cong_ty_id, dich.id, left(v_ly, 500),
    jsonb_build_object('so', b.so, 'khu_vuc_id', b.khu_vuc_id, 'phong_ban_id', b.phong_ban_id, 'phu_trach_id', b.phu_trach_id,
                       'doi_tac_id', b.doi_tac_id, 'them_cheo', v_cheo, 'vai_cu', v_vai_cu), v_ct, v_toi)
  returning id into v_id;
  -- dòng nhật ký cho công ty cũ (dòng UPDATE của trigger ghi theo công ty mới)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ban_ghi_chuyen_cong_ty', p_the::text, 'UPDATE',
    jsonb_build_object('cong_ty_id', b.cong_ty_id, 'so', b.so, 'doi_tac_id', b.doi_tac_id, 'phu_trach_id', b.phu_trach_id),
    jsonb_build_object('cong_ty_id', dich.id, 'so', v_so, 'doi_tac_id', v_dt, 'phu_trach_id', v_nv, 'chung_tu_huy', jsonb_array_length(v_ct)),
    b.cong_ty_id, b.he_sinh_thai_id, left(v_ly, 500));

  -- báo: chưa phụ trách → quản lý CRM (466) / quản trị công ty nhận; phụ trách cũ (nếu không phải người đổi)
  foreach n in array array(select distinct x from unnest(
      case when v_nv is null then array(select public.nguoi_quan_ly_module(dich.id, 'crm')) || array(select public.nguoi_theo_vai(dich.id, 'quan_tri'))
           else '{}'::uuid[] end || array[b.phu_trach_id]) x where x is not null) loop
    continue when n = v_toi;
    perform public.gui_thong_bao(b.he_sinh_thai_id, n, left('Thẻ đổi công ty ' || cu.ten || ' → ' || dich.ten || ': ' || b.tieu_de
      || ' — lý do: ' || v_ly || case when jsonb_array_length(v_ct) > 0 then ' — ' || jsonb_array_length(v_ct) || ' chứng từ ở công ty cũ đã huỷ' else '' end, 500), p_the);
  end loop;
  return v_id;
end $$;
revoke all on function public.doi_cong_ty_crm(uuid, uuid, uuid, text) from public, anon;
grant execute on function public.doi_cong_ty_crm(uuid, uuid, uuid, text) to authenticated;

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
revoke all on function public.khoi_phuc_doi_cong_ty_crm(uuid, text) from public, anon;
grant execute on function public.khoi_phuc_doi_cong_ty_crm(uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('578_doi_cong_ty_crm_sua_soat');
commit;
