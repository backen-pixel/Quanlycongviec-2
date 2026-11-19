-- 041: NHẬT KÝ CHẠY TỰ ĐỘNG (Mạng xã hội › Tự động › Tiến trình)
--   Mỗi việc tự động làm với khách ghi một dòng: tự chuyển lead (sang đâu / lỗi gì), tự giao người, trả lời tin đầu, báo lead,
--   tìm SĐT (lấy được số nào / vì sao bỏ qua: chưa bật, Trang tắt, số của phía Trang), lấy tên (được / kênh báo lỗi gì).
--   Chỉ người "Quản lý kết nối kênh" của đơn vị đọc được (qua hàm). Giữ 30 ngày.
--   Kèm: bật "Tìm SĐT" (từ tắt) → quét lại tin cũ của khách chưa có số; cho hỏi lại tên ngay khách chưa có tên (có cách dự phòng mới, 039).
begin;

create table public.tu_dong_nhat_ky (
  id bigint generated always as identity primary key,
  he_sinh_thai_id uuid not null,
  cong_ty_id uuid not null references public.cong_ty(id) on delete cascade,
  ket_noi_id uuid not null references public.ket_noi_kenh(id) on delete cascade,
  hoi_thoai_id uuid references public.kh_hoi_thoai(id) on delete cascade,
  doi_tac_id uuid references public.doi_tac(id) on delete set null,
  viec text not null check (viec in ('chay', 'chuyen_lead', 'giao_nguoi', 'tra_loi_tin_dau', 'bao_lead', 'tim_sdt', 'lay_ten')),
  ket_qua text not null check (ket_qua in ('xong', 'bo_qua', 'loi')),
  chi_tiet text check (length(chi_tiet) <= 300),
  luc timestamptz not null default now()
);
create index tu_dong_nhat_ky_ds_idx on public.tu_dong_nhat_ky (cong_ty_id, luc desc);
alter table public.tu_dong_nhat_ky enable row level security;   -- không policy: chỉ đọc qua nhat_ky_tu_dong()
revoke all on public.tu_dong_nhat_ky from anon, authenticated;

-- Ghi một dòng (nội bộ); thỉnh thoảng dọn dòng quá 30 ngày của đơn vị
create function public.ghi_nk_tu_dong(k public.ket_noi_kenh, p_hoi_thoai uuid, p_doi_tac uuid, p_viec text, p_kq text, p_chi_tiet text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.id, p_hoi_thoai, p_doi_tac, p_viec, p_kq, left(p_chi_tiet, 300));
  if random() < 0.01 then delete from public.tu_dong_nhat_ky where cong_ty_id = k.cong_ty_id and luc < now() - interval '30 days'; end if;
end $$;

-- Đọc nhật ký của đơn vị (mới → cũ), lọc theo Trang
create function public.nhat_ky_tu_dong(p_cong_ty uuid, p_ket_noi uuid default null, p_toi_da int default 100) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.quan_ly_ket_noi(p_cong_ty) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x order by (x ->> 'id')::bigint desc), '[]') from (
    select jsonb_build_object('id', n.id, 'luc', n.luc, 'viec', n.viec, 'ket_qua', n.ket_qua, 'chi_tiet', n.chi_tiet,
             'kenh', k.kenh, 'trang', k.ten, 'ket_noi_id', k.id, 'khach', d.ten, 'hoi_thoai_id', n.hoi_thoai_id) x
    from public.tu_dong_nhat_ky n join public.ket_noi_kenh k on k.id = n.ket_noi_id left join public.doi_tac d on d.id = n.doi_tac_id
    where n.cong_ty_id = p_cong_ty and (p_ket_noi is null or n.ket_noi_id = p_ket_noi)
    order by n.id desc limit least(greatest(coalesce(p_toi_da, 100), 1), 300)) s);
end $$;

-- Quét lại tin cũ của khách chưa có SĐT (một Trang): số khách đầu tiên theo thời gian. Trả số khách vừa có số.
create function public.quet_lai_sdt(p_ket_noi uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; r record; v_sdt text; v_so int := 0;
begin
  select * into k from public.ket_noi_kenh where id = p_ket_noi;
  if not found then return 0; end if;
  for r in select h.id hoi_thoai_id, h.doi_tac_id, (select doi_tac_id from public.ban_ghi where id = h.ban_ghi_id) dt_the
           from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id
           where h.ket_noi_id = k.id and d.sdt is null limit 500 loop
    select x into v_sdt from (
      select public.sdt_khach(k, r.hoi_thoai_id, t.noi_dung) x, t.luc from public.kh_tin_nhan t
      where t.hoi_thoai_id = r.hoi_thoai_id and t.chieu = 'vao' and cardinality(public.sdt_trong_tin(t.noi_dung)) > 0
      order by t.luc limit 50) s where x is not null order by luc limit 1;
    if v_sdt is not null then
      update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now() where id in (r.doi_tac_id, r.dt_the) and sdt is null;
      perform public.ghi_nk_tu_dong(k, r.hoi_thoai_id, r.doi_tac_id, 'tim_sdt', 'xong', v_sdt || ' (quét lại tin cũ)');
      v_so := v_so + 1;
    end if;
  end loop;
  return v_so;
end $$;

-- ═════════════ dat_ten_khach (thay 038): thêm lý do lỗi, ghi nhật ký ═════════════
drop function public.dat_ten_khach(text, text, text, text);
create function public.dat_ten_khach(p_kenh text, p_tai_khoan text, p_ma text, p_ten text, p_loi text default null) returns void
language plpgsql security definer set search_path = '' as $$
-- bỏ ký tự điều khiển / đảo chiều chữ (tên do kênh trả về, khách tự đặt)
declare v_dt uuid; v_mac text;
        v_ten text := left(nullif(trim(regexp_replace(coalesce(p_ten, ''), '[\u0001-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]', '', 'g')), ''), 200);
begin
  update public.doi_tac_kenh set thu_ten_luc = now(), ten_hien_thi = coalesce(v_ten, ten_hien_thi)
  where kenh = p_kenh and tai_khoan = p_tai_khoan and ma = p_ma
  returning doi_tac_id into v_dt;
  if v_dt is null then return; end if;
  -- 041: nhật ký — lấy được tên / kênh báo lỗi gì
  perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'lay_ten', case when v_ten is not null then 'xong' else 'loi' end,
                                coalesce(v_ten, left(nullif(trim(p_loi), ''), 300), 'Kênh không trả tên'))
  from public.ket_noi_kenh k join public.kh_hoi_thoai h on h.ket_noi_id = k.id and h.doi_tac_id = v_dt
  where k.kenh = p_kenh and k.tai_khoan = p_tai_khoan;
  if v_ten is null then return; end if;
  v_mac := 'Khách ' || initcap(p_kenh) || ' …' || right(p_ma, 4);   -- như ghi_tin_khach
  with dt as (
    select v_dt id
    union select b2.doi_tac_id from public.ban_ghi b1
      join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
      join public.ban_ghi b2 on b2.id = lk.dich_id
    where b1.doi_tac_id = v_dt and b2.doi_tac_id is not null),
  sua as (update public.doi_tac set ten = v_ten, cap_nhat_luc = now() where id in (select id from dt) and ten = v_mac returning id)
  update public.ban_ghi set tieu_de = left(v_ten || substr(tieu_de, length(v_mac) + 1), 300)
  where doi_tac_id in (select id from sua) and starts_with(tieu_de, v_mac || ' — ');   -- chỉ thẻ của khách vừa đổi tên
end $$;

-- ═════════════ dat_tu_dong_ket_noi (thay 040): bật Tìm SĐT → quét lại tin cũ ═════════════
create or replace function public.dat_tu_dong_ket_noi(p_id uuid, p_tu_dong jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; v_k text; v_ds text[];
begin
  select * into k from public.ket_noi_kenh where id = p_id for update;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if p_tu_dong is null or jsonb_typeof(p_tu_dong) <> 'object' then raise exception 'Cấu hình tự động không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_tu_dong) loop
    if v_k <> all (array['tra_loi_tin_dau', 'giao_nguoi', 'bao_lead_moi', 'tim_sdt', 'sdt_trang', 'chay']) then raise exception 'Không có mục tự động "%"', v_k; end if;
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
  -- công tắc chạy (040): không gửi thì giữ trạng thái đang có — lưu các mục không vô tình bật lại Trang đang tắt
  if p_tu_dong ? 'chay' and jsonb_typeof(p_tu_dong -> 'chay') <> 'boolean' then raise exception 'Mục bật / tắt không hợp lệ'; end if;
  if not p_tu_dong ? 'chay' and k.tu_dong ? 'chay' then p_tu_dong := p_tu_dong || jsonb_build_object('chay', k.tu_dong -> 'chay'); end if;
  update public.ket_noi_kenh set tu_dong = p_tu_dong, cap_nhat_luc = now() where id = p_id;
  -- 041: vừa bật "Tìm SĐT" → quét lại tin cũ (khách chưa có số)
  if coalesce((p_tu_dong ->> 'tim_sdt')::boolean, false) and not coalesce((k.tu_dong ->> 'tim_sdt')::boolean, false) then
    perform public.quet_lai_sdt(p_id);
  end if;
end $$;

-- ═════════════ ghi_tin_khach (thay 040): ghi nhật ký từng việc tự động ═════════════
create or replace function public.ghi_tin_khach(p_kenh text, p_tai_khoan text, p_ma_khach text, p_ten_khach text, p_chieu text,
                                                p_ma_tin text, p_noi_dung text, p_tep jsonb, p_luc timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; h public.kh_hoi_thoai; v_dt uuid; v_bg uuid; v_the_moi boolean := false; v_tin uuid;
        v_buoc uuid; v_ten text; v_nv uuid; v_dau boolean; v_sdt text; v_chuyen boolean := false; v_tat boolean := false;
begin
  select * into k from public.ket_noi_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and dang_bat;
  if not found then raise exception 'Chưa kết nối % %', p_kenh, p_tai_khoan; end if;
  -- Trang đang tắt "Chạy tự động" (040): bỏ mọi mục tự động (cài đặt từng mục vẫn giữ trong bảng); tự chuyển lead vẫn chạy
  if (k.tu_dong ->> 'chay') = 'false' then k.tu_dong := '{}'; v_tat := true; end if;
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
    if v_tat then perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chay', 'bo_qua', 'Trang đang tắt chạy tự động'); end if;
    -- Trang có công ty sở hữu (037): chuyển ngay sang CRM công ty đó; lỗi thì giữ ở Marketing chung, không mất tin
    if k.cong_ty_so_huu_id is not null and k.cong_ty_so_huu_id <> k.cong_ty_id
       and exists (select 1 from public.cong_ty where id = k.cong_ty_id and loai = 'chung') then
      begin
        v_bg := public.chuyen_lead_noi_bo(v_bg, k.cong_ty_so_huu_id, k.phu_trach_id, k.khu_vuc_id);
        v_chuyen := true;
        perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chuyen_lead', 'xong', 'Chuyển sang ' || (select ten from public.cong_ty where id = k.cong_ty_so_huu_id));
      exception when others then
        raise warning 'Tự chuyển lead của Trang "%" về công ty sở hữu không được: %', k.ten, sqlerrm;
        perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chuyen_lead', 'loi', sqlerrm);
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
      -- 041: tin có số mà không lấy → ghi lý do vào nhật ký (chưa bật / Trang tắt / số của phía Trang)
      if exists (select 1 from public.doi_tac where id in (v_dt, (select doi_tac_id from public.ban_ghi where id = v_bg)) and sdt is null)
         and cardinality(public.sdt_trong_tin(p_noi_dung)) > 0 then
        if v_tat then
          perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tim_sdt', 'bo_qua', 'Trang đang tắt chạy tự động');
        elsif not coalesce((k.tu_dong ->> 'tim_sdt')::boolean, false) then
          perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tim_sdt', 'bo_qua', 'Chưa bật "Tìm SĐT trong tin nhắn"');
        else
          v_sdt := public.sdt_khach(k, h.id, p_noi_dung);
          if v_sdt is not null then
            update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now()
            where id in (v_dt, (select doi_tac_id from public.ban_ghi where id = v_bg)) and sdt is null;   -- cả khách bên công ty nhận
            perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tim_sdt', 'xong', v_sdt);
          else
            perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tim_sdt', 'bo_qua', 'Số trong tin là của Trang / shop / nhân viên');
          end if;
        end if;
      end if;
      -- thẻ mới ở Marketing chung: giao người phụ trách của Trang (034); không có thì người ít việc nhất trong vai trò (033)
      if v_the_moi and not v_chuyen then
        v_nv := case when public.la_thanh_vien_dang_lam(k.phu_trach_id, k.cong_ty_id) then k.phu_trach_id end;
        if v_nv is null and coalesce((k.tu_dong -> 'giao_nguoi' ->> 'bat')::boolean, false) then
          v_nv := public.luong_nguoi_it_viec(k.cong_ty_id, k.tu_dong -> 'giao_nguoi' ->> 'vai_tro', k.module_id);
        end if;
        if v_nv is not null then
          update public.ban_ghi set phu_trach_id = v_nv where id = v_bg and phu_trach_id is null;  -- quy trình giao trước thì giữ
          perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'giao_nguoi', 'xong', 'Giao ' || (select ho_ten from public.nhan_vien where id = v_nv));
        end if;
      end if;
      -- tin đầu: trả lời tự động (vào hàng gửi; Facebook: trong 24 giờ nên luôn gửi được)
      if v_dau and coalesce((k.tu_dong -> 'tra_loi_tin_dau' ->> 'bat')::boolean, false)
         and public.han_tra_loi(k.kenh, coalesce(p_luc, now())) > now() + interval '5 minutes' then
        insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc, trang_thai)
        values (h.id, v_bg, 'ra', 'qlcv:' || gen_random_uuid(), left(k.tu_dong -> 'tra_loi_tin_dau' ->> 'noi_dung', 1000), now(), 'dang_gui');
        perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tra_loi_tin_dau', 'xong', 'Đã xếp tin trả lời tự động');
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
        perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'bao_lead', 'xong', null);
      end if;
    end if;
  end if;
  return jsonb_build_object('hoi_thoai_id', h.id, 'ban_ghi_id', v_bg, 'the_moi', v_the_moi, 'tin_moi', v_tin is not null, 'da_chuyen', v_chuyen);
end $$;

-- Khách chưa có tên: hỏi lại ngay (lần trước hỏi trước khi có cách dự phòng của 039)
update public.doi_tac_kenh set thu_ten_luc = null where coalesce(trim(ten_hien_thi), '') = '';

revoke execute on function public.ghi_nk_tu_dong(public.ket_noi_kenh, uuid, uuid, text, text, text), public.quet_lai_sdt(uuid),
  public.dat_ten_khach(text, text, text, text, text), public.nhat_ky_tu_dong(uuid, uuid, int) from public, anon;
revoke execute on function public.ghi_nk_tu_dong(public.ket_noi_kenh, uuid, uuid, text, text, text), public.quet_lai_sdt(uuid),
  public.dat_ten_khach(text, text, text, text, text) from authenticated;
grant execute on function public.dat_ten_khach(text, text, text, text, text) to service_role;
grant execute on function public.nhat_ky_tu_dong(uuid, uuid, int) to authenticated;

commit;
