-- 643: SỬA hai chỗ soát PR #36 vòng 1 nêu (NÊN SỬA 2 và 4). Không sửa 5 hàm chung.
--   1. xac_nhan_khoan_thu (thân 623): kiểm quyền qua kiem_quyen_chung_tu(c, 'chot') như luật 599 của main — thẻ đã đổi công ty thì chứng từ
--      công ty cũ chỉ xem, người công ty mới không đánh dấu được khoản thu của công ty cũ; chặn khoản thu của hoá đơn đã huỷ / không phải hoá đơn.
--   2. viec_ke_toan_theo_chang (thân 616): cột Huỷ nhận chặng của cột có cờ gần nhất phía trước ("Cọc") nên kéo deal thua vào Huỷ từng sinh
--      việc "Xác nhận phiếu thu cọc" và báo kế toán. Nay bỏ qua cột Huỷ.
--   SIẾT (1: người công ty mới hết đánh dấu được khoản thu công ty cũ; 2: bớt việc sai). Không NỚI. Hoàn tác: 643_sua_soat_pr36_rollback.sql.
--   Test: thêm ca vào database/tests/623_xac_nhan_khoan_thu.test.sql và 616_viec_ke_toan_theo_chang.test.sql (đánh dấu "643").
begin;

create or replace function public.xac_nhan_khoan_thu(p_id uuid, p_bo boolean default false) returns void
language plpgsql security definer set search_path to '' as $$
declare k public.khoan_thu; c public.chung_tu; v_toi uuid := public.toi();
begin
  select * into k from public.khoan_thu where id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  select * into c from public.chung_tu where id = k.chung_tu_id;
  -- 643: luật 599 — quyền theo pháp nhân LẬP chứng từ (thẻ đã đổi công ty: chứng từ công ty cũ chỉ xem); chỉ hoá đơn còn hiệu lực
  perform public.kiem_quyen_chung_tu(c, 'chot');
  if c.loai <> 'hoa_don' or c.trang_thai = 'huy' then raise exception 'Hoá đơn đã huỷ — không xác nhận khoản thu của nó'; end if;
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

create or replace function public.viec_ke_toan_theo_chang() returns trigger
language plpgsql security definer set search_path to '' as $$
declare v_ma text; v_deal uuid; v_hd numeric; v_thu numeric; v_co_hd boolean;
begin
  if new.da_xoa_luc is not null then return new; end if;
  select ma into v_ma from public.module where id = new.module_id;
  if v_ma = 'crm' and new.buoc_id is distinct from old.buoc_id and public.chang_truc_cua_cot(new.buoc_id) = 'coc'
     and (select loai from public.module_buoc where id = new.buoc_id) is distinct from 'huy' then   -- 643: cột Huỷ kế thừa chặng của cột trước; deal thua không sinh việc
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

commit;
