-- 460: CỔNG GIAO HÀNG KHÔNG NHẢY QUA ĐƯỢC (C1) + HẠN ĐỢT SO VỚI NGÀY GIAO (N1) + GHI ĐÈ CỔNG BÁO SALE (#2).
--   docs/nghien-cuu/thu-vai/bao-cao-tong-hop.md mục 4 hàng 1–2 (phần "làm được ngay", chỉ SIẾT, không nới quyền ai).
--   · C1: cổng 262 chỉ kiểm khi cột ĐÍCH có cổng → kéo thẻ Lắp đặt nhảy thẳng sang cột sau cổng là qua mặt. Thêm trigger
--     chan_nhay_cong_giao (before update of buoc_id, mọi đường đổi cột đều qua): thẻ đi qua (cột cũ, cột mới] có cột "Cổng giao hàng"
--     thì kiểm thieu_thanh_toan như 262. Sang cột huỷ không kiểm (huỷ không phải giao hàng). Lùi cột không kiểm.
--     Không sửa chuyen_buoc (5 hàm chung, CLAUDE.md 2.3). Đường ghi đè giữ nguyên: ghi_de_cong_giao đặt app.ghi_de_cong = id thẻ,
--     trigger bỏ qua đúng thẻ đó. Câu lỗi bắt đầu "Chưa qua cổng giao hàng" như 262 → giao diện mở sẵn hộp ghi đè (LOI_CONG).
--   · N1: thieu_thanh_toan so hạn đợt với max(hôm nay, ngày giao của thẻ Lắp đặt) thay vì hôm nay — chuyển thẻ sớm trước ngày giao
--     thì đợt "trước giao" vẫn phải thu đủ. Đợt KHÔNG hạn vẫn không tính (K1: tính theo ngày giao là luật tiền, TRÌNH anh Hùng).
--   · #2: ghi_de_cong_giao thật sự vượt cổng (đi qua cột cổng khi chưa thu đủ) → báo người phụ trách deal gốc (Sale) qua gui_thong_bao
--     và ghi một dòng vào dòng thời gian deal (bình luận của người ghi đè). Tin không có số tiền: chỉ tên đợt, hạn, lý do.
--   Thay thân: thieu_thanh_toan (262), ghi_de_cong_giao (275). Không đụng 5 hàm chung, gop_doi_tac, gui_thong_bao, sua_ban_ghi.
--   Hoàn tác: 460_cong_giao_moi_cot_rollback.sql.
begin;

-- Cột có Cổng giao hàng đầu tiên mà thẻ đi qua khi đổi từ cột p_cu sang p_moi; null = không qua cổng nào.
--   Cột cũ khác pipeline / không có → tính mọi cột cổng tới cột mới. Cột mới là huỷ → không tính.
create function public.cong_tren_duong(p_cu uuid, p_moi uuid) returns text
language sql stable security definer set search_path = '' as $$
  select g.ten from public.module_buoc d
  left join public.module_buoc c on c.id = p_cu and c.pipeline_id = d.pipeline_id
  join public.module_buoc g on g.pipeline_id = d.pipeline_id and g.cong_giao_hang and g.dang_hoat_dong
   and g.thu_tu <= d.thu_tu and (c.id is null or g.thu_tu > c.thu_tu)
  where d.id = p_moi and d.loai <> 'huy' and p_cu is distinct from p_moi
  order by g.thu_tu limit 1
$$;

-- Cổng giao hàng (thân 262 + N1): null = đạt; còn lại là lý do (không lộ số tiền). Tổng đã thu trên hoá đơn chưa huỷ của deal phải ≥ tổng
-- các đợt có hạn ≤ max(hôm nay, ngày giao của thẻ). Không có deal gốc / chưa có lịch thanh toán → chặn (fail-closed).
create or replace function public.thieu_thanh_toan(p_id uuid) returns text
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid; v_thu numeric; v_ton numeric := 0; r record;
        v_hom date := greatest((now() at time zone 'Asia/Ho_Chi_Minh')::date, (select ngay_giao from public.ban_ghi where id = p_id));
begin
  v_deal := public.the_deal_goc(p_id);
  if v_deal is null then return 'không tìm thấy deal gốc để kiểm thanh toán'; end if;
  if not exists (select 1 from public.ban_ghi_dot_tt where ban_ghi_id = v_deal) then return 'deal chưa có lịch thanh toán (đợt cọc)'; end if;
  select coalesce(sum(k.so_tien), 0) into v_thu from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
  where c.ban_ghi_id = v_deal and c.trang_thai <> 'huy';
  for r in select ten, so_tien, han from public.ban_ghi_dot_tt where ban_ghi_id = v_deal and han <= v_hom order by han, thu_tu loop
    v_ton := v_ton + r.so_tien;
    if v_ton > v_thu then return format('đợt "%s" (hạn %s) chưa thu đủ', r.ten, to_char(r.han, 'DD/MM/YYYY')); end if;
  end loop;
  return null;
end $function$;

-- C1: mọi đường đổi cột (chuyen_buoc, kéo thả, hàng loạt…) đi qua cột cổng đều phải đạt cổng; ghi đè đúng thẻ thì bỏ qua.
create function public.chan_nhay_cong_giao() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_cong text; v_thieu text;
begin
  if new.buoc_id is not distinct from old.buoc_id then return new; end if;
  if coalesce(current_setting('app.ghi_de_cong', true), '') = new.id::text then return new; end if;
  v_cong := public.cong_tren_duong(old.buoc_id, new.buoc_id);
  if v_cong is null then return new; end if;
  v_thieu := public.thieu_thanh_toan(new.id);
  if v_thieu is not null then
    raise exception 'Chưa qua cổng giao hàng "%": %. Người có quyền ghi đè được (nhập lý do)', v_cong, v_thieu;
  end if;
  return new;
end $$;
create trigger chan_nhay_cong_giao before update of buoc_id on public.ban_ghi for each row execute function public.chan_nhay_cong_giao();

-- Ghi đè cổng (thân 275) + #2: vượt cổng thật thì báo Sale phụ trách deal gốc và ghi dòng vào dòng thời gian deal.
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

revoke execute on function public.cong_tren_duong(uuid, uuid), public.chan_nhay_cong_giao() from public, anon, authenticated;
revoke execute on function public.thieu_thanh_toan(uuid) from public, anon, authenticated;
revoke execute on function public.ghi_de_cong_giao(uuid, uuid, text) from public, anon;
grant execute on function public.ghi_de_cong_giao(uuid, uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('460_cong_giao_moi_cot');

commit;
