-- 593 (T-454 K9 — Bước 1 — Móng — ADR-QLCV2-02 §5.1, K9; chờ câu 9.7 (pkmax-bit), dùng mặc định ADR): chỗ cắm gốc Dự án trên ban_ghi.
--   CHỈ chỗ cắm. Module Dự án (thẻ gốc, giao diện, báo cáo) dựng ở bước 2; migration này KHÔNG tạo bảng / module mới.
--   ban_ghi.nguon_id : thẻ này sinh ra từ thẻ nào (vd. thẻ Sản xuất sinh từ deal). Chỉ ghi nhận, chưa có hàm gán ở bước 1.
--   ban_ghi.goc_id   : thẻ này thuộc "gốc" nào (gốc Dự án = một thẻ, sẽ do module Dự án ở bước 2 tạo).
--   Khoá ngoại GHÉP (id, cong_ty_id) → thẻ và gốc / nguồn luôn cùng công ty (cùng HST suy ra từ công ty, như 002 / 015). Không cascade (T-452 NG-12).
--   Bất biến ở TRIGGER (mọi đường ghi): thẻ ≤ một gốc; đổi gốc → lỗi "Thẻ đã thuộc một gốc khác"; gốc không là chính nó,
--   gốc phải là thẻ chưa có gốc (một tầng, không vòng), thẻ đang là gốc của thẻ khác không được gắn gốc.
--   Hàm gan_goc_ban_ghi (quyền sửa + thẻ chưa kết thúc) và go_goc_ban_ghi (mặc định an toàn: cần quyền "chốt"). Nhật ký: trigger nhat_ky_ban_ghi (015) đã ghi mọi UPDATE.
--   Không backfill nguon_id: ban_ghi_lien_ket có cạnh 'chuyen_cong_ty' (sang CÔNG TY KHÁC, vi phạm khoá ghép) và cạnh luồng có thể nhiều nguồn → không rõ "sinh từ"; để bước 2 quyết.
--   Hàm DEFINER + search_path rỗng; trigger không mở EXECUTE. Không sửa 001–588.
begin;

alter table public.ban_ghi add constraint ban_ghi_id_cong_ty_uq unique (id, cong_ty_id);
alter table public.ban_ghi
  add column nguon_id uuid,
  add column goc_id uuid,
  add constraint ban_ghi_nguon_fk foreign key (nguon_id, cong_ty_id) references public.ban_ghi (id, cong_ty_id),
  add constraint ban_ghi_goc_fk foreign key (goc_id, cong_ty_id) references public.ban_ghi (id, cong_ty_id),
  add constraint ban_ghi_nguon_khac_chinh_no check (nguon_id is distinct from id),
  add constraint ban_ghi_goc_khac_chinh_no check (goc_id is distinct from id);
create index ban_ghi_goc_idx on public.ban_ghi (goc_id) where goc_id is not null;
create index ban_ghi_nguon_idx on public.ban_ghi (nguon_id) where nguon_id is not null;

-- Bất biến "một thẻ ≤ một gốc". Cờ app.cho_go_goc = '1' chỉ do go_goc_ban_ghi đặt (quanh đúng một câu UPDATE).
create function public.kiem_goc_ban_ghi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and old.goc_id is not null and new.goc_id is distinct from old.goc_id
     and coalesce(current_setting('app.cho_go_goc', true), '') <> '1' then
    raise exception 'Thẻ đã thuộc một gốc khác';
  end if;
  if new.goc_id is not null and (tg_op = 'INSERT' or new.goc_id is distinct from old.goc_id) then
    if new.goc_id = new.id then raise exception 'Gốc không được là chính thẻ này'; end if;
    if tg_op = 'UPDATE' and exists (select 1 from public.ban_ghi c where c.goc_id = new.id) then
      raise exception 'Thẻ đang là gốc của thẻ khác, không gắn vào gốc được';
    end if;
    if exists (select 1 from public.ban_ghi g where g.id = new.goc_id and g.goc_id is not null) then
      raise exception 'Gốc phải là thẻ chưa thuộc gốc nào (gốc một tầng)';
    end if;
  end if;
  return new;
end $$;
create trigger kiem_goc_ban_ghi before insert or update of goc_id on public.ban_ghi
  for each row execute function public.kiem_goc_ban_ghi();

create function public.gan_goc_ban_ghi(p_ban_ghi uuid, p_goc uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; g public.ban_ghi;
begin
  if p_goc is null then raise exception 'Thiếu gốc'; end if;
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  perform public.kiem_the_mo(p_ban_ghi);                         -- khoá hàng thẻ; đã kết thúc → lỗi
  select * into b from public.ban_ghi where id = p_ban_ghi;
  select * into g from public.ban_ghi where id = p_goc for share;
  -- (sau soát vòng 1) phải XEM được gốc, như gan_doi_tac với khách; báo cùng một lỗi để không lộ gốc có tồn tại hay không
  if not found or g.cong_ty_id <> b.cong_ty_id or not public.co_quyen_ban_ghi(p_goc, 'xem') then
    raise exception 'Gốc không cùng công ty với thẻ';
  end if;
  if b.goc_id = p_goc then return; end if;                       -- gán lại cùng gốc: không đổi gì
  update public.ban_ghi set goc_id = p_goc, cap_nhat_luc = now() where id = p_ban_ghi;   -- trigger kiểm một gốc / không vòng
end $$;

-- Mặc định an toàn: gỡ gốc cần quyền "chốt" của module (quản trị HST / toàn quyền có sẵn), thẻ phải chưa kết thúc.
create function public.go_goc_ban_ghi(p_ban_ghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not (public.co_quyen_ban_ghi(p_ban_ghi, 'sua') and public.co_quyen_ban_ghi(p_ban_ghi, 'chot')) then
    raise exception 'Không có quyền gỡ gốc của thẻ này' using errcode = '42501';
  end if;
  perform public.kiem_the_mo(p_ban_ghi);
  perform set_config('app.cho_go_goc', '1', true);
  update public.ban_ghi set goc_id = null, cap_nhat_luc = now() where id = p_ban_ghi and goc_id is not null;
  perform set_config('app.cho_go_goc', '0', true);
end $$;

-- trigger: nội bộ. Hàm người dùng mở cho authenticated (gán / gỡ có kiểm quyền trong thân hàm), thu của public / anon.
revoke execute on function public.kiem_goc_ban_ghi() from public, anon, authenticated;
revoke execute on function public.gan_goc_ban_ghi(uuid, uuid), public.go_goc_ban_ghi(uuid) from public, anon;
grant execute on function public.gan_goc_ban_ghi(uuid, uuid), public.go_goc_ban_ghi(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('593_cho_cam_goc_du_an');
commit;
