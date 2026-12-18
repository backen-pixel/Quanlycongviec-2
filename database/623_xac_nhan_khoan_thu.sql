-- 623: KẾ TOÁN XÁC NHẬN KHOẢN THU — CHỈ ĐÁNH DẤU (docs/36 D4 Q7.2, D5 tab Tiền — pkmax-bit 17/12 "Chỉ đánh dấu").
--   Người thứ hai có quyền "Chốt / thắng" của deal đánh dấu "đã xác nhận" trên một khoản thu (người ghi không tự xác nhận khoản mình ghi).
--   KHÔNG đổi cách tính tiền: đã thu, còn phải thu, cổng giao hàng, tiền dự án (286, 460, 566, 618) vẫn tính MỌI khoản thu như cũ.
--   Đổi cách tính ("chưa xác nhận thì chưa tính đã thu") là đợt riêng, cần đặc tả.
--   · Bảng khoan_thu_xac_nhan: mỗi lần xác nhận một dòng; bỏ xác nhận ghi bo_luc / bo_boi (giữ vết, không xoá). Sổ khoan_thu (461) không bị sửa.
--     RLS bật, không policy: chỉ đọc / ghi qua hàm.
--   · xac_nhan_khoan_thu(khoản thu, bỏ?): cần 'xem_nhay_cam' + 'chot' của deal (kiem_quyen_tien); không xác nhận dòng đảo / khoản đã đảo.
--   · ds_xac_nhan_khoan_thu(deal): khoản thu của deal kèm trạng thái xác nhận — cần 'xem_nhay_cam' (như ds_chung_tu_ban_ghi); không gồm dòng đảo.
--   NỚI? Không: người xem được tiền của deal đã thấy các khoản thu này; chỉ thêm ai xác nhận, lúc nào. Hoàn tác: 623_..._rollback.sql.
create table public.khoan_thu_xac_nhan (
  id uuid primary key default gen_random_uuid(),
  khoan_thu_id uuid not null references public.khoan_thu(id) on delete cascade,
  nguoi uuid not null references public.nhan_vien(id),
  luc timestamptz not null default now(),
  bo_luc timestamptz,
  bo_boi uuid references public.nhan_vien(id),
  check ((bo_luc is null) = (bo_boi is null))
);
create unique index khoan_thu_xac_nhan_mot_idx on public.khoan_thu_xac_nhan (khoan_thu_id) where bo_luc is null;
alter table public.khoan_thu_xac_nhan enable row level security;
revoke all on public.khoan_thu_xac_nhan from anon, authenticated;

create function public.xac_nhan_khoan_thu(p_id uuid, p_bo boolean default false) returns void
language plpgsql security definer set search_path to '' as $$
declare k public.khoan_thu; c public.chung_tu; v_toi uuid := public.toi();
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if p_bo then
    update public.khoan_thu_xac_nhan set bo_luc = now(), bo_boi = v_toi where khoan_thu_id = p_id and bo_luc is null;
    if not found then raise exception 'Khoản thu này chưa được xác nhận'; end if;
    return;
  end if;
  if k.dao_cua_id is not null or exists (select 1 from public.khoan_thu z where z.dao_cua_id = p_id) then
    raise exception 'Khoản thu đã đảo, không xác nhận';
  end if;
  if k.nguoi_tao = v_toi then raise exception 'Không tự xác nhận khoản thu mình ghi — cần người thứ hai có quyền chốt'; end if;
  insert into public.khoan_thu_xac_nhan (khoan_thu_id, nguoi) values (p_id, v_toi);
exception when unique_violation then raise exception 'Khoản thu này đã được xác nhận';
end $$;

create function public.ds_xac_nhan_khoan_thu(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare v_toi uuid := public.toi();
begin
  perform public.kiem_quyen_tien(p_ban_ghi, null);
  return jsonb_build_object(
    'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'ngay', k.ngay,
        'so_tien', k.so_tien, 'hinh_thuc', k.hinh_thuc, 'nguoi', nv.ho_ten, 'cua_toi', k.nguoi_tao = v_toi,
        'xac_nhan_luc', x.luc, 'xac_nhan_boi', nx.ho_ten) order by (x.luc is not null), k.ngay desc, k.tao_luc desc)
      from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
      left join public.nhan_vien nv on nv.id = k.nguoi_tao
      left join public.khoan_thu_xac_nhan x on x.khoan_thu_id = k.id and x.bo_luc is null left join public.nhan_vien nx on nx.id = x.nguoi
      where c.ban_ghi_id = p_ban_ghi and c.loai = 'hoa_don' and c.trang_thai <> 'huy'
        and k.dao_cua_id is null and not exists (select 1 from public.khoan_thu z where z.dao_cua_id = k.id)), '[]'));
end $$;

revoke execute on function public.xac_nhan_khoan_thu(uuid, boolean), public.ds_xac_nhan_khoan_thu(uuid) from public, anon;
grant execute on function public.xac_nhan_khoan_thu(uuid, boolean), public.ds_xac_nhan_khoan_thu(uuid) to authenticated;
