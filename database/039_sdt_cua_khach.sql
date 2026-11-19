-- 039: SĐT trong tin nhắn — chỉ lấy số của KHÁCH
--   Đã chỉ quét tin khách gửi đến (tin Trang / nhân viên gửi là chiều "ra", không quét). Còn sót: khách gõ lại số của shop
--   ("số 0909… là của shop phải không?") → bị lấy làm số khách. Giờ bỏ các số thuộc phía Trang:
--     · số đã có trong tin Trang / nhân viên gửi ở hội thoại này (kể cả tin trả lời tự động đã gửi)
--     · số trong mẫu trả lời tự động · số nhập ở "SĐT của Trang" (tu_dong.sdt_trang) · số điện thoại nhân viên trong HST
--   So sánh theo dạng chuẩn 0xxxxxxxxx (+84 / 84 → 0, bỏ dấu cách / chấm / gạch). Lấy số khách đầu tiên còn lại.
begin;

-- Số di động VN về dạng 0xxxxxxxxx; không phải di động VN → null
create function public.sdt_vn(p text) returns text
language sql immutable set search_path = '' as $$
  select case when v ~ '^0[35789][0-9]{8}$' then v when v ~ '^84[35789][0-9]{8}$' then '0' || substr(v, 3) end
  from (select regexp_replace(coalesce(p, ''), '[^0-9]', '', 'g') v) s
$$;

-- Mọi số di động VN trong một đoạn chữ, theo thứ tự xuất hiện, dạng chuẩn
create function public.sdt_trong_tin(p text) returns text[]
language sql immutable set search_path = '' as $$
  select coalesce(array_agg(public.sdt_vn(m[1]) order by n), '{}')
  from regexp_matches(coalesce(p, ''), '((?<![0-9])(?<![0-9][ .-])(?:\+?84[ .-]?|0)[35789](?:[ .-]?[0-9]){8}(?![ .-]?[0-9]))', 'g') with ordinality r(m, n)
$$;

-- SĐT của khách trong tin vào: số đầu tiên không thuộc phía Trang
create function public.sdt_khach(k public.ket_noi_kenh, p_hoi_thoai uuid, p_noi_dung text) returns text
language sql stable security definer set search_path = '' as $$
  with loai as (
    select x from unnest(public.sdt_trong_tin((select string_agg(noi_dung, ' ') from (
      select noi_dung from public.kh_tin_nhan where hoi_thoai_id = p_hoi_thoai and chieu = 'ra' order by luc desc limit 300) t))) x
    union select x from unnest(public.sdt_trong_tin(k.tu_dong -> 'tra_loi_tin_dau' ->> 'noi_dung')) x
    union select public.sdt_vn(x) from jsonb_array_elements_text(coalesce(k.tu_dong -> 'sdt_trang', '[]')) x
    union select public.sdt_vn(nv.so_dien_thoai) from public.nhan_vien nv where nv.he_sinh_thai_id = k.he_sinh_thai_id)
  select x from unnest(public.sdt_trong_tin(p_noi_dung)) with ordinality u(x, n)
  where x is not null and not exists (select 1 from loai where loai.x = u.x)
  order by n limit 1
$$;

-- ═════════════ dat_tu_dong_ket_noi (thay 033): thêm mục "SĐT của Trang" ═════════════
create or replace function public.dat_tu_dong_ket_noi(p_id uuid, p_tu_dong jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; v_k text; v_ds text[];
begin
  select * into k from public.ket_noi_kenh where id = p_id;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if p_tu_dong is null or jsonb_typeof(p_tu_dong) <> 'object' then raise exception 'Cấu hình tự động không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_tu_dong) loop
    if v_k <> all (array['tra_loi_tin_dau', 'giao_nguoi', 'bao_lead_moi', 'tim_sdt', 'sdt_trang']) then raise exception 'Không có mục tự động "%"', v_k; end if;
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
  -- SĐT của Trang / shop (039): lưu dạng chuẩn 0xxxxxxxxx, bỏ trùng
  if p_tu_dong ? 'sdt_trang' then
    if jsonb_typeof(p_tu_dong -> 'sdt_trang') <> 'array' or jsonb_array_length(p_tu_dong -> 'sdt_trang') > 20 then
      raise exception 'SĐT của Trang: tối đa 20 số';
    end if;
    if exists (select 1 from jsonb_array_elements(p_tu_dong -> 'sdt_trang') x
               where jsonb_typeof(x) <> 'string' or public.sdt_vn(x #>> '{}') is null) then
      raise exception 'SĐT của Trang phải là số di động Việt Nam (10 số)';
    end if;
    select coalesce(array_agg(distinct public.sdt_vn(x #>> '{}')), '{}') into v_ds from jsonb_array_elements(p_tu_dong -> 'sdt_trang') x;
    p_tu_dong := jsonb_set(p_tu_dong, '{sdt_trang}', to_jsonb(v_ds));
  end if;
  update public.ket_noi_kenh set tu_dong = p_tu_dong, cap_nhat_luc = now() where id = p_id;
end $$;

-- ═════════════ ghi_tin_khach (thay 037): tìm SĐT bằng sdt_khach ═════════════
create or replace function public.ghi_tin_khach(p_kenh text, p_tai_khoan text, p_ma_khach text, p_ten_khach text, p_chieu text,
                                                p_ma_tin text, p_noi_dung text, p_tep jsonb, p_luc timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; h public.kh_hoi_thoai; v_dt uuid; v_bg uuid; v_the_moi boolean := false; v_tin uuid;
        v_buoc uuid; v_ten text; v_nv uuid; v_dau boolean; v_sdt text; v_chuyen boolean := false;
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
    -- Trang có công ty sở hữu (037): chuyển ngay sang CRM công ty đó; lỗi thì giữ ở Marketing chung, không mất tin
    if k.cong_ty_so_huu_id is not null and k.cong_ty_so_huu_id <> k.cong_ty_id
       and exists (select 1 from public.cong_ty where id = k.cong_ty_id and loai = 'chung') then
      begin
        v_bg := public.chuyen_lead_noi_bo(v_bg, k.cong_ty_so_huu_id, k.phu_trach_id, k.khu_vuc_id);
        v_chuyen := true;
      exception when others then
        raise warning 'Tự chuyển lead của Trang "%" về công ty sở hữu không được: %', k.ten, sqlerrm;
      end;
    end if;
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
      -- tìm SĐT của KHÁCH trong tin (039: bỏ số của Trang / shop / nhân viên) → điền hồ sơ khách nếu chưa có
      -- đã có số (hồ sơ khách + bản ở công ty nhận lead) thì không quét nữa
      if coalesce((k.tu_dong ->> 'tim_sdt')::boolean, false)
         and exists (select 1 from public.doi_tac where id in (v_dt, (select doi_tac_id from public.ban_ghi where id = v_bg)) and sdt is null) then
        v_sdt := public.sdt_khach(k, h.id, p_noi_dung);
        if v_sdt is not null then
          update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now()
          where id in (v_dt, (select doi_tac_id from public.ban_ghi where id = v_bg)) and sdt is null;   -- cả khách bên công ty nhận
        end if;
      end if;
      -- thẻ mới ở Marketing chung: giao người phụ trách của Trang (034); không có thì người ít việc nhất trong vai trò (033)
      if v_the_moi and not v_chuyen then
        v_nv := case when public.la_thanh_vien_dang_lam(k.phu_trach_id, k.cong_ty_id) then k.phu_trach_id end;
        if v_nv is null and coalesce((k.tu_dong -> 'giao_nguoi' ->> 'bat')::boolean, false) then
          v_nv := public.luong_nguoi_it_viec(k.cong_ty_id, k.tu_dong -> 'giao_nguoi' ->> 'vai_tro', k.module_id);
        end if;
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
      elsif p_chieu = 'vao' and v_the_moi and not v_chuyen and coalesce((k.tu_dong ->> 'bao_lead_moi')::boolean, false) then
        -- lead mới: báo người được giao; chưa giao ai thì báo quản lý đơn vị (đã chuyển thì chuyen_lead_noi_bo đã báo)
        perform public.gui_thong_bao(k.he_sinh_thai_id, x, 'Lead mới từ ' || initcap(k.kenh) || ': ' || left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200), v_bg)
        from (select v_nv x where v_nv is not null
              union select y from public.nguoi_theo_vai(k.cong_ty_id, 'quan_tri') y where v_nv is null) s;
      end if;
    end if;
  end if;
  return jsonb_build_object('hoi_thoai_id', h.id, 'ban_ghi_id', v_bg, 'the_moi', v_the_moi, 'tin_moi', v_tin is not null, 'da_chuyen', v_chuyen);
end $$;

revoke execute on function public.sdt_khach(public.ket_noi_kenh, uuid, text) from public, anon, authenticated;
revoke execute on function public.sdt_vn(text), public.sdt_trong_tin(text) from public, anon;   -- như chuan_sdt (029)

commit;
