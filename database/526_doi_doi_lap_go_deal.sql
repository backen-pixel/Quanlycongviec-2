-- 526: SOÁT LẮP ĐẶT C2 (docs/soat/lap-dat.md) — đổi đội lắp (496) gỡ luôn đội cũ khỏi thành viên deal, nếu do giao đội lắp thêm vào (279).
--   Lỗi: công ty vừa bán vừa lắp, bàn giao Lắp đặt thêm phụ trách + người mặc định cột Lắp đặt vào thành viên deal; đổi đội chỉ gỡ ở thẻ Lắp đặt,
--   người đội cũ (vai nhan_vien, crm.xem theo tham gia) vẫn xem deal và đọc SĐT khách không qua nhật ký. SIẾT, không mở thêm gì cho ai.
--   · Cột ban_ghi_nguoi.do_lap_dat: dòng thành viên deal do thẻ Lắp đặt nào thêm (tao_the_ldvc, thân 497 — chỉ đổi lệnh thêm người vào deal).
--     Người đã ở deal từ trước: on conflict giữ dòng cũ, cột trống → không bao giờ bị gỡ vì việc đổi đội.
--   · doi_doi_lap (thân 496): cùng lúc gỡ đội cũ khỏi thẻ Lắp đặt, gỡ khỏi deal gốc các dòng 'tham_gia' có do_lap_dat của chính những người đó,
--     trừ người còn đi một thẻ Lắp đặt đang mở khác của deal. Đội mới không vào deal (giữ như 279).
--   · Dữ liệu cũ: không biết dòng thành viên deal nào do giao đội thêm nên không gỡ, không điền cột (đổi đội trên thẻ cũ: đội cũ còn ở deal như trước).
--   Không sửa 5 hàm chung, gop_doi_tac, sua_ban_ghi. Hoàn tác: 526_doi_doi_lap_go_deal_rollback.sql.
begin;

alter table public.ban_ghi_nguoi add column do_lap_dat uuid;
comment on column public.ban_ghi_nguoi.do_lap_dat is '526: dòng thành viên deal do bàn giao thẻ Lắp đặt này thêm (279) — đổi đội (496) gỡ dòng này';

-- ── tao_the_ldvc: thân 497, ghi do_lap_dat khi thêm người lắp vào deal ──
CREATE OR REPLACE FUNCTION public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean; v_gio time;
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
  if v_giao > coalesce(dl.ngay_lap, s.ngay_lap) then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(v_giao, 'DD/MM/YYYY'), to_char(coalesce(dl.ngay_lap, s.ngay_lap), 'DD/MM/YYYY');
  end if;

  v_buoc := public.buoc_bat_dau(v_ld, v_ct, null);
  if v_buoc is null then raise exception 'Module Lắp đặt chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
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
          null, coalesce(dl.ngay_lap, s.ngay_lap), v_giao, coalesce(dl.gio_lap, s.gio_lap), coalesce(dl.so_ngay_lap, s.so_ngay_lap), v_gio)   -- 298: không gắn khách (RLS doi_tac mở theo thẻ gắn khách)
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

-- ── doi_doi_lap: thân 496, gỡ đội cũ khỏi deal gốc (dòng do giao đội thêm) ──
create or replace function public.doi_doi_lap() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_go uuid[]; n uuid; v_moi text; v_lich text; v_deal uuid;
begin
  -- chỉ đổi đội thật: đã có đội cũ, cùng công ty (đổi đơn vị lắp 402 / chuyển công ty 244 tự gỡ người và tự báo)
  if old.phu_trach_id is null or new.cong_ty_id is distinct from old.cong_ty_id or new.ket_thuc_luc is not null or new.da_xoa_luc is not null
     or (select ma from public.module where id = new.module_id) is distinct from 'ldvc' then
    return null;
  end if;
  with xoa as (delete from public.ban_ghi_nguoi where ban_ghi_id = new.id and vai = 'tham_gia' and nhan_vien_id is distinct from new.phu_trach_id
               returning nhan_vien_id)
  select array_agg(nhan_vien_id) into v_go from xoa;
  v_go := array(select distinct x from unnest(coalesce(v_go, '{}') || old.phu_trach_id) x where x is not null and x is distinct from new.phu_trach_id);
  -- 526 (soát C2): gỡ khỏi deal gốc đúng dòng do giao đội lắp thêm (279), trừ người còn đi thẻ Lắp đặt đang mở khác của deal
  v_deal := public.the_deal_goc(new.id);
  if v_deal is not null then
    delete from public.ban_ghi_nguoi n
    where n.ban_ghi_id = v_deal and n.vai = 'tham_gia' and n.do_lap_dat is not null and n.nhan_vien_id = any(v_go)
      and not exists (select 1 from public.ban_ghi l where l.id in (select public.ld_cua_deal(v_deal))
                        and (l.phu_trach_id = n.nhan_vien_id
                             or exists (select 1 from public.ban_ghi_nguoi m where m.ban_ghi_id = l.id and m.nhan_vien_id = n.nhan_vien_id)));
  end if;
  v_moi :=coalesce((select ho_ten from public.nhan_vien where id = new.phu_trach_id), 'chưa giao đội');
  v_lich := public.lich_the_lap(new);
  foreach n in array v_go loop
    continue when n = public.toi();
    perform public.gui_thong_bao(new.he_sinh_thai_id, n, left('Bạn không còn đi ' || public.nhan_ban_ghi(new) || ' — đã chuyển cho ' || v_moi
      || coalesce(' (' || v_lich || ')', ''), 500), new.id);
  end loop;
  if new.phu_trach_id is not null and new.phu_trach_id is distinct from public.toi() then
    perform public.gui_thong_bao(new.he_sinh_thai_id, new.phu_trach_id, left('Bạn được giao đội lắp ' || public.nhan_ban_ghi(new)
      || coalesce(' — ' || v_lich, '') || coalesce(' (thay ' || (select ho_ten from public.nhan_vien where id = old.phu_trach_id) || ')', ''), 500), new.id);
  end if;
  return null;
end $$;

insert into public.schema_migrations (ten) values ('526_doi_doi_lap_go_deal');

commit;
