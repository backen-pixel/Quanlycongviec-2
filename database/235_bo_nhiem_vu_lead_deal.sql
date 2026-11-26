-- 235: BỘ NHIỆM VỤ LEAD / DEAL (như QLCV1 CRMTemplatesPage + autoGenCrmTasks)
--   QLCV1: bộ mẫu gắn giai đoạn; loại Lead / Deal theo giai đoạn; tạo thẻ (hoặc thẻ thành Deal) → sinh CẢ BỘ của mọi giai đoạn
--   cùng loại một lần; Khách hàng là các giai đoạn Deal sau cột Thắng nên dùng chung bộ Deal.
--   QLCV2 (140) chỉ sinh việc của giai đoạn thẻ vừa vào. Đổi:
--   1. ma_bo_viec(thẻ): mã chuẩn các giai đoạn thuộc "bộ" của giai đoạn hiện tại — cùng pipeline, nhóm lead → bộ Lead,
--      nhóm deal / khach → bộ Deal (chung), bỏ cột thua / huỷ (trừ chính cột đang đứng). Module không chia nhóm → chỉ giai đoạn hiện tại.
--   2. sinh_viec_tu_mau: sinh mọi mẫu của bộ. Việc của giai đoạn SAU (chưa tới) mang cờ cho_giai_doan: chưa hạn, chưa người
--      (trừ mẫu chỉ định người cụ thể còn ở công ty), không báo, không hiện ở "Việc của tôi", không nhắc hạn.
--      Thẻ vào giai đoạn → "kích hoạt" việc chờ của giai đoạn đó: hạn = hôm nay + han_ngay (giữ hạn người dùng đã tự đặt),
--      người làm = người đã đặt hoặc người phụ trách hiện tại, vào "tham gia", báo người làm (bao_giao_viec).
--   3. dem_viec_mau_thieu / bu_viec_mau đếm và bù theo cả bộ.
--   4. bao_giao_viec: không báo việc chờ; báo khi việc chờ được kích hoạt.
--   5. viec_cua_toi bỏ việc chờ; ds_viec_ban_ghi trả cho_giai_doan.
--   Hoàn tác: 235_bo_nhiem_vu_lead_deal_rollback.sql.
begin;

alter table public.ban_ghi_viec add column cho_giai_doan boolean not null default false;

-- ═════════════ 1. Bộ của giai đoạn hiện tại ═════════════
create function public.ma_bo_viec(p_ban_ghi uuid) returns text[]
language sql stable security definer set search_path = '' as $$
  select coalesce(array_agg(distinct x.ma_chuan), '{}')
  from public.ban_ghi b
  join public.module_buoc s on s.id = b.buoc_id and s.module_id = b.module_id
  join public.module_buoc x on x.module_id = b.module_id and (x.id = s.id or (
       s.nhom is not null and s.loai <> 'huy' and x.pipeline_id = s.pipeline_id and x.dang_hoat_dong and x.loai <> 'huy'
       and case when s.nhom in ('deal', 'khach') then x.nhom in ('deal', 'khach') else x.nhom = s.nhom end))
  where b.id = p_ban_ghi and x.ma_chuan is not null;
$$;
revoke all on function public.ma_bo_viec(uuid) from public, anon, authenticated;

-- ═════════════ 2. Sinh cả bộ + kích hoạt việc chờ của giai đoạn vừa vào ═════════════
create or replace function public.sinh_viec_tu_mau(p_ban_ghi uuid) returns integer
language plpgsql security definer set search_path = '' as $function$
declare b public.ban_ghi; v_ma text; v_bo text[]; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  v_bo := public.ma_bo_viec(b.id) || v_ma;

  -- kích hoạt việc chờ của giai đoạn vừa vào (trước khi sinh, để việc mới sinh không bị đụng)
  with kich as (
    update public.ban_ghi_viec v set cho_giai_doan = false,
      han = coalesce(v.han, v_hom_nay + m.han_ngay),
      nguoi_lam_id = coalesce(v.nguoi_lam_id, b.phu_trach_id)
    from public.module_viec_mau m
    where v.ban_ghi_id = b.id and v.cho_giai_doan and v.mau_id = m.id and m.ma_chuan = v_ma
    returning v.nguoi_lam_id
  )
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
  select distinct b.id, nguoi_lam_id, 'tham_gia' from kich where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
  on conflict (ban_ghi_id, nhan_vien_id) do nothing;

  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc, ma_chuan, chan_chuyen, cho_giai_doan)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id when m.ma_chuan = v_ma then b.phu_trach_id end,
      case when m.ma_chuan = v_ma then v_hom_nay + m.han_ngay end,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', x, 'xong', false) order by i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond',   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
      m.ma_chuan, m.chan_chuyen, m.ma_chuan <> v_ma
    from public.module_viec_mau m
    where m.module_id = b.module_id and m.ma_chuan = any (v_bo)
    on conflict (ban_ghi_id, mau_id) do nothing
    returning nguoi_lam_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, nguoi_lam_id, 'tham_gia' from moi where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  return v_n;
end $function$;

-- ═════════════ 3. Đếm thiếu theo cả bộ ═════════════
create or replace function public.dem_viec_mau_thieu(p_ban_ghi uuid) returns integer
language plpgsql stable security definer set search_path = '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select count(*) from public.ban_ghi b
    join public.module_buoc s on s.id = b.buoc_id and s.module_id = b.module_id
    join public.module md on md.id = b.module_id and md.chuc_nang @> '{"viec": true}'
    join public.module_viec_mau m on m.module_id = b.module_id and m.ma_chuan = any (public.ma_bo_viec(b.id) || s.ma_chuan)
    where b.id = p_ban_ghi and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.mau_id = m.id));
end $function$;

-- ═════════════ 4. Báo giao việc: bỏ việc chờ, báo khi kích hoạt ═════════════
create or replace function public.bao_giao_viec() returns trigger
language plpgsql security definer set search_path = '' as $function$
declare b public.ban_ghi;
begin
  if new.nguoi_lam_id is null or new.xong_luc is not null or new.cho_giai_doan or new.nguoi_lam_id is not distinct from public.toi()
     or (tg_op = 'UPDATE' and new.nguoi_lam_id is not distinct from old.nguoi_lam_id and not old.cho_giai_doan) then return null; end if;
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, new.nguoi_lam_id,
    'Bạn có việc mới: ' || new.tieu_de || coalesce(' (hạn ' || to_char(new.han, 'DD/MM/YYYY') || ')', '') || ' — ' || public.nhan_ban_ghi(b), b.id);
  return null;
end $function$;

-- ═════════════ 5. Việc của tôi bỏ việc chờ; danh sách việc trả cờ ═════════════
create or replace function public.viec_cua_toi(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object(
      'id', x.id, 'tieu_de', x.tieu_de, 'han', x.han, 'mo_ta', x.mo_ta, 'checklist', x.checklist,
      'ban_ghi_id', x.ban_ghi_id, 'so', x.so, 'the', x.the, 'module_ma', x.module_ma, 'module', x.module, 'buoc', x.buoc)
      order by x.han nulls last, x.tao_luc), '[]')
    from (
      select v.id, v.tieu_de, v.han, v.mo_ta, v.checklist, v.tao_luc, b.id as ban_ghi_id, b.so, b.tieu_de as the,
             m.ma as module_ma, m.ten as module, mb.ten as buoc
      from public.ban_ghi_viec v
      join public.ban_ghi b on b.id = v.ban_ghi_id
      join public.module m on m.id = b.module_id
      left join public.module_buoc mb on mb.id = b.buoc_id
      where v.nguoi_lam_id = public.toi() and v.xong_luc is null and not v.cho_giai_doan and b.ket_thuc_luc is null and b.cong_ty_id = p_cong_ty
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.han nulls last, v.tao_luc
      limit 500) x);
end $function$;

create or replace function public.ds_viec_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc,
      'mo_ta', v.mo_ta, 'mau_id', v.mau_id, 'chan_chuyen', v.chan_chuyen,
      'ma_chuan', v.ma_chuan, 'uu_tien', v.uu_tien, 'nguoi_xong', nx.ho_ten, 'cho_giai_doan', v.cho_giai_doan)
      order by v.xong_luc is not null, v.cho_giai_doan, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi where v.ban_ghi_id = p_ban_ghi);
end $function$;

-- kích hoạt việc chờ (đổi cho_giai_doan) cũng phải chạy trigger báo
drop trigger bao_giao_viec on public.ban_ghi_viec;
create trigger bao_giao_viec after insert or update of nguoi_lam_id, cho_giai_doan on public.ban_ghi_viec
  for each row execute function public.bao_giao_viec();

insert into public.schema_migrations (ten) values ('235_bo_nhiem_vu_lead_deal');
commit;
