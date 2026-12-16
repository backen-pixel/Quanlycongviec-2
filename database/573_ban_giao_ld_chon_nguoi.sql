-- 573: SỬA SAU THỬ VAI VÒNG 12 (docs/nghien-cuu/thu-vai/vong-12/bao-cao-tong-hop.md, "Ba chỗ nặng nhất").
--   L1 (chặn việc, lần 3): hộp Bàn giao Lắp đặt không có ô chọn người lắp → đơn vị lắp chưa đặt người mặc định ở cột bắt đầu thì thẻ Lắp đặt
--     sinh ra "Chưa giao", 0 thành viên, không ai được báo, đội lắp không thấy thẻ.
--     Sửa: · la_nguoi_lap(công ty, nv): đang làm ở công ty đó và vai có quyền ldvc.xem (hoặc quản trị HST) — phụ trách thấy được thẻ.
--          · ds_nguoi_lap(công ty, module ldvc): danh sách đó, người mặc định cột bắt đầu xếp trước (mac_dinh = true).
--          · ds_cong_ty_ldvc (thân 282): mỗi đơn vị kèm 'nguoi' để hộp bàn giao có ô chọn.
--          · tao_the_ldvc (thân 530): nhận p_du_lieu.phu_trach_id (tuỳ chọn) — người được chọn làm phụ trách, được báo; người mặc định
--            vẫn vào làm Tham gia. Không gửi thì như 530 (đường kế hoạch từ deal 271 không đổi).
--   L3: câu chặn thẻ Lắp đặt nhắc cột "Bàn giao Lắp đặt" không có thật → ldvc_cho_xuong (thân 279) nêu tên cột có cờ tao_ldvc của
--     pipeline thẻ Sản xuất (không có thì cột thắng). Chỉ đổi chữ, không đổi điều kiện chặn.
--   NỚI nhẹ: người sửa được thẻ Sản xuất thấy tên (không SĐT, không email) các nhân viên có quyền Lắp đặt của đơn vị lắp trong cùng HST.
--   Không đụng 5 hàm chung, gop_doi_tac. Hoàn tác: 573_ban_giao_ld_chon_nguoi_rollback.sql.
begin;

create function public.la_nguoi_lap(p_cong_ty uuid, p_nv uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select exists (select 1 from public.thanh_vien t
    where t.nhan_vien_id = p_nv and t.cong_ty_id = p_cong_ty and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)
      and (t.he_sinh_thai_id in (select h.he_sinh_thai_id from public.quan_tri_he_sinh_thai h where h.nhan_vien_id = p_nv)
           or public.pham_vi_hieu_luc(t.he_sinh_thai_id, t.vai_tro, t.nhan_vien_id, t.cong_ty_id, 'ldvc.xem') is not null))
$function$;

create function public.ds_nguoi_lap(p_cong_ty uuid, p_ld uuid) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'ten', x.ho_ten, 'mac_dinh', x.mac_dinh) order by not x.mac_dinh, x.thu_tu, x.ho_ten), '[]')
  from (select n.id, n.ho_ten, d.thu_tu is not null mac_dinh, d.thu_tu
        from public.nhan_vien n
        left join lateral (select min(b.thu_tu) thu_tu from public.module_buoc_nguoi b
                           where b.buoc_id = public.buoc_bat_dau(p_ld, p_cong_ty, null) and b.cong_ty_id = p_cong_ty and b.nhan_vien_id = n.id) d on true
        where n.trang_thai <> 'nghi_viec' and public.la_nguoi_lap(p_cong_ty, n.id)
          and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = n.id and t.cong_ty_id = p_cong_ty)) x
$function$;
-- chỉ gọi từ hàm security definer khác (ds_cong_ty_ldvc, tao_the_ldvc)
revoke execute on function public.la_nguoi_lap(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.ds_nguoi_lap(uuid, uuid) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.ds_cong_ty_ldvc(p_sx uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ld uuid;
begin
  select * into b from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'sua') or public.toi_la_thanh_vien_cheo(p_sx) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  select id into v_ld from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'ldvc' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten, 'nguoi', public.ds_nguoi_lap(c.id, v_ld)) order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_ld where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'ngay_lap', b.ngay_lap, 'co_ldvc', public.the_ldvc_cua(p_sx) is not null);
end $function$;

CREATE OR REPLACE FUNCTION public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean; v_gio time;
        v_lap date; v_gio_lap time; v_so_ngay_lap int;   -- 530
        v_chon uuid;   -- 573
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  -- 271: ke_hoach_ldvc đã kiểm quyền sửa deal rồi đặt cờ phiên = id thẻ Sản xuất (không gọi được qua API: chỉ hàm public lộ ra)
  -- coalesce: cờ chưa đặt thì current_setting trả null — so sánh null làm lệnh kiểm quyền dưới bị bỏ qua
  v_tu_deal := found and coalesce(current_setting('app.ldvc_tu_deal', true) = p_sx::text, false);
  if not found or not (v_tu_deal or (public.co_quyen_ban_ghi(p_sx, 'sua') and not public.toi_la_thanh_vien_cheo(p_sx))) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ bàn giao Lắp đặt từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if public.the_ldvc_cua(p_sx) is not null then raise exception 'Thẻ Sản xuất này đã bàn giao Lắp đặt'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  select m.id into v_ld from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'ldvc' and m.dang_hoat_dong;
  if v_ld is null then raise exception 'Công ty này chưa dùng module Lắp đặt – Vận chuyển'; end if;
  begin v_giao := nullif(p_du_lieu ->> 'ngay_giao', '')::date; exception when others then raise exception 'Ngày giao không hợp lệ'; end;
  if v_giao is null then raise exception 'Chọn ngày giao hàng'; end if;
  v_ghi_chu := nullif(left(trim(coalesce(p_du_lieu ->> 'ghi_chu', '')), 1000), '');
  begin v_gio := nullif(p_du_lieu ->> 'gio_giao', '')::time; exception when others then raise exception 'Giờ lấy hàng không hợp lệ'; end;   -- 298
  v_deal := public.the_deal_goc(p_sx);
  select * into dl from public.ban_ghi where id = v_deal;
  -- 279: lấy hàng không ở quá khứ, không sau ngày lắp
  if v_giao < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(v_giao, 'DD/MM/YYYY'); end if;
  -- 530: đơn làm lại có ngày lắp riêng (520) → lịch lắp của chính thẻ đó; còn lại theo deal như 526
  if s.lap_rieng then
    v_lap := s.ngay_lap; v_gio_lap := s.gio_lap; v_so_ngay_lap := s.so_ngay_lap;
  else
    v_lap := coalesce(dl.ngay_lap, s.ngay_lap); v_gio_lap := coalesce(dl.gio_lap, s.gio_lap); v_so_ngay_lap := coalesce(dl.so_ngay_lap, s.so_ngay_lap);
  end if;
  if v_giao > v_lap then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(v_giao, 'DD/MM/YYYY'), to_char(v_lap, 'DD/MM/YYYY');
  end if;

  v_buoc := public.buoc_bat_dau(v_ld, v_ct, null);
  if v_buoc is null then raise exception 'Module Lắp đặt chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  -- 573 (vòng 12 L1): người lắp chọn ở hộp bàn giao đứng đầu (phụ trách); người mặc định của cột vẫn vào thẻ làm Tham gia
  begin v_chon := nullif(p_du_lieu ->> 'phu_trach_id', '')::uuid; exception when others then raise exception 'Người lắp không hợp lệ'; end;
  if v_chon is not null then
    if not public.la_nguoi_lap(v_ct, v_chon) then raise exception 'Người lắp không thuộc đơn vị lắp đặt này hoặc chưa có quyền xem Lắp đặt'; end if;
    v_nguoi := array[v_chon] || array_remove(coalesce(v_nguoi, '{}'), v_chon);
  end if;
  v_pt := v_nguoi[1];
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_ld::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao, gio_lap, so_ngay_lap, gio_giao)
  values (s.he_sinh_thai_id, v_ct, v_ld, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_ld), 0) + 1,
          s.tieu_de,
          -- 298 (docs/13 TT6 luật 6): đội lắp chỉ thấy tên viết tắt + địa chỉ lắp; SĐT xem qua xem_sdt_lenh_lap (có nhật ký); không chép mô tả deal
          -- 497: địa chỉ lắp riêng của deal, trống thì địa chỉ khách
          nullif(concat_ws(E'\n\n',
            case when dl.id is not null then (select nullif(concat_ws(' — ', 'Khách: ' || public.ten_viet_tat(d.ten),
                                                     'Địa chỉ lắp: ' || coalesce(nullif(dl.dia_chi_lap, ''), nullif(d.dia_chi, ''))), '')
                                                 from public.doi_tac d where d.id = dl.doi_tac_id)
                 else s.mo_ta end,
            'Ghi chú VC: ' || v_ghi_chu), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(s.ngay_lap - v_so_ngay, v_giao), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          null, v_lap, v_giao, v_gio_lap, v_so_ngay_lap, v_gio)   -- 530   -- 298: không gắn khách (RLS doi_tac mở theo thẻ gắn khách)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  -- 279: người lắp (phụ trách + người mặc định) vào thành viên deal nếu thuộc công ty của deal (như QLCV1 thêm người VC vào deal)
  if dl.id is not null then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, do_lap_dat)   -- 526: đánh dấu dòng do giao đội lắp thêm
    select distinct dl.id, x, 'tham_gia', v_id from unnest(coalesce(v_nguoi, '{}') || v_pt) x
    where x is not null and x is distinct from dl.phu_trach_id and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x and t.cong_ty_id = dl.cong_ty_id
      and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where d.ban_ghi_id = p_sx;
  foreach n in array coalesce(v_nguoi, '{}') loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, n,
      case when v_tu_deal
        then 'Kế hoạch lắp đặt ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — xưởng đang sản xuất, dự kiến lấy hàng ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.'
        else 'Lệnh lắp đặt mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — giao ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.' end, v_id);
  end loop;
  -- tạo từ kế hoạch deal: người lập là Sale của deal — không tự báo cho mình
  if dl.id is not null and not v_tu_deal then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, public.nhan_ban_ghi(dl) || ' đã bàn giao lắp đặt cho '
      || (select ten from public.cong_ty where id = v_ct) || ', giao ngày ' || to_char(v_giao, 'DD/MM/YYYY'), dl.id);
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then perform public.chuyen_buoc(p_sx, (p_du_lieu ->> 'buoc_id')::uuid, null); end if;
  if dl.id is not null then perform public.dong_bo_lich_hen_ke_hoach(dl.id); end if;   -- 279
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION public.ldvc_cho_xuong() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare v_sx uuid; s public.ban_ghi;
begin
  if new.buoc_id is not distinct from old.buoc_id then return new; end if;
  if (select ma from public.module where id = new.module_id) is distinct from 'ldvc' then return new; end if;
  if (select loai from public.module_buoc where id = old.buoc_id) is distinct from 'bat_dau'
     or (select loai from public.module_buoc where id = new.buoc_id) = 'huy' then return new; end if;
  select lk.nguon_id into v_sx from public.ban_ghi_lien_ket lk join public.ban_ghi x on x.id = lk.nguon_id join public.module m on m.id = x.module_id
  where lk.dich_id = new.id and m.ma = 'san_xuat' order by lk.tao_luc limit 1;
  if v_sx is null or public.xuong_da_ban_giao(v_sx) then return new; end if;
  select * into s from public.ban_ghi where id = v_sx;
  -- 573 (vòng 12 L3): nêu đúng tên cột có cờ "Bàn giao Lắp đặt" trong pipeline của thẻ Sản xuất (trước: chữ cố định, không cột nào mang tên đó)
  raise exception 'Lắp đặt tạm — xưởng chưa bàn giao (thẻ Sản xuất % đang ở "%"). Chờ xưởng chuyển thẻ tới cột "%" rồi mới chuyển cột',
    public.nhan_ban_ghi(s), (select ten from public.module_buoc where id = s.buoc_id),
    coalesce((select f.ten from public.module_buoc f join public.module_buoc g on g.pipeline_id = f.pipeline_id
              where g.id = s.buoc_id and f.tao_ldvc and f.dang_hoat_dong order by f.thu_tu limit 1),
             (select f.ten from public.module_buoc f join public.module_buoc g on g.pipeline_id = f.pipeline_id
              where g.id = s.buoc_id and f.loai = 'thang' and f.dang_hoat_dong order by f.thu_tu limit 1), 'Hoàn thành');
end $function$;

commit;
