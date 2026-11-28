-- CHUOI-LUI: chỉ chạy với `--chuoi-lui` (áp đủ → lui 369 → lui 359): sau chuỗi lui, bốn hàm của 359 và gop_doi_tac gọi được, không báo thiếu bảng dấu _cho_sua_nhat_ky. ROLLBACK.
begin;
do $$ declare r record; v_loi text; begin
  assert to_regclass('public._cho_sua_nhat_ky') is null, 'bảng dấu đã bị bỏ sau lui 359';
  assert not exists (select 1 from pg_trigger where tgname in ('chan_sua_xoa', 'chan_rong', 'bat_cong_ty') and not tgisinternal
                     and tgrelid in ('public.nhat_ky'::regclass, 'public.luong_nhat_ky'::regclass, 'public.tu_dong_nhat_ky'::regclass, 'public.nhat_ky_tien'::regclass, 'public.nhat_ky_ca_nhan'::regclass, 'public.nhat_ky_ban_ghi_noi_dung'::regclass)), 'trigger chặn của 359 trên 6 bảng nhật ký đã bỏ';
  assert not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosrc like '%_cho_sua_nhat_ky%'), 'không hàm nào còn nhắc bảng dấu';
  for r in select unnest(array['an_danh_hoa', 'an_danh_khach', 'chuyen_nhat_ky_ca_nhan_cu', 'chuyen_nhat_ky_ban_ghi_cu', 'gop_doi_tac', 'ghi_nk_tu_dong']) as ten loop
    assert exists (select 1 from pg_proc where proname = r.ten and pronamespace = 'public'::regnamespace), 'hàm còn: ' || r.ten;
  end loop;
  -- gọi được (hàm chuyển nhật ký cũ trên CSDL trống trả 0)
  assert public.chuyen_nhat_ky_ca_nhan_cu() >= 0, 'chuyen_nhat_ky_ca_nhan_cu gọi được';
  assert public.chuyen_nhat_ky_ban_ghi_cu() >= 0, 'chuyen_nhat_ky_ban_ghi_cu gọi được';
  -- ba hàm còn lại gọi với đối số không tồn tại: chỉ được lỗi NGHIỆP VỤ, không được lỗi thiếu bảng
  begin perform public.an_danh_hoa('00000000-0000-0000-0000-00000000dead', 'kiểm lui'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert coalesce(v_loi, '') not like '%_cho_sua_nhat_ky%' and coalesce(v_loi, '') not like '%does not exist%', 'an_danh_hoa: ' || coalesce(v_loi, '');
  begin perform public.an_danh_khach('00000000-0000-0000-0000-00000000dead', 'kiểm lui'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert coalesce(v_loi, '') not like '%_cho_sua_nhat_ky%' and coalesce(v_loi, '') not like '%does not exist%', 'an_danh_khach: ' || coalesce(v_loi, '');
  begin perform public.gop_doi_tac('00000000-0000-0000-0000-00000000dead', array['00000000-0000-0000-0000-00000000beef'::uuid]); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert coalesce(v_loi, '') not like '%_cho_sua_nhat_ky%' and coalesce(v_loi, '') not like '%does not exist%', 'gop_doi_tac: ' || coalesce(v_loi, '');
end $$;
rollback;
