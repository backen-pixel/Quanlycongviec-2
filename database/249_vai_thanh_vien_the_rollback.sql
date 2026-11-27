-- Gỡ 249: vai thành viên về tham_gia / theo_doi (Chịu trách nhiệm, Giám sát → Tham gia), bỏ trigger giữ vai + hàm lưu; @Tất cả như cũ.
begin;
drop trigger if exists giu_vai_thanh_vien on public.ban_ghi_nguoi;
drop function if exists public.giu_vai_thanh_vien();
drop function if exists public.luu_thanh_vien_the(uuid, jsonb, uuid[]);
update public.ban_ghi_nguoi set vai = 'tham_gia' where vai in ('chiu_trach_nhiem', 'giam_sat');
alter table public.ban_ghi_nguoi drop constraint if exists ban_ghi_nguoi_vai_check;
alter table public.ban_ghi_nguoi add constraint ban_ghi_nguoi_vai_check check (vai in ('tham_gia', 'theo_doi'));
CREATE OR REPLACE FUNCTION public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_nhac uuid[] DEFAULT '{}'::uuid[], p_loai text DEFAULT 'ghi_chu'::text, p_ket_qua text DEFAULT NULL::text, p_tep uuid[] DEFAULT '{}'::uuid[], p_tat_ca boolean DEFAULT false, p_tra_loi uuid DEFAULT NULL::uuid, p_rieng boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid; v_nhac uuid[]; v_nv uuid; b public.ban_ghi; v_loai text := coalesce(p_loai, 'ghi_chu'); v_tep uuid[];
        g public.ban_ghi_binh_luan; v_rieng boolean := coalesce(p_rieng, false);
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  if v_loai not in ('ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia') then raise exception 'Loại hoạt động không hợp lệ'; end if;
  select * into b from public.ban_ghi where id = p_id;
  -- 243: trả lời một cấp, cùng thẻ, bình luận gốc mình xem được; trả lời theo cờ riêng tư của bình luận gốc
  if p_tra_loi is not null then
    select * into g from public.ban_ghi_binh_luan where id = p_tra_loi;
    if not found or g.ban_ghi_id <> p_id or not public.nv_xem_binh_luan(public.toi(), g.id) then
      raise exception 'Không tìm thấy bình luận để trả lời' using errcode = '22023';
    end if;
    if g.tra_loi_id is not null then raise exception 'Chỉ trả lời được bình luận gốc (một cấp)' using errcode = '22023'; end if;
    v_rieng := g.rieng;
  end if;
  select coalesce(array_agg(x), '{}') into v_nhac from (
    select x from (
      select distinct x from unnest(coalesce(p_nhac, '{}')) x
      where x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id) limit 20) s
    union
    select x from (select b.phu_trach_id union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.vai = 'tham_gia') a(x)
    where coalesce(p_tat_ca, false) and x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id)) u;
  select coalesce(array_agg(t.id), '{}') into v_tep from (
    select id from public.ban_ghi_tep where ban_ghi_id = p_id and id = any(coalesce(p_tep, '{}')) order by tao_luc, id limit 10) t;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung, nhac_ten, loai, ket_qua, tep, tra_loi_id, rieng)
  values (p_id, public.toi(), trim(p_noi_dung), v_nhac, v_loai,
    case when v_loai <> 'ghi_chu' then nullif(trim(left(p_ket_qua, 500)), '') end, v_tep, p_tra_loi, v_rieng) returning id into v_id;
  if cardinality(v_nhac) > 0 then
    foreach v_nv in array v_nhac loop
      perform public.gui_thong_bao(b.he_sinh_thai_id, v_nv,
        (select ho_ten from public.nhan_vien where id = public.toi()) || ' nhắc bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
    end loop;
  end if;
  -- 243: báo người viết bình luận gốc (không phải mình, chưa được nhắc ở trên, còn xem được thẻ)
  if p_tra_loi is not null and g.nguoi_id is distinct from public.toi() and not (g.nguoi_id = any(v_nhac)) and public.nv_xem_ban_ghi(g.nguoi_id, p_id) then
    perform public.gui_thong_bao(b.he_sinh_thai_id, g.nguoi_id,
      (select ho_ten from public.nhan_vien where id = public.toi()) || ' trả lời bình luận của bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
  end if;
  return v_id;
end $function$;
commit;
