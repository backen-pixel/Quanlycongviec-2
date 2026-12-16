-- 610: KHO CỦA ĐƠN NÀY (docs/36 D4 Q4.1 — pkmax-bit 16/12 "Kho của đơn"). Chỉ xem, trên tab Vật tư – Tiền của trang dự án.
--   kho_cua_du_an(deal) → [{ the, hang, don_vi, kho, nhap, xuat, moi_nhat }] gom theo (thẻ, hàng, kho) từ sổ kho (264):
--     · nhap: hàng nhận vào kho từ dòng đơn mua có gắn yêu cầu vật tư của thẻ (don_mua_dong.yeu_cau_id → yeu_cau_vat_tu.ban_ghi_id);
--     · xuat: hàng xuất kho ghi cho thẻ (kho_phat_sinh.ban_ghi_id). Dòng điều chỉnh (kiểm kê) không gắn thẻ nên không tính.
--   Quyền: gọi chi_tiet_du_an (285) — cùng câu lỗi, cùng chuỗi thẻ; chỉ lấy sổ kho của thẻ mình xem ĐỦ (co_quyen_ban_ghi 'xem'), deal chỉ khi xem được deal.
--   NỚI (nhỏ, chỉ xem): người xem được thẻ thấy số lượng nhận / xuất kho của CHÍNH thẻ đó và tên kho, kể cả khi không có 'kho.xem' ở công ty kho.
--     Không trả đơn giá / giá vốn, không nhà cung cấp, không dòng của thẻ khác. Có test chéo công ty.
--   Không sửa hàm nào, không đổi dữ liệu. Hoàn tác: 610_kho_cua_du_an_rollback.sql.
create function public.kho_cua_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare v jsonb := public.chi_tiet_du_an(p_deal); v_xem uuid[];
begin
  select coalesce(array_agg(i), '{}') into v_xem
  from unnest(p_deal || array(select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'the') e)) i where public.co_quyen_ban_ghi(i, 'xem');
  return (
    with ps as (
      select k.ban_ghi_id as the, k.hang_hoa_id, k.kho_id, k.loai, k.so_luong, k.tao_luc
      from public.kho_phat_sinh k where k.loai = 'xuat' and k.ban_ghi_id = any (v_xem)
      union all
      select y.ban_ghi_id, k.hang_hoa_id, k.kho_id, k.loai, k.so_luong, k.tao_luc
      from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.kho_phat_sinh k on k.don_mua_dong_id = l.id
      where y.ban_ghi_id = any (v_xem) and k.loai = 'nhap'
    ), g as (
      select the, hang_hoa_id, kho_id, coalesce(sum(so_luong) filter (where loai = 'nhap'), 0) as nhap,
        coalesce(sum(so_luong) filter (where loai = 'xuat'), 0) as xuat, max(tao_luc) as moi_nhat
      from ps group by the, hang_hoa_id, kho_id
    )
    select coalesce(jsonb_agg(jsonb_build_object('the', g.the, 'hang', h.ten, 'don_vi', h.don_vi, 'kho', kh.ten,
        'nhap', g.nhap, 'xuat', g.xuat, 'moi_nhat', g.moi_nhat) order by h.ten, kh.ten), '[]')
    from g join public.hang_hoa h on h.id = g.hang_hoa_id join public.kho kh on kh.id = g.kho_id);
end $$;
revoke execute on function public.kho_cua_du_an(uuid) from public, anon;
grant execute on function public.kho_cua_du_an(uuid) to authenticated;
