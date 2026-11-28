-- Hoàn tác 235: thân 5 hàm như trước 235 (lấy từ DB dev), trigger báo giao việc như 187, bỏ ma_bo_viec và cột cho_giai_doan.
begin;
CREATE OR REPLACE FUNCTION public.sinh_viec_tu_mau(p_ban_ghi uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_n int; v_hom_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;   -- đọc lại: phụ trách có thể vừa được trigger 120 tự giao
  select s.ma_chuan into v_ma from public.module_buoc s join public.module m on m.id = s.module_id
  where s.id = b.buoc_id and s.module_id = b.module_id and m.chuc_nang @> '{"viec": true}';
  if v_ma is null then return 0; end if;
  with moi as (
    insert into public.ban_ghi_viec (ban_ghi_id, mau_id, tieu_de, mo_ta, nguoi_lam_id, han, checklist, tao_luc, ma_chuan, chan_chuyen)
    select b.id, m.id, m.tieu_de, m.mo_ta,
      case when m.nguoi_lam_id is not null and exists (select 1 from public.thanh_vien tv
          where tv.nhan_vien_id = m.nguoi_lam_id and tv.cong_ty_id = b.cong_ty_id
            and tv.tu_ngay <= v_hom_nay and (tv.den_ngay is null or tv.den_ngay >= v_hom_nay))
        then m.nguoi_lam_id else b.phu_trach_id end,
      v_hom_nay + m.han_ngay,
      (select coalesce(jsonb_agg(jsonb_build_object('ten', x, 'xong', false) order by i), '[]')
       from jsonb_array_elements_text(m.checklist) with ordinality t(x, i)),
      now() + m.thu_tu * interval '1 microsecond',   -- giữ thứ tự mẫu khi danh sách xếp theo tao_luc
      m.ma_chuan, m.chan_chuyen
    from public.module_viec_mau m
    where m.module_id = b.module_id and m.ma_chuan = v_ma
    on conflict (ban_ghi_id, mau_id) do nothing
    returning nguoi_lam_id
  ), tham_gia as (
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct b.id, nguoi_lam_id, 'tham_gia' from moi where nguoi_lam_id is not null and nguoi_lam_id is distinct from b.phu_trach_id
    on conflict (ban_ghi_id, nhan_vien_id) do nothing
  )
  select count(*) into v_n from moi;
  return v_n;
end $function$
;

CREATE OR REPLACE FUNCTION public.dem_viec_mau_thieu(p_ban_ghi uuid)
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select count(*) from public.ban_ghi b
    join public.module_buoc s on s.id = b.buoc_id and s.module_id = b.module_id
    join public.module md on md.id = b.module_id and md.chuc_nang @> '{"viec": true}'
    join public.module_viec_mau m on m.module_id = b.module_id and m.ma_chuan = s.ma_chuan
    where b.id = p_ban_ghi and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = b.id and v.mau_id = m.id));
end $function$
;

CREATE OR REPLACE FUNCTION public.bao_giao_viec()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  if new.nguoi_lam_id is null or new.xong_luc is not null or new.nguoi_lam_id is not distinct from public.toi()
     or (tg_op = 'UPDATE' and new.nguoi_lam_id is not distinct from old.nguoi_lam_id) then return null; end if;
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, new.nguoi_lam_id,
    'Bạn có việc mới: ' || new.tieu_de || coalesce(' (hạn ' || to_char(new.han, 'DD/MM/YYYY') || ')', '') || ' — ' || public.nhan_ban_ghi(b), b.id);
  return null;
end $function$
;

CREATE OR REPLACE FUNCTION public.viec_cua_toi(p_cong_ty uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
      where v.nguoi_lam_id = public.toi() and v.xong_luc is null and b.ket_thuc_luc is null and b.cong_ty_id = p_cong_ty
        and public.co_quyen_ban_ghi(b.id, 'xem')
      order by v.han nulls last, v.tao_luc
      limit 500) x);
end $function$
;

CREATE OR REPLACE FUNCTION public.ds_viec_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc,
      'mo_ta', v.mo_ta, 'mau_id', v.mau_id, 'chan_chuyen', v.chan_chuyen,
      'ma_chuan', v.ma_chuan, 'uu_tien', v.uu_tien, 'nguoi_xong', nx.ho_ten)
      order by v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi where v.ban_ghi_id = p_ban_ghi);
end $function$
;

drop trigger bao_giao_viec on public.ban_ghi_viec;
create trigger bao_giao_viec after insert or update of nguoi_lam_id on public.ban_ghi_viec
  for each row execute function public.bao_giao_viec();
drop function public.ma_bo_viec(uuid);
alter table public.ban_ghi_viec drop column cho_giai_doan;
delete from public.schema_migrations where ten = '235_bo_nhiem_vu_lead_deal';
commit;
