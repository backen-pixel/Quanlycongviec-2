-- Hoàn tác 072: tao_the_khach về bản 043 (không kiểm số chặn), bỏ hàm + bảng sdt_chan (MẤT danh sách số chặn — xuất ra trước nếu cần).
begin;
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
drop function if exists public.bo_chan_sdt(uuid);
drop function if exists public.chan_sdt(uuid, text, text);
drop function if exists public.sdt_bi_chan(uuid, text);
drop table if exists public.sdt_chan;
delete from public.schema_migrations where ten = '072_sdt_chan';
commit;
