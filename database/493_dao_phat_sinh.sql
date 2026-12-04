-- 493: PHÁT SINH GIẢM BÁO XƯỞNG + CHỌN "ĐẢO PHÁT SINH NÀO" + RÚT HẠN +N NGÀY CỦA PHÁT SINH TĂNG
--   (thử vai: bai-hoc-2.md 5.1 #7 — ca 13, 20; #6 phần "bớt" — ca 13).
--   Trước: khách bớt (phát sinh giảm trên deal) không tin nào tới xưởng; giảm không trỏ tới phát sinh tăng nào; +N ngày hạn của phát sinh
--   tăng (đã gia hạn theo 465) vẫn ở lại sau khi bớt.
--   1. Báo xưởng: trigger sau khi thêm phát sinh GIẢM trên deal → mọi thẻ Sản xuất đang mở đi ra từ deal (kể cả đơn phát sinh / làm lại):
--      báo người nhận của thẻ (nguoi_nhan_the_sx 490: phụ trách; chưa có thì quản lý Sản xuất). Tin KHÔNG có số tiền, KHÔNG chép lý do
--      Sale gõ (có thể có tiền): chỉ tên deal + loại phát sinh. Xưởng ở công ty khác cũng nhận (như tin "lệnh sản xuất mới").
--   2. ban_ghi_phat_sinh.dao_id: phát sinh giảm trỏ phát sinh tăng (có phí, số dương) cùng thẻ mà nó đảo; mỗi phát sinh tăng đảo một lần.
--      ghi_phat_sinh_dao(thẻ, dữ liệu, phát sinh tăng): kiểm rồi gọi ghi_phat_sinh (425, KHÔNG thay thân) với giam = true, gắn dao_id —
--      một giao dịch. Số giảm không vượt số của phát sinh tăng.
--   3. rut_han_theo_phat_sinh(phát sinh tăng, thẻ[]): phát sinh tăng đã bị đảo VÀ đã gia hạn (465) → hạn từng thẻ chọn − N ngày qua
--      sua_ban_ghi (quyền sửa từng thẻ, lý do "Đảo phát sinh: …", bên gây trễ = bên lúc gia hạn), mỗi phát sinh rút một lần.
--      Trigger chặn gia hạn (465) phát sinh tăng đã bị đảo.
--   Không thay thân ghi_phat_sinh, ds_phat_sinh_ban_ghi, gia_han_theo_phat_sinh, sua_ban_ghi, 5 hàm chung. Không tạm dừng / huỷ đơn
--   Sản xuất con, không ghi "chi phí đã làm" (tiền giữa bộ phận — TRÌNH). Quyền: không nới (ghi giảm như 425, rút hạn như 465).
--   Hoàn tác: 493_dao_phat_sinh_rollback.sql.
begin;

alter table public.ban_ghi_phat_sinh
  add column dao_id uuid references public.ban_ghi_phat_sinh(id) on delete set null,
  add column rut_han_luc timestamptz;
create unique index ban_ghi_phat_sinh_dao_uq on public.ban_ghi_phat_sinh (dao_id) where dao_id is not null;

-- 1. Phát sinh giảm trên deal → báo xưởng (không số tiền, không lý do).
create function public.bao_xuong_phat_sinh_giam() returns trigger
language plpgsql security definer set search_path = '' as $$
declare dl public.ban_ghi; x public.ban_ghi; n uuid;
begin
  select * into dl from public.ban_ghi where id = new.ban_ghi_id;
  if (select ma from public.module where id = dl.module_id) <> 'crm' then return null; end if;
  for x in
    with recursive c(id, sau) as (
      select dl.id, 0
      union all
      select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
    select distinct b.* from c join public.ban_ghi b on b.id = c.id join public.module m on m.id = b.module_id
    where c.sau > 0 and m.ma = 'san_xuat' and b.ket_thuc_luc is null and b.da_xoa_luc is null and public.the_deal_goc(b.id) = dl.id
  loop
    foreach n in array array(select public.nguoi_nhan_the_sx(x.id)) loop
      continue when n is not distinct from public.toi();
      perform public.gui_thong_bao(x.he_sinh_thai_id, n, left('Deal ' || public.nhan_ban_ghi(dl) || ' có phát sinh giảm "' || new.loai_ten
        || '" (khách bớt / đổi hạng mục) — hỏi Sale phần nào dừng trước khi làm tiếp ' || public.nhan_ban_ghi(x) || '.', 500), x.id);
    end loop;
  end loop;
  return null;
end $$;
create trigger bao_xuong_phat_sinh_giam after insert on public.ban_ghi_phat_sinh
  for each row when (new.co_phi and new.so_tien < 0) execute function public.bao_xuong_phat_sinh_giam();

-- 3 (phần chặn): phát sinh tăng đã bị đảo thì không gia hạn nữa.
create function public.chan_gia_han_phat_sinh_da_dao() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = new.id) then
    raise exception 'Phát sinh này đã bị đảo bằng phát sinh giảm — không gia hạn theo nó nữa';
  end if;
  return new;
end $$;
create trigger chan_gia_han_phat_sinh_da_dao before update of gia_han_luc on public.ban_ghi_phat_sinh
  for each row when (old.gia_han_luc is null and new.gia_han_luc is not null) execute function public.chan_gia_han_phat_sinh_da_dao();

revoke execute on function public.bao_xuong_phat_sinh_giam(), public.chan_gia_han_phat_sinh_da_dao() from public, anon, authenticated;

-- 2. Ghi phát sinh giảm đảo một phát sinh tăng (cùng thẻ). p_du_lieu như ghi_phat_sinh (loai_id, so_tien, ghi_chu = lý do, …).
create function public.ghi_phat_sinh_dao(p_ban_ghi uuid, p_du_lieu jsonb, p_dao uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare t public.ban_ghi_phat_sinh; v_id uuid; v_tien numeric;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501'; end if;
  select * into t from public.ban_ghi_phat_sinh where id = p_dao for update;
  if not found or t.ban_ghi_id <> p_ban_ghi then raise exception 'Phát sinh cần đảo không thuộc thẻ này'; end if;
  if not t.co_phi or t.so_tien <= 0 then raise exception 'Chỉ đảo được phát sinh có phí (tăng)'; end if;
  if exists (select 1 from public.chung_tu c where c.id = t.hoa_don_id and c.trang_thai = 'huy') then raise exception 'Hoá đơn của phát sinh này đã huỷ — không cần đảo'; end if;
  if exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p_dao) then raise exception 'Phát sinh này đã được đảo'; end if;
  begin
    v_tien := (p_du_lieu ->> 'so_tien')::numeric;
  exception when invalid_text_representation or numeric_value_out_of_range then raise exception 'Số tiền không hợp lệ';
  end;
  if v_tien > t.so_tien then raise exception 'Số giảm vượt số của phát sinh cần đảo'; end if;
  v_id := public.ghi_phat_sinh(p_ban_ghi, coalesce(p_du_lieu, '{}') || '{"giam": true}');
  update public.ban_ghi_phat_sinh set dao_id = p_dao where id = v_id;
  return v_id;
end $$;
revoke execute on function public.ghi_phat_sinh_dao(uuid, jsonb, uuid) from public, anon;
grant execute on function public.ghi_phat_sinh_dao(uuid, jsonb, uuid) to authenticated;

-- 3. Rút hạn +N ngày đã gia hạn theo phát sinh tăng (sau khi bị đảo). Trả { id thẻ: 'ok' | câu lỗi } như 465.
create function public.rut_han_theo_phat_sinh(p_phat_sinh uuid, p_the uuid[]) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; v_goc uuid; v_chuoi uuid[]; v_ly text; x public.ban_ghi; v_kq jsonb := '{}'; v_ok boolean := false;
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_phat_sinh for update;
  if not found or not public.co_quyen_ban_ghi(p.ban_ghi_id, 'sua') then
    raise exception 'Cần quyền sửa thẻ của phát sinh để rút hạn' using errcode = '42501';
  end if;
  if not exists (select 1 from public.ban_ghi_phat_sinh where dao_id = p.id) then raise exception 'Phát sinh này chưa bị đảo bằng phát sinh giảm'; end if;
  if p.so_ngay_han is null then raise exception 'Phát sinh này không ghi ảnh hưởng hạn'; end if;
  if p.gia_han_luc is null then raise exception 'Phát sinh này chưa gia hạn thẻ nào — không có hạn để rút'; end if;
  if p.rut_han_luc is not null then
    raise exception 'Đã rút hạn lúc % — mỗi phát sinh chỉ rút một lần', to_char(p.rut_han_luc at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY');
  end if;
  if coalesce(cardinality(p_the), 0) not between 1 and 50 then raise exception 'Chọn từ 1 đến 50 thẻ để rút hạn'; end if;

  v_ly := left('Đảo phát sinh: ' || p.loai_ten || ' (−' || p.so_ngay_han || ' ngày)', 500);
  v_goc := coalesce(public.the_deal_goc(p.ban_ghi_id), p.ban_ghi_id);
  with recursive c(id, sau) as (
    select v_goc, 0
    union all
    select lk.dich_id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id where c.sau < 4)
  select array_agg(distinct id) into v_chuoi from c;

  for x in select b.* from public.ban_ghi b where b.id = any(p_the) order by b.id loop
    if not x.id = any(v_chuoi) then v_kq := v_kq || jsonb_build_object(x.id, 'Thẻ không thuộc chuỗi của phát sinh này'); continue; end if;
    if not public.co_quyen_ban_ghi(x.id, 'sua') then v_kq := v_kq || jsonb_build_object(x.id, 'Không có quyền sửa thẻ này'); continue; end if;
    if x.han_chot is null or x.ket_thuc_luc is not null or x.da_xoa_luc is not null then
      v_kq := v_kq || jsonb_build_object(x.id, 'Thẻ chưa có hạn hoặc đã kết thúc'); continue;
    end if;
    begin
      perform public.sua_ban_ghi(x.id, jsonb_build_object('han_chot', x.han_chot - p.so_ngay_han, 'ly_do', v_ly, 'ben_tre', p.gia_han_ben));
      v_kq := v_kq || jsonb_build_object(x.id, 'ok');
      v_ok := true;
    exception when others then
      v_kq := v_kq || jsonb_build_object(x.id, sqlerrm);
    end;
  end loop;
  if v_ok then update public.ban_ghi_phat_sinh set rut_han_luc = now() where id = p.id; end if;
  return v_kq;
end $$;
revoke execute on function public.rut_han_theo_phat_sinh(uuid, uuid[]) from public, anon;
grant execute on function public.rut_han_theo_phat_sinh(uuid, uuid[]) to authenticated;

commit;
