-- 528: SOÁT LẮP ĐẶT VÒNG 2, V2-2 (docs/soat/lap-dat.md) — đổi ĐƠN VỊ lắp (402 doi_don_vi_lap, 244 chuyển công ty) cũng gỡ đội cũ khỏi deal.
--   Lỗi: doi_doi_lap (526) thoát sớm khi thẻ Lắp đặt đổi công ty, nên đội nhà (được bàn giao thêm vào deal, 279) vẫn ở deal, vẫn đọc SĐT.
--   · doi_doi_lap (thân 526): khối gỡ khỏi deal chạy cho cả đổi đội cùng công ty (như 526) lẫn đổi công ty. Điều kiện theo trạng thái, không theo
--     danh sách người vừa gỡ: dòng 'tham_gia' của deal có do_lap_dat là thẻ này hoặc một thẻ Lắp đặt đang mở khác của deal, người đó không còn
--     là phụ trách / thành viên thẻ Lắp đặt đang mở nào của deal → gỡ. Người ở deal từ trước (do_lap_dat trống) và đội của thẻ Lắp đặt đã xong
--     (279, G2-3) giữ nguyên. Đổi công ty: không đổi việc báo tin (402 / 244 tự báo), như 496.
--   SIẾT, không mở thêm gì cho ai. Không sửa doi_don_vi_lap, chuyen_cong_ty_the, 5 hàm chung, gop_doi_tac.
--   Còn hở (hiếm): thẻ không có phụ trách cả trước và sau khi đổi công ty thì trigger (after update of phu_trach_id) không chạy.
--   Hoàn tác: 528_doi_don_vi_lap_go_deal_rollback.sql.
begin;

create or replace function public.doi_doi_lap() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_go uuid[]; n uuid; v_moi text; v_lich text; v_deal uuid; v_doi_ct boolean;
begin
  if (select ma from public.module where id = new.module_id) is distinct from 'ldvc' then return null; end if;
  -- 528: đổi công ty (402 / 244 tự gỡ người và tự báo) — vẫn gỡ đội cũ khỏi deal ở dưới
  v_doi_ct := new.cong_ty_id is distinct from old.cong_ty_id;
  -- đổi đội thật: đã có đội cũ, cùng công ty, thẻ đang mở
  if not v_doi_ct and (old.phu_trach_id is null or new.ket_thuc_luc is not null or new.da_xoa_luc is not null) then
    return null;
  end if;
  if not v_doi_ct then
    with xoa as (delete from public.ban_ghi_nguoi where ban_ghi_id = new.id and vai = 'tham_gia' and nhan_vien_id is distinct from new.phu_trach_id
                 returning nhan_vien_id)
    select array_agg(nhan_vien_id) into v_go from xoa;
    v_go := array(select distinct x from unnest(coalesce(v_go, '{}') || old.phu_trach_id) x where x is not null and x is distinct from new.phu_trach_id);
  end if;
  -- 526 (soát C2) + 528: gỡ khỏi deal gốc đúng dòng do giao đội lắp thêm (279), trừ người còn đi thẻ Lắp đặt đang mở của deal
  v_deal := public.the_deal_goc(new.id);
  if v_deal is not null then
    delete from public.ban_ghi_nguoi n
    where n.ban_ghi_id = v_deal and n.vai = 'tham_gia'
      and (n.do_lap_dat = new.id or n.do_lap_dat in (select public.ld_cua_deal(v_deal)))
      and not exists (select 1 from public.ban_ghi l where l.id in (select public.ld_cua_deal(v_deal))
                        and (l.phu_trach_id = n.nhan_vien_id
                             or exists (select 1 from public.ban_ghi_nguoi m where m.ban_ghi_id = l.id and m.nhan_vien_id = n.nhan_vien_id)));
  end if;
  if v_doi_ct then return null; end if;
  v_moi := coalesce((select ho_ten from public.nhan_vien where id = new.phu_trach_id), 'chưa giao đội');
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

insert into public.schema_migrations (ten) values ('528_doi_don_vi_lap_go_deal');

commit;
