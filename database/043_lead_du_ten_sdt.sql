-- 043: CHỈ TẠO LEAD KHI ĐỦ TÊN + SĐT CỦA KHÁCH (Mạng xã hội › Tự động, từng Trang: tu_dong.tao_the = 'du_ten_sdt')
--   Khách nhắn: tin vẫn ghi, hội thoại vẫn hiện ở Hộp thư; thẻ lead (và tự chuyển về công ty sở hữu, tự giao, báo lead) chỉ tạo
--   khi đã có TÊN (lấy từ Facebook / Zalo) và SĐT (khách gõ trong tin — luôn quét, bỏ số của Trang / shop / nhân viên).
--   Đủ lúc nào tạo lúc đó: tin có SĐT tới / tên lấy được sau / bật Tìm SĐT quét lại tin cũ. Tin trước đó gắn vào thẻ mới.
--   Đang chờ thì nhật ký Tiến trình ghi "Chờ tên / SĐT". Tự trả lời tin đầu vẫn chạy (để hỏi SĐT).
--   Hội thoại chưa có thẻ: xem / trả lời theo quyền module của Trang ở phạm vi cả công ty (như thẻ chưa giao ai).
--   'luon' (hoặc chưa đặt) = như cũ, tạo thẻ ngay tin đầu. Trang hiện có: bật 'du_ten_sdt'.
--   Hoàn tác: đặt mọi Trang về 'luon' (khách nhắn tới là có thẻ). KHÔNG khôi phục hộp thư của 033 khi còn hội thoại chưa có thẻ (sẽ bị ẩn).
begin;

alter table public.tu_dong_nhat_ky drop constraint tu_dong_nhat_ky_viec_check,
  add constraint tu_dong_nhat_ky_viec_check check (viec in ('chay', 'tao_lead', 'chuyen_lead', 'giao_nguoi', 'tra_loi_tin_dau', 'bao_lead', 'tim_sdt', 'lay_ten'));

create index tu_dong_nhat_ky_ht_idx on public.tu_dong_nhat_ky (hoi_thoai_id, id desc);

-- Quyền trên hội thoại: có thẻ → theo thẻ; chưa có thẻ → theo module nhận lead của Trang (phạm vi cả công ty)
create function public.quyen_hoi_thoai(p_hoi_thoai uuid, p_hanh_dong text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select case when h.ban_ghi_id is not null then public.co_quyen_ban_ghi(h.ban_ghi_id, p_hanh_dong)
                else public.pham_vi_ban_ghi(h.cong_ty_id, m.ma || '.' || p_hanh_dong, null, null, null, null) end
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id join public.module m on m.id = k.module_id
    where h.id = p_hoi_thoai), false)
$$;

-- SĐT ở bản khách đã chép sang công ty nhận lead (nhân viên công ty nhập tay) — mới nhất
create function public.sdt_ban_chep(p_doi_tac uuid) returns text
language sql stable security definer set search_path = '' as $$
  select d2.sdt from public.ban_ghi b1
  join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
  join public.ban_ghi b2 on b2.id = lk.dich_id join public.doi_tac d2 on d2.id = b2.doi_tac_id
  where b1.doi_tac_id = p_doi_tac and d2.sdt is not null order by b2.tao_luc desc limit 1
$$;

-- Còn thiếu gì để tạo thẻ: 'tên', 'SĐT', 'tên + SĐT'; đủ → null
create function public.thieu_de_tao_the(p_hoi_thoai uuid) returns text
language sql stable security definer set search_path = '' as $$
  select nullif(concat_ws(' + ',
    case when coalesce(trim(dk.ten_hien_thi), '') = '' then 'tên' end,
    case when d.sdt is null and public.sdt_ban_chep(d.id) is null then 'SĐT' end), '')
  from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
  join public.doi_tac d on d.id = h.doi_tac_id
  left join public.doi_tac_kenh dk on dk.doi_tac_id = h.doi_tac_id and dk.kenh = k.kenh and dk.tai_khoan = k.tai_khoan
  where h.id = p_hoi_thoai
$$;

-- Tạo thẻ lead cho hội thoại (k: cấu hình đang hiệu lực — Trang tắt chạy thì tu_dong rỗng): thẻ ở module nhận lead, gắn tin chưa có thẻ,
-- tự chuyển về công ty sở hữu (037), không chuyển thì tự giao người (034/033) + báo lead mới. Có thẻ đang mở thì trả thẻ đó.
create function public.tao_the_khach(k public.ket_noi_kenh, p_hoi_thoai uuid, p_noi_dung text, p_tat boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; v_dt uuid; v_buoc uuid; v_bg uuid; v_chuyen boolean := false; v_nv uuid;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  v_dt := h.doi_tac_id;
  if h.ban_ghi_id is not null and exists (select 1 from public.ban_ghi where id = h.ban_ghi_id and ket_thuc_luc is null) then
    return jsonb_build_object('ban_ghi_id', h.ban_ghi_id, 'moi', false, 'chuyen', false);
  end if;
  select b.id into v_buoc from public.module m join public.module_buoc b on b.module_id = m.id
  where m.id = k.module_id and m.dang_hoat_dong and b.dang_hoat_dong and b.loai = 'bat_dau' order by b.thu_tu limit 1;
  if v_buoc is null then raise exception 'Module nhận thẻ của kết nối "%" đã ngừng dùng', k.ten; end if;
  update public.doi_tac set sdt = public.sdt_ban_chep(id), cap_nhat_luc = now() where id = v_dt and sdt is null and public.sdt_ban_chep(id) is not null;
  perform pg_advisory_xact_lock(hashtext(k.cong_ty_id::text || k.module_id::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.module_id, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = k.cong_ty_id and module_id = k.module_id), 0) + 1,
          left((select ten from public.doi_tac where id = v_dt) || ' — ' || coalesce(nullif(trim(p_noi_dung), ''), '(tệp / ảnh)'), 300), v_dt)
  returning id into v_bg;
  update public.kh_hoi_thoai set ban_ghi_id = v_bg where id = h.id;
  perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'xong', null);
  if p_tat then perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'chay', 'bo_qua', 'Trang đang tắt chạy tự động'); end if;
  -- Trang có công ty sở hữu (037): chuyển ngay sang CRM công ty đó; lỗi thì giữ ở Marketing chung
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
  -- tin lúc chờ đủ tên + SĐT gắn vào thẻ cuối (sau chuyển: thẻ CRM — người nhận thấy cả trong hộp thư)
  update public.kh_tin_nhan set ban_ghi_id = v_bg where hoi_thoai_id = h.id and ban_ghi_id is null;
  if not v_chuyen then
    -- giao người phụ trách của Trang (034); không có thì người ít việc nhất trong vai trò (033)
    v_nv := case when public.la_thanh_vien_dang_lam(k.phu_trach_id, k.cong_ty_id) then k.phu_trach_id end;
    if v_nv is null and coalesce((k.tu_dong -> 'giao_nguoi' ->> 'bat')::boolean, false) then
      v_nv := public.luong_nguoi_it_viec(k.cong_ty_id, k.tu_dong -> 'giao_nguoi' ->> 'vai_tro', k.module_id);
    end if;
    if v_nv is not null then
      update public.ban_ghi set phu_trach_id = v_nv where id = v_bg and phu_trach_id is null;  -- quy trình giao trước thì giữ
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'giao_nguoi', 'xong', 'Giao ' || (select ho_ten from public.nhan_vien where id = v_nv));
    end if;
    if coalesce((k.tu_dong ->> 'bao_lead_moi')::boolean, false) then
      select phu_trach_id into v_nv from public.ban_ghi where id = v_bg;
      -- lead mới: báo người được giao; chưa giao ai thì báo quản lý đơn vị (đã chuyển thì chuyen_lead_noi_bo đã báo)
      perform public.gui_thong_bao(k.he_sinh_thai_id, x, 'Lead mới từ ' || initcap(k.kenh) || ': ' || left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200), v_bg)
      from (select v_nv x where v_nv is not null
            union select y from public.nguoi_theo_vai(k.cong_ty_id, 'quan_tri') y where v_nv is null) s;
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'bao_lead', 'xong', null);
    end if;
  end if;
  return jsonb_build_object('ban_ghi_id', v_bg, 'moi', true, 'chuyen', v_chuyen);
end $$;

-- Hội thoại đang chờ đủ tên + SĐT (chưa có thẻ mở): đủ rồi thì tạo thẻ (gọi khi vừa có tên / vừa có SĐT ngoài luồng tin)
create function public.tao_the_neu_du(p_hoi_thoai uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh; v_tat boolean := false; kq jsonb;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai;
  if not found then return null; end if;
  select * into k from public.ket_noi_kenh where id = h.ket_noi_id and dang_bat;
  if not found or (k.tu_dong ->> 'tao_the') is distinct from 'du_ten_sdt' then return null; end if;
  if h.ban_ghi_id is not null and exists (select 1 from public.ban_ghi where id = h.ban_ghi_id and ket_thuc_luc is null) then return null; end if;
  if not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = h.id and chieu = 'vao') then return null; end if;
  if public.thieu_de_tao_the(h.id) is not null then return null; end if;
  if (k.tu_dong ->> 'chay') = 'false' then k.tu_dong := '{}'; v_tat := true; end if;
  begin
    kq := public.tao_the_khach(k, h.id,
      (select noi_dung from public.kh_tin_nhan where hoi_thoai_id = h.id and chieu = 'vao' order by luc desc limit 1), v_tat);
  exception when others then
    perform public.ghi_nk_tu_dong(k, h.id, h.doi_tac_id, 'tao_lead', 'loi', sqlerrm);   -- không làm hỏng lưu tên / cài đặt
    return null;
  end;
  return (kq ->> 'ban_ghi_id')::uuid;
end $$;

-- ═════════════ ghi_tin_khach (thay 041): tạo thẻ qua tao_the_khach; chờ đủ tên + SĐT ═════════════
create or replace function public.ghi_tin_khach(p_kenh text, p_tai_khoan text, p_ma_khach text, p_ten_khach text, p_chieu text,
                                                p_ma_tin text, p_noi_dung text, p_tep jsonb, p_luc timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; h public.kh_hoi_thoai; v_dt uuid; v_bg uuid; v_the_moi boolean := false; v_tin uuid;
        v_buoc uuid; v_ten text; v_nv uuid; v_dau boolean; v_sdt text; v_chuyen boolean := false; v_tat boolean := false;
        kg public.ket_noi_kenh; v_cho boolean; v_da_quet boolean := false; v_thieu text; kq jsonb;
begin
  select * into k from public.ket_noi_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and dang_bat;
  if not found then raise exception 'Chưa kết nối % %', p_kenh, p_tai_khoan; end if;
  -- Trang đang tắt "Chạy tự động" (040): bỏ mọi mục tự động (cài đặt từng mục vẫn giữ trong bảng); tự chuyển lead vẫn chạy
  kg := k;   -- cấu hình gốc (SĐT của Trang, mẫu trả lời) để lọc số của phía Trang kể cả khi đang tắt
  v_cho := (k.tu_dong ->> 'tao_the') = 'du_ten_sdt';   -- 043: chỉ tạo lead khi đủ tên + SĐT (không phụ thuộc công tắc chạy)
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
    if v_cho then
      -- chờ đủ tên + SĐT: lấy SĐT ngay trong tin này (luôn quét, lọc số của phía Trang)
      if (select sdt from public.doi_tac where id = v_dt) is null and cardinality(public.sdt_trong_tin(p_noi_dung)) > 0 then
        v_da_quet := true;
        v_sdt := public.sdt_khach(kg, h.id, p_noi_dung);
        if v_sdt is not null then
          update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now() where id = v_dt and sdt is null;
          perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tim_sdt', 'xong', v_sdt);
        else
          perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tim_sdt', 'bo_qua', 'Số trong tin là của Trang / shop / nhân viên');
        end if;
      end if;
      v_thieu := public.thieu_de_tao_the(h.id);
    end if;
    if v_thieu is null then
      kq := public.tao_the_khach(k, h.id, p_noi_dung, v_tat);
      v_bg := (kq ->> 'ban_ghi_id')::uuid; v_chuyen := (kq ->> 'chuyen')::boolean; v_the_moi := coalesce((kq ->> 'moi')::boolean, false);
    else
      -- thẻ cũ đã đóng mà khách nhắn lại lúc đang chờ: bỏ gắn thẻ cũ để hội thoại về lại hộp thư của đơn vị nhận lead
      if h.ban_ghi_id is not null then update public.kh_hoi_thoai set ban_ghi_id = null where id = h.id; end if;
      if (select n.chi_tiet from public.tu_dong_nhat_ky n where n.hoi_thoai_id = h.id and n.viec = 'tao_lead' order by n.id desc limit 1)
         is distinct from 'Chờ ' || v_thieu then
        perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'bo_qua', 'Chờ ' || v_thieu);   -- ghi khi lý do chờ đổi
      end if;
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
      if not v_da_quet
         and exists (select 1 from public.doi_tac where id in (v_dt, (select doi_tac_id from public.ban_ghi where id = v_bg)) and sdt is null)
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
      end if;
    end if;
  end if;
  return jsonb_build_object('hoi_thoai_id', h.id, 'ban_ghi_id', v_bg, 'the_moi', v_the_moi, 'tin_moi', v_tin is not null, 'da_chuyen', v_chuyen);
end $$;

-- ═════════════ dat_ten_khach (thay 041): có tên → tạo thẻ nếu đang chờ ═════════════
create or replace function public.dat_ten_khach(p_kenh text, p_tai_khoan text, p_ma text, p_ten text, p_loi text default null) returns void
language plpgsql security definer set search_path = '' as $$
-- bỏ ký tự điều khiển / đảo chiều chữ (tên do kênh trả về, khách tự đặt)
declare v_dt uuid; v_mac text;
        v_ten text := left(nullif(trim(regexp_replace(coalesce(p_ten, ''), '[\u0001-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]', '', 'g')), ''), 200);
begin
  -- 043: khoá hội thoại trước (như ghi_tin_khach: hội thoại rồi mới khách) — tin có SĐT tới cùng lúc vẫn thấy tên / số của nhau
  perform 1 from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    join public.doi_tac_kenh dk on dk.doi_tac_id = h.doi_tac_id and dk.kenh = k.kenh and dk.tai_khoan = k.tai_khoan
  where dk.kenh = p_kenh and dk.tai_khoan = p_tai_khoan and dk.ma = p_ma for update of h;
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
  -- 043: có tên rồi — hội thoại đang chờ đủ tên + SĐT thì tạo thẻ
  perform public.tao_the_neu_du(h.id) from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
  where h.doi_tac_id = v_dt and k.kenh = p_kenh and k.tai_khoan = p_tai_khoan;
end $$;

-- ═════════════ quet_lai_sdt (thay 042): có số → tạo thẻ nếu đang chờ ═════════════
create or replace function public.quet_lai_sdt(p_ket_noi uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; r record; v_sdt text; v_so int := 0;
begin
  select * into k from public.ket_noi_kenh where id = p_ket_noi;
  if not found or (k.tu_dong ->> 'chay') = 'false' then return 0; end if;
  -- shortcut: chạy trong lần bấm Lưu nên chỉ 100 hội thoại khách nhắn gần nhất; khách cũ hơn có số khi nhắn lại. Nhiều hơn → chuyển sang thợ chạy nền.
  for r in select h.id hoi_thoai_id, h.doi_tac_id, (select doi_tac_id from public.ban_ghi where id = h.ban_ghi_id) dt_the
           from public.kh_hoi_thoai h join public.doi_tac d on d.id = h.doi_tac_id
           where h.ket_noi_id = k.id and d.sdt is null order by h.tin_cuoi_khach desc nulls last limit 100 loop
    select x into v_sdt from (
      select public.sdt_khach(k, r.hoi_thoai_id, t.noi_dung) x, t.luc from public.kh_tin_nhan t
      where t.hoi_thoai_id = r.hoi_thoai_id and t.chieu = 'vao' and t.noi_dung ~ '[0-9]'
      order by t.luc limit 20) s where x is not null order by luc limit 1;
    if v_sdt is not null then
      update public.doi_tac set sdt = v_sdt, cap_nhat_luc = now() where id in (r.doi_tac_id, r.dt_the) and sdt is null;
      perform public.ghi_nk_tu_dong(k, r.hoi_thoai_id, r.doi_tac_id, 'tim_sdt', 'xong', v_sdt || ' (quét lại tin cũ)');
      v_so := v_so + 1;
      perform public.tao_the_neu_du(r.hoi_thoai_id);   -- 043
    end if;
  end loop;
  return v_so;
end $$;

-- ═════════════ dat_tu_dong_ket_noi (thay 041): mục tao_the ═════════════
create or replace function public.dat_tu_dong_ket_noi(p_id uuid, p_tu_dong jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; v_k text; v_ds text[];
begin
  select * into k from public.ket_noi_kenh where id = p_id for update;
  if not found or not public.quan_ly_ket_noi(k.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if p_tu_dong is null or jsonb_typeof(p_tu_dong) <> 'object' then raise exception 'Cấu hình tự động không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_tu_dong) loop
    if v_k <> all (array['tra_loi_tin_dau', 'giao_nguoi', 'bao_lead_moi', 'tim_sdt', 'sdt_trang', 'chay', 'tao_the']) then raise exception 'Không có mục tự động "%"', v_k; end if;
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
  if p_tu_dong ? 'tao_the' and coalesce(p_tu_dong ->> 'tao_the', '') not in ('luon', 'du_ten_sdt') then raise exception 'Cách tạo lead không hợp lệ'; end if;
  if p_tu_dong ? 'chay' and jsonb_typeof(p_tu_dong -> 'chay') <> 'boolean' then raise exception 'Mục bật / tắt không hợp lệ'; end if;
  if not p_tu_dong ? 'tao_the' and k.tu_dong ? 'tao_the' then p_tu_dong := p_tu_dong || jsonb_build_object('tao_the', k.tu_dong -> 'tao_the'); end if;
  if not p_tu_dong ? 'chay' and k.tu_dong ? 'chay' then p_tu_dong := p_tu_dong || jsonb_build_object('chay', k.tu_dong -> 'chay'); end if;
  update public.ket_noi_kenh set tu_dong = p_tu_dong, cap_nhat_luc = now() where id = p_id;
  -- 041: vừa bật "Tìm SĐT" → quét lại tin cũ (khách chưa có số)
  if coalesce((p_tu_dong ->> 'tim_sdt')::boolean, false) and not coalesce((k.tu_dong ->> 'tim_sdt')::boolean, false) then
    perform public.quet_lai_sdt(p_id);
  end if;
end $$;

-- ═════════════ Hộp thư (thay 033): hội thoại chưa có thẻ ═════════════
create or replace function public.hop_thu(p_cong_ty uuid, p_tim text default null, p_chua_doc boolean default false, p_kenh text default null) returns jsonb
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
    where h.cong_ty_id = p_cong_ty and public.quyen_hoi_thoai(h.id, 'xem') and (p_kenh is null or k.kenh = p_kenh)
      and (coalesce(trim(p_tim), '') = '' or d.ten ilike '%' || trim(p_tim) || '%' or d.sdt like '%' || public.chuan_sdt(p_tim) || '%')
      and (not coalesce(p_chua_doc, false) or h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity'))
    order by h.tin_cuoi_luc desc nulls last limit 100) s
$$;

create or replace function public.hop_thu_chi_tiet(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh;
begin
  select * into h from public.kh_hoi_thoai where id = p_id;
  if not found or not public.quyen_hoi_thoai(h.id, 'xem') then raise exception 'Không có quyền xem hội thoại này' using errcode = '42501'; end if;
  select * into k from public.ket_noi_kenh where id = h.ket_noi_id;
  return jsonb_build_object(
    'id', h.id, 'kenh', k.kenh, 'trang', k.ten, 'ban_ghi_id', h.ban_ghi_id,
    'khach', (select jsonb_build_object('id', d.id, 'ten', d.ten, 'sdt', d.sdt) from public.doi_tac d where d.id = h.doi_tac_id),
    'het_han_tra_loi', public.han_tra_loi(k.kenh, h.tin_cuoi_khach),
    'duoc_tra_loi', public.quyen_hoi_thoai(h.id, 'sua') and k.dang_bat and k.trang_thai = 'tot',
    'ly_do_khoa', case when not k.dang_bat or k.trang_thai <> 'tot' then 'Kết nối Trang đang tắt hoặc cần kết nối lại'
                       when not public.quyen_hoi_thoai(h.id, 'sua') then 'Cần quyền sửa thẻ lead để trả lời' end,
    'tin', (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
      select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
               'trang_thai', t.trang_thai, 'loi', t.loi, 'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui)) x
      from public.kh_tin_nhan t
      where t.hoi_thoai_id = h.id and (t.ban_ghi_id is null or t.ban_ghi_id = h.ban_ghi_id or public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
      order by t.luc desc limit 500) s));
end $$;

create or replace function public.hop_thu_da_doc(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.kh_hoi_thoai h where h.id = p_id and public.quyen_hoi_thoai(h.id, 'xem')) then
    raise exception 'Không có quyền xem hội thoại này' using errcode = '42501';
  end if;
  update public.kh_hoi_thoai set doc_luc = now() where id = p_id;
end $$;

create or replace function public.gui_tin_khach(p_hoi_thoai uuid, p_noi_dung text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare h public.kh_hoi_thoai; k public.ket_noi_kenh; v_id uuid; v_han timestamptz;
begin
  select * into h from public.kh_hoi_thoai where id = p_hoi_thoai for update;
  if not found or not public.quyen_hoi_thoai(h.id, 'sua') then raise exception 'Cần quyền sửa thẻ lead để trả lời' using errcode = '42501'; end if;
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

-- Trang hiện có: chỉ tạo lead khi đủ tên + SĐT
update public.ket_noi_kenh set tu_dong = coalesce(tu_dong, '{}') || '{"tao_the": "du_ten_sdt"}', cap_nhat_luc = now();

revoke execute on function public.quyen_hoi_thoai(uuid, text), public.thieu_de_tao_the(uuid), public.sdt_ban_chep(uuid),
  public.tao_the_khach(public.ket_noi_kenh, uuid, text, boolean), public.tao_the_neu_du(uuid) from public, anon, authenticated;

commit;
