-- 037: CÀI ĐẶT TRANG — người phụ trách + khu vực theo CÔNG TY SỞ HỮU; lead mới tự chuyển về công ty sở hữu
--   Trang có công ty sở hữu → khách nhắn lần đầu: thẻ Marketing chung tạo ra rồi chuyển ngay sang CRM của công ty sở hữu
--   (như "Chia lead"), giao người phụ trách + gắn khu vực đã chọn, hội thoại đi theo thẻ CRM (người nhận trả lời được).
--   Chuyển lỗi (công ty sở hữu chưa có CRM…) → giữ lại ở Marketing chung như cũ, không mất tin.
--   Người phụ trách: thành viên đang làm của công ty sở hữu (chưa đặt công ty sở hữu thì của đơn vị nhận lead như 034).
--   Chia lead tay cũng chuyển hội thoại sang thẻ mới — trước đây tin sau của khách rơi vào thẻ Marketing đã đóng → sinh thẻ mới.
begin;

alter table public.ket_noi_kenh
  add column khu_vuc_id uuid,
  add constraint ket_noi_kenh_kv_so_huu foreign key (khu_vuc_id, cong_ty_so_huu_id)
    references public.khu_vuc(id, cong_ty_id) on delete set null (khu_vuc_id);

-- ═════════════ Lựa chọn cho ô cài đặt (thay 034): người + khu vực theo công ty đang chọn ═════════════
drop function public.ket_noi_lua_chon(uuid);
create function public.ket_noi_lua_chon(p_id uuid, p_cong_ty uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare k public.ket_noi_kenh; v_ct uuid;
begin
  select * into k from public.ket_noi_kenh where id = p_id;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  -- công ty đang chọn phải là công ty kinh doanh cùng HST; không thì lấy người của đơn vị nhận lead
  select id into v_ct from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = k.he_sinh_thai_id and loai = 'cong_ty' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]') from public.cong_ty c
                where c.he_sinh_thai_id = k.he_sinh_thai_id and c.loai = 'cong_ty' and c.dang_hoat_dong),
    'nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', nv.id, 'ho_ten', nv.ho_ten) order by nv.ho_ten), '[]') from public.nhan_vien nv
              where nv.he_sinh_thai_id = k.he_sinh_thai_id and public.la_thanh_vien_dang_lam(nv.id, coalesce(v_ct, k.cong_ty_id))),
    'khu_vuc', (select coalesce(jsonb_agg(jsonb_build_object('id', kv.id, 'ten', kv.ten) order by kv.ten), '[]') from public.khu_vuc kv
                where kv.cong_ty_id = v_ct and kv.dang_hoat_dong));
end $$;

drop function public.dat_so_huu_ket_noi(uuid, uuid, uuid);
create function public.dat_so_huu_ket_noi(p_id uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh;
begin
  select * into k from public.ket_noi_kenh where id = p_id for update;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if p_cong_ty is not null and not exists (select 1 from public.cong_ty where id = p_cong_ty and he_sinh_thai_id = k.he_sinh_thai_id
                                            and loai = 'cong_ty' and dang_hoat_dong) then
    raise exception 'Công ty sở hữu phải là công ty đang hoạt động cùng hệ sinh thái';
  end if;
  if p_phu_trach is not null and not public.la_thanh_vien_dang_lam(p_phu_trach, coalesce(p_cong_ty, k.cong_ty_id)) then
    raise exception '%', case when p_cong_ty is null then 'Người phụ trách phải là thành viên đang làm của đơn vị nhận lead'
                              else 'Người phụ trách phải là nhân viên đang làm của công ty sở hữu' end;
  end if;
  if p_khu_vuc is not null and (p_cong_ty is null or not exists (select 1 from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong)) then
    raise exception 'Khu vực phải thuộc công ty sở hữu';
  end if;
  update public.ket_noi_kenh set cong_ty_so_huu_id = p_cong_ty, phu_trach_id = p_phu_trach, khu_vuc_id = p_khu_vuc, cap_nhat_luc = now()
  where id = p_id;
end $$;

-- ═════════════ Chuyển lead — phần làm việc, KHÔNG kiểm quyền (chỉ hàm khác gọi) ═════════════
-- như chuyen_lead_cong_ty (032) + giao người / gắn khu vực + chuyển hội thoại sang thẻ CRM.
-- Đưa thẻ nguồn vào giai đoạn thắng trực tiếp (chuyen_buoc kiểm quyền người gọi, mà webhook không có người).
create function public.chuyen_lead_noi_bo(p_ban_ghi uuid, p_cong_ty uuid, p_phu_trach uuid, p_khu_vuc uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; nguon public.cong_ty; dich public.cong_ty; v_crm uuid; v_buoc uuid; v_thang uuid; v_dt uuid; d public.doi_tac; v_id uuid;
        v_nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi for update;
  if not found then raise exception 'Không có thẻ này'; end if;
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
  v_nv := case when public.la_thanh_vien_dang_lam(p_phu_trach, p_cong_ty) then p_phu_trach end;   -- đã nghỉ / chuyển đi → để trống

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
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, han_chot, uu_tien, nguoi_tao, doi_tac_id,
                              phu_trach_id, khu_vuc_id)
  values (b.he_sinh_thai_id, p_cong_ty, v_crm, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = v_crm), 0) + 1,
          b.tieu_de, b.mo_ta, b.han_chot, b.uu_tien, public.toi(), v_dt, v_nv,
          (select id from public.khu_vuc where id = p_khu_vuc and cong_ty_id = p_cong_ty and dang_hoat_dong))
  returning id into v_id;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_ban_ghi, v_id, 'chuyen_cong_ty', null, 'tom_tat');
  perform set_config('app.ly_do', 'Chuyển cho ' || dich.ten, true);
  update public.ban_ghi set buoc_id = v_thang, cap_nhat_luc = now(), ket_thuc_luc = now() where id = p_ban_ghi;
  -- tin sau của khách vào thẳng thẻ CRM, người của công ty nhận trả lời được
  update public.kh_hoi_thoai set ban_ghi_id = v_id where ban_ghi_id = p_ban_ghi;
  -- báo người được giao; chưa giao ai thì báo quản lý công ty nhận
  perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Lead mới từ Marketing: ' || left(b.tieu_de, 200), v_id)
  from (select v_nv x where v_nv is not null union select y from public.nguoi_theo_vai(p_cong_ty, 'quan_tri') y where v_nv is null) s;
  return v_id;
end $$;

-- Cấu hình Trang của thẻ (Trang mà khách nhắn gần nhất): dùng khi chia lead đúng công ty sở hữu
create function public.ket_noi_cua_the(p_ban_ghi uuid) returns public.ket_noi_kenh
language sql stable security definer set search_path = '' as $$
  select k.* from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
  where h.ban_ghi_id = p_ban_ghi order by h.tin_cuoi_luc desc nulls last limit 1
$$;

-- ═════════════ chuyen_lead_cong_ty (thay 032): kiểm quyền rồi gọi phần làm việc ═════════════
-- chia về đúng công ty sở hữu Trang → giao người phụ trách + gắn khu vực của Trang
create or replace function public.chuyen_lead_cong_ty(p_ban_ghi uuid, p_cong_ty uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh;
begin
  -- như 032 (qua chuyen_buoc): cần cả quyền chuyển giai đoạn lẫn quyền chốt
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'chuyen_buoc')
     or not public.co_quyen_ban_ghi(p_ban_ghi, 'chot') then
    raise exception 'Cần quyền chốt thẻ này' using errcode = '42501';
  end if;
  k := public.ket_noi_cua_the(p_ban_ghi);
  if k.cong_ty_so_huu_id is distinct from p_cong_ty then k.phu_trach_id := null; k.khu_vuc_id := null; end if;
  return public.chuyen_lead_noi_bo(p_ban_ghi, p_cong_ty, k.phu_trach_id, k.khu_vuc_id);
end $$;

-- ═════════════ ghi_tin_khach (thay 034): Trang có công ty sở hữu → thẻ mới tự chuyển sang CRM công ty đó ═════════════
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
      -- tìm SĐT trong tin → điền hồ sơ khách nếu chưa có
      if coalesce((k.tu_dong ->> 'tim_sdt')::boolean, false) then
        v_sdt := public.chuan_sdt((regexp_match(coalesce(p_noi_dung, ''),
          '(?<![0-9])(?<![0-9][ .-])(?:\+?84|0)[35789](?:[ .-]?[0-9]){8}(?![ .-]?[0-9])'))[1]);  -- di động VN 10 số, không dính số khác
        if v_sdt ~ '^\+?[0-9]{8,15}$' then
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

-- ═════════════ hoi_thoai_cua_the (thay 031): kèm id hội thoại để trả lời ngay trên thẻ ═════════════
create or replace function public.hoi_thoai_cua_the(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
    select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
             'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui), 'kenh', k.kenh, 'trang', k.ten,
             'trang_thai', t.trang_thai, 'hoi_thoai_id', h.id, 'cua_the', h.ban_ghi_id = p_ban_ghi) x
    from public.kh_hoi_thoai h join public.kh_tin_nhan t on t.hoi_thoai_id = h.id join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where t.ban_ghi_id = p_ban_ghi
       or t.ban_ghi_id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_ban_ghi and lk.canh_id = 'chuyen_cong_ty')
       or (h.doi_tac_id = (select doi_tac_id from public.ban_ghi where id = p_ban_ghi) and public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
    order by t.luc desc limit 500) s);
end $$;

-- ═════════════ Quyền gọi ═════════════
revoke execute on function public.ket_noi_lua_chon(uuid, uuid), public.dat_so_huu_ket_noi(uuid, uuid, uuid, uuid),
  public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid), public.ket_noi_cua_the(uuid) from public, anon;
revoke execute on function public.chuyen_lead_noi_bo(uuid, uuid, uuid, uuid), public.ket_noi_cua_the(uuid) from authenticated;
grant execute on function public.ket_noi_lua_chon(uuid, uuid), public.dat_so_huu_ket_noi(uuid, uuid, uuid, uuid) to authenticated;

commit;
