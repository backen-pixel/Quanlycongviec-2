-- Lui 599: chạy lại thân sao_chep_pipeline của 292 (không chép giai_doan_tt, chang_truc).
--   Cách làm: áp lại đoạn "create or replace function public.sao_chep_pipeline" trong database/292_pipeline_theo_phan_loai.sql.
--   Không xoá cờ đã chép sang các pipeline.
do $$ begin raise notice 'Áp lại hàm sao_chep_pipeline từ 292_pipeline_theo_phan_loai.sql để lui 599'; end $$;
