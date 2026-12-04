-- 500: GHI ĐÈ CỔNG GIAO HÀNG BÁO CẢ NGƯỜI CHỐT TIỀN (danh-muc C-12, ke-toan K-11; ca 1, 2, 3, 6, 9, 19).
--   Trước: ghi_de_cong_giao (460) vượt cổng thật chỉ báo Sale phụ trách deal gốc. Nay báo qua bao_nguoi_chot_tien (481): người chốt tiền
--   công ty BÁN (quyền "crm.chot" phạm vi cả công ty — chưa có vai Kế toán, TRÌNH) + Sale; không báo chính người ghi đè. Tin giữ nguyên chữ
--   của 460: tên cổng, thẻ, tên đợt + hạn, lý do — KHÔNG số tiền. Dòng thời gian deal giữ như 460.
--   Phần "dời hạn đợt đã tới hạn = ghi đè" của C-12 đã có ở 481 (luu_dot_tt) — không làm lại. Chặn cứng bàn giao khi chưa xác nhận cọc: TRÌNH.
--   Thay thân: ghi_de_cong_giao (thân 460). Không sửa 5 hàm chung, gop_doi_tac, gui_thong_bao, bao_nguoi_chot_tien.
--   SIẾT (thêm người nhận tin, không thêm số). Không ai thấy thêm tiền. Hoàn tác: 500_ghi_de_cong_bao_chot_tien_rollback.sql.
begin;

create or replace function public.ghi_de_cong_giao(p_id uuid, p_buoc uuid, p_ly_do text)
 returns void language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; dl public.ban_ghi; v_cong text; v_thieu text; v_tin text;
begin
  if not public.co_quyen_ban_ghi(p_id, 'ghi_de_cong') then raise exception 'Cần quyền "Ghi đè cổng giao hàng"' using errcode = '42501'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 10 then raise exception 'Ghi lý do ghi đè (ít nhất 10 ký tự)'; end if;
  select * into b from public.ban_ghi where id = p_id;
  v_cong := public.cong_tren_duong(b.buoc_id, p_buoc);
  if v_cong is not null then v_thieu := public.thieu_thanh_toan(p_id); end if;
  perform set_config('app.ghi_de_cong', p_id::text, true);
  perform public.chuyen_buoc(p_id, p_buoc, 'Ghi đè cổng giao hàng: ' || trim(p_ly_do));
  perform set_config('app.ghi_de_cong', '', true);
  if v_thieu is null then return; end if;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(p_id) and da_xoa_luc is null;
  if not found then return; end if;
  v_tin := 'Ghi đè cổng giao hàng "' || v_cong || '" ở ' || public.nhan_ban_ghi(b) || ' khi ' || v_thieu || '. Lý do: ' || trim(p_ly_do);
  perform public.bao_nguoi_chot_tien(dl, v_tin, true);   -- 500: người chốt tiền công ty bán + Sale (trước chỉ Sale)
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (dl.id, public.toi(), left(v_tin, 5000));
end $function$;
revoke execute on function public.ghi_de_cong_giao(uuid, uuid, text) from public, anon;
grant execute on function public.ghi_de_cong_giao(uuid, uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('500_ghi_de_cong_bao_chot_tien');

commit;
