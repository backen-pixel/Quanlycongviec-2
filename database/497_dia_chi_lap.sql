-- 497: ĐỊA CHỈ LẮP, SỐ ĐO, MÃ MÀU LÀ TRƯỜNG CỦA DEAL (bai-hoc-2.md mục 5.1 #10; ca 15, 21).
--   · ban_ghi.dia_chi_lap (trống = địa chỉ khách), so_do, ma_mau — chỉ dùng ở deal. Ghi qua dat_thong_tin_lap (quyền sửa deal; sua_ban_ghi
--     không đụng các cột này). Đổi địa chỉ lắp khi deal đã có thẻ Lắp đặt đang mở → bắt lý do, sửa dòng "Địa chỉ lắp: …" trong mô tả thẻ
--     Lắp đặt, báo phụ trách + người tham gia thẻ + điều phối (vai dieu_phoi_vc), nhắc kiểm lại phí vận chuyển. Đổi số đo / mã màu khi đã có
--     thẻ Sản xuất / Lắp đặt đang mở → báo phụ trách + người tham gia các thẻ đó.
--   · Địa chỉ khách đổi (doi_tac.dia_chi) mà deal chưa có địa chỉ lắp riêng → cũng sửa thẻ Lắp đặt + báo như trên (trigger, không lý do).
--   · thong_tin_lap(thẻ deal / Sản xuất / Lắp đặt): địa chỉ lắp đang hiệu lực, số đo, mã màu của deal gốc — cùng quyền xem thẻ. Xưởng / đội lắp
--     vốn đã thấy địa chỉ lắp trong mô tả thẻ (262, 298); số đo / mã màu là thông số hàng (không tiền, không SĐT).
--   · tao_the_ldvc (thân 298): dòng "Địa chỉ lắp" lấy địa chỉ lắp của deal, trống thì địa chỉ khách như cũ. Chỉ đổi đúng dòng đó.
--   Không làm: lấy địa chỉ từ phiếu khảo sát (dữ liệu của việc, chưa có trường chuẩn); hỏi lại phí vận chuyển (chỉ nhắc trong tin).
--   SIẾT + báo. Không sửa 5 hàm chung, sua_ban_ghi, tao_the_san_xuat.
--   Hoàn tác: 497_dia_chi_lap_rollback.sql.
begin;

alter table public.ban_ghi
  add column dia_chi_lap text constraint ban_ghi_dia_chi_lap_check check (length(dia_chi_lap) <= 500),
  add column so_do text constraint ban_ghi_so_do_check check (length(so_do) <= 1000),
  add column ma_mau text constraint ban_ghi_ma_mau_check check (length(ma_mau) <= 300);

-- Sửa dòng "Địa chỉ lắp" của các thẻ Lắp đặt đang mở của deal và báo đội. Nội bộ.
create function public.doi_dia_chi_the_lap(p_deal uuid, p_cu text, p_moi text, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare l public.ban_ghi; r record; v_tin text; v_ly_cu text := current_setting('app.ly_do', true);
        v_dong text := 'Địa chỉ lắp: ' || coalesce(nullif(p_moi, ''), 'chưa có');
begin
  for l in select x.* from public.ban_ghi x where x.id in (select public.ld_cua_deal(p_deal)) loop
    perform set_config('app.ly_do', left('Đổi địa chỉ lắp' || coalesce(': ' || p_ly_do, ''), 500), true);
    update public.ban_ghi set cap_nhat_luc = now(),
      mo_ta = case when mo_ta like '%Địa chỉ lắp: %' then regexp_replace(mo_ta, 'Địa chỉ lắp: [^\n]*', replace(v_dong, '\', '\\'))
                   else concat_ws(E'\n\n', v_dong, mo_ta) end
    where id = l.id;
    v_tin := left('Địa chỉ lắp của ' || public.nhan_ban_ghi(l) || ' đổi: ' || coalesce(nullif(p_cu, ''), 'chưa có') || ' → '
      || coalesce(nullif(p_moi, ''), 'chưa có') || coalesce('. Lý do: ' || p_ly_do, '') || '. Kiểm lại phí vận chuyển.', 500);
    for r in
      select distinct x.nv from (
        select l.phu_trach_id nv
        union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = l.id
        union all select y from public.nguoi_theo_vai(l.cong_ty_id, 'dieu_phoi_vc') y
      ) x where x.nv is not null and x.nv is distinct from public.toi()
    loop
      perform public.gui_thong_bao(l.he_sinh_thai_id, r.nv, v_tin, l.id);
    end loop;
  end loop;
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
end $$;

create function public.dat_thong_tin_lap(p_deal uuid, p_du_lieu jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_dc text; v_sd text; v_mm text; v_khach text; v_cu text; v_moi text; v_ly text := nullif(trim(coalesce(p_ly_do, '')), '');
        v_ly_cu text; x public.ban_ghi; r record; v_tin text;
begin
  select * into b from public.ban_ghi where id = p_deal for update;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then raise exception 'Không có quyền sửa deal này' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Địa chỉ lắp, số đo, mã màu ghi ở deal'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  v_dc := case when p_du_lieu ? 'dia_chi_lap' then nullif(trim(coalesce(p_du_lieu ->> 'dia_chi_lap', '')), '') else b.dia_chi_lap end;
  v_sd := case when p_du_lieu ? 'so_do' then nullif(trim(coalesce(p_du_lieu ->> 'so_do', '')), '') else b.so_do end;
  v_mm := case when p_du_lieu ? 'ma_mau' then nullif(trim(coalesce(p_du_lieu ->> 'ma_mau', '')), '') else b.ma_mau end;
  if length(v_dc) > 500 then raise exception 'Địa chỉ lắp tối đa 500 ký tự'; end if;
  if length(v_sd) > 1000 then raise exception 'Số đo tối đa 1000 ký tự'; end if;
  if length(v_mm) > 300 then raise exception 'Mã màu tối đa 300 ký tự'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  if (v_dc, v_sd, v_mm) is not distinct from (b.dia_chi_lap, b.so_do, b.ma_mau) then return; end if;
  select nullif(dia_chi, '') into v_khach from public.doi_tac where id = b.doi_tac_id;
  v_cu := coalesce(b.dia_chi_lap, v_khach);
  v_moi := coalesce(v_dc, v_khach);
  if v_cu is distinct from v_moi and exists (select 1 from public.ld_cua_deal(p_deal)) and length(coalesce(v_ly, '')) < 3 then
    raise exception 'Deal đã có lịch lắp — ghi lý do đổi địa chỉ lắp (ít nhất 3 ký tự)';
  end if;
  v_ly_cu := current_setting('app.ly_do', true);
  perform set_config('app.ly_do', left('Địa chỉ lắp / số đo / mã màu' || coalesce(': ' || v_ly, ''), 500), true);
  update public.ban_ghi set dia_chi_lap = v_dc, so_do = v_sd, ma_mau = v_mm, cap_nhat_luc = now() where id = p_deal;
  perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true);
  if v_cu is distinct from v_moi then perform public.doi_dia_chi_the_lap(p_deal, v_cu, v_moi, v_ly); end if;
  if (v_sd, v_mm) is distinct from (b.so_do, b.ma_mau) then
    for x in select y.* from public.ban_ghi y join public.module m on m.id = y.module_id
             where m.ma in ('san_xuat', 'ldvc') and y.ket_thuc_luc is null and y.da_xoa_luc is null
               and y.id in (select lk.dich_id from public.ban_ghi_lien_ket lk where lk.nguon_id = p_deal
                            union select l2.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id where l1.nguon_id = p_deal
                            union select l3.dich_id from public.ban_ghi_lien_ket l1 join public.ban_ghi_lien_ket l2 on l2.nguon_id = l1.dich_id
                                  join public.ban_ghi_lien_ket l3 on l3.nguon_id = l2.dich_id where l1.nguon_id = p_deal) loop
      v_tin := left('Số đo / mã màu của ' || public.nhan_ban_ghi(x) || ' đổi — xem lại trước khi làm. Số đo: ' || coalesce(v_sd, 'chưa có')
        || ' · Mã màu: ' || coalesce(v_mm, 'chưa có'), 500);
      for r in select distinct y.nv from (select x.phu_trach_id nv union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = x.id) y
               where y.nv is not null and y.nv is distinct from public.toi() loop
        perform public.gui_thong_bao(x.he_sinh_thai_id, r.nv, v_tin, x.id);
      end loop;
    end loop;
  end if;
end $$;

-- Địa chỉ khách đổi: deal chưa có địa chỉ lắp riêng thì địa chỉ lắp đổi theo → sửa thẻ Lắp đặt + báo
create function public.dia_chi_khach_doi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare d uuid;
begin
  for d in select b.id from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
           where b.doi_tac_id = new.id and b.dia_chi_lap is null and b.da_xoa_luc is null loop
    perform public.doi_dia_chi_the_lap(d, old.dia_chi, new.dia_chi, 'địa chỉ khách đổi');
  end loop;
  return null;
end $$;
create trigger dia_chi_khach_doi after update of dia_chi on public.doi_tac
  for each row when (old.dia_chi is distinct from new.dia_chi) execute function public.dia_chi_khach_doi();

create function public.thong_tin_lap(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text; d public.ban_ghi; v_khach text;
begin
  select m.ma into v_ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_the;
  if not found or not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  if v_ma not in ('crm', 'san_xuat', 'ldvc') then raise exception 'Chỉ có ở deal, thẻ Sản xuất, thẻ Lắp đặt'; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_the);
  if not found then return null; end if;
  select nullif(dia_chi, '') into v_khach from public.doi_tac where id = d.doi_tac_id;
  return jsonb_build_object('dia_chi_lap', coalesce(d.dia_chi_lap, v_khach), 'rieng', d.dia_chi_lap is not null, 'so_do', d.so_do, 'ma_mau', d.ma_mau)
    || case when v_ma = 'crm' then jsonb_build_object('dia_chi_khach', v_khach, 'co_lich', exists (select 1 from public.ld_cua_deal(d.id)),
                                                      'sua', public.co_quyen_ban_ghi(p_the, 'sua')) else '{}' end;
end $$;

-- tao_the_ldvc: thân 298, chỉ đổi dòng "Địa chỉ lắp" (497)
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
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct dl.id, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}') || v_pt) x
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

revoke execute on function public.doi_dia_chi_the_lap(uuid, text, text, text), public.dia_chi_khach_doi() from public, anon, authenticated;
revoke execute on function public.dat_thong_tin_lap(uuid, jsonb, text), public.thong_tin_lap(uuid) from public, anon;
grant execute on function public.dat_thong_tin_lap(uuid, jsonb, text), public.thong_tin_lap(uuid) to authenticated;
revoke execute on function public.tao_the_ldvc(uuid, uuid, jsonb) from public, anon;
grant execute on function public.tao_the_ldvc(uuid, uuid, jsonb) to authenticated;

insert into public.schema_migrations (ten) values ('497_dia_chi_lap');

commit;
