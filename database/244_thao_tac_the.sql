-- 244: THAO TÁC THẺ — điều kiện trước khi thành Deal, chuyển thẻ sang công ty khác, xoá thẻ kèm lý do + chặn SĐT (theo QLCV1 LeadDetail).
--   Thân chuyen_buoc / pham_vi_ban_ghi / nhac_han_crm dựng lại từ bản đang chạy trên DB dev (sau 241).
--   A. Điều kiện sang Deal (QLCV1 convert modal): module.dieu_kien_deal ⊂ {khach, sdt, dia_chi, khu_vuc, phu_trach}, mặc định rỗng
--      (không đổi hành vi). dat_dieu_kien_deal: chỉ quản trị HST. chuyen_buoc: thẻ đang ở nhóm lead mà đích (hoặc cột tự chuyển của đích)
--      thuộc deal / khách → thiếu điều kiện nào thì báo lỗi liệt kê. kiem_dieu_kien_deal(p_the): giao diện hỏi trước để mở hộp "còn thiếu".
--   B. chuyen_cong_ty_the(p_the, p_cong_ty, p_khu_vuc, p_phu_trach, p_ly_do): quản trị HST, hoặc người có quyền SỬA thẻ ở công ty cũ
--      VÀ quyền "<ma>.sua" tại vị trí mới ở công ty nhận (pham_vi_ban_ghi, như sua_ban_ghi kiểm vị trí mới). Công ty nhận: cùng HST,
--      đang hoạt động, đã dùng module (cong_ty_module). Đổi cong_ty / số thẻ / khu vực / phòng ban / phụ trách; giai đoạn ở pipeline chỗ mới
--      như dua_the_ve_pipeline (cùng mã chuẩn > cùng nhóm + loại > cùng nhóm > bắt đầu). Khách (khoá ngoại bắt khách cùng công ty với thẻ):
--      công ty nhận có khách cùng 9 số cuối SĐT thì gắn khách đó, không thì CHÉP thông tin liên hệ (không chép ghi chú nội bộ) — khách cũ
--      giữ nguyên ở công ty cũ. Việc / tệp / bình luận / hội thoại đi theo thẻ (gắn theo id thẻ). Chặn khi thẻ đã có chứng từ (chứng từ
--      gắn công ty cũ) hoặc đang chờ duyệt quy trình. Nhật ký: dòng UPDATE của trigger (công ty mới, có lý do) + một dòng
--      'ban_ghi_chuyen_cong_ty' cho công ty cũ. cong_ty_nhan_the(p_the): công ty chọn được cho hộp chuyển.
--   C. Xoá thẻ (không xoá cứng): ban_ghi.da_xoa_luc / da_xoa_boi / ly_do_xoa. xoa_the(p_the, p_ly_do, p_chan_sdt): cần quyền chốt thẻ
--      (quản trị HST luôn có). pham_vi_ban_ghi coi thẻ đã xoá là ngoài phạm vi của mọi người → ẩn khỏi ds_ban_ghi (Kanban / danh sách),
--      ô tìm /ban-ghi/tim (RLS ban_ghi), báo cáo theo phạm vi, việc của tôi, khối con; nhac_han_crm bỏ thẻ đã xoá.
--      Gỡ hội thoại khỏi thẻ đã xoá (tin sau của khách tạo lead mới nếu SĐT không bị chặn). p_chan_sdt: thêm SĐT khách vào sdt_chan (072).
--      the_da_xoa(p_the): quản trị HST mở thẻ đã xoá bằng link (banner "Đã xoá"); khoi_phuc_the(p_the): quản trị HST khôi phục.
--   Hoàn tác: 244_thao_tac_the_rollback.sql.
begin;

-- ── Cột ──
alter table public.module add column dieu_kien_deal text[] not null default '{}'
  constraint module_dieu_kien_deal_check check (dieu_kien_deal <@ array['khach', 'sdt', 'dia_chi', 'khu_vuc', 'phu_trach']);

alter table public.ban_ghi
  add column da_xoa_luc timestamptz,
  add column da_xoa_boi uuid references public.nhan_vien(id) on delete set null,
  add column ly_do_xoa text constraint ban_ghi_ly_do_xoa_check check (length(ly_do_xoa) <= 500);
-- pham_vi_ban_ghi hỏi "thẻ này đã xoá chưa" ở mọi lần kiểm: chỉ mục riêng phần nhỏ (thẻ đã xoá)
create index ban_ghi_da_xoa_idx on public.ban_ghi (id) where da_xoa_luc is not null;

-- ═════════════ A. Điều kiện sang Deal ═════════════
-- Điều kiện còn thiếu của thẻ, theo thứ tự module đặt (nội bộ, không kiểm quyền)
create function public.thieu_dieu_kien_deal(p_the uuid) returns text[]
language sql stable security definer set search_path = '' as $$
  select coalesce(array_agg(u.x order by u.i), '{}')
  from public.ban_ghi b
  join public.module m on m.id = b.module_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  cross join lateral unnest(m.dieu_kien_deal) with ordinality as u(x, i)
  where b.id = p_the and case u.x
    when 'khach' then b.doi_tac_id is null
    when 'sdt' then nullif(trim(d.sdt), '') is null
    when 'dia_chi' then nullif(trim(d.dia_chi), '') is null
    when 'khu_vuc' then b.khu_vuc_id is null
    when 'phu_trach' then b.phu_trach_id is null
    else false end
$$;

create function public.ten_dieu_kien_deal(p text[]) returns text
language sql immutable set search_path = '' as $$
  select string_agg(case u.x when 'khach' then 'gắn khách' when 'sdt' then 'SĐT khách' when 'dia_chi' then 'địa chỉ khách'
                             when 'khu_vuc' then 'khu vực' when 'phu_trach' then 'người phụ trách' else u.x end, ', ' order by u.i)
  from unnest(p) with ordinality as u(x, i)
$$;

-- Giao diện hỏi trước khi bấm "Sang Deal": { dieu_kien: [...], thieu: [...] }
create function public.kiem_dieu_kien_deal(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select jsonb_build_object('dieu_kien', to_jsonb(m.dieu_kien_deal), 'thieu', to_jsonb(public.thieu_dieu_kien_deal(p_the)))
          from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_the);
end $$;

create function public.dat_dieu_kien_deal(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or exists (select 1 from jsonb_array_elements(p_ds) x
      where jsonb_typeof(x) <> 'string' or x #>> '{}' not in ('khach', 'sdt', 'dia_chi', 'khu_vuc', 'phu_trach')) then
    raise exception 'Điều kiện không hợp lệ (khách, SĐT, địa chỉ, khu vực, phụ trách)';
  end if;
  update public.module set dieu_kien_deal = array(
    select k from unnest(array['khach', 'sdt', 'dia_chi', 'khu_vuc', 'phu_trach']) with ordinality as u(k, i) where p_ds ? k order by i)
  where id = p_module;
end $$;

-- ═════════════ B. Chuyển thẻ sang công ty khác ═════════════
-- Công ty chọn được trong hộp "Chuyển công ty": cùng HST, đang hoạt động, đã dùng module, khác công ty hiện tại, mình có quyền sửa ở đó
create function public.cong_ty_nhan_the(p_the uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
  from public.ban_ghi b
  join public.module m on m.id = b.module_id
  join public.cong_ty c on c.he_sinh_thai_id = b.he_sinh_thai_id and c.dang_hoat_dong and c.id <> b.cong_ty_id
  join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = b.module_id
  where b.id = p_the and public.co_quyen_ban_ghi(p_the, 'sua')
    and (b.he_sinh_thai_id in (select public.hst_toi_quan_tri()) or public.co_quyen(c.id, m.ma || '.sua'))
$$;

create function public.chuyen_cong_ty_the(p_the uuid, p_cong_ty uuid, p_khu_vuc uuid, p_phu_trach uuid, p_ly_do text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; m public.module; cu public.cong_ty; dich public.cong_ty; o public.module_buoc; d public.doi_tac;
  v_qt boolean; v_ly text := trim(coalesce(p_ly_do, '')); v_nv uuid; v_pb uuid; v_kv uuid; v_pl uuid; v_buoc uuid; v_dt uuid; v_khach text; v_so int;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- không có thẻ và không có quyền báo cùng một câu: người ngoài không dò được thẻ có tồn tại không
  if b.id is null then raise exception 'Không có quyền chuyển thẻ này' using errcode = '42501'; end if;
  v_qt := b.he_sinh_thai_id in (select public.hst_toi_quan_tri());
  if not v_qt and not public.co_quyen_ban_ghi(p_the, 'sua') then
    raise exception 'Không có quyền chuyển thẻ này' using errcode = '42501';
  end if;
  if b.da_xoa_luc is not null then raise exception 'Thẻ đã xoá — khôi phục rồi mới chuyển'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do chuyển công ty'; end if;
  select * into m from public.module where id = b.module_id;
  select * into cu from public.cong_ty where id = b.cong_ty_id;
  select * into dich from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = b.he_sinh_thai_id and dang_hoat_dong;
  if dich.id is null then raise exception 'Công ty nhận không hợp lệ'; end if;
  if dich.id = b.cong_ty_id then raise exception 'Thẻ đang ở công ty này'; end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = b.module_id) then
    raise exception 'Công ty "%" chưa dùng module %', dich.ten, m.ten;
  end if;
  if p_khu_vuc is not null and not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong) then
    raise exception 'Khu vực không thuộc công ty "%"', dich.ten;
  end if;
  -- phụ trách phải đang làm ở công ty nhận; khu vực / phòng ban bỏ trống thì lấy theo người đó (như tạo thẻ)
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into v_nv, v_pb, v_kv
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, p_phu_trach, null, p_khu_vuc, true) p;
  -- cách ly công ty: ngoài quản trị HST, phải có quyền sửa thẻ TẠI vị trí mới của công ty nhận
  if not v_qt and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.sua', p_the, v_nv, v_pb, v_kv) then
    raise exception 'Bạn không có quyền sửa thẻ ở công ty "%"', dich.ten using errcode = '42501';
  end if;
  if exists (select 1 from public.chung_tu where ban_ghi_id = p_the) then
    raise exception 'Thẻ đã có báo giá / đơn hàng / hoá đơn của công ty "%" — không chuyển công ty được', cu.ten;
  end if;
  if exists (select 1 from public.luong_cho_duyet where ban_ghi_id = p_the and trang_thai = 'cho') then
    raise exception 'Thẻ đang chờ duyệt quy trình — duyệt hoặc từ chối xong rồi chuyển';
  end if;
  -- giai đoạn ở pipeline của chỗ mới, như dua_the_ve_pipeline (238)
  v_pl := public.pipeline_cua(b.module_id, p_cong_ty, v_kv);
  select * into o from public.module_buoc where id = b.buoc_id;
  v_buoc := case when o.pipeline_id = v_pl then o.id else coalesce(
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.ma_chuan = o.ma_chuan limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.nhom is not distinct from o.nhom and n.loai = o.loai order by n.thu_tu limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.nhom is not distinct from o.nhom and n.loai <> 'huy' order by n.thu_tu limit 1),
    (select n.id from public.module_buoc n where n.pipeline_id = v_pl and n.dang_hoat_dong and n.loai = 'bat_dau' order by n.thu_tu limit 1)) end;
  if v_buoc is null then raise exception 'Pipeline của công ty "%" chưa có giai đoạn', dich.ten; end if;
  -- khách: gắn khách cùng SĐT (9 số cuối) ở công ty nhận, không có thì chép thông tin liên hệ; khách cũ ở lại công ty cũ
  if b.doi_tac_id is not null then
    select * into d from public.doi_tac where id = b.doi_tac_id;
    if d.sdt is not null then
      select x.id into v_dt from public.doi_tac x
      where x.cong_ty_id = p_cong_ty and x.loai = d.loai and x.sdt is not null and public.sdt9(x.sdt) = public.sdt9(d.sdt)
      order by x.tao_luc limit 1;
    end if;
    if v_dt is not null then v_khach := 'gan';
    else
      insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, nguon, ma_so_thue, ten_cong_ty, tao_boi)
      values (b.he_sinh_thai_id, p_cong_ty, d.loai, d.ten, d.sdt, d.email, d.dia_chi, d.nguon, d.ma_so_thue, d.ten_cong_ty, public.toi())
      returning id into v_dt;
      v_khach := 'chep';
    end if;
  end if;
  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || b.module_id::text));
  v_so := coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = b.module_id), 0) + 1;
  perform set_config('app.ly_do', left('Chuyển từ ' || cu.ten || ' sang ' || dich.ten || ': ' || v_ly, 500), true);
  update public.ban_ghi set cong_ty_id = p_cong_ty, so = v_so, khu_vuc_id = v_kv, phong_ban_id = v_pb, phu_trach_id = v_nv,
    buoc_id = v_buoc, doi_tac_id = v_dt, cap_nhat_luc = now()
  where id = p_the;
  -- dòng nhật ký cho công ty cũ (dòng UPDATE của trigger ghi theo công ty mới)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ban_ghi_chuyen_cong_ty', p_the::text, 'UPDATE',
    jsonb_build_object('cong_ty_id', b.cong_ty_id, 'so', b.so, 'doi_tac_id', b.doi_tac_id, 'phu_trach_id', b.phu_trach_id),
    jsonb_build_object('cong_ty_id', p_cong_ty, 'so', v_so, 'doi_tac_id', v_dt, 'phu_trach_id', v_nv, 'khach', v_khach),
    b.cong_ty_id, b.he_sinh_thai_id, left(v_ly, 500));
  -- chưa giao ai: báo quản lý công ty nhận (giao người thì trigger bao_doi_phu_trach đã báo người đó)
  if v_nv is null then
    perform public.gui_thong_bao(b.he_sinh_thai_id, y, 'Thẻ chuyển từ ' || cu.ten || ': ' || left(b.tieu_de, 200), p_the)
    from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y;
  end if;
  return jsonb_build_object('id', p_the, 'so', v_so, 'buoc_id', v_buoc, 'khach', v_khach);
end $$;

-- ═════════════ C. Xoá thẻ kèm lý do + chặn SĐT ═════════════
create function public.xoa_the(p_the uuid, p_ly_do text, p_chan_sdt boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_ly text := trim(coalesce(p_ly_do, '')); v_sdt text; v_chan boolean := false;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  -- thẻ đã xoá cũng rơi vào đây (pham_vi_ban_ghi coi là ngoài phạm vi)
  if b.id is null or not public.co_quyen_ban_ghi(p_the, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để xoá thẻ này' using errcode = '42501';
  end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do xoá thẻ'; end if;
  if coalesce(p_chan_sdt, false) then
    select public.chuan_sdt(x.sdt) into v_sdt from public.doi_tac x where x.id = b.doi_tac_id;
    if v_sdt is null or v_sdt !~ '^\+?[0-9]{8,15}$' or public.sdt9(v_sdt) is null then raise exception 'Khách của thẻ chưa có SĐT để chặn'; end if;
    -- như chan_sdt (072) nhưng người xoá thẻ không cần là quản trị HST; số đã chặn thì giữ ghi chú cũ
    insert into public.sdt_chan (he_sinh_thai_id, so9, sdt, ghi_chu, tao_boi)
    values (b.he_sinh_thai_id, public.sdt9(v_sdt), v_sdt, left('Xoá thẻ #' || b.so || ': ' || v_ly, 300), public.toi())
    on conflict (he_sinh_thai_id, so9) do nothing;
    v_chan := true;
  end if;
  perform set_config('app.ly_do', left('Xoá thẻ: ' || v_ly, 500), true);
  update public.ban_ghi set da_xoa_luc = now(), da_xoa_boi = public.toi(), ly_do_xoa = left(v_ly, 500), cap_nhat_luc = now() where id = p_the;
  -- tin sau của khách không đổ vào thẻ đã xoá (SĐT không bị chặn thì tạo lead mới như QLCV1)
  update public.kh_hoi_thoai set ban_ghi_id = null where ban_ghi_id = p_the;
  return jsonb_build_object('chan_sdt', v_chan);
end $$;

create function public.khoi_phuc_the(p_the uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_the for update;
  if b.id is null or b.he_sinh_thai_id not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái khôi phục được thẻ đã xoá' using errcode = '42501';
  end if;
  if b.da_xoa_luc is null then raise exception 'Thẻ này chưa bị xoá'; end if;
  perform set_config('app.ly_do', 'Khôi phục thẻ đã xoá', true);
  update public.ban_ghi set da_xoa_luc = null, da_xoa_boi = null, ly_do_xoa = null, cap_nhat_luc = now() where id = p_the;
end $$;

-- Quản trị HST mở thẻ đã xoá bằng link: cùng hình dạng chi_tiet_ban_ghi nhưng không có khối con / tiền; null nếu không đủ điều kiện
create function public.the_da_xoa(p_the uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select to_jsonb(b) || jsonb_build_object(
    'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = b.nguoi_tao),
    'da_xoa_boi_ten', (select ho_ten from public.nhan_vien where id = b.da_xoa_boi),
    'nguoi', '[]'::jsonb, 'lien_ket', '[]'::jsonb, 'cho_duyet', '[]'::jsonb, 'dong_thoi_gian', '[]'::jsonb,
    'quyen', jsonb_build_object('khoi_phuc', true))
  from public.ban_ghi b
  where b.id = p_the and b.da_xoa_luc is not null and b.he_sinh_thai_id in (select public.hst_toi_quan_tri())
$$;

-- ═════════════ Hàm dựng lại (thân đang chạy + đoạn 244) ═════════════
CREATE OR REPLACE FUNCTION public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  -- 244: thẻ đã xoá (da_xoa_luc) ngoài phạm vi của MỌI người, kể cả quản trị: ẩn khỏi danh sách, tìm, báo cáo, Kanban, khối con.
  --      Quản trị xem qua the_da_xoa, khôi phục qua khoi_phuc_the. p_ban_ghi null (thẻ đang tạo) không bị ảnh hưởng.
  select not exists (select 1 from public.ban_ghi x where x.id = p_ban_ghi and x.da_xoa_luc is not null) and (exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_phu_trach = toi.nhan_vien_id or case h.pv
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
                           or exists (select 1 from public.thanh_vien d
                                      where d.nhan_vien_id = p_phu_trach and d.cong_ty_id = p_cong_ty and d.quan_ly_id = toi.nhan_vien_id
                                        and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
        else false end)
  )
  )
$function$;

CREATE OR REPLACE FUNCTION public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; t public.module_buoc; v_loai_cu text; cu public.module_buoc; v_chan text; v_thieu text[];
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong
    and (b.buoc_id is null or pipeline_id = (select x.pipeline_id from public.module_buoc x where x.id = b.buoc_id));   -- 110: cùng pipeline
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  -- 180: tiến lên / chốt mà còn việc chặn chưa xong của giai đoạn đang đứng → không cho đi
  select * into cu from public.module_buoc where id = b.buoc_id;
  if d.loai <> 'huy' and (d.loai = 'thang' or d.thu_tu > cu.thu_tu) then
    select string_agg('"' || v.tieu_de || '"', ', ' order by v.tao_luc) into v_chan from public.ban_ghi_viec v
    where v.ban_ghi_id = p_id and v.chan_chuyen and v.xong_luc is null and coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan;
    if v_chan is not null then
      raise exception 'Chưa chuyển được sang "%": cần làm xong việc %', d.ten, v_chan;
    end if;
  end if;
  -- 241: trả thẻ về pipeline đứng trước (Deal → Lead, Khách → Deal) chỉ từ giai đoạn bật "Cho trả về"
  if cu.nhom is not null and d.nhom is not null and not cu.cho_tra_ve
     and (case d.nhom when 'lead' then 1 when 'deal' then 2 else 3 end) < (case cu.nhom when 'lead' then 1 when 'deal' then 2 else 3 end) then
    raise exception 'Giai đoạn "%" không cho trả thẻ về %', cu.ten, case d.nhom when 'lead' then 'Lead' else 'Deal' end;
  end if;
  -- 241: giai đoạn "Bắt đặt hạn khi vào" — thẻ chưa có hạn chót (và giai đoạn không tự đặt hạn theo số ngày) thì không cho vào
  if d.bat_han and b.han_chot is null and d.han_ngay is null then
    raise exception 'Giai đoạn "%" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', d.ten;
  end if;
  if d.chuyen_sang is not null then
    select * into t from public.module_buoc where pipeline_id = d.pipeline_id and dang_hoat_dong and nhom = d.chuyen_sang and loai <> 'huy'
    order by thu_tu limit 1;
    if t.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Cần quyền "Chốt / thắng" để chuyển sang %', t.ten using errcode = '42501';
    end if;
    if t.bat_han and b.han_chot is null and coalesce(d.han_ngay, t.han_ngay) is null then
      raise exception 'Giai đoạn "%" bắt đặt hạn: đặt hạn chót cho thẻ rồi mới chuyển', t.ten;
    end if;
  end if;
  -- 244: thẻ từ Lead sang Deal / Khách (thẳng, hoặc qua cột có cờ chuyển) phải đủ điều kiện module đặt (module.dieu_kien_deal)
  if cu.nhom = 'lead' and coalesce(t.nhom, d.nhom) in ('deal', 'khach') then
    v_thieu := public.thieu_dieu_kien_deal(p_id);
    if cardinality(v_thieu) > 0 then
      raise exception 'Chưa đủ điều kiện sang Deal — còn thiếu: %', public.ten_dieu_kien_deal(v_thieu);
    end if;
  end if;
  select loai into v_loai_cu from public.module_buoc where id = b.buoc_id;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ly_do_ket_thuc = case when d.loai = 'huy' then left(trim(p_ly_do), 500) end,   -- 181: mở lại / sang cột khác thì xoá
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then
      case when d.loai = 'thang' and v_loai_cu = 'thang' and b.ket_thuc_luc is not null then b.ket_thuc_luc else now() end end,
    han_chot = case when b.han_chot is null and d.han_ngay is not null
                    then (now() at time zone 'Asia/Ho_Chi_Minh')::date + d.han_ngay else b.han_chot end,
    chuyen_deal_luc = case when d.nhom in ('deal', 'khach') then coalesce(b.chuyen_deal_luc, now()) else b.chuyen_deal_luc end,
    chuyen_khach_luc = case when d.nhom = 'khach' then coalesce(b.chuyen_khach_luc, now()) else b.chuyen_khach_luc end
  where id = p_id;
  if t.id is not null then
    perform set_config('app.ly_do', 'Tự chuyển sang ' || case d.chuyen_sang when 'deal' then 'Deal' else 'Khách hàng' end
      || ' khi tới cột "' || d.ten || '"', true);
    update public.ban_ghi set buoc_id = t.id, cap_nhat_luc = now(), ly_do_ket_thuc = null,
      ket_thuc_luc = case when t.loai in ('thang', 'huy') then
        case when t.loai = 'thang' and d.loai = 'thang' and ket_thuc_luc is not null then ket_thuc_luc else now() end end,
      han_chot = case when han_chot is null and t.han_ngay is not null
                      then (now() at time zone 'Asia/Ho_Chi_Minh')::date + t.han_ngay else han_chot end,
      chuyen_deal_luc = coalesce(chuyen_deal_luc, now()),
      chuyen_khach_luc = case when t.nhom = 'khach' then coalesce(chuyen_khach_luc, now()) else chuyen_khach_luc end
    where id = p_id;
  end if;
end $function$;

CREATE OR REPLACE FUNCTION public.nhac_han_crm()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_gio time := (now() at time zone 'Asia/Ho_Chi_Minh')::time;
  v_so int := 0; r record;
begin
  for r in
    with ung as (
      -- 241: hạn có giờ — hôm nay đã qua giờ hạn tính là quá hạn (lần nhắc "quá hạn" riêng với "đến hạn hôm nay")
      select b.id as doi_tuong_id, case when b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio) then 'the_qua_han' else 'the_sap_han' end as loai,
             b.han_chot as ngay, b.he_sinh_thai_id as hst, b.phu_trach_id as nv, b.id as bg,
             case when b.han_chot < v_nay or (b.han_chot = v_nay and b.han_gio < v_gio) then 'Thẻ quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY')
                  when b.han_chot = v_nay then 'Thẻ đến hạn hôm nay' else 'Thẻ đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(b.han_gio, 'HH24:MI'), '') || ': ' || public.nhan_ban_ghi(b) as nd
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      where b.ket_thuc_luc is null and b.da_xoa_luc is null and b.phu_trach_id is not null and b.han_chot between v_nay - 7 and v_nay + 1
      union all
      -- người làm chính (doi_tuong_id = việc) và từng người cùng làm (doi_tuong_id = dòng ban_ghi_viec_nguoi của họ)
      select coalesce(n.id, v.id), case when v.han < v_nay then 'viec_qua_han' else 'viec_sap_han' end, v.han, b.he_sinh_thai_id,
             coalesce(n.nhan_vien_id, v.nguoi_lam_id), b.id,
             case when v.han < v_nay then 'Việc quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
                  when v.han = v_nay then 'Việc đến hạn hôm nay' else 'Việc đến hạn ngày mai' end
               || coalesce(' lúc ' || to_char(v.han_gio, 'HH24:MI'), '')
               || ': ' || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      cross join lateral (select null::uuid as id, null::uuid as nhan_vien_id
                          union all select x.id, x.nhan_vien_id from public.ban_ghi_viec_nguoi x where x.viec_id = v.id) n
      where v.xong_luc is null and b.ket_thuc_luc is null and b.da_xoa_luc is null and v.han between v_nay - 7 and v_nay + 1
        and coalesce(n.nhan_vien_id, v.nguoi_lam_id) is not null
      union all
      -- như ds_cham_soc (081): hoạt động cuối = muộn nhất của (cập nhật thẻ, vào Khách, lần chăm sóc, bình luận)
      select b.id, 'cham_soc', (x.cuoi at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, b.phu_trach_id, b.id,
             'Khách cần chăm sóc (' || floor(extract(epoch from now() - x.cuoi) / 86400)::int || ' ngày chưa có hoạt động): ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b
      join public.module m on m.id = b.module_id
      join public.module_buoc mb on mb.id = b.buoc_id and mb.nhom = 'khach' and mb.loai <> 'huy'
      cross join lateral (select greatest(b.cap_nhat_luc, b.chuyen_khach_luc,
        (select max(c.luc) from public.ban_ghi_cham_soc c where c.ban_ghi_id = b.id),
        (select max(bl.tao_luc) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = b.id)) as cuoi) x
      where b.phu_trach_id is not null and b.da_xoa_luc is null and x.cuoi <= now() - make_interval(days => m.cham_soc_ngay)
    ), moi as (
      insert into public.nhac_da_gui (doi_tuong_id, loai, ngay, nhan_vien_id)
      select doi_tuong_id, loai, ngay, nv from ung on conflict do nothing
      returning doi_tuong_id, loai, ngay
    )
    select u.* from ung u join moi using (doi_tuong_id, loai, ngay)
  loop
    perform public.gui_thong_bao(r.hst, r.nv, r.nd, r.bg);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $function$;

-- ── Quyền ──
revoke all on function public.thieu_dieu_kien_deal(uuid), public.ten_dieu_kien_deal(text[]) from public, anon, authenticated;
revoke all on function public.kiem_dieu_kien_deal(uuid), public.dat_dieu_kien_deal(uuid, jsonb), public.cong_ty_nhan_the(uuid),
  public.chuyen_cong_ty_the(uuid, uuid, uuid, uuid, text), public.xoa_the(uuid, text, boolean), public.khoi_phuc_the(uuid), public.the_da_xoa(uuid)
  from public, anon;
grant execute on function public.kiem_dieu_kien_deal(uuid), public.dat_dieu_kien_deal(uuid, jsonb), public.cong_ty_nhan_the(uuid),
  public.chuyen_cong_ty_the(uuid, uuid, uuid, uuid, text), public.xoa_the(uuid, text, boolean), public.khoi_phuc_the(uuid), public.the_da_xoa(uuid)
  to authenticated;

insert into public.schema_migrations (ten) values ('244_thao_tac_the');
commit;
