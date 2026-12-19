-- 616: VIỆC KẾ TOÁN TỰ SINH THEO CHẶNG TRỤC CHÍNH (docs/36 B2, B4 — pkmax-bit duyệt đề xuất mục B6 ngày 16/12).
--   QLCV1 không tự sinh việc kế toán (chỉ checklist + bộ mẫu theo cột); QLCV-2 thêm ĐÚNG HAI việc, mỗi deal mỗi loại một việc:
--   · 'kt_coc'     "Xác nhận phiếu thu cọc": deal CRM vào cột thuộc chặng Cọc (610: cột có cờ 'coc' hoặc cột không cờ đứng ngay sau nó).
--   · 'kt_hd_cuoi' "Lập hoá đơn đợt cuối / chốt công nợ": thẻ Lắp đặt kết thúc THẮNG mà deal gốc còn phải thu
--                  (chưa có hoá đơn, hoặc tổng hoá đơn chưa huỷ > tổng khoản thu).
--   Việc nằm trên thẻ deal (công ty bán), người làm = người chốt tiền của CÔNG TY DEAL (nguoi_quan_ly_module 'crm', như việc kế toán 538/542),
--   không ai thì để trống (bài học QLCV1: không dồn việc kế toán về Sale / người thiết kế). Hạn = số ngày kế toán của cấu hình phát sinh (538).
--   Báo tin người làm. Không ghi số tiền vào tên / tin. Không trùng: chỉ mục duy nhất (thẻ, loại).
--   B3 (Hợp đồng → lập lịch thanh toán) làm bằng bộ việc mẫu của cột, công ty tự khai — không có mã ở đây. B5 giữ như cũ.
--   Cách gắn: trigger AFTER UPDATE trên ban_ghi (không sửa thân chuyen_buoc / 5 hàm chung). Lưới trục chính (614) xếp hai việc này vào luồng
--   Công nợ: 'kt_coc' ở chặng Cọc, 'kt_hd_cuoi' ở chặng Chờ thu tiền.
--   NỚI? Không: không mở quyền xem / sửa nào; việc nằm trên thẻ deal, người nhận cùng công ty deal. Hoàn tác: 616_viec_ke_toan_theo_chang_rollback.sql.
alter table public.ban_ghi_viec add column viec_he_thong text constraint ban_ghi_viec_he_thong_check check (viec_he_thong in ('kt_coc', 'kt_hd_cuoi'));
create unique index ban_ghi_viec_he_thong_uq on public.ban_ghi_viec (ban_ghi_id, viec_he_thong) where viec_he_thong is not null;

-- chặng trục chính của một cột theo luật "cột có cờ gần nhất phía trước" (cùng luật với 614)
create function public.chang_truc_cua_cot(p_buoc uuid) returns text
language sql stable security definer set search_path to '' as $$
  select g.chang_truc from public.module_buoc c join public.module_buoc g on g.pipeline_id = c.pipeline_id
  where c.id = p_buoc and g.chang_truc is not null and g.dang_hoat_dong and g.thu_tu <= c.thu_tu
  order by g.thu_tu desc limit 1
$$;
revoke execute on function public.chang_truc_cua_cot(uuid) from public, anon, authenticated;

create function public.tao_viec_ke_toan(p_deal uuid, p_loai text) returns uuid
language plpgsql security definer set search_path to '' as $$
declare d public.ban_ghi; v_nguoi uuid; v_ten text; v_id uuid; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  select * into d from public.ban_ghi where id = p_deal and da_xoa_luc is null;
  if not found then return null; end if;
  select x into v_nguoi from public.nguoi_quan_ly_module(d.cong_ty_id, 'crm') x order by x limit 1;
  v_ten := case p_loai when 'kt_coc' then 'Xác nhận phiếu thu cọc' else 'Lập hoá đơn đợt cuối / chốt công nợ' end;
  insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, mo_ta, nguoi_lam_id, han, viec_he_thong)
  values (d.id, v_ten,
    case p_loai when 'kt_coc' then 'Sale báo khách đã cọc. Ghi khoản thu đợt Cọc vào hoá đơn của deal (có mã giao dịch nếu chuyển khoản) rồi đánh dấu xong.'
                else 'Đội lắp đã xong. Lập hoá đơn đợt cuối (gồm phát sinh có phí) và theo dõi thu đủ ở tab Kế toán.' end,
    v_nguoi, public.cong_ngay_lam(d.cong_ty_id, v_nay, (public.ps_cau_hinh(d.cong_ty_id)).han_ke_toan), p_loai)
  on conflict (ban_ghi_id, viec_he_thong) where viec_he_thong is not null do nothing
  returning id into v_id;
  if v_id is not null and v_nguoi is not null then
    perform public.gui_thong_bao(d.he_sinh_thai_id, v_nguoi, left(v_ten || ': ' || public.nhan_ban_ghi(d), 500), d.id);
  end if;
  return v_id;
end $$;
revoke execute on function public.tao_viec_ke_toan(uuid, text) from public, anon, authenticated;

create function public.viec_ke_toan_theo_chang() returns trigger
language plpgsql security definer set search_path to '' as $$
declare v_ma text; v_deal uuid; v_hd numeric; v_thu numeric; v_co_hd boolean;
begin
  if new.da_xoa_luc is not null then return new; end if;
  select ma into v_ma from public.module where id = new.module_id;
  if v_ma = 'crm' and new.buoc_id is distinct from old.buoc_id and public.chang_truc_cua_cot(new.buoc_id) = 'coc' then
    perform public.tao_viec_ke_toan(new.id, 'kt_coc');
  elsif v_ma = 'ldvc' and old.ket_thuc_luc is null and new.ket_thuc_luc is not null
        and (select loai from public.module_buoc where id = new.buoc_id) = 'thang' then
    v_deal := public.the_deal_goc(new.id);
    if v_deal is null then return new; end if;
    select count(*) > 0, coalesce(sum(c.tong_tien), 0),
           coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
      into v_co_hd, v_hd, v_thu
    from public.chung_tu c where c.ban_ghi_id = v_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy';
    if not v_co_hd or v_hd > v_thu then perform public.tao_viec_ke_toan(v_deal, 'kt_hd_cuoi'); end if;
  end if;
  return new;
end $$;
revoke execute on function public.viec_ke_toan_theo_chang() from public, anon, authenticated;
create trigger viec_ke_toan_theo_chang after update of buoc_id, ket_thuc_luc on public.ban_ghi
  for each row execute function public.viec_ke_toan_theo_chang();

-- Lưới trục chính (thân 614): hai việc kế toán vào luồng Công nợ đúng chặng.
create or replace function public.luoi_truc_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v jsonb := public.chi_tiet_du_an(p_deal); v_ids uuid[]; v_duoc uuid[]; v_buoc uuid;
begin
  v_ids := p_deal || array(select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'the') e);
  select coalesce(array_agg(i), '{}') into v_duoc from unnest(v_ids) i where public.co_quyen_ban_ghi(i, 'xem');
  select buoc_id into v_buoc from public.ban_ghi where id = p_deal;
  return (
    with cot as (   -- mọi cột CRM của deal (mọi pipeline của module) kèm chặng theo luật "cột có cờ gần nhất phía trước"
      select c.id, c.pipeline_id, c.ma_chuan,
        (select g.chang_truc from public.module_buoc g where g.pipeline_id = c.pipeline_id and g.chang_truc is not null
           and g.dang_hoat_dong and g.thu_tu <= c.thu_tu order by g.thu_tu desc limit 1) as chang
      from public.module_buoc c where c.module_id = (select module_id from public.ban_ghi where id = p_deal))
    select jsonb_build_object(
      'chang_deal', case when p_deal = any (v_duoc) then (select cot.chang from cot where cot.id = v_buoc) end,
      'viec', (select coalesce(jsonb_object_agg(x.id, jsonb_build_object('chang', x.chang, 'luong', x.luong)), '{}') from (
          select vi.id,
            case when vi.ps_vai = 'ke_toan' or vi.viec_he_thong is not null then 'tien' when m.ma = 'crm' then 'hua' else 'lam' end as luong,
            case when vi.viec_he_thong = 'kt_coc' then 'coc' when vi.viec_he_thong = 'kt_hd_cuoi' then 'cho_thu_tien'
              when m.ma = 'san_xuat' then 'san_xuat' when m.ma = 'ldvc' then 'dang_lap'
              else (select cot.chang from cot join public.module_buoc cur on cur.id = b.buoc_id
                    where cot.pipeline_id = cur.pipeline_id and cot.ma_chuan = vi.ma_chuan limit 1) end as chang
          from public.ban_ghi_viec vi join public.ban_ghi b on b.id = vi.ban_ghi_id join public.module m on m.id = b.module_id
          where vi.ban_ghi_id = any (v_duoc)) x),
      'vat_tu', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'so_luong', y.so_luong, 'don_vi', y.don_vi,
            'trang_thai', y.trang_thai, 'chang', case when y.ban_ghi_id = p_deal then 'chot_ban_ve' else 'san_xuat' end) order by y.tao_luc), '[]')
          from public.yeu_cau_vat_tu y where y.ban_ghi_id = any (v_duoc) and y.trang_thai <> 'huy')));
end $function$;
