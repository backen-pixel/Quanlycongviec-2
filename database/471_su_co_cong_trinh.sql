-- 471: SỰ CỐ CÔNG TRÌNH (báo cáo thử vai 03/12, mục 4 #17 — N3). Sự cố = dòng phát sinh loại "Sự cố…" trên thẻ Lắp đặt (263/401),
--   ghi qua ghi_phat_sinh (425) — hàm đó KHÔNG sửa; mọi thứ dưới đây làm bằng cột mới, trigger và hàm riêng.
--   1. ban_ghi_phat_sinh thêm: su_co (mức: tai_cho = xử lý tại chỗ · anh_huong = ảnh hưởng ngày hoặc tiền · thieu_hang = thiếu / sai hàng),
--      dong_luc, dong_boi, cach_xu_ly. su_co null = phát sinh thường.
--   2. Trigger trước khi thêm (thẻ Lắp đặt): mức lấy từ bao_su_co (app.su_co) hoặc, khi ghi qua đường phát sinh chung với loại tên "Sự cố…",
--      tự suy: có phí hoặc ảnh hưởng hạn → anh_huong, còn lại tai_cho (tai_cho mà có phí / ảnh hưởng hạn cũng nâng thành anh_huong). Rồi báo:
--        điều phối luôn (phụ trách thẻ Lắp đặt + người vai "dieu_phoi_vc" của công ty lắp);
--        anh_huong / thieu_hang → thêm Sale (phụ trách deal gốc); thieu_hang → thêm xưởng (phụ trách thẻ Sản xuất nguồn + vai "quan_doc_xuong" công ty xưởng).
--      Tin gắn thẻ người nhận mở được (Lắp đặt / deal / Sản xuất); không ghi số tiền; không báo chính mình.
--   3. bao_su_co(thẻ, dữ liệu phát sinh + muc): bắt mức + mô tả (≥ 3 ký tự), rồi gọi ghi_phat_sinh như cũ (quyền, tiền do hàm đó kiểm).
--   4. Sự cố KHÔNG XOÁ được (trigger trước khi xoá; thẻ đã xoá hẳn thì phát sinh xoá theo như cũ). Chỉ dong_su_co(id, cách xử lý ≥ 3 ký tự):
--      quyền sửa thẻ; ghi nhật ký; báo lại đúng những người đã được báo.
--   5. trang_thai_su_co(thẻ): mức, lúc đóng, ai đóng, cách xử lý — cùng quyền xem với ds_phat_sinh_ban_ghi (không sửa hàm đó).
--   Phần ghi phát sinh có phí / giảm, hoá đơn: như cũ. Không nới quyền xem; tin chỉ tới người đã thấy thẻ tương ứng. Không sửa 5 hàm chung, gui_thong_bao.
--   Hoàn tác: 471_su_co_cong_trinh_rollback.sql.
begin;

alter table public.ban_ghi_phat_sinh
  add column su_co text constraint ban_ghi_phat_sinh_su_co_check check (su_co in ('tai_cho', 'anh_huong', 'thieu_hang')),
  add column dong_luc timestamptz,
  add column dong_boi uuid references public.nhan_vien(id),
  add column cach_xu_ly text check (length(cach_xu_ly) <= 1000),
  add constraint ban_ghi_phat_sinh_dong_check check (dong_luc is null or (su_co is not null and cach_xu_ly is not null));

-- Báo một tin về sự cố trên thẻ Lắp đặt b theo mức. Nội bộ: client không gọi.
create function public.bao_tin_su_co(b public.ban_ghi, p_muc text, p_tin text) returns void
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  for r in
    select distinct on (x.nv) x.nv, x.the, x.hst from (
      select b.phu_trach_id nv, b.id the, b.he_sinh_thai_id hst, 1 uu
      union all select v, b.id, b.he_sinh_thai_id, 1 from public.nguoi_theo_vai(b.cong_ty_id, 'dieu_phoi_vc') v
      union all select d.phu_trach_id, d.id, d.he_sinh_thai_id, 2 from public.ban_ghi d
        where p_muc in ('anh_huong', 'thieu_hang') and d.id = public.the_deal_goc(b.id)
      union all select y.nv, s.id, s.he_sinh_thai_id, 3 from public.ban_ghi s join public.module m on m.id = s.module_id and m.ma = 'san_xuat'
        cross join lateral (select s.phu_trach_id nv union select v from public.nguoi_theo_vai(s.cong_ty_id, 'quan_doc_xuong') v) y
        where p_muc = 'thieu_hang' and s.id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = b.id)
    ) x where x.nv is not null and x.nv is distinct from public.toi() order by x.nv, x.uu
  loop
    perform public.gui_thong_bao(r.hst, r.nv, left(p_tin, 500), r.the);
  end loop;
end $$;

create function public.su_co_truoc_them() returns trigger
language plpgsql set search_path = '' as $$
declare b public.ban_ghi; v_muc text := nullif(current_setting('app.su_co', true), '');
begin
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  if (select ma from public.module where id = b.module_id) is distinct from 'ldvc' then return new; end if;
  if v_muc is null and new.loai_ten not like 'Sự cố%' then return new; end if;
  new.su_co := case when coalesce(v_muc, 'tai_cho') = 'tai_cho' and (new.co_phi or new.so_ngay_han is not null) then 'anh_huong' else coalesce(v_muc, 'tai_cho') end;
  perform public.bao_tin_su_co(b, new.su_co, 'Sự cố ở ' || public.nhan_ban_ghi(b) || ' ('
    || case new.su_co when 'tai_cho' then 'xử lý tại chỗ' when 'anh_huong' then 'ảnh hưởng ngày hoặc tiền' else 'thiếu / sai hàng' end || '): '
    || coalesce(new.ghi_chu, new.loai_ten) || coalesce(' · ảnh hưởng hạn +' || new.so_ngay_han || ' ngày', ''));
  return new;
end $$;
create trigger su_co_truoc_them before insert on public.ban_ghi_phat_sinh for each row execute function public.su_co_truoc_them();

create function public.su_co_khong_xoa() returns trigger
language plpgsql set search_path = '' as $$
begin
  -- thẻ còn thì chặn; thẻ đã xoá hẳn (cascade) thì cho phát sinh đi theo
  if old.su_co is not null and exists (select 1 from public.ban_ghi where id = old.ban_ghi_id) then
    raise exception 'Sự cố không xoá được — bấm "Đóng sự cố" và ghi cách xử lý';
  end if;
  return old;
end $$;
create trigger su_co_khong_xoa before delete on public.ban_ghi_phat_sinh for each row execute function public.su_co_khong_xoa();

-- Báo sự cố công trình: p_du_lieu như ghi_phat_sinh + muc (tai_cho | anh_huong | thieu_hang). Trả id phát sinh.
create function public.bao_su_co(p_ban_ghi uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_muc text := p_du_lieu ->> 'muc'; v_id uuid;
begin
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then
    raise exception 'Cần quyền sửa thẻ để ghi phát sinh' using errcode = '42501';
  end if;
  if (select m.ma from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_ban_ghi) <> 'ldvc' then
    raise exception 'Sự cố công trình ghi ở thẻ Lắp đặt';
  end if;
  if v_muc is null or v_muc not in ('tai_cho', 'anh_huong', 'thieu_hang') then raise exception 'Chọn mức sự cố'; end if;
  if length(trim(coalesce(p_du_lieu ->> 'ghi_chu', ''))) < 3 then raise exception 'Ghi rõ sự cố (ít nhất 3 ký tự)'; end if;
  perform set_config('app.su_co', v_muc, true);
  v_id := public.ghi_phat_sinh(p_ban_ghi, p_du_lieu - 'muc');
  perform set_config('app.su_co', '', true);
  return v_id;
end $$;

-- Đóng sự cố kèm cách xử lý (không xoá). Báo lại những người đã được báo.
create function public.dong_su_co(p_id uuid, p_cach text) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.ban_ghi_phat_sinh; b public.ban_ghi; v text := trim(coalesce(p_cach, ''));
begin
  select * into p from public.ban_ghi_phat_sinh where id = p_id;
  if not found then raise exception 'Không có sự cố này'; end if;
  select * into b from public.ban_ghi where id = p.ban_ghi_id for update;
  if not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Cần quyền sửa thẻ để đóng sự cố' using errcode = '42501'; end if;
  if p.su_co is null then raise exception 'Chỉ đóng được sự cố'; end if;
  if p.dong_luc is not null then raise exception 'Sự cố đã đóng'; end if;
  if length(v) < 3 then raise exception 'Ghi cách xử lý (ít nhất 3 ký tự)'; end if;
  if length(v) > 1000 then raise exception 'Cách xử lý tối đa 1000 ký tự'; end if;
  update public.ban_ghi_phat_sinh set dong_luc = now(), dong_boi = public.toi(), cach_xu_ly = v where id = p_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_phat_sinh', b.id::text, 'UPDATE', jsonb_build_object('id', p_id, 'loai', p.loai_ten, 'su_co', p.su_co),
          jsonb_build_object('id', p_id, 'dong', true, 'cach_xu_ly', v), b.cong_ty_id, b.he_sinh_thai_id);
  perform public.bao_tin_su_co(b, p.su_co, 'Đã đóng sự cố ở ' || public.nhan_ban_ghi(b) || ': ' || coalesce(p.ghi_chu, p.loai_ten) || ' — cách xử lý: ' || v);
end $$;

-- Trạng thái sự cố của thẻ (ghép với ds_phat_sinh_ban_ghi theo id). Cùng quyền xem.
create function public.trang_thai_su_co(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ban_ghi where id = p_ban_ghi) or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then
    raise exception 'Không có quyền xem bản ghi này' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'muc', p.su_co, 'dong_luc', p.dong_luc, 'dong_boi', nv.ho_ten, 'cach_xu_ly', p.cach_xu_ly)
                                    order by p.tao_luc)
                   from public.ban_ghi_phat_sinh p left join public.nhan_vien nv on nv.id = p.dong_boi
                   where p.ban_ghi_id = p_ban_ghi and p.su_co is not null), '[]');
end $$;

revoke execute on function public.bao_tin_su_co(public.ban_ghi, text, text), public.su_co_truoc_them(), public.su_co_khong_xoa()
  from public, anon, authenticated;
revoke execute on function public.bao_su_co(uuid, jsonb), public.dong_su_co(uuid, text), public.trang_thai_su_co(uuid) from public, anon;
grant execute on function public.bao_su_co(uuid, jsonb), public.dong_su_co(uuid, text), public.trang_thai_su_co(uuid) to authenticated;

commit;
