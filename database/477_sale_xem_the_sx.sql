-- 477: SALE XEM ĐƯỢC THẺ SẢN XUẤT CỦA DEAL MÌNH, CÙNG CÔNG TY — KHÔNG THÀNH PHỤ TRÁCH (báo cáo thử vai vòng 4, 03/12/2026,
--   bai-hoc-2 mục 2: tác dụng phụ của 466; ca 13, 16).
--   Trước 466: tao_the_san_xuat (thân 293) đặt phụ trách thẻ = Sale (phụ trách deal) mỗi khi Sale đang làm ở công ty xưởng → Sale mở được
--     thẻ Sản xuất (và mọi quyền vai trò của Sale cho phép trên thẻ mình phụ trách). Sale không làm ở công ty xưởng → không thấy.
--   Sau 466: Sale không còn là phụ trách → 403 khi mở thẻ (không dừng được đơn mình tạo, không thấy yêu cầu thiết bị; tin đặt / hàng về
--     vẫn gửi Sale là người tạo yêu cầu).
--   Sửa (thân 466 của tao_the_san_xuat, đường tạo tay): thẻ Sản xuất CÙNG CÔNG TY với deal và Sale đang làm ở công ty đó → thêm Sale vào
--     thành viên thẻ với vai "Xem" (theo_doi, 249). Sale KHÔNG thành phụ trách (giữ mục tiêu 466: thẻ không phụ trách thì báo quản đốc).
--     Sale đã là phụ trách / đã có trong đội (293, vai Tham gia) thì giữ nguyên, không hạ vai.
--   Sau sửa Sale thấy: thẻ Sản xuất của deal mình ở cùng công ty, theo quyền vai trò của Sale ở phạm vi "tham gia" trở lên
--     (pham_vi_ban_ghi 249/282: có dòng thành viên, vai nào cũng vậy). Đây là TẬP CON của trước 466: trước đó phụ trách được mọi quyền mà
--     vai trò có phạm vi bất kỳ; giờ chỉ quyền có phạm vi "tham gia"/rộng hơn. Vai "Xem" không vào @Tất cả bình luận (249).
--     LƯU Ý: với người cùng công ty, vai thẻ chỉ là nhãn (249) — "Xem" KHÔNG khoá sửa. Vai Nhân viên mặc định: xem + sửa thẻ (việc, tệp,
--     trường, phát sinh), không bàn giao, không xoá — đúng bằng trước 466. Muốn Sale chỉ xem thì phải đổi pham_vi_ban_ghi (mọi thẻ): TRÌNH anh Hùng.
--   KHÔNG mở: thẻ ở công ty khác với deal (xưởng công ty khác) giữ như sau 466 — Sale không được thêm, kể cả khi Sale làm ở cả hai
--     công ty (cho người bán xem thẻ xưởng công ty khác là quyền giữa công ty: TRÌNH anh Hùng). Dòng thêm KHÔNG có cờ cheo (282).
--     Đường tạo thẻ qua quy trình (luong_den, hàm chung) không đổi — 466 cũng không đổi đường đó.
--   Không làm: thẻ tạo từ 466 tới 477 không bổ sung dữ liệu (CSDL dev; quản trị thêm Sale bằng tab Thành viên nếu cần).
--   NỚI so với sau 466, KHÔNG nới so với trước 466: Sale (phụ trách deal) xem lại thẻ Sản xuất cùng công ty. Có test chéo công ty.
--   Không sửa 5 hàm chung, pham_vi_ban_ghi. Hoàn tác: 477_sale_xem_the_sx_rollback.sql.
begin;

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

  -- 477: Sale (phụ trách deal) vai "Xem" trên thẻ Sản xuất CÙNG công ty với deal, khi Sale đang làm ở đó (trước 466 Sale là phụ trách);
  --      không thành phụ trách (466). Sau đội 293: Sale có trong đội thì giữ vai Tham gia. Thẻ công ty khác: không thêm (TRÌNH anh Hùng).
  if v_tay and v_ct = b.cong_ty_id then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select v_id, b.phu_trach_id, 'theo_doi'
    where b.phu_trach_id is not null and b.phu_trach_id is distinct from v_pt
      and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = b.phu_trach_id and t.cong_ty_id = v_ct
                    and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;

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

commit;
