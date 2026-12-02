-- 450: BẢNG ĐIỀU KHIỂN MỘT DỰ ÁN (docs/29) — một hàm ĐỌC gom hai thứ chi_tiet_du_an (285) chưa trả:
--   dieu_khien_du_an(p_deal) → { de_nghi[], ps_han{} }
--   · de_nghi: đề nghị đổi hạn ĐANG CHỜ (415) trên deal và các thẻ của chuỗi. Chỉ dòng mà mình:
--       xem đủ thẻ bị đổi hạn, HOẶC xem đủ thẻ phía người gửi (the_gui — vd. deal của Sale), HOẶC chính mình gửi.
--     Cột như ds_de_nghi_doi_han (415) + cua_toi (mình gửi). Không có cờ "chờ mình duyệt": quyền duyệt hàm duyet_de_nghi_doi_han tự kiểm.
--   · ps_han: { id sổ phát sinh: số ngày ảnh hưởng hạn } (425 so_ngay_han) — chỉ phát sinh trên thẻ mình xem đủ. Không có tiền.
--   Quyền + chuỗi thẻ lấy nguyên từ chi_tiet_du_an (gọi nó: không có quyền thì cùng câu lỗi). KHÔNG thấy thêm thẻ hay dữ liệu nào.
--   Không sửa hàm nào. Hoàn tác: 450_dieu_khien_du_an_rollback.sql.
begin;

create function public.dieu_khien_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v jsonb := public.chi_tiet_du_an(p_deal); v_ids uuid[]; v_duoc uuid[]; v_toi uuid := public.toi();
begin
  v_ids := p_deal || array(select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'the') e);
  select coalesce(array_agg(i), '{}') into v_duoc from unnest(v_ids) i where public.co_quyen_ban_ghi(i, 'xem');
  return jsonb_build_object(
    'de_nghi', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'loai', r.loai, 'ban_ghi_id', r.ban_ghi_id, 'han_cu', r.han_cu,
          'han_moi', r.han_moi, 'ly_do', r.ly_do, 'ben_tre', r.ben_tre, 'nguoi_gui', n.ho_ten, 'tao_luc', r.tao_luc,
          'cua_toi', r.nguoi_gui = v_toi) order by r.tao_luc), '[]')
      from public.de_nghi_doi_han r join public.nhan_vien n on n.id = r.nguoi_gui
      where r.trang_thai = 'cho' and r.ban_ghi_id = any (v_ids)
        and (r.ban_ghi_id = any (v_duoc) or r.the_gui = any (v_duoc) or r.nguoi_gui = v_toi)),
    'ps_han', (select coalesce(jsonb_object_agg(p.id, p.so_ngay_han), '{}')
      from public.ban_ghi_phat_sinh p where p.ban_ghi_id = any (v_duoc) and p.so_ngay_han is not null));
end $function$;

revoke execute on function public.dieu_khien_du_an(uuid) from public, anon;
grant execute on function public.dieu_khien_du_an(uuid) to authenticated;

commit;
