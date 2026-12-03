-- 470: LỊCH LẤY HÀNG — MỘT LẦN LƯU, BẮT LÝ DO, BÁO CẢ ĐỘI, GỘP TIN (báo cáo thử vai 03/12, mục 4 #15 — N5, N6).
--   1. dat_lich_giao(thẻ Lắp đặt, ngày, giờ, lý do): ghi ngày + giờ lấy hàng một lần (nút "Lưu"), một tin cho mỗi người.
--      Quyền, kiểm tra như dat_ngay_giao / dat_gio_giao 402 (sửa thẻ Lắp đặt, hoặc Sale có quyền Bàn giao của deal gốc; thẻ kết thúc thì chỉ người sửa thẻ).
--      Ngày / giờ ĐÃ hẹn mà đổi → bắt lý do (3–500 ký tự); lý do vào nhật ký (app.ly_do) và vào tin. Đặt lần đầu như cũ, không cần lý do.
--      Ngày mới không ở quá khứ (như trigger 296) và không sau ngày lắp (279).
--      Báo: phụ trách thẻ Sản xuất nguồn + phụ trách deal gốc (như 279/402) VÀ phụ trách + người tham gia thẻ Lắp đặt (trước chỉ phụ trách). Không báo chính mình.
--      Gộp tin: người nhận còn tin "Ngày lấy hàng của …" CHƯA ĐỌC của cùng thẻ trong 10 phút → thay bằng một tin "lịch gốc → lịch mới";
--      đổi rồi đổi lại về lịch gốc → xoá tin chưa đọc, không gửi tin mới. Tin đã đọc thì gửi tin mới như thường.
--   2. dat_ngay_giao / dat_gio_giao (thân 402) thành vỏ gọi dat_lich_giao, thêm p_ly_do (mặc định null — gọi 2 tham số vẫn chạy khi đặt lần đầu).
--   SIẾT (đổi lịch đã hẹn phải có lý do). Không nới quyền: cùng người được đổi như 402, tin chỉ thêm người tham gia thẻ Lắp đặt (đã xem được thẻ).
--   Không sửa 5 hàm chung, gui_thong_bao. Phần "trong 1 ngày trước ngày lấy thì thành đề nghị" chưa làm (trình anh Hùng).
--   Hoàn tác: 470_lich_lay_hang_rollback.sql.
begin;

drop function public.dat_ngay_giao(uuid, date);
drop function public.dat_gio_giao(uuid, time);

create function public.dat_lich_giao(p_id uuid, p_ngay date, p_gio time, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_deal uuid; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_doi_hen boolean; v_ly_cu text;
  v_moi text; v_tu text; v_nhan text; r record; c record;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not (public.co_quyen_ban_ghi(p_id, 'sua') or public.sale_dieu_khien_ld(p_id)) then   -- 402
    raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi lịch lấy hàng' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Lịch lấy hàng đặt ở thẻ Lắp đặt'; end if;
  if b.ket_thuc_luc is not null and not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Thẻ Lắp đặt đã kết thúc'; end if;   -- 402
  if p_ngay is null and b.ngay_giao is not null then raise exception 'Chọn ngày lấy hàng'; end if;
  if b.ngay_giao is not distinct from p_ngay and b.gio_giao is not distinct from p_gio then return; end if;
  if p_ngay is distinct from b.ngay_giao then
    if p_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then   -- 296 (trigger cũng chặn; kiểm trước để báo trước câu hỏi lý do)
      raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(p_ngay, 'DD/MM/YYYY');
    end if;
    if p_ngay > b.ngay_lap then   -- 279
      raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(b.ngay_lap, 'DD/MM/YYYY');
    end if;
  end if;
  -- 470: ngày / giờ đã hẹn mà đổi → lý do
  v_doi_hen := (b.ngay_giao is not null and p_ngay is distinct from b.ngay_giao) or (b.gio_giao is not null and p_gio is distinct from b.gio_giao);
  if v_doi_hen then
    if length(coalesce(v_ly, '')) < 3 then raise exception 'Đổi lịch lấy hàng đã hẹn cần ghi lý do (từ 3 ký tự)'; end if;
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    v_ly_cu := current_setting('app.ly_do', true);
    perform set_config('app.ly_do', left('Đổi lịch lấy hàng: ' || v_ly, 200), true);
  end if;
  update public.ban_ghi set ngay_giao = p_ngay, gio_giao = p_gio, cap_nhat_luc = now() where id = p_id;
  if v_doi_hen then perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true); end if;

  v_deal := public.the_deal_goc(p_id);
  -- tin: chỉ khi ngày đổi, hoặc giờ đã hẹn đổi (đặt giờ lần đầu như 298: không báo)
  if p_ngay is distinct from b.ngay_giao or b.gio_giao is not null then
    v_moi := coalesce(to_char(p_ngay, 'DD/MM/YYYY') || coalesce(' ' || to_char(p_gio, 'HH24:MI'), ''), 'chưa có');
    v_nhan := 'Ngày lấy hàng của ' || public.nhan_ban_ghi(b) || ' đổi: ';
    -- người nhận và thẻ gắn tin: thẻ Sản xuất nguồn + deal (phụ trách) trước, rồi thẻ Lắp đặt (phụ trách + tham gia); mỗi người một tin
    for r in
      select distinct on (x.nv) x.nv, x.the, x.hst from (
        select s.phu_trach_id nv, s.id the, s.he_sinh_thai_id hst, 1 uu from public.ban_ghi s
        where s.id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_id) or s.id = v_deal
        union all select b.phu_trach_id, b.id, b.he_sinh_thai_id, 2
        union all select n.nhan_vien_id, b.id, b.he_sinh_thai_id, 2 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id
      ) x where x.nv is not null and x.nv is distinct from public.toi() order by x.nv, x.uu
    loop
      v_tu := coalesce(to_char(b.ngay_giao, 'DD/MM/YYYY') || coalesce(' ' || to_char(b.gio_giao, 'HH24:MI'), ''), 'chưa có');
      -- gộp: tin chưa đọc của lần đổi trước (10 phút) → lấy lịch gốc từ tin đó, xoá tin đó
      select t.id, substring(t.noi_dung from ' đổi: (chưa có|\d\d/\d\d/\d{4}(?: \d\d:\d\d)?) → ') tu into c
      from public.thong_bao t
      where t.nhan_vien_id = r.nv and t.ban_ghi_id = r.the and t.da_doc_luc is null and t.tao_luc > now() - interval '10 minutes'
        and t.noi_dung like 'Ngày lấy hàng của % đổi: %'
      order by t.tao_luc desc limit 1;
      if c.id is not null then
        v_tu := coalesce(c.tu, v_tu);
        delete from public.thong_bao where id = c.id;
      end if;
      continue when v_tu = v_moi;   -- đổi rồi đổi lại khi người nhận chưa đọc: không còn gì để báo
      perform public.gui_thong_bao(r.hst, r.nv, left(v_nhan || v_tu || ' → ' || v_moi || coalesce(' — ' || v_ly, ''), 500), r.the);
    end loop;
  end if;
  if v_deal is not null then perform public.dong_bo_lich_hen_ke_hoach(v_deal); end if;   -- 279
end $function$;

create function public.dat_ngay_giao(p_id uuid, p_ngay date, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
begin
  if p_ngay is null then raise exception 'Chọn ngày lấy hàng'; end if;
  perform public.dat_lich_giao(p_id, p_ngay, (select gio_giao from public.ban_ghi where id = p_id), p_ly_do);
end $function$;

create function public.dat_gio_giao(p_id uuid, p_gio time, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
begin
  perform public.dat_lich_giao(p_id, (select ngay_giao from public.ban_ghi where id = p_id), p_gio, p_ly_do);
end $function$;

revoke execute on function public.dat_lich_giao(uuid, date, time, text), public.dat_ngay_giao(uuid, date, text), public.dat_gio_giao(uuid, time, text) from public, anon;
grant execute on function public.dat_lich_giao(uuid, date, time, text), public.dat_ngay_giao(uuid, date, text), public.dat_gio_giao(uuid, time, text) to authenticated;

commit;
