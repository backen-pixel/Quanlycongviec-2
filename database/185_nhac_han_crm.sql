-- 185: TỰ NHẮC HẠN (docs/16 nhánh II). Thợ chạy nền (khoá service) gọi nhac_han_crm() mỗi lượt; hàm tự chống gửi trùng.
--   Gửi qua gui_thong_bao (chuông + realtime), mỗi thông báo trỏ về thẻ:
--     · thẻ CRM đang mở có han_chot hôm nay / ngày mai (sắp hạn) hoặc đã qua (quá hạn) → người phụ trách;
--     · việc ban_ghi_viec chưa xong (thẻ còn mở) có hạn như trên → người làm;
--     · thẻ cần chăm sóc theo 081 (cột Khách, không huỷ, quá module.cham_soc_ngay ngày không hoạt động) → người phụ trách.
--   Chống trùng: nhac_da_gui (đối tượng, loại, ngày) unique. "ngày" = mốc được nhắc (hạn của thẻ/việc, ngày hoạt động cuối khi chăm sóc)
--   → mỗi mốc nhắc một lần; đổi hạn / có hoạt động mới rồi lại quá ngưỡng thì nhắc lại.
--   Quá hạn chỉ xét hạn trong 7 ngày gần nhất: lần chạy đầu không dội thông báo cho cả kho thẻ quá hạn cũ.
--   Hoàn tác: 185_nhac_han_crm_rollback.sql.
begin;

create table public.nhac_da_gui (
  doi_tuong_id uuid not null,               -- id thẻ (ban_ghi) hoặc việc (ban_ghi_viec)
  loai text not null check (loai in ('the_sap_han', 'the_qua_han', 'viec_sap_han', 'viec_qua_han', 'cham_soc')),
  ngay date not null,
  nhan_vien_id uuid not null,
  gui_luc timestamptz not null default now(),
  primary key (doi_tuong_id, loai, ngay)
);
alter table public.nhac_da_gui enable row level security;   -- không policy: chỉ hàm definer đọc/ghi
revoke all on public.nhac_da_gui from public, anon, authenticated;

create function public.nhac_han_crm() returns int
language plpgsql security definer set search_path = '' as $$
declare v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_so int := 0; r record;
begin
  for r in
    with ung as (
      select b.id as doi_tuong_id, case when b.han_chot < v_nay then 'the_qua_han' else 'the_sap_han' end as loai, b.han_chot as ngay,
             b.he_sinh_thai_id as hst, b.phu_trach_id as nv, b.id as bg,
             case when b.han_chot < v_nay then 'Thẻ quá hạn ' || to_char(b.han_chot, 'DD/MM/YYYY')
                  when b.han_chot = v_nay then 'Thẻ đến hạn hôm nay' else 'Thẻ đến hạn ngày mai' end || ': ' || public.nhan_ban_ghi(b) as nd
      from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm'
      where b.ket_thuc_luc is null and b.phu_trach_id is not null and b.han_chot between v_nay - 7 and v_nay + 1
      union all
      select v.id, case when v.han < v_nay then 'viec_qua_han' else 'viec_sap_han' end, v.han, b.he_sinh_thai_id, v.nguoi_lam_id, b.id,
             case when v.han < v_nay then 'Việc quá hạn ' || to_char(v.han, 'DD/MM/YYYY')
                  when v.han = v_nay then 'Việc đến hạn hôm nay' else 'Việc đến hạn ngày mai' end
               || ': ' || v.tieu_de || ' — ' || public.nhan_ban_ghi(b)
      from public.ban_ghi_viec v join public.ban_ghi b on b.id = v.ban_ghi_id
      where v.xong_luc is null and v.nguoi_lam_id is not null and b.ket_thuc_luc is null and v.han between v_nay - 7 and v_nay + 1
      union all
      -- như ds_cham_soc (081): hoạt động cuối = muộn nhất của (cập nhật thẻ, vào Khách, lần chăm sóc, bình luận)
      select b.id, 'cham_soc', (x.cuoi at time zone 'Asia/Ho_Chi_Minh')::date, b.he_sinh_thai_id, b.phu_trach_id, b.id,
             'Khách cần chăm sóc (' || floor(extract(epoch from now() - x.cuoi) / 86400)::int || ' ngày chưa có hoạt động): ' || public.nhan_ban_ghi(b)
      from public.ban_ghi b
      join public.module m on m.id = b.module_id
      join public.module_buoc mb on mb.id = b.buoc_id and mb.nhom = 'khach' and mb.loai <> 'huy'
      cross join lateral (select greatest(b.cap_nhat_luc, b.chuyen_khach_luc,
        (select max(c.luc) from public.ban_ghi_cham_soc c where c.ban_ghi_id = b.id),
        (select max(bl.tao_luc) from public.ban_ghi_binh_luan bl where bl.ban_ghi_id = b.id)) as cuoi) x
      where b.phu_trach_id is not null and x.cuoi <= now() - make_interval(days => m.cham_soc_ngay)
    ), moi as (
      insert into public.nhac_da_gui (doi_tuong_id, loai, ngay, nhan_vien_id)
      select doi_tuong_id, loai, ngay, nv from ung on conflict do nothing
      returning doi_tuong_id, loai, ngay
    )
    select u.* from ung u join moi using (doi_tuong_id, loai, ngay)
  loop
    perform public.gui_thong_bao(r.hst, r.nv, r.nd, r.bg);
    v_so := v_so + 1;
  end loop;
  return v_so;
end $$;

revoke execute on function public.nhac_han_crm() from public, anon, authenticated;
grant execute on function public.nhac_han_crm() to service_role;

insert into public.schema_migrations (ten) values ('185_nhac_han_crm');
commit;
