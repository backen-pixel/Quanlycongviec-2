-- 072: SỐ ĐIỆN THOẠI CHẶN (docs/14 #7, như crm_auto_lead_blocked_phones của QLCV1). Theo hệ sinh thái, khớp 9 số cuối (sdt9, 070).
--   · Khách nhắn Facebook / Zalo mà SĐT (của khách, hoặc bản đã chép sang công ty nhận lead) nằm trong danh sách chặn → KHÔNG tạo thẻ
--     lead: tin vẫn ghi, hội thoại vẫn ở Hộp thư ("Chưa có lead"), nhật ký Tiến trình ghi "SĐT bị chặn". Bỏ chặn rồi thì tin sau tạo thẻ.
--   · Chỉ chặn việc TỰ tạo lead; nhân viên vẫn tạo / gắn khách bằng tay được. Thẻ đã có trước khi chặn giữ nguyên.
--   · Xem / thêm / bỏ: quản trị HST (Cài đặt CRM › Số chặn). SĐT là dữ liệu cá nhân nên người khác không đọc được bảng.
--   · tao_the_khach: chép nguyên bản 043, thêm một đoạn kiểm số chặn trước khi tạo thẻ.
--   Hoàn tác: 072_sdt_chan_rollback.sql (đưa tao_the_khach về bản 043, bỏ bảng).
begin;

create table public.sdt_chan (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id) on delete cascade,
  so9 text not null check (so9 ~ '^[0-9]{9}$'),
  sdt text not null check (sdt ~ '^\+?[0-9]{8,15}$'),
  ghi_chu text check (length(ghi_chu) <= 300),
  tao_boi uuid references public.nhan_vien(id) on delete set null,
  tao_luc timestamptz not null default now(),
  unique (he_sinh_thai_id, so9)
);
alter table public.sdt_chan enable row level security;
create policy doc on public.sdt_chan for select to authenticated using (he_sinh_thai_id in (select public.hst_toi_quan_tri()));
revoke all on public.sdt_chan from anon, authenticated;
grant select on public.sdt_chan to authenticated;

create function public.sdt_bi_chan(p_hst uuid, p_sdt text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.sdt_chan where he_sinh_thai_id = p_hst and so9 = public.sdt9(p_sdt))
$$;

-- Thêm (số đã có thì cập nhật ghi chú) — quản trị HST
create function public.chan_sdt(p_hst uuid, p_sdt text, p_ghi_chu text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v text := public.chuan_sdt(p_sdt); v_id uuid;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if v is null or v !~ '^\+?[0-9]{8,15}$' or public.sdt9(v) is null then raise exception 'Số điện thoại không hợp lệ'; end if;
  insert into public.sdt_chan (he_sinh_thai_id, so9, sdt, ghi_chu, tao_boi)
  values (p_hst, public.sdt9(v), v, nullif(trim(p_ghi_chu), ''), public.toi())
  on conflict (he_sinh_thai_id, so9) do update set ghi_chu = coalesce(excluded.ghi_chu, public.sdt_chan.ghi_chu)
  returning id into v_id;
  return v_id;
end $$;

create function public.bo_chan_sdt(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.sdt_chan where id = p_id;
  if v_hst is null then raise exception 'Không có số chặn này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  delete from public.sdt_chan where id = p_id;
end $$;

-- ═════════════ tao_the_khach (bản 043 + kiểm số chặn) ═════════════
create or replace function public.tao_the_khach(k public.ket_noi_kenh, p_hoi_thoai uuid, p_noi_dung text, p_tat boolean) returns jsonb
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
  -- 072: SĐT nằm trong danh sách chặn của HST → không tạo thẻ (tin vẫn ghi, hội thoại về hộp thư của đơn vị nhận lead)
  if public.sdt_bi_chan(k.he_sinh_thai_id, (select coalesce(sdt, public.sdt_ban_chep(id)) from public.doi_tac where id = v_dt)) then
    if h.ban_ghi_id is not null then update public.kh_hoi_thoai set ban_ghi_id = null where id = h.id; end if;
    if (select n.chi_tiet from public.tu_dong_nhat_ky n where n.hoi_thoai_id = h.id and n.viec = 'tao_lead' order by n.id desc limit 1)
       is distinct from 'SĐT bị chặn' then
      perform public.ghi_nk_tu_dong(k, h.id, v_dt, 'tao_lead', 'bo_qua', 'SĐT bị chặn');
    end if;
    return jsonb_build_object('ban_ghi_id', null, 'moi', false, 'chuyen', false);
  end if;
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

revoke execute on function public.sdt_bi_chan(uuid, text) from public, anon, authenticated;
revoke execute on function public.chan_sdt(uuid, text, text), public.bo_chan_sdt(uuid) from public, anon;
grant execute on function public.chan_sdt(uuid, text, text), public.bo_chan_sdt(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('072_sdt_chan');
commit;
