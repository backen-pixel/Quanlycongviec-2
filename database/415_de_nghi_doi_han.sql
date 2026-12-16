-- 415: ĐỀ NGHỊ ĐỔI HẠN CÓ DUYỆT, HAI CHIỀU (chức năng 3.5 — docs/nghien-cuu/reports/Chức năng quản lý dự án ERP.md).
--   Gửi từ thẻ Sản xuất / Lắp đặt:
--     · Sale của deal gốc (sale_dieu_khien_ld 402) → đề nghị đổi HẠN CHÓT thẻ đó; chủ thẻ (quyền sửa thẻ) duyệt → sua_ban_ghi với lý do + bên gây trễ.
--     · Người xem được thẻ đó (xưởng / đội lắp) → đề nghị dời NGÀY LẮP của deal gốc; Sale của deal (quyền Bàn giao) duyệt → dat_ngay_lap (416) với lý do.
--   Đề nghị chỉ mang tên thẻ, ngày cũ / mới, lý do, bên gây trễ, tên người gửi — loại dữ liệu hai bên đã thấy (tom_tat_the, ngày lắp trên thẻ SX).
--   Mỗi thẻ một đề nghị đang chờ cho mỗi loại. Gửi thì báo người duyệt (phụ trách thẻ); duyệt / từ chối thì báo người gửi và phụ trách thẻ.
--   Bảng chỉ đọc / ghi qua hàm (RLS bật, không policy). KHÔNG nới quyền: người duyệt vẫn đi qua sua_ban_ghi / dat_ngay_lap với quyền của chính họ.
--   Không sửa 5 hàm chung. Hoàn tác: 415_de_nghi_doi_han_rollback.sql.
begin;

create table public.de_nghi_doi_han (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id) on delete cascade,
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,      -- thẻ đổi hạn (han_chot) / deal dời ngày lắp (ngay_lap)
  the_gui uuid references public.ban_ghi(id) on delete set null,                  -- thẻ phía người gửi mở được: deal của Sale / thẻ của xưởng
  loai text not null check (loai in ('han_chot', 'ngay_lap')),
  han_cu date,
  han_moi date not null,
  ly_do text not null check (length(ly_do) between 3 and 500),
  ben_tre text check (ben_tre in ('khach', 'noi_bo', 'ben_thu_ba')),
  nguoi_gui uuid not null references public.nhan_vien(id),
  trang_thai text not null default 'cho' check (trang_thai in ('cho', 'duyet', 'tu_choi')),
  nguoi_duyet uuid references public.nhan_vien(id),
  tra_loi text check (length(tra_loi) <= 300),
  tao_luc timestamptz not null default now(),
  xu_ly_luc timestamptz
);
create unique index de_nghi_doi_han_mot_cho on public.de_nghi_doi_han (ban_ghi_id, loai) where trang_thai = 'cho';
create index de_nghi_doi_han_cho on public.de_nghi_doi_han (he_sinh_thai_id) where trang_thai = 'cho';
alter table public.de_nghi_doi_han enable row level security;
revoke all on public.de_nghi_doi_han from public, anon, authenticated;

create function public.ten_ben_tre(p text) returns text language sql immutable set search_path to '' as $function$
  select case p when 'khach' then ' (khách)' when 'noi_bo' then ' (nội bộ)' when 'ben_thu_ba' then ' (bên thứ ba)' else '' end
$function$;

create function public.gui_de_nghi_doi_han(p_the uuid, p_han_moi date, p_ly_do text, p_ben_tre text) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; dich public.ban_ghi; v_toi uuid := public.toi(); v_ly text := trim(coalesce(p_ly_do, '')); v_loai text; v_cu date;
  v_gui uuid; v_id uuid; v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  select x.* into b from public.ban_ghi x join public.module m on m.id = x.module_id
  where x.id = p_the and x.da_xoa_luc is null and m.ma in ('san_xuat', 'ldvc');
  if not found then raise exception 'Đề nghị đổi hạn gửi từ thẻ Sản xuất / Lắp đặt' using errcode = '42501'; end if;
  if public.sale_dieu_khien_ld(p_the) then
    -- Sale → chủ thẻ Sản xuất / Lắp đặt: đổi hạn chót thẻ đó
    if public.co_quyen_ban_ghi(p_the, 'sua') then raise exception 'Bạn sửa được hạn thẻ này — đổi thẳng ở thẻ'; end if;
    if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
    v_loai := 'han_chot'; dich := b; v_cu := b.han_chot; v_gui := public.the_deal_goc(p_the);
  elsif public.co_quyen_ban_ghi(p_the, 'xem') then
    -- xưởng / đội lắp → Sale: dời ngày lắp của deal gốc
    select * into dich from public.ban_ghi where id = public.the_deal_goc(p_the) and da_xoa_luc is null;
    if not found then raise exception 'Thẻ này không thuộc deal nào'; end if;
    if public.co_quyen_ban_ghi(dich.id, 'ban_giao') then raise exception 'Bạn đổi được ngày lắp của deal — đổi thẳng ở deal'; end if;
    v_loai := 'ngay_lap'; v_cu := b.ngay_lap; v_gui := p_the;   -- ngày lắp người gửi thấy trên thẻ của mình
  else
    raise exception 'Không có quyền gửi đề nghị cho thẻ này' using errcode = '42501';
  end if;
  if p_han_moi is null then raise exception 'Chọn ngày mới'; end if;
  if p_han_moi is not distinct from v_cu then raise exception 'Ngày mới trùng ngày hiện tại'; end if;
  if p_han_moi < v_hom then raise exception 'Ngày % đã qua — chọn ngày từ hôm nay', to_char(p_han_moi, 'DD/MM/YYYY'); end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do (từ 3 ký tự)'; end if;
  if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
  if p_ben_tre is not null and p_ben_tre not in ('khach', 'noi_bo', 'ben_thu_ba') then raise exception 'Bên gây trễ không hợp lệ'; end if;
  if v_cu is not null and p_han_moi > v_cu and p_ben_tre is null then raise exception 'Dời muộn hơn cần chọn bên gây trễ'; end if;
  begin
    insert into public.de_nghi_doi_han (he_sinh_thai_id, ban_ghi_id, the_gui, loai, han_cu, han_moi, ly_do, ben_tre, nguoi_gui)
    values (dich.he_sinh_thai_id, dich.id, v_gui, v_loai, v_cu, p_han_moi, v_ly, case when v_cu is null or p_han_moi > v_cu then p_ben_tre end, v_toi)
    returning id into v_id;
  exception when unique_violation then
    raise exception 'Thẻ này đã có đề nghị đang chờ duyệt';
  end;
  if dich.phu_trach_id is distinct from v_toi then
    perform public.gui_thong_bao(dich.he_sinh_thai_id, dich.phu_trach_id, left(
      (select ho_ten from public.nhan_vien where id = v_toi) || ' đề nghị ' || case v_loai when 'ngay_lap' then 'dời ngày lắp ' else 'đổi hạn ' end
      || public.nhan_ban_ghi(dich) || ': ' || coalesce(to_char(v_cu, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_han_moi, 'DD/MM/YYYY')
      || public.ten_ben_tre(p_ben_tre) || ' — ' || v_ly || '. Duyệt ở chuông thông báo.', 500), dich.id);
  end if;
  return v_id;
end $function$;

-- Đề nghị chờ tôi duyệt: hạn chót cần quyền sửa thẻ, ngày lắp cần quyền Bàn giao của deal
create function public.ds_de_nghi_doi_han() returns table (id uuid, loai text, ban_ghi_id uuid, module_ma text, ten_the text, han_cu date, han_moi date,
  ly_do text, ben_tre text, nguoi_gui text, tao_luc timestamptz)
language sql stable security definer set search_path to '' as $function$
  select r.id, r.loai, r.ban_ghi_id, m.ma, public.nhan_ban_ghi(b), r.han_cu, r.han_moi, r.ly_do, r.ben_tre, n.ho_ten, r.tao_luc
  from public.de_nghi_doi_han r join public.ban_ghi b on b.id = r.ban_ghi_id join public.module m on m.id = b.module_id
  join public.nhan_vien n on n.id = r.nguoi_gui
  where r.trang_thai = 'cho' and b.da_xoa_luc is null and r.nguoi_gui is distinct from public.toi()
    and r.he_sinh_thai_id = (select he_sinh_thai_id from public.nhan_vien where id = public.toi())
    and public.co_quyen_ban_ghi(r.ban_ghi_id, case r.loai when 'ngay_lap' then 'ban_giao' else 'sua' end)
  order by r.tao_luc
$function$;

create function public.duyet_de_nghi_doi_han(p_id uuid, p_dong_y boolean, p_tra_loi text) returns void
language plpgsql security definer set search_path to '' as $function$
declare r public.de_nghi_doi_han; b public.ban_ghi; v_toi uuid := public.toi(); v_tra text := nullif(trim(coalesce(p_tra_loi, '')), ''); v_ly text; v_tin text;
begin
  select * into r from public.de_nghi_doi_han where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(r.ban_ghi_id, case r.loai when 'ngay_lap' then 'ban_giao' else 'sua' end) then
    raise exception 'Không có quyền duyệt đề nghị này' using errcode = '42501';
  end if;
  if r.trang_thai <> 'cho' then raise exception 'Đề nghị đã được xử lý'; end if;
  if length(v_tra) > 300 then raise exception 'Trả lời tối đa 300 ký tự'; end if;
  if p_dong_y then
    v_ly := left('Đề nghị của ' || (select ho_ten from public.nhan_vien where id = r.nguoi_gui) || ': ' || r.ly_do, 500);
    if r.loai = 'ngay_lap' then
      perform public.dat_ngay_lap(r.ban_ghi_id, r.han_moi, v_ly, r.ben_tre);
    else
      perform public.sua_ban_ghi(r.ban_ghi_id, jsonb_build_object('han_chot', r.han_moi, 'ly_do', v_ly) || jsonb_strip_nulls(jsonb_build_object('ben_tre', r.ben_tre)));
    end if;
  elsif v_tra is null then
    raise exception 'Ghi lý do từ chối';
  end if;
  update public.de_nghi_doi_han set trang_thai = case when p_dong_y then 'duyet' else 'tu_choi' end, nguoi_duyet = v_toi, tra_loi = v_tra, xu_ly_luc = now()
  where id = p_id;
  select * into b from public.ban_ghi where id = r.ban_ghi_id;
  v_tin := left('Đề nghị ' || case r.loai when 'ngay_lap' then 'dời ngày lắp ' else 'đổi hạn ' end || public.nhan_ban_ghi(b) || ' '
    || coalesce(to_char(r.han_cu, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(r.han_moi, 'DD/MM/YYYY')
    || case when p_dong_y then ': đã duyệt' else ': bị từ chối' end || ' bởi ' || (select ho_ten from public.nhan_vien where id = v_toi)
    || coalesce(' — ' || v_tra, ''), 500);
  perform public.gui_thong_bao(r.he_sinh_thai_id, r.nguoi_gui, v_tin, r.the_gui);
  if b.phu_trach_id is distinct from v_toi and b.phu_trach_id is distinct from r.nguoi_gui then
    perform public.gui_thong_bao(r.he_sinh_thai_id, b.phu_trach_id, v_tin, b.id);
  end if;
end $function$;

revoke execute on function public.ten_ben_tre(text) from public, anon, authenticated;
revoke execute on function public.gui_de_nghi_doi_han(uuid, date, text, text), public.ds_de_nghi_doi_han(),
  public.duyet_de_nghi_doi_han(uuid, boolean, text) from public, anon;
grant execute on function public.gui_de_nghi_doi_han(uuid, date, text, text), public.ds_de_nghi_doi_han(),
  public.duyet_de_nghi_doi_han(uuid, boolean, text) to authenticated;

commit;
