-- 647: THẺ ĐƠN ĐÃ HUỶ / ĐÃ XOÁ KHÔNG HIỆN NÚT "LỆNH SẢN XUẤT" (docs/modules/don-qua-crm-xuong.md DX9) [pkmax-bit 19/12 "Sửa hai lỗi"].
--   Lỗi thấy khi thử trên web 19/12: thẻ đơn ở CRM xưởng đã sang cột huỷ (xưởng từ chối) vẫn hiện nút; bấm thì tao_the_san_xuat chặn đúng
--   nhưng báo "Deal đã huỷ" — người xưởng đọc khó hiểu.
--   Sửa: don_cua_the trả thêm 'da_huy' (thẻ đơn ở cột huỷ hoặc đã xoá). Giao diện thấy da_huy thì ẩn nút, ghi "Đơn đã huỷ".
--   Thay thân: don_cua_the (thân 645). Không đổi luật tạo lệnh (tao_the_san_xuat vẫn chặn như cũ). Không ai thấy thêm gì.
--   Hoàn tác: 647_don_huy_an_nut_lenh_rollback.sql.
begin;

create or replace function public.don_cua_the(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare o public.don_dat_xuong; y public.ban_ghi; x public.ban_ghi;
begin
  if not public.co_quyen_ban_ghi(p_the, 'ban_giao') then return null; end if;
  select * into o from public.don_dat_xuong where deal_ban_id = p_the;
  if o.id is null then return null; end if;
  select * into y from public.ban_ghi where id = o.deal_mua_id;
  select * into x from public.ban_ghi where id = p_the;
  return jsonb_build_object('cong_ty_dat', (select ten from public.cong_ty where id = y.cong_ty_id), 'ngay_lap', y.ngay_lap,
    'co_lenh', public.the_sx_cua_deal(p_the) is not null,
    -- 647: xưởng đã từ chối đơn (thẻ đơn ở cột huỷ) hoặc đã xoá thẻ đơn → không hiện nút
    'da_huy', x.da_xoa_luc is not null or exists (select 1 from public.module_buoc g where g.id = x.buoc_id and g.loai = 'huy'));
end $$;

insert into public.schema_migrations (ten) values ('647_don_huy_an_nut_lenh');
commit;
