-- Hoàn tác 500: trả thân 460 của ghi_de_cong_giao (chỉ báo Sale). Thông báo đã gửi giữ nguyên (là dấu vết). Không mất dữ liệu tiền.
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
  perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, v_tin, dl.id);
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (dl.id, public.toi(), left(v_tin, 5000));
end $function$;
revoke execute on function public.ghi_de_cong_giao(uuid, uuid, text) from public, anon;
grant execute on function public.ghi_de_cong_giao(uuid, uuid, text) to authenticated;

delete from public.schema_migrations where ten = '500_ghi_de_cong_bao_chot_tien';

commit;
