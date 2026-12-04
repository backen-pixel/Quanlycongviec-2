-- 527: SOÁT LẮP ĐẶT VÒNG 2, V2-1 (docs/soat/lap-dat.md) — SĐT khách trong tiêu đề deal không tới người không xem được deal qua THÔNG BÁO.
--   Lỗi: tin gửi xưởng / đội lắp công ty khác chèn nhãn deal (nhan_ban_ghi = "[CRM #số] Tên — SĐT"): tao_the_san_xuat (490) "Lệnh sản xuất mới … từ <deal>",
--   bao_lenh_khi_deal_dung (298) "Deal gốc <deal> đã chuyển Thua / huỷ", cùng loại ở 505 (tạm dừng lệnh), 520 (đơn con). SIẾT, không mở thêm gì cho ai.
--   · Trigger che_sdt_thong_bao (before insert on thong_bao): tin gắn thẻ, có SĐT, người nhận KHÔNG xem được deal gốc của thẻ (nv_xem_ban_ghi)
--     → nội dung bỏ SĐT (bo_sdt). Một chỗ chặn cho mọi đường gửi tin (88 file gọi gui_thong_bao) — không sửa gui_thong_bao, không sửa thân
--     tao_the_san_xuat / bao_lenh_khi_deal_dung / 505 / 520. Người xem được deal (Sale, quản lý) nhận đủ như cũ.
--     Tin không gắn thẻ: không xét (rà 001…526: không lời gọi nào gửi nhãn / tiêu đề thẻ mà không gắn thẻ).
--   · bo_sdt (thân 525): bắt thêm SĐT có ngoặc "(0903) 298 298", "(+84) 903 …" (V2-3).
--   Tin đã gửi trước 527 không sửa. Hoàn tác: 527_che_sdt_thong_bao_rollback.sql.
begin;

create or replace function public.bo_sdt(p text) returns text
language sql immutable set search_path to '' as $function$
  -- "Nguyễn Thị Lan — 0903 298 298 muốn làm tủ" → "Nguyễn Thị Lan muốn làm tủ"; chỉ còn SĐT → "(đã ẩn SĐT)"
  -- 527: cho phép ngoặc quanh đầu số "(0903) 298 298", "(+84) 903 298 298"
  select case when p is not null then coalesce(nullif(
    regexp_replace(regexp_replace(regexp_replace(p,
      '\s*[—:-]?\s*(?:[sS][đĐdD][tT]\s*:?\s*)?\(?(?:\+?84|0)\)?(?:[ .()-]{0,2}\d){9,10}', ' ', 'g'),
      '\s{2,}', ' ', 'g'),
      '^[\s—:-]+|[\s—:-]+$', '', 'g'), ''), '(đã ẩn SĐT)') end
$function$;

create function public.che_sdt_thong_bao() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare v_deal uuid;
begin
  if new.noi_dung ~ '(?:\+?84|0)\)?(?:[ .()-]{0,2}\d){9,10}' then
    v_deal := public.the_deal_goc(new.ban_ghi_id);
    if v_deal is not null and not public.nv_xem_ban_ghi(new.nhan_vien_id, v_deal) then
      new.noi_dung := public.bo_sdt(new.noi_dung);
    end if;
  end if;
  return new;
end $function$;
create trigger che_sdt_thong_bao before insert on public.thong_bao
  for each row when (new.ban_ghi_id is not null) execute function public.che_sdt_thong_bao();
revoke execute on function public.che_sdt_thong_bao() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('527_che_sdt_thong_bao');

commit;
