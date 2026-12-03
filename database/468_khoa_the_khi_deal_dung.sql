-- 468: DEAL HUỶ / XOÁ SAU BÀN GIAO — THẺ SẢN XUẤT / LẮP ĐẶT CÙNG CÔNG TY (báo cáo thử bốn vai 03/12/2026, mục 4 #13: K7, phần cùng công ty).
--   Trước: deal xoá / chuyển Thua-huỷ chỉ báo người phụ trách thẻ con (298 V7); thẻ không phụ trách thì không ai biết; thẻ vẫn chạy cột,
--   vẫn tạo và mua vật tư.
--   Nay, CHỈ thẻ Sản xuất / Lắp đặt cùng công ty với deal (the_deal_goc trỏ về deal đó):
--   1. Khoá (tính theo deal, không lưu cờ): the_khoa_do_deal(thẻ) = 'xoa' / 'huy' khi deal gốc cùng công ty bị xoá / ở cột huỷ.
--      Thẻ khoá không chuyển cột được, trừ sang cột Huỷ (trigger trước khi đổi buoc_id); không thêm yêu cầu vật tư (trigger trước khi thêm).
--      Deal được khôi phục / mở lại thì tự hết khoá.
--   2. Thẻ chưa có phụ trách → báo quản lý phần đó ở công ty (nguoi_quan_ly_module 466: quyền "<phần>.chot" phạm vi cả công ty).
--      Thẻ có phụ trách: 298 V7 đã báo, không báo lại.
--   3. Yêu cầu vật tư "chờ mua" của thẻ → "tạm dừng" (không vào danh sách chờ mua, không lập đơn mua được); báo người mua (quyền thu_mua.tao),
--      kể cả số yêu cầu đã đặt mua cần xem lại với nhà cung cấp. Deal mở lại → "tạm dừng" về "chờ mua", báo người mua.
--      huy_yeu_cau_vat_tu (thân 282) huỷ được cả yêu cầu tạm dừng.
--   KHÔNG đụng thẻ ở công ty khác (khoá / dừng mua vật tư của xưởng công ty khác là TRÌNH anh Hùng). Không thêm đường "Huỷ deal" cho deal
--   đã thắng (giao diện, việc khác). Không sửa chuyen_buoc / 5 hàm chung. SIẾT (chặn thêm, không ai thấy thêm gì).
--   Hoàn tác: 468_khoa_the_khi_deal_dung_rollback.sql.
begin;

-- ràng buộc trạng thái yêu cầu vật tư (264, tên tự sinh): thêm 'tam_dung'
do $$ declare v text; begin
  select conname into v from pg_constraint
  where conrelid = 'public.yeu_cau_vat_tu'::regclass and contype = 'c' and pg_get_constraintdef(oid) like '%cho_mua%da_dat%';
  if v is null then raise exception '468: không thấy ràng buộc trạng thái của yeu_cau_vat_tu'; end if;
  execute format('alter table public.yeu_cau_vat_tu drop constraint %I', v);
end $$;
alter table public.yeu_cau_vat_tu add constraint yeu_cau_vat_tu_trang_thai_check
  check (trang_thai in ('cho_mua', 'da_dat', 'da_ve', 'huy', 'tam_dung'));

-- null = không khoá; 'xoa' / 'huy' = deal gốc CÙNG CÔNG TY đã bị xoá / ở cột huỷ. Hàm nội bộ.
create function public.the_khoa_do_deal(p_the uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare x public.ban_ghi; d public.ban_ghi;
begin
  select * into x from public.ban_ghi where id = p_the;
  if not found or (select ma from public.module where id = x.module_id) not in ('san_xuat', 'ldvc') then return null; end if;
  select * into d from public.ban_ghi where id = public.the_deal_goc(p_the);
  if not found or d.cong_ty_id <> x.cong_ty_id then return null; end if;
  return case when d.da_xoa_luc is not null then 'xoa'
              when exists (select 1 from public.module_buoc where id = d.buoc_id and loai = 'huy') then 'huy' end;
end $$;
revoke execute on function public.the_khoa_do_deal(uuid) from public, anon, authenticated;

create function public.chan_the_khoa_chuyen_cot() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v text := public.the_khoa_do_deal(new.id);
begin
  if v is not null and not exists (select 1 from public.module_buoc where id = new.buoc_id and loai = 'huy') then
    raise exception 'Deal gốc đã % — thẻ đang khoá: chỉ chuyển được sang cột Huỷ. Hỏi Sale mở lại deal nếu vẫn làm tiếp',
      case v when 'xoa' then 'bị xoá' else 'Thua / huỷ' end;
  end if;
  return new;
end $$;
create trigger chan_the_khoa_chuyen_cot before update of buoc_id on public.ban_ghi
  for each row when (old.buoc_id is distinct from new.buoc_id) execute function public.chan_the_khoa_chuyen_cot();

create function public.chan_vat_tu_the_khoa() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if public.the_khoa_do_deal(new.ban_ghi_id) is not null then
    raise exception 'Deal gốc đã huỷ / bị xoá — thẻ đang khoá, không tạo yêu cầu vật tư';
  end if;
  return new;
end $$;
create trigger chan_vat_tu_the_khoa before insert on public.yeu_cau_vat_tu for each row execute function public.chan_vat_tu_the_khoa();

-- Deal dừng (xoá / sang huỷ) hoặc chạy lại (khôi phục / ra khỏi huỷ): thẻ con cùng công ty
create function public.khoa_the_khi_deal_dung() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_dung boolean; v_dung_cu boolean; r record; n uuid; v_so int; v_dat int; v_nhan text;
begin
  if (select ma from public.module where id = new.module_id) <> 'crm' then return null; end if;
  v_dung := new.da_xoa_luc is not null or exists (select 1 from public.module_buoc where id = new.buoc_id and loai = 'huy');
  v_dung_cu := old.da_xoa_luc is not null or exists (select 1 from public.module_buoc where id = old.buoc_id and loai = 'huy');
  if v_dung = v_dung_cu then return null; end if;
  v_nhan := 'Deal gốc ' || public.nhan_ban_ghi(new) || case when not v_dung then ' đã mở lại'
    when new.da_xoa_luc is not null then ' đã bị xoá' else ' đã chuyển Thua / huỷ' end;
  for r in
    with recursive c(id, sau) as (
      select new.id, 0
      union all
      select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
    select distinct x.id, x.he_sinh_thai_id, x.cong_ty_id, x.phu_trach_id, x.so, mx.ma
    from c join public.ban_ghi x on x.id = c.id join public.module mx on mx.id = x.module_id
    where c.sau > 0 and mx.ma in ('san_xuat', 'ldvc') and x.cong_ty_id = new.cong_ty_id
      and x.ket_thuc_luc is null and x.da_xoa_luc is null and public.the_deal_goc(x.id) = new.id
  loop
    if v_dung then
      if r.phu_trach_id is null then
        for n in select public.nguoi_quan_ly_module(r.cong_ty_id, r.ma) loop
          continue when n is not distinct from public.toi();
          perform public.gui_thong_bao(r.he_sinh_thai_id, n, left(v_nhan || ' — ' || case r.ma when 'san_xuat' then 'lệnh sản xuất' else 'lệnh lắp' end
            || ' #' || r.so || ' chưa có người phụ trách, đang khoá (chỉ chuyển được sang Huỷ). Hỏi Sale trước khi làm tiếp.', 500), r.id);
        end loop;
      end if;
      update public.yeu_cau_vat_tu set trang_thai = 'tam_dung', cap_nhat_luc = now() where ban_ghi_id = r.id and trang_thai = 'cho_mua';
      get diagnostics v_so = row_count;
      select count(*) into v_dat from public.yeu_cau_vat_tu where ban_ghi_id = r.id and trang_thai = 'da_dat';
    else
      update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now() where ban_ghi_id = r.id and trang_thai = 'tam_dung';
      get diagnostics v_so = row_count;
      v_dat := 0;
    end if;
    if v_so + v_dat > 0 then
      for n in select public.nguoi_co_quyen(r.cong_ty_id, 'thu_mua.tao') loop
        continue when n is not distinct from public.toi();
        perform public.gui_thong_bao(r.he_sinh_thai_id, n, left(v_nhan || ' — ' || case when not v_dung then v_so || ' yêu cầu vật tư của lệnh #' || r.so || ' chờ mua lại'
          else concat_ws('; ', case when v_so > 0 then 'tạm dừng ' || v_so || ' yêu cầu vật tư chưa mua của lệnh #' || r.so end,
                         case when v_dat > 0 then v_dat || ' yêu cầu đã đặt mua — xem lại đơn mua với nhà cung cấp' end) end || '.', 500), r.id);
      end loop;
    end if;
  end loop;
  return null;
end $$;
create trigger khoa_the_khi_deal_dung after update of buoc_id, da_xoa_luc on public.ban_ghi
  for each row when (old.buoc_id is distinct from new.buoc_id or old.da_xoa_luc is distinct from new.da_xoa_luc)
  execute function public.khoa_the_khi_deal_dung();
-- hàm trigger SECURITY DEFINER: client không gọi trực tiếp (049 DEF-4)
revoke execute on function public.chan_the_khoa_chuyen_cot(), public.chan_vat_tu_the_khoa(), public.khoa_the_khi_deal_dung()
  from public, anon, authenticated;

-- Huỷ yêu cầu vật tư (thân 282) — 468: huỷ được cả yêu cầu đang tạm dừng (deal huỷ thật thì dọn)
CREATE OR REPLACE FUNCTION public.huy_yeu_cau_vat_tu(p_id uuid, p_ly_do text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare y public.yeu_cau_vat_tu;
begin
  select * into y from public.yeu_cau_vat_tu where id = p_id for update;
  if not found or not ((public.co_quyen_ban_ghi(y.ban_ghi_id, 'sua') and not public.toi_la_thanh_vien_cheo(y.ban_ghi_id)) or public.co_quyen(y.cong_ty_id, 'thu_mua.tao')) then
    raise exception 'Không có quyền huỷ yêu cầu này' using errcode = '42501';
  end if;
  if y.trang_thai not in ('cho_mua', 'tam_dung') then raise exception 'Chỉ huỷ được yêu cầu đang chờ mua hoặc tạm dừng'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
  if exists (select 1 from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = p_id and d.trang_thai = 'nhap') then
    raise exception 'Yêu cầu đang nằm trong đơn mua nháp — bỏ dòng khỏi đơn trước';
  end if;
  update public.yeu_cau_vat_tu set trang_thai = 'huy', ly_do_huy = left(trim(p_ly_do), 500), cap_nhat_luc = now() where id = p_id;
end $function$;

commit;
