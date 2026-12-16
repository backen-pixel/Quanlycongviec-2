-- Hoàn tác 505: bỏ tạm dừng lệnh; trả thân the_khoa_do_deal, chan_the_khoa_chuyen_cot, chan_vat_tu_the_khoa, khoa_the_khi_deal_dung (468).
--   Chạy sau 506 rollback. Yêu cầu vật tư đang "tạm dừng" vì tạm dừng lệnh (deal không huỷ / xoá) được trả về "chờ mua" trước khi xoá bảng.
begin;

update public.yeu_cau_vat_tu y set trang_thai = 'cho_mua', cap_nhat_luc = now()
where y.trang_thai = 'tam_dung' and public.the_khoa_do_deal(y.ban_ghi_id) = 'tam_dung';

create or replace function public.the_khoa_do_deal(p_the uuid) returns text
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

create or replace function public.chan_the_khoa_chuyen_cot() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v text := public.the_khoa_do_deal(new.id);
begin
  if v is not null and not exists (select 1 from public.module_buoc where id = new.buoc_id and loai = 'huy') then
    raise exception 'Deal gốc đã % — thẻ đang khoá: chỉ chuyển được sang cột Huỷ. Hỏi Sale mở lại deal nếu vẫn làm tiếp',
      case v when 'xoa' then 'bị xoá' else 'Thua / huỷ' end;
  end if;
  return new;
end $$;

create or replace function public.chan_vat_tu_the_khoa() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if public.the_khoa_do_deal(new.ban_ghi_id) is not null then
    raise exception 'Deal gốc đã huỷ / bị xoá — thẻ đang khoá, không tạo yêu cầu vật tư';
  end if;
  return new;
end $$;

create or replace function public.khoa_the_khi_deal_dung() returns trigger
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

drop function public.mo_lai_lenh(uuid, text);
drop function public.tam_dung_lenh(uuid, text, text);
drop function public.deal_cho_tam_dung(uuid);
drop function public.bao_tam_dung_lenh(public.ban_ghi, boolean, text);
drop function public.the_lenh_cua_deal(uuid);
drop table public.tam_dung_lenh;
drop function public.ten_ly_do_dung(text);

commit;
