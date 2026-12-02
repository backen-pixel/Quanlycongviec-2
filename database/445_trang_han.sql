-- 445: TRANG HẠN CỦA PHẦN DỰ ÁN (/du-an/han — docs/28-trang-han.md). Ba hàm CHỈ ĐỌC, không bảng mới, không create-or-replace hàm cũ.
--   · ds_han_sap_toi(cong_ty, sap): mốc của thẻ CRM / Sản xuất / Lắp đặt người gọi xem được (co_quyen_ban_ghi 'xem'), rơi vào trước hôm nay + sap ngày:
--       han_the  = hạn chót thẻ đang mở · lay_hang = ngày lấy hàng thẻ Lắp đặt đang mở · ngay_lap = ngày lắp trên thẻ Lắp đặt đang mở
--       han_khach = hạn chốt của khách (417) chưa chốt trên deal.  cua_toi = mình phụ trách / cùng làm thẻ.
--   · ds_de_nghi_toi_gui(): đề nghị đổi hạn (415) chính mình gửi — đang chờ, hoặc đã xử lý trong 30 ngày. Tên thẻ đích như tin báo 415 đã gửi;
--       đường mở là the_gui (thẻ phía người gửi mở được).
--   · lich_su_gia_han(cong_ty, ngay): nhật ký đổi hạn có lý do (405 "Gia hạn / Kéo sớm hạn / Bỏ hạn", 416 "Dời ngày lắp / Lắp sớm hơn / Bỏ ngày lắp"
--       — chỉ dòng của deal, thẻ con ăn theo không đếm lại) của thẻ mình xem được, trong p_ngay ngày gần nhất.
--   Không trả tiền. Quyền theo từng thẻ như cũ — KHÔNG nới. Hoàn tác: 445_trang_han_rollback.sql.
begin;

create function public.ds_han_sap_toi(p_cong_ty uuid, p_sap int default 7)
returns table (loai text, phan text, ban_ghi_id uuid, so int, ten text, noi_dung text, ngay date, gio text, phu_trach text, cua_toi boolean)
language plpgsql stable security definer set search_path to '' as $function$
declare v_toi uuid := public.toi(); v_den date := (now() at time zone 'Asia/Ho_Chi_Minh')::date + p_sap;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_sap is null or p_sap not between 0 and 60 then raise exception 'Số ngày sắp tới từ 0 đến 60'; end if;
  return query
  with the as (
    select b.*, m.ma, nv.ho_ten as pt,
           (b.phu_trach_id = v_toi or exists (select 1 from public.ban_ghi_nguoi g where g.ban_ghi_id = b.id and g.nhan_vien_id = v_toi)) as cua_toi
    from public.ban_ghi b join public.module m on m.id = b.module_id left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.cong_ty_id = p_cong_ty and b.da_xoa_luc is null and m.ma in ('crm', 'san_xuat', 'ldvc')
      and ((b.ket_thuc_luc is null and (b.han_chot <= v_den or (m.ma = 'ldvc' and (b.ngay_giao <= v_den or b.ngay_lap <= v_den))))
           or (m.ma = 'crm' and exists (select 1 from public.han_chot_khach k where k.ban_ghi_id = b.id and k.xong_luc is null and k.han <= v_den)))
      and public.co_quyen_ban_ghi(b.id, 'xem'))
  select x.* from (
    select 'han_the'::text, t.ma, t.id, t.so, t.tieu_de, null::text, t.han_chot, to_char(t.han_gio, 'HH24:MI'), t.pt, t.cua_toi
    from the t where t.ket_thuc_luc is null and t.han_chot <= v_den
    union all
    select 'lay_hang', t.ma, t.id, t.so, t.tieu_de, null, t.ngay_giao, null, t.pt, t.cua_toi from the t where t.ma = 'ldvc' and t.ket_thuc_luc is null and t.ngay_giao <= v_den
    union all
    select 'ngay_lap', t.ma, t.id, t.so, t.tieu_de, null, t.ngay_lap, null, t.pt, t.cua_toi from the t where t.ma = 'ldvc' and t.ket_thuc_luc is null and t.ngay_lap <= v_den
    union all
    select 'han_khach', t.ma, t.id, t.so, t.tieu_de, k.noi_dung, k.han, null, t.pt, t.cua_toi
    from the t join public.han_chot_khach k on k.ban_ghi_id = t.id where t.ma = 'crm' and k.xong_luc is null and k.han <= v_den
  ) x(loai, phan, ban_ghi_id, so, ten, noi_dung, ngay, gio, phu_trach, cua_toi)
  order by x.ngay, x.so
  limit 500;
end $function$;

create function public.ds_de_nghi_toi_gui()
returns table (id uuid, loai text, the_gui uuid, module_ma text, ten_the text, han_cu date, han_moi date, ly_do text, ben_tre text,
  trang_thai text, nguoi_duyet text, tra_loi text, tao_luc timestamptz, xu_ly_luc timestamptz)
language sql stable security definer set search_path to '' as $function$
  select r.id, r.loai, r.the_gui, (select m.ma from public.ban_ghi g join public.module m on m.id = g.module_id where g.id = r.the_gui),
         public.nhan_ban_ghi(b), r.han_cu, r.han_moi, r.ly_do, r.ben_tre, r.trang_thai, n.ho_ten, r.tra_loi, r.tao_luc, r.xu_ly_luc
  from public.de_nghi_doi_han r join public.ban_ghi b on b.id = r.ban_ghi_id left join public.nhan_vien n on n.id = r.nguoi_duyet
  where r.nguoi_gui = public.toi() and (r.trang_thai = 'cho' or r.xu_ly_luc > now() - interval '30 days')
  order by r.trang_thai <> 'cho', coalesce(r.xu_ly_luc, r.tao_luc) desc
  limit 100
$function$;

create function public.lich_su_gia_han(p_cong_ty uuid, p_ngay int default 30)
returns table (luc timestamptz, ban_ghi_id uuid, phan text, so int, ten text, tu date, sang date, ly_do text, nguoi text)
language plpgsql stable security definer set search_path to '' as $function$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if p_ngay is null or p_ngay not between 1 and 366 then raise exception 'Khoảng xem từ 1 đến 366 ngày'; end if;
  return query
  select k.luc, b.id, m.ma, b.so, b.tieu_de,
         case when la_lap then (k.truoc ->> 'ngay_lap')::date else (k.truoc ->> 'han_chot')::date end,
         case when la_lap then (k.sau ->> 'ngay_lap')::date else (k.sau ->> 'han_chot')::date end,
         k.ly_do, nv.ho_ten
  from public.nhat_ky k
  cross join lateral (select k.ly_do ~ '^(Dời ngày lắp|Lắp sớm hơn|Bỏ ngày lắp)' as la_lap) l
  join public.ban_ghi b on b.id::text = k.ban_ghi_id
  join public.module m on m.id = b.module_id
  left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
  where k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' and k.cong_ty_id = p_cong_ty and k.luc > now() - make_interval(days => p_ngay)
    and b.da_xoa_luc is null and m.ma in ('crm', 'san_xuat', 'ldvc')
    and ((not la_lap and k.ly_do ~ '^(Gia hạn|Kéo sớm hạn|Bỏ hạn)' and (k.truoc ->> 'han_chot') is distinct from (k.sau ->> 'han_chot'))
         or (la_lap and m.ma = 'crm' and (k.truoc ->> 'ngay_lap') is distinct from (k.sau ->> 'ngay_lap')))
    and public.co_quyen_ban_ghi(b.id, 'xem')
  order by k.luc desc
  limit 1000;
end $function$;

revoke execute on function public.ds_han_sap_toi(uuid, int), public.ds_de_nghi_toi_gui(), public.lich_su_gia_han(uuid, int) from public, anon;
grant execute on function public.ds_han_sap_toi(uuid, int), public.ds_de_nghi_toi_gui(), public.lich_su_gia_han(uuid, int) to authenticated;

commit;
