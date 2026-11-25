-- 187: THÔNG BÁO KHI GIAO VIỆC / ĐỔI NGƯỜI PHỤ TRÁCH (docs/16 nhánh II). Trigger, không sửa luu_viec_ban_ghi / chuyen_buoc / sua_ban_ghi.
--   · ban_ghi_viec: thêm việc có người làm, hoặc đổi người làm → báo người làm ("Bạn có việc mới: …"). Không báo việc đã xong.
--   · ban_ghi: tạo thẻ có phụ trách hoặc đổi phu_trach_id → báo người phụ trách mới ("Bạn được giao …").
--   Không báo cho chính người thao tác (toi()); thợ chạy nền / webhook (toi() null) vẫn báo.
--   Chống gửi đôi với hàm vốn tự báo khi giao thẻ (luong_den bàn giao, tao_viec_giao_cheo, tao_the_khach "Lead mới…", tự giao 110…):
--   trigger thẻ là CONSTRAINT TRIGGER DEFERRED — chạy lúc COMMIT, sau mọi lệnh của hàm — và bỏ qua nếu trong cùng giao dịch
--   (thong_bao.tao_luc = now()) người đó đã nhận thông báo về thẻ này (trừ thông báo việc của trigger dưới). Cũng bỏ qua nếu tới lúc
--   commit phụ trách đã đổi tiếp (chỉ báo người cuối). Trigger việc chạy ngay (không hàm nào khác báo việc).
--   Hoàn tác: 187_thong_bao_giao_viec_rollback.sql.
begin;

create function public.bao_giao_viec() returns trigger
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  if new.nguoi_lam_id is null or new.xong_luc is not null or new.nguoi_lam_id is not distinct from public.toi()
     or (tg_op = 'UPDATE' and new.nguoi_lam_id is not distinct from old.nguoi_lam_id) then return null; end if;
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, new.nguoi_lam_id,
    'Bạn có việc mới: ' || new.tieu_de || coalesce(' (hạn ' || to_char(new.han, 'DD/MM/YYYY') || ')', '') || ' — ' || public.nhan_ban_ghi(b), b.id);
  return null;
end $$;

create trigger bao_giao_viec after insert or update of nguoi_lam_id on public.ban_ghi_viec
  for each row execute function public.bao_giao_viec();

create function public.bao_doi_phu_trach() returns trigger
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_toi uuid := public.toi();
begin
  if new.phu_trach_id is null or new.phu_trach_id is not distinct from v_toi
     or (tg_op = 'UPDATE' and new.phu_trach_id is not distinct from old.phu_trach_id) then return null; end if;
  select * into b from public.ban_ghi where id = new.id;
  if not found or b.phu_trach_id is distinct from new.phu_trach_id then return null; end if;
  if exists (select 1 from public.thong_bao where nhan_vien_id = b.phu_trach_id and ban_ghi_id = b.id and tao_luc = now()
             and noi_dung not like 'Bạn có việc mới:%') then return null; end if;
  perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id, 'Bạn được giao ' || public.nhan_ban_ghi(b)
    || coalesce(' — bởi ' || (select ho_ten from public.nhan_vien where id = v_toi), ''), b.id);
  return null;
end $$;

create constraint trigger bao_doi_phu_trach after insert or update of phu_trach_id on public.ban_ghi
  deferrable initially deferred for each row execute function public.bao_doi_phu_trach();

revoke execute on function public.bao_giao_viec(), public.bao_doi_phu_trach() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('187_thong_bao_giao_viec');
commit;
