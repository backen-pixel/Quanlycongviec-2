-- 033: HỘP THƯ + TRẢ LỜI KHÁCH TỪ QLCV2 (docs/11 bước 3; trang Marketing › Mạng xã hội › Nhắn tin)
--   Gửi tin: gui_tin_khach() ghi một tin "ra" trạng thái dang_gui → thợ chạy nền (service_role) nhặt bằng tin_ra_nhat(), gửi qua
--   Graph API, báo tin_ra_xong() (mã tin thật của Facebook; lỗi thì hẹn lại, quá 3 lần ghi lỗi + báo người gửi).
--   Echo: Facebook gửi lại bản sao tin Page vừa gửi (message_echoes) → ghép vào đúng tin đã gửi, không hiện hai lần.
--   Facebook chỉ cho trả lời trong 24 giờ kể từ tin cuối của khách → DB chặn gửi khi quá hạn.
--   Đã đọc: theo hội thoại, chung cho cả đội (như QLCV1). Xem tin = xem được thẻ; trả lời = sửa được thẻ.
begin;

alter table public.kh_tin_nhan
  add column trang_thai text not null default 'da_gui' check (trang_thai in ('dang_gui', 'da_gui', 'loi')),
  add column loi text check (length(loi) <= 500),
  add column so_lan_thu int not null default 0,
  add column chay_luc timestamptz not null default now();
create index kh_tin_nhan_cho_gui_idx on public.kh_tin_nhan (chay_luc) where trang_thai = 'dang_gui';
alter table public.kh_hoi_thoai add column doc_luc timestamptz;
-- Tự động theo từng Trang / OA (mục "Tự động"):
--   { "tra_loi_tin_dau": {"bat": bool, "noi_dung": text}, "giao_nguoi": {"bat": bool, "vai_tro": ma}, "bao_lead_moi": bool, "tim_sdt": bool }
alter table public.ket_noi_kenh add column tu_dong jsonb not null default '{}' check (jsonb_typeof(tu_dong) = 'object');

-- Hạn trả lời của kênh (null = không giới hạn biết trước)
create function public.han_tra_loi(p_kenh text, p_tin_cuoi_khach timestamptz) returns timestamptz
language sql immutable set search_path = '' as $$
  -- Facebook: 24 giờ; Zalo OA (OpenAPI, tin tư vấn): 7 ngày kể từ tương tác cuối
  select case p_kenh when 'facebook' then p_tin_cuoi_khach + interval '24 hours' when 'zalo' then p_tin_cuoi_khach + interval '7 days' end
$$;

-- ═════════════ Hộp thư ═════════════
create function public.hop_thu(p_cong_ty uuid, p_tim text default null, p_chua_doc boolean default false, p_kenh text default null) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x order by x ->> 'luc' desc nulls last), '[]') from (
    select jsonb_build_object(
      'id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'luc', h.tin_cuoi_luc,
      'khach', jsonb_build_object('id', d.id, 'ten', d.ten, 'sdt', d.sdt),
      'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'ket_thuc', b.ket_thuc_luc is not null),
      'chua_doc', h.tin_cuoi_khach is not null and h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity'),
      'het_han_tra_loi', public.han_tra_loi(k.kenh, h.tin_cuoi_khach),
      'tin_cuoi', (select jsonb_build_object('chieu', t.chieu, 'noi_dung', t.noi_dung, 'co_tep', jsonb_array_length(t.tep) > 0, 'trang_thai', t.trang_thai)
                   from public.kh_tin_nhan t where t.hoi_thoai_id = h.id order by t.luc desc limit 1)) x
    from public.kh_hoi_thoai h
    join public.ket_noi_kenh k on k.id = h.ket_noi_id
    join public.doi_tac d on d.id = h.doi_tac_id
    left join public.ban_ghi b on b.id = h.ban_ghi_id
    where h.cong_ty_id = p_cong_ty and public.co_quyen_ban_ghi(h.ban_ghi_id, 'xem') and (p_kenh is null or k.kenh = p_kenh)
      and (coalesce(trim(p_tim), '') = '' or d.ten ilike '%' || trim(p_tim) || '%' or d.sdt like '%' || public.chuan_sdt(p_tim) || '%')
      and (not coalesce(p_chua_doc, false) or h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity'))
    order by h.tin_cuoi_luc desc nulls last limit 100) s
$$;

-- Một hội thoại: thông tin + tin (tin của thẻ hiện tại + tin của thẻ cũ mình xem được), cũ → mới, tối đa 500.
create function public.hop_thu_chi_tiet(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh;
begin
  select * into h from public.kh_hoi_thoai where id = p_id;
  if not found or not public.co_quyen_ban_ghi(h.ban_ghi_id, 'xem') then raise exception 'Không có quyền xem hội thoại này' using errcode = '42501'; end if;
  select * into k from public.ket_noi_kenh where id = h.ket_noi_id;
  return jsonb_build_object(
    'id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ban_ghi_id', h.ban_ghi_id,
    'khach', (select jsonb_build_object('id', d.id, 'ten', d.ten, 'sdt', d.sdt) from public.doi_tac d where d.id = h.doi_tac_id),
    'het_han_tra_loi', public.han_tra_loi(k.kenh, h.tin_cuoi_khach),
    'duoc_tra_loi', public.co_quyen_ban_ghi(h.ban_ghi_id, 'sua') and k.dang_bat and k.trang_thai = 'tot',
    'ly_do_khoa', case when not k.dang_bat or k.trang_thai <> 'tot' then 'Kết nối Trang đang tắt hoặc cần kết nối lại'
                       when not public.co_quyen_ban_ghi(h.ban_ghi_id, 'sua') then 'Cần quyền sửa thẻ lead để trả lời' end,
    'tin', (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
      select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
               'trang_thai', t.trang_thai, 'loi', t.loi, 'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui)) x
      from public.kh_tin_nhan t
      where t.hoi_thoai_id = h.id and (t.ban_ghi_id = h.ban_ghi_id or public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
      order by t.luc desc limit 500) s));
end $$;

create function public.hop_thu_da_doc(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.kh_hoi_thoai h where h.id = p_id and public.co_quyen_ban_ghi(h.ban_ghi_id, 'xem')) then
    raise exception 'Không có quyền xem hội thoại này' using errcode = '42501';
  end if;
  update public.kh_hoi_thoai set doc_luc = now() where id = p_id;
end $$;

-- ═════════════ Gửi tin ═════════════
create function public.gui_tin_khach(p_hoi_thoai uuid, p_noi_dung text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh; v_id uuid; v_han timestamptz;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  if not found or not public.co_quyen_ban_ghi(h.ban_ghi_id, 'sua') then raise exception 'Cần quyền sửa thẻ lead để trả lời' using errcode = '42501'; end if;
  if length(trim(coalesce(p_noi_dung, ''))) not between 1 and 2000 then raise exception 'Tin nhắn 1–2000 ký tự'; end if;
  select * into k from public.ket_noi_kenh where id = h.ket_noi_id;
  if not k.dang_bat or k.trang_thai <> 'tot' then raise exception 'Kết nối "%" đang tắt hoặc cần kết nối lại', k.ten; end if;
  v_han := public.han_tra_loi(k.kenh, h.tin_cuoi_khach);
  if v_han is null or v_han < now() then
    raise exception '%', case k.kenh when 'zalo' then 'Đã quá 7 ngày kể từ tương tác cuối của khách — Zalo không cho OA nhắn tư vấn tiếp. Chờ khách nhắn lại.'
      else 'Đã quá 24 giờ kể từ tin cuối của khách — Facebook không cho Trang nhắn tiếp. Chờ khách nhắn lại.' end;
  end if;
  if exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = h.id and chieu = 'ra' and noi_dung = trim(p_noi_dung)
             and nguoi_gui is not distinct from public.toi() and tao_luc > now() - interval '10 seconds') then
    raise exception 'Tin này vừa gửi — không gửi lại';
  end if;
  insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc, nguoi_gui, trang_thai)
  values (h.id, h.ban_ghi_id, 'ra', 'qlcv:' || gen_random_uuid(), trim(p_noi_dung), now(), public.toi(), 'dang_gui')
  returning id into v_id;
  update public.kh_hoi_thoai set tin_cuoi_luc = now(), doc_luc = now() where id = h.id;   -- trả lời = đã đọc
  return v_id;
end $$;

-- Thợ nhặt tin cần gửi (khoá dòng; treo quá 10 phút thì nhặt lại). Trả kèm id khách trên kênh + token (mã hoá).
create function public.tin_ra_nhat(p_toi_da int default 20) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare ra jsonb := '[]'; t public.kh_tin_nhan;
begin
  for t in select * from public.kh_tin_nhan where trang_thai = 'dang_gui' and chay_luc <= now()
           order by chay_luc limit least(coalesce(p_toi_da, 20), 100) for update skip locked loop
    if not exists (select 1 from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id where h.id = t.hoi_thoai_id and k.dang_bat) then
      update public.kh_tin_nhan set trang_thai = 'loi', loi = 'Kết nối đã tắt hoặc đã gỡ — không gửi' where id = t.id;
      continue;
    end if;
    update public.kh_tin_nhan set so_lan_thu = so_lan_thu + 1, chay_luc = now() + interval '10 minutes' where id = t.id;
    ra := ra || (select jsonb_build_object('id', t.id, 'kenh', k.kenh, 'tai_khoan', k.tai_khoan, 'ma_khach', dk.ma,
                   'token', b.token, 'noi_dung', t.noi_dung, 'lan', t.so_lan_thu + 1)
                 from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
                 left join public.doi_tac_kenh dk on dk.doi_tac_id = h.doi_tac_id and dk.kenh = k.kenh and dk.tai_khoan = k.tai_khoan
                 left join public.ket_noi_bi_mat b on b.ket_noi_id = k.id
                 where h.id = t.hoi_thoai_id);
  end loop;
  return ra;
end $$;

create function public.tin_ra_xong(p_id uuid, p_ma_tin text, p_loi text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare t public.kh_tin_nhan;
begin
  select * into t from public.kh_tin_nhan where id = p_id for update;
  if not found or t.trang_thai <> 'dang_gui' then return; end if;
  if p_loi is null then
    -- echo của Facebook có thể đã vào trước như một tin riêng (không khớp được) → bỏ bản đó, giữ tin của mình
    if p_ma_tin is not null then
      delete from public.kh_tin_nhan where hoi_thoai_id = t.hoi_thoai_id and ma_tin = p_ma_tin and id <> p_id;
    end if;
    update public.kh_tin_nhan set trang_thai = 'da_gui', loi = null, ma_tin = coalesce(p_ma_tin, ma_tin) where id = p_id;
  elsif t.so_lan_thu >= 3 then
    update public.kh_tin_nhan set trang_thai = 'loi', loi = left(p_loi, 500) where id = p_id;
    perform public.gui_thong_bao(h.he_sinh_thai_id, t.nguoi_gui, 'Không gửi được tin cho khách: ' || left(p_loi, 200), t.ban_ghi_id)
    from public.kh_hoi_thoai h where h.id = t.hoi_thoai_id;
  else
    update public.kh_tin_nhan set loi = left(p_loi, 500), chay_luc = now() + make_interval(mins => t.so_lan_thu * t.so_lan_thu) where id = p_id;
  end if;
end $$;

-- ═════════════ Danh bạ (mục "Danh bạ"): khách đã nhắn qua kênh, mình xem được ═════════════
create function public.danh_ba_kenh(p_cong_ty uuid, p_kenh text, p_tim text default null, p_bo_qua int default 0) returns jsonb
language sql stable security definer set search_path = '' as $$
  with ds as (
    select d.id, d.ten, d.sdt, d.email, d.ghi_chu, dk.ten_hien_thi, k.ten trang, case when b.id is not null then h.id end hoi_thoai_id, h.tin_cuoi_khach,
           b.id the_id, b.so the_so, b.tieu_de the_tieu_de, b.ket_thuc_luc is not null the_ket_thuc,
           (select count(*) from public.ban_ghi x where x.doi_tac_id = d.id) so_the
    from public.doi_tac d
    join public.doi_tac_kenh dk on dk.doi_tac_id = d.id and dk.kenh = p_kenh
    join public.ket_noi_kenh k on k.kenh = dk.kenh and k.tai_khoan = dk.tai_khoan and k.cong_ty_id = p_cong_ty
    left join public.kh_hoi_thoai h on h.ket_noi_id = k.id and h.doi_tac_id = d.id
    left join public.ban_ghi b on b.id = h.ban_ghi_id and public.co_quyen_ban_ghi(b.id, 'xem')   -- thẻ hiện tại chỉ hiện khi mình xem được
    where d.cong_ty_id = p_cong_ty and public.xem_duoc_doi_tac(d.id)
      and (coalesce(trim(p_tim), '') = '' or d.ten ilike '%' || trim(p_tim) || '%' or d.sdt like '%' || public.chuan_sdt(p_tim) || '%')
    order by h.tin_cuoi_khach desc nulls last, d.ten
    limit 51 offset greatest(coalesce(p_bo_qua, 0), 0))
  select jsonb_build_object('co_them', count(*) > 50, 'ds', coalesce(jsonb_agg(to_jsonb(ds) order by ds.tin_cuoi_khach desc nulls last, ds.ten)
                            filter (where rn <= 50), '[]'))
  from (select ds.*, row_number() over (order by ds.tin_cuoi_khach desc nulls last, ds.ten) rn from ds) ds
$$;

-- ═════════════ Tự động: cấu hình theo kết nối ═════════════
create function public.dat_tu_dong_ket_noi(p_id uuid, p_tu_dong jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; v_k text;
begin
  select * into k from public.ket_noi_kenh where id = p_id;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if p_tu_dong is null or jsonb_typeof(p_tu_dong) <> 'object' then raise exception 'Cấu hình tự động không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_tu_dong) loop
    if v_k <> all (array['tra_loi_tin_dau', 'giao_nguoi', 'bao_lead_moi', 'tim_sdt']) then raise exception 'Không có mục tự động "%"', v_k; end if;
  end loop;
  if p_tu_dong ? 'tra_loi_tin_dau' and (jsonb_typeof(p_tu_dong -> 'tra_loi_tin_dau' -> 'bat') <> 'boolean'
     or ((p_tu_dong -> 'tra_loi_tin_dau' ->> 'bat')::boolean and length(trim(coalesce(p_tu_dong -> 'tra_loi_tin_dau' ->> 'noi_dung', ''))) not between 1 and 1000)) then
    raise exception 'Tin trả lời tự động 1–1000 ký tự';
  end if;
  if p_tu_dong ? 'giao_nguoi' and (jsonb_typeof(p_tu_dong -> 'giao_nguoi' -> 'bat') <> 'boolean'
     or ((p_tu_dong -> 'giao_nguoi' ->> 'bat')::boolean and not exists (
           select 1 from public.vai_tro v where v.he_sinh_thai_id = k.he_sinh_thai_id and v.ma = p_tu_dong -> 'giao_nguoi' ->> 'vai_tro'))) then
    raise exception 'Chọn vai trò để giao lead';
  end if;
  if (p_tu_dong ? 'bao_lead_moi' and jsonb_typeof(p_tu_dong -> 'bao_lead_moi') <> 'boolean')
     or (p_tu_dong ? 'tim_sdt' and jsonb_typeof(p_tu_dong -> 'tim_sdt') <> 'boolean') then
    raise exception 'Mục bật / tắt không hợp lệ';
  end if;
  update public.ket_noi_kenh set tu_dong = p_tu_dong, cap_nhat_luc = now() where id = p_id;
end $$;

-- ═════════════ ghi_tin_khach (thay 030): ghép echo vào tin đã gửi từ QLCV2 + chạy Tự động ═════════════
create or replace function public.ghi_tin_khach(p_kenh text, p_tai_khoan text, p_ma_khach text, p_ten_khach text, p_chieu text,
                                                p_ma_tin text, p_noi_dung text, p_tep jsonb, p_luc timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; h public.kh_hoi_thoai; v_dt uuid; v_bg uuid; v_the_moi boolean := false; v_tin uuid;
        v_buoc uuid; v_ten text; v_nv uuid; v_dau boolean; v_sdt text;
begin
  select * into k from public.ket_noi_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and dang_bat;
  if not found then raise exception 'Chưa kết nối % %', p_kenh, p_tai_khoan; end if;
  if p_chieu not in ('vao', 'ra') then raise exception 'Chiều tin không hợp lệ'; end if;

  select doi_tac_id into v_dt from public.doi_tac_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and ma = p_ma_khach;
  if v_dt is null then
    v_ten := coalesce(nullif(trim(p_ten_khach), ''), 'Khách ' || initcap(p_kenh) || ' …' || right(p_ma_khach, 4));
    insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, ten, nguon) values (k.he_sinh_thai_id, k.cong_ty_id, left(v_ten, 200), p_kenh)
    returning id into v_dt;
    insert into public.doi_tac_kenh (doi_tac_id, kenh, tai_khoan, ma, ten_hien_thi) values (v_dt, p_kenh, p_tai_khoan, p_ma_khach, left(p_ten_khach, 200));
  end if;

  insert into public.kh_hoi_thoai (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id) values (k.he_sinh_thai_id, k.cong_ty_id, k.id, v_dt)
  on conflict (ket_noi_id, doi_tac_id) do nothing;
  select * into h from public.kh_hoi_thoai where ket_noi_id = k.id and doi_tac_id = v_dt for update;

  -- echo của tin gửi từ QLCV2 (chưa có mã thật): khớp theo nội dung trong 10 phút → gắn mã thật, không thêm tin mới
  if p_chieu = 'ra' then
    update public.kh_tin_nhan set ma_tin = p_ma_tin
    where id = (select id from public.kh_tin_nhan where hoi_thoai_id = h.id and chieu = 'ra' and ma_tin like 'qlcv:%'
                  and coalesce(noi_dung, '') = coalesce(left(p_noi_dung, 5000), '') and tao_luc > now() - interval '10 minutes'
                order by tao_luc limit 1)
      and not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = h.id and ma_tin = p_ma_tin)
    returning id into v_tin;
    if v_tin is not null then
      return jsonb_build_object('hoi_thoai_id', h.id, 'ban_ghi_id', h.ban_ghi_id, 'the_moi', false, 'tin_moi', false);
    end if;
  end if;

  v_bg := h.ban_ghi_id;
  if v_bg is not null and p_chieu = 'vao' and exists (select 1 from public.ban_ghi where id = v_bg and ket_thuc_luc is not null) then v_bg := null; end if;
  if v_bg is null and p_chieu = 'vao' then
    select b.id into v_buoc from public.module m join public.module_buoc b on b.module_id = m.id
    where m.id = k.module_id and m.dang_hoat_dong and b.dang_hoat_dong and b.loai = 'bat_dau' order by b.thu_tu limit 1;
    if v_buoc is null then raise exception 'Module nhận thẻ của kết nối "%" đã ngừng dùng', k.ten; end if;
    perform pg_advisory_xact_lock(hashtext(k.cong_ty_id::text || k.module_id::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
    values (k.he_sinh_thai_id, k.cong_ty_id, k.module_id, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = k.cong_ty_id and module_id = k.module_id), 0) + 1,
            left((select ten from public.doi_tac where id = v_dt) || ' — ' || coalesce(nullif(trim(p_noi_dung), ''), '(tệp / ảnh)'), 300), v_dt)
    returning id into v_bg;
    update public.kh_hoi_thoai set ban_ghi_id = v_bg where id = h.id;
    v_the_moi := true;
  end if;

  v_dau := not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = h.id);   -- tin đầu tiên của khách với Trang này
  insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, tep, luc)
  values (h.id, v_bg, p_chieu, p_ma_tin, left(p_noi_dung, 5000), coalesce(p_tep, '[]'), coalesce(p_luc, now()))
  on conflict (hoi_thoai_id, ma_tin) do nothing
  returning id into v_tin;
  if v_tin is not null then
    update public.kh_hoi_thoai set tin_cuoi_luc = greatest(tin_cuoi_luc, coalesce(p_luc, now())),
      tin_cuoi_khach = case when p_chieu = 'vao' then greatest(tin_cuoi_khach, coalesce(p_luc, now())) else tin_cuoi_khach end
    where id = h.id;

    -- ── Tự động (cấu hình của kết nối) ──
    if p_chieu = 'vao' then
      -- tìm SĐT trong tin → điền hồ sơ khách nếu chưa có
      if coalesce((k.tu_dong ->> 'tim_sdt')::boolean, false) then
        v_sdt := public.chuan_sdt((regexp_match(coalesce(p_noi_dung, ''),
          '(?<![0-9])(?<![0-9][ .-])(?:\+?84|0)[35789](?:[ .-]?[0-9]){8}(?![ .-]?[0-9])'))[1]);  -- di động VN 10 số, không dính số khác
        if v_sdt ~ '^\+?[0-9]{8,15}$' then update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now() where id = v_dt and sdt is null; end if;
      end if;
      -- thẻ mới: giao người ít việc nhất trong vai trò
      if v_the_moi and coalesce((k.tu_dong -> 'giao_nguoi' ->> 'bat')::boolean, false) then
        v_nv := public.luong_nguoi_it_viec(k.cong_ty_id, k.tu_dong -> 'giao_nguoi' ->> 'vai_tro', k.module_id);
        if v_nv is not null then update public.ban_ghi set phu_trach_id = v_nv where id = v_bg and phu_trach_id is null; end if;  -- quy trình giao trước thì giữ
      end if;
      -- tin đầu: trả lời tự động (vào hàng gửi; Facebook: trong 24 giờ nên luôn gửi được)
      if v_dau and coalesce((k.tu_dong -> 'tra_loi_tin_dau' ->> 'bat')::boolean, false)
         and public.han_tra_loi(k.kenh, coalesce(p_luc, now())) > now() + interval '5 minutes' then
        insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc, trang_thai)
        values (h.id, v_bg, 'ra', 'qlcv:' || gen_random_uuid(), left(k.tu_dong -> 'tra_loi_tin_dau' ->> 'noi_dung', 1000), now(), 'dang_gui');
      end if;
    end if;

    if v_bg is not null then
      update public.ban_ghi set cap_nhat_luc = now() where id = v_bg returning phu_trach_id into v_nv;
      if p_chieu = 'vao' and v_nv is not null and not v_the_moi then
        perform public.gui_thong_bao(k.he_sinh_thai_id, v_nv, 'Tin nhắn mới: ' || left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200), v_bg);
      elsif p_chieu = 'vao' and v_the_moi and coalesce((k.tu_dong ->> 'bao_lead_moi')::boolean, false) then
        -- lead mới: báo người được giao; chưa giao ai thì báo quản lý đơn vị
        perform public.gui_thong_bao(k.he_sinh_thai_id, x, 'Lead mới từ ' || initcap(k.kenh) || ': ' || left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200), v_bg)
        from (select v_nv x where v_nv is not null
              union select y from public.nguoi_theo_vai(k.cong_ty_id, 'quan_tri') y where v_nv is null) s;
      end if;
    end if;
  end if;
  return jsonb_build_object('hoi_thoai_id', h.id, 'ban_ghi_id', v_bg, 'the_moi', v_the_moi, 'tin_moi', v_tin is not null);
end $$;

-- ═════════════ Token có hạn ngắn (Zalo): ghi token mới kiểu so-rồi-đổi ═════════════
-- Refresh token của Zalo chỉ dùng một lần: hai máy chủ cùng làm mới thì chỉ bản nào còn khớp token CŨ mới được ghi.
create function public.ket_noi_cap_token(p_kenh text, p_tai_khoan text, p_token_cu text, p_token_moi text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  update public.ket_noi_bi_mat b set token = p_token_moi, cap_nhat_luc = now()
  from public.ket_noi_kenh k where k.id = b.ket_noi_id and k.kenh = p_kenh and k.tai_khoan = p_tai_khoan and b.token = p_token_cu;
  get diagnostics n = row_count;
  return n = 1;
end $$;

-- ═════════════ Quyền gọi ═════════════
revoke execute on function public.han_tra_loi(text, timestamptz), public.hop_thu(uuid, text, boolean, text), public.hop_thu_chi_tiet(uuid),
  public.hop_thu_da_doc(uuid), public.gui_tin_khach(uuid, text), public.tin_ra_nhat(int), public.tin_ra_xong(uuid, text, text),
  public.danh_ba_kenh(uuid, text, text, int), public.dat_tu_dong_ket_noi(uuid, jsonb) from public, anon;
revoke execute on function public.tin_ra_nhat(int), public.tin_ra_xong(uuid, text, text) from authenticated;
grant execute on function public.han_tra_loi(text, timestamptz), public.hop_thu(uuid, text, boolean, text), public.hop_thu_chi_tiet(uuid),
  public.hop_thu_da_doc(uuid), public.gui_tin_khach(uuid, text), public.danh_ba_kenh(uuid, text, text, int), public.dat_tu_dong_ket_noi(uuid, jsonb) to authenticated;
grant execute on function public.tin_ra_nhat(int), public.tin_ra_xong(uuid, text, text) to service_role;
revoke execute on function public.ket_noi_cap_token(text, text, text, text) from public, anon, authenticated;
grant execute on function public.ket_noi_cap_token(text, text, text, text) to service_role;

commit;
