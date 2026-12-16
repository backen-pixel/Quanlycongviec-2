-- 466: THẺ SẢN XUẤT — PHỤ TRÁCH, HẠN CỘT, NGÀY HOÀN THIỆN BỎ NGÀY NGHỈ; XEM TRƯỚC DỜI NGÀY LẮP BÁO ĐỎ
--   (báo cáo thử bốn vai 03/12/2026, mục 4: #19 K13, #20 K19, #14 C5 phần cảnh báo).
--   1. tao_the_san_xuat (thân 293): phụ trách = người mặc định cột đầu ở công ty xưởng (module_buoc_nguoi), KHÔNG lấy Sale (người phụ trách deal)
--      kể cả khi Sale cùng công ty xưởng. Chưa có người mặc định → thẻ không phụ trách, báo quản đốc (nguoi_quan_ly_module: quyền
--      "san_xuat.chot" phạm vi cả công ty ở xưởng). Hạn cột: cột đầu có "số ngày trước lắp" thì như cũ; không có thì = ngày hoàn thiện
--      (trước: chép hạn deal). Ngày hoàn thiện = ngày lắp − 2, rơi Chủ nhật / ngày lễ (lịch công ty xưởng: lich_lam_viec + ngay_le) thì lùi
--      về ngày làm việc trước đó (lui_ve_ngay_lam).
--   2. dat_ngay_lap (thân 416): ngày hoàn thiện đang theo quy định (lắp − 2, có hoặc chưa lùi ngày nghỉ) thì dời theo và lùi ngày nghỉ;
--      thẻ Sản xuất ở cột chưa cài số ngày mà hạn cột đang bằng ngày hoàn thiện → hạn cột đi theo ngày hoàn thiện mới.
--   3. xem_truoc_ngay_lap (thân 416): cùng cách tính như 2; thêm cờ som_hon_xuong cho thẻ Sản xuất khi ngày lắp mới sớm hơn
--      ngày hoàn thiện hiện tại + 2 (giao hàng) hoặc không sau hạn cột xưởng đang giữ. Chỉ cảnh báo, không chặn
--      (biến thành đề nghị cho xưởng duyệt: TRÌNH anh Hùng, chưa làm).
--   Không làm: hạn cột theo "số ngày trước lắp" vẫn tính theo ngày lịch (chuyen_buoc là hàm chung chờ pkmax-bit, 277 lịch công đoạn,
--   lichLui giao diện cùng cách tính — đổi một chỗ thì lệch chỗ khác). Thẻ đã có trước 466 không sửa dữ liệu.
--   SIẾT (Sale không còn tự thành phụ trách thẻ xưởng cùng công ty). Không ai thấy thêm gì: tin báo quản đốc gửi người công ty xưởng,
--   về thẻ của xưởng. Không sửa 5 hàm chung. Hoàn tác: 466_phu_trach_han_the_sx_rollback.sql.
begin;

-- Ngày làm việc gần nhất ≤ p_ngay theo lịch công ty (lịch làm việc + ngày lễ, như cong_trong_khoang 011). Hàm nội bộ.
create function public.lui_ve_ngay_lam(p_cong_ty uuid, p_ngay date) returns date
language plpgsql stable security definer set search_path = '' as $$
declare d date := p_ngay;
begin
  if p_ngay is null then return null; end if;
  for i in 1..60 loop
    if public.cong_trong_khoang(p_cong_ty, d, d, true) > 0 then return d; end if;
    d := d - 1;
  end loop;
  return p_ngay;   -- lịch không có ngày làm nào trong 60 ngày: giữ ngày lịch
end $$;
revoke execute on function public.lui_ve_ngay_lam(uuid, date) from public, anon, authenticated;

-- Quản lý một phần (quản đốc xưởng, trưởng đơn vị lắp): người đang làm ở công ty có quyền "<phần>.chot" phạm vi cả công ty. Hàm nội bộ.
create function public.nguoi_quan_ly_module(p_cong_ty uuid, p_ma text) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select distinct tv.nhan_vien_id from public.thanh_vien tv
  where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
    and public.pham_vi_hieu_luc(tv.he_sinh_thai_id, tv.vai_tro, tv.nhan_vien_id, tv.cong_ty_id, p_ma || '.chot') = 'cong_ty'
$$;
revoke execute on function public.nguoi_quan_ly_module(uuid, text) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.tao_the_san_xuat(p_deal uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_sx uuid; v_ct uuid; v_pb uuid; v_canh jsonb; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid;
        v_ngay date; v_gio time; v_so_ngay_lap int; v_truong jsonb; v_so_ngay int; v_dh uuid; v_nguoi uuid[]; n uuid; v_tay boolean := true;
        v_doi uuid[];
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Chỉ tạo thẻ Sản xuất từ thẻ CRM'; end if;
  if exists (select 1 from public.module_buoc where id = b.buoc_id and loai = 'huy') then raise exception 'Deal đã huỷ'; end if;
  if public.the_sx_cua_deal(p_deal) is not null then raise exception 'Deal này đã có thẻ Sản xuất'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, b.cong_ty_id);
  select m.id into v_sx from public.module m
  join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = b.he_sinh_thai_id
  where m.he_sinh_thai_id = b.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  begin
    v_ngay := nullif(p_du_lieu ->> 'ngay_lap', '')::date;
  exception when others then raise exception 'Ngày lắp không hợp lệ';
  end;
  -- 279: ngày lắp không ở quá khứ; giờ lắp + số ngày lắp (nhiều ngày liền)
  if v_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lắp % đã qua — chọn ngày từ hôm nay', to_char(v_ngay, 'DD/MM/YYYY'); end if;
  -- 280: quy định 7 ngày (QLCV1): kế hoạch ≥ 1 · gia công 2 · hoàn thiện 2 · giao hàng 1 · lắp → ngày lắp sớm nhất = hôm nay + 6
  if v_ngay < (now() at time zone 'Asia/Ho_Chi_Minh')::date + 6 then
    raise exception 'Quy định 7 ngày: ngày lắp sớm nhất % (kế hoạch ≥ 1 ngày · gia công 2 · hoàn thiện 2 · giao hàng 1) — lùi ngày lắp', to_char((now() at time zone 'Asia/Ho_Chi_Minh')::date + 6, 'DD/MM/YYYY');
  end if;
  begin
    v_gio := nullif(p_du_lieu ->> 'gio_lap', '')::time; v_so_ngay_lap := nullif(p_du_lieu ->> 'so_ngay_lap', '')::int;
  exception when others then raise exception 'Giờ / số ngày lắp không hợp lệ';
  end;
  if v_so_ngay_lap is not null and (v_so_ngay_lap < 1 or v_so_ngay_lap > 30) then raise exception 'Số ngày lắp 1–30'; end if;
  -- 281: đèn ưu tiên cho xưởng (QLCV1): Đỏ = cao, Xanh = thấp; trống = theo deal
  if nullif(p_du_lieu ->> 'uu_tien', '') not in ('thap', 'thuong', 'cao') then raise exception 'Mức ưu tiên không hợp lệ'; end if;
  -- 293: thành viên dự án CRM giữ lại (mảng id); không gửi = cả đội của xưởng
  if p_du_lieu ? 'thanh_vien' and jsonb_typeof(p_du_lieu -> 'thanh_vien') <> 'array' then raise exception 'Danh sách thành viên không hợp lệ'; end if;
  v_truong := public.chuan_truong(v_sx, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);
  -- 279: chỉ bàn giao khi deal đã chốt (hộp kéo vào cột có cờ gửi buoc_id — chuyen_buoc kiểm bước đó)
  if nullif(p_du_lieu ->> 'buoc_id', '') is null and not public.da_chot_de_ban_giao(p_deal) then
    raise exception 'Deal chưa chốt — bàn giao Sản xuất khi deal tới cột "%"', coalesce(public.cot_ban_giao(p_deal), 'Thắng');
  end if;

  -- Quy trình đang chạy có đường nối CRM → Sản xuất (cùng công ty): đi đúng đường đó (bản deal đã gắn trước, rồi bản phát hành mới nhất)
  if v_ct = b.cong_ty_id then
    select pb.id, c into v_pb, v_canh
    from public.luong l
    join lateral (select p.* from public.luong_phien_ban p where p.luong_id = l.id
                  order by (p.id = b.luong_phien_ban_id) desc, p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n1
    cross join lateral jsonb_array_elements(pb.do_thi -> 'canh') c
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n2
    where l.he_sinh_thai_id = b.he_sinh_thai_id and l.dang_hoat_dong
      and n1 ->> 'loai' = 'module' and n1 ->> 'module_id' = b.module_id::text
      and c ->> 'den' = n2 ->> 'id' and n2 ->> 'loai' = 'module' and n2 ->> 'module_id' = v_sx::text
      -- đường vào Sản xuất đi thẳng từ nút CRM, hoặc qua nút duyệt / thông báo / rẽ nhánh (nguồn vẫn là deal)
      and (c ->> 'tu' = n1 ->> 'id' or exists (select 1 from jsonb_array_elements(pb.do_thi -> 'nut') nt where nt ->> 'id' = c ->> 'tu' and nt ->> 'loai' <> 'module'))
    order by (pb.id = b.luong_phien_ban_id) desc, (c ->> 'tu' = n1 ->> 'id') desc, l.tao_luc
    limit 1;
  end if;
  if v_canh is not null then
    perform public.luong_den(p_deal, v_pb, v_canh);
    select dich_id into v_id from public.ban_ghi_lien_ket where nguon_id = p_deal and canh_id = v_canh ->> 'id';
    v_tay := false;
    if v_id is null then return null; end if;   -- đường có nút duyệt: thẻ sinh sau khi duyệt (deal chưa chuyển cột)
  end if;

  if v_tay then
    select * into tv from public.thanh_vien where nhan_vien_id = b.phu_trach_id and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    -- 466 (K13): Sale (phụ trách deal) không thành phụ trách thẻ xưởng, kể cả khi cùng công ty xưởng — chỉ dùng khu vực để chọn pipeline (111)
    -- 111: cột bắt đầu theo pipeline của công ty / khu vực thẻ Sản xuất (110)
    v_buoc := public.buoc_bat_dau(v_sx, v_ct, tv.khu_vuc_id);
    if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
    select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
    where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
      and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
    if v_nguoi is not null then
      v_pt := v_nguoi[1];
      select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    end if;
    select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
    perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
    values (b.he_sinh_thai_id, v_ct, v_sx, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
            b.tieu_de,
            -- khách thuộc công ty bán (FK doi_tac theo công ty): xưởng khác công ty không gắn hồ sơ khách, chỉ ghi tên + địa chỉ lắp (không SĐT)
            case when v_ct = b.cong_ty_id then b.mo_ta else nullif(concat_ws(E'\n\n',
              (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '') from public.doi_tac d where d.id = b.doi_tac_id),
              b.mo_ta), '') end,
            -- 466 (K19): cột đầu không cài số ngày trước lắp → hạn cột = ngày hoàn thiện (lắp − 2, lùi ngày nghỉ); không còn chép hạn deal khi có ngày lắp
            v_pt, case when v_pt is not null then tv.phong_ban_id end, tv.khu_vuc_id,
            coalesce(v_ngay - v_so_ngay, public.lui_ve_ngay_lam(v_ct, v_ngay - 2), b.han_chot), b.uu_tien, coalesce(public.toi(), b.nguoi_tao),
            case when v_ct = b.cong_ty_id then b.doi_tac_id end,
            v_ngay, v_truong)
    returning id into v_id;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
    on conflict do nothing;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_deal, v_id, 'tay:san_xuat', null, 'tom_tat');
    foreach n in array (select coalesce(array_agg(distinct x), '{}') from unnest(coalesce(v_nguoi, '{}') || v_pt) x) loop
      continue when n is null;   -- như trước 260: người tự giao cho mình vẫn có thông báo (mở thẻ từ chuông)
      perform public.gui_thong_bao(b.he_sinh_thai_id, n,
        'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
        || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || '). Bấm "Tiếp nhận" khi xưởng nhận lệnh.', v_id);
    end loop;
    -- 466 (K13): cột đầu chưa có người mặc định → thẻ không phụ trách, báo quản đốc xưởng để giao người
    if v_pt is null then
      foreach n in array array(select public.nguoi_quan_ly_module(v_ct, 'san_xuat')) loop
        perform public.gui_thong_bao(b.he_sinh_thai_id, n,
          'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — từ ' || public.nhan_ban_ghi(b)
          || ' (' || (select ten from public.cong_ty where id = b.cong_ty_id) || ') chưa có người phụ trách: cột đầu chưa cài người mặc định. Giao người phụ trách để xưởng nhận lệnh.', v_id);
      end loop;
    end if;
  else
    -- luồng đã tạo thẻ: chỉ bổ sung ngày lắp + trường
    update public.ban_ghi set ngay_lap = v_ngay, truong = coalesce(truong, '{}') || v_truong where id = v_id;
  end if;
  if v_ngay is not null then
    update public.ban_ghi set ngay_lap = v_ngay, gio_lap = coalesce(v_gio, gio_lap), so_ngay_lap = coalesce(v_so_ngay_lap, so_ngay_lap) where id = p_deal;
  end if;
  -- 279: thẻ SX nhận giờ / số ngày lắp theo deal; 280: ngày hoàn thành SX = ngày lắp − 2 (hạn tổng xưởng, như QLCV1) nếu xưởng chưa xếp
  update public.ban_ghi x set gio_lap = d.gio_lap, so_ngay_lap = d.so_ngay_lap, ngay_xong_kh = coalesce(x.ngay_xong_kh, public.lui_ve_ngay_lam(x.cong_ty_id, x.ngay_lap - 2)),   -- 466: lùi ngày nghỉ
    uu_tien = coalesce(nullif(p_du_lieu ->> 'uu_tien', ''), x.uu_tien)   -- 281
  from public.ban_ghi d where d.id = p_deal and x.id = v_id;   -- deal giữ ngày lắp (lời hứa với khách)

  -- 293: đội thành viên dự án của xưởng (thẻ SX) → tham gia thẻ SX; chỉ người còn làm ở xưởng, CRM chỉ bỏ bớt được, không thêm người ngoài đội
  with moi as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select x.id, s.nhan_vien_id, 'tham_gia' from public.ban_ghi x join public.sx_thanh_vien s on s.cong_ty_id = x.cong_ty_id
    where x.id = v_id and s.nhan_vien_id is distinct from x.phu_trach_id
      and (not p_du_lieu ? 'thanh_vien' or p_du_lieu -> 'thanh_vien' ? s.nhan_vien_id::text)
      and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = s.nhan_vien_id and t.cong_ty_id = x.cong_ty_id
        and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing returning nhan_vien_id)
  select array_agg(nhan_vien_id) into v_doi from moi;
  foreach n in array coalesce(v_doi, '{}') loop
    perform public.gui_thong_bao(b.he_sinh_thai_id, n,
      'Bạn được thêm vào dự án ' || public.nhan_ban_ghi(b) || ' — lệnh sản xuất ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || '.', v_id);
  end loop;

  -- Hạng mục cho xưởng: chụp đơn hàng mới nhất chưa huỷ, chưa có đơn thì dòng hàng deal. Giá = 0 (xưởng không thấy giá).
  select c.id into v_dh from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'don_hang' and c.trang_thai <> 'huy' order by c.tao_luc desc limit 1;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.chung_tu_dong d where v_dh is not null and d.chung_tu_id = v_dh
  union all
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where v_dh is null and d.ban_ghi_id = p_deal;

  -- 268: phụ kiện / đá trong hạng mục (báo giá / đơn hàng) → yêu cầu mua cho xưởng, người mua hàng được báo
  perform public.yc_mua_tu_hang_muc(v_id, false);

  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then
    perform public.chuyen_buoc(p_deal, (p_du_lieu ->> 'buoc_id')::uuid, null);
  end if;
  perform public.dong_bo_lich_hen_ke_hoach(p_deal);   -- 279
  return v_id;
end $function$;


-- Ngày hoàn thiện + hạn cột mới của một thẻ Sản xuất / Lắp đặt khi ngày lắp của deal đổi p_cu → p_moi.
-- dat_ngay_lap và xem_truoc_ngay_lap cùng gọi (một cách tính). Hàm nội bộ.
create function public.moc_the_theo_lap(x public.ban_ghi, p_cu date, p_moi date, out ngay_xong date, out han date)
language plpgsql stable security definer set search_path = '' as $$
declare v_so int;
begin
  select g.so_ngay_truoc_lap into v_so from public.module_buoc g where g.id = x.buoc_id;
  -- 280: ngày hoàn thiện đang theo quy định (lắp cũ − 2; 466: có thể đã lùi ngày nghỉ) thì dời theo; xưởng tự xếp thì giữ
  ngay_xong := case when p_moi is not null and x.ngay_xong_kh in (p_cu - 2, public.lui_ve_ngay_lam(x.cong_ty_id, p_cu - 2))
                    then public.lui_ve_ngay_lam(x.cong_ty_id, p_moi - 2) else x.ngay_xong_kh end;
  -- 260: cột có số ngày trước lắp → lắp mới − số ngày; 466: thẻ Sản xuất mà hạn cột đang bằng ngày hoàn thiện → theo ngày hoàn thiện mới
  han := coalesce(p_moi - v_so,
                  case when x.han_chot = x.ngay_xong_kh and (select ma from public.module where id = x.module_id) = 'san_xuat' then ngay_xong end,
                  x.han_chot);
end $$;
revoke execute on function public.moc_the_theo_lap(public.ban_ghi, date, date) from public, anon, authenticated;


CREATE OR REPLACE FUNCTION public.dat_ngay_lap(p_id uuid, p_ngay date, p_ly_do text default null, p_ben_tre text default null)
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
    -- 280 / 466: ngày hoàn thiện + hạn cột mới (moc_the_theo_lap — cùng cách tính với xem_truoc_ngay_lap)
    update public.ban_ghi x set ngay_lap = p_ngay, cap_nhat_luc = now(), ngay_xong_kh = mm.ngay_xong, han_chot = mm.han
    from public.moc_the_theo_lap(d, b.ngay_lap, p_ngay) mm
    where x.id = d.id;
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
CREATE OR REPLACE FUNCTION public.xem_truoc_ngay_lap(p_id uuid, p_ngay date) returns jsonb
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
           'han_cu', x.han_chot, 'han_moi', mm.han,
           'ngay_xong_cu', x.ngay_xong_kh, 'ngay_xong_moi', mm.ngay_xong,
           -- 466 (C5): ngày lắp mới sớm hơn ngày xưởng hoàn thiện hiện tại + 2 (giao hàng) hoặc không sau hạn cột xưởng đang giữ → giao diện tô đỏ
           'som_hon_xuong', coalesce(m.ma = 'san_xuat' and p_ngay is not null and (x.ngay_xong_kh + 2 > p_ngay or x.han_chot >= p_ngay), false),
           'ngay_giao', x.ngay_giao) order by m.ma desc, x.so), '[]')
  into v_the
  from public.ban_ghi x join public.module m on m.id = x.module_id join public.cong_ty c on c.id = x.cong_ty_id
  cross join lateral public.moc_the_theo_lap(x, b.ngay_lap, p_ngay) mm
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
