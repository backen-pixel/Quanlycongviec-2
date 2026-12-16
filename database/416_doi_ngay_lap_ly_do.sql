-- 416: DỜI NGÀY LẮP TỪ DEAL — XEM TRƯỚC, BẮT LÝ DO, BÁO ĐỘI (chức năng 3.7 — docs/nghien-cuu/reports/Chức năng quản lý dự án ERP.md).
--   1. dat_ngay_lap (thân 280; không file nào sau 280 ghi đè) thêm p_ly_do, p_ben_tre (mặc định null — gọi 2 tham số vẫn chạy):
--      deal ĐÃ có ngày lắp mà đổi → bắt lý do (≥ 3 ký tự); dời muộn hơn hoặc bỏ ngày → bắt thêm bên gây trễ (khách / nội bộ / bên thứ ba).
--      Đặt ngày lắp lần đầu như cũ. Lý do vào nhật ký deal và các thẻ Sản xuất / Lắp đặt (app.ly_do), và vào tin báo.
--      Báo phụ trách + người tham gia của từng thẻ Sản xuất / Lắp đặt đang mở (trước chỉ phụ trách).
--   2. xem_truoc_ngay_lap(deal, ngày): cùng quyền với dat_ngay_lap (Bàn giao của deal). Trả từng thẻ Sản xuất / Lắp đặt sẽ đổi: hạn cột cũ → mới,
--      ngày hoàn thành SX cũ → mới, ngày lấy hàng (không tự đổi), lỗi sẽ gặp (ngày đã qua / trước ngày lấy hàng), cờ dưới 7 ngày.
--      Chỉ tên thẻ, công ty, phụ trách, các ngày — đúng loại Sale đã thấy qua tom_tat_the và lịch hẹn kế hoạch (280). Không mở thêm dữ liệu.
--   SIẾT (đổi ngày lắp đã hẹn phải có lý do). Không sửa 5 hàm chung. Hoàn tác: 416_doi_ngay_lap_ly_do_rollback.sql (trả thân 280).
begin;

drop function public.dat_ngay_lap(uuid, date);
create function public.dat_ngay_lap(p_id uuid, p_ngay date, p_ly_do text default null, p_ben_tre text default null)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.ban_ghi; v_giao date; v_ly text := nullif(trim(coalesce(p_ly_do, '')), ''); v_nhan text; v_ly_cu text; n uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  if b.ngay_lap is not distinct from p_ngay then return; end if;
  -- 279: ngày lắp không ở quá khứ, không trước ngày lấy hàng của thẻ Lắp đặt đang mở
  if p_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(p_ngay, 'DD/MM/YYYY'); end if;
  select max(x.ngay_giao) into v_giao from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);
  if p_ngay < v_giao then
    raise exception 'Ngày lắp % trước ngày lấy hàng % của thẻ Lắp đặt — đổi ngày lấy hàng trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(v_giao, 'DD/MM/YYYY');
  end if;
  -- 416 (3.7): đổi ngày lắp đã hẹn khách → lý do; dời muộn / bỏ ngày → thêm bên gây trễ
  if b.ngay_lap is not null then
    if length(coalesce(v_ly, '')) < 3 then raise exception 'Đổi ngày lắp đã hẹn cần ghi lý do (từ 3 ký tự)'; end if;
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    if p_ben_tre is not null and p_ben_tre not in ('khach', 'noi_bo', 'ben_thu_ba') then raise exception 'Bên gây trễ không hợp lệ'; end if;
    if (p_ngay is null or p_ngay > b.ngay_lap) and p_ben_tre is null then raise exception 'Dời ngày lắp cần chọn bên gây trễ'; end if;
    v_nhan := case when p_ngay is null then 'Bỏ ngày lắp' when p_ngay < b.ngay_lap then 'Lắp sớm hơn' else 'Dời ngày lắp' end
      || case when p_ngay is null or p_ngay > b.ngay_lap then public.ten_ben_tre(p_ben_tre) else '' end || ': ' || v_ly;
    v_ly_cu := current_setting('app.ly_do', true);
    perform set_config('app.ly_do', left(v_nhan, 500), true);
  end if;
  update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now() where id = p_id;
  -- 262: cả thẻ Lắp đặt (con của thẻ Sản xuất — hai bước)
  for d in select x.* from public.ban_ghi x join public.module m on m.id = x.module_id
           where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
             and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                          union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id) loop
    update public.ban_ghi set ngay_lap = p_ngay, cap_nhat_luc = now(),
      -- 280: ngày hoàn thành SX đang theo quy định (= lắp cũ − 2) thì dời theo; xưởng đã tự xếp thì giữ
      ngay_xong_kh = case when d.ngay_xong_kh = b.ngay_lap - 2 and p_ngay is not null then p_ngay - 2 else d.ngay_xong_kh end,
      han_chot = coalesce((select p_ngay - g.so_ngay_truoc_lap from public.module_buoc g where g.id = d.buoc_id and g.so_ngay_truoc_lap is not null), han_chot)
    where id = d.id;
    -- 416: báo phụ trách + người tham gia thẻ (xưởng, đội lắp), kèm lý do
    foreach n in array array(select distinct x from unnest(array[d.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = d.id)) x
                             where x is not null and x is distinct from public.toi()) loop
      perform public.gui_thong_bao(d.he_sinh_thai_id, n, left('Ngày lắp của ' || public.nhan_ban_ghi(d) || ' đổi: '
        || coalesce(to_char(b.ngay_lap, 'DD/MM/YYYY'), 'chưa có') || ' → ' || coalesce(to_char(p_ngay, 'DD/MM/YYYY'), 'bỏ ngày') || coalesce(' — ' || v_nhan, ''), 500), d.id);
    end loop;
  end loop;
  perform public.dong_bo_lich_hen_ke_hoach(p_id);   -- 279
  if v_nhan is not null then perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true); end if;
end $function$;

-- Xem trước khi dời ngày lắp: cùng điều kiện và cách tính với dat_ngay_lap ở trên (sửa một bên thì sửa cả hai)
create function public.xem_truoc_ngay_lap(p_id uuid, p_ngay date) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_giao date; v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_the jsonb;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal để đổi ngày lắp' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Ngày lắp đặt ở deal; thẻ Sản xuất nhận theo deal'; end if;
  select max(x.ngay_giao) into v_giao from public.ban_ghi x join public.module m on m.id = x.module_id
  where m.ma = 'ldvc' and x.ket_thuc_luc is null and x.da_xoa_luc is null and x.id in (select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id
                 union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                       join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_id);
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'so', x.so, 'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten,
           'phu_trach', (select ho_ten from public.nhan_vien where id = x.phu_trach_id),
           'han_cu', x.han_chot, 'han_moi', coalesce(p_ngay - g.so_ngay_truoc_lap, x.han_chot),
           'ngay_xong_cu', x.ngay_xong_kh, 'ngay_xong_moi', case when x.ngay_xong_kh = b.ngay_lap - 2 and p_ngay is not null then p_ngay - 2 else x.ngay_xong_kh end,
           'ngay_giao', x.ngay_giao) order by m.ma desc, x.so), '[]')
  into v_the
  from public.ban_ghi x join public.module m on m.id = x.module_id join public.cong_ty c on c.id = x.cong_ty_id
  left join public.module_buoc g on g.id = x.buoc_id
  where m.ma in ('san_xuat', 'ldvc') and x.ket_thuc_luc is null and x.da_xoa_luc is null
    and x.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_id
                 union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_id);
  return jsonb_build_object('ngay_cu', b.ngay_lap, 'ngay_moi', p_ngay, 'ngay_giao', v_giao,
    'can_ly_do', b.ngay_lap is not null and p_ngay is distinct from b.ngay_lap,
    'can_ben', b.ngay_lap is not null and (p_ngay is null or p_ngay > b.ngay_lap),
    'duoi_7_ngay', p_ngay < v_hom + 6,
    'loi', case when p_ngay < v_hom then 'Ngày lắp ' || to_char(p_ngay, 'DD/MM/YYYY') || ' đã qua'
                when p_ngay < v_giao then 'Ngày lắp trước ngày lấy hàng ' || to_char(v_giao, 'DD/MM/YYYY') || ' — đổi ngày lấy hàng trước' end,
    'the', v_the);
end $function$;

revoke execute on function public.dat_ngay_lap(uuid, date, text, text), public.xem_truoc_ngay_lap(uuid, date) from public, anon;
grant execute on function public.dat_ngay_lap(uuid, date, text, text), public.xem_truoc_ngay_lap(uuid, date) to authenticated;

commit;
