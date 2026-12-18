-- Valores e cotas dos parceiros só para administradores (coleção 'valores')
drop policy if exists "equipe le" on public.itens;
drop policy if exists "equipe cria" on public.itens;
drop policy if exists "equipe altera" on public.itens;
drop policy if exists "equipe apaga" on public.itens;
create policy "equipe le" on public.itens for select to authenticated
  using (public.na_equipe() and (colecao not in ('financeiro','valores') or public.e_admin()));
create policy "equipe cria" on public.itens for insert to authenticated
  with check (public.na_equipe() and (colecao not in ('financeiro','valores') or public.e_admin()));
create policy "equipe altera" on public.itens for update to authenticated
  using (public.na_equipe() and (colecao not in ('financeiro','valores') or public.e_admin()))
  with check (public.na_equipe() and (colecao not in ('financeiro','valores') or public.e_admin()));
create policy "equipe apaga" on public.itens for delete to authenticated
  using (public.na_equipe() and (colecao not in ('financeiro','valores') or public.e_admin()));

-- Move cota e valor que já existem para a coleção protegida
insert into public.itens (colecao, id, dados)
select 'valores', id, jsonb_strip_nulls(jsonb_build_object('cota', dados->'cota', 'valor', dados->'valor'))
from public.itens where colecao = 'parceiros'
on conflict (colecao, id) do nothing;
update public.itens set dados = dados - 'cota' - 'valor' where colecao = 'parceiros';

-- Receita automática: parceiro Fechado + valor (na coleção protegida)
create or replace function public.receita_parceiro() returns trigger
language plpgsql security definer set search_path = public as $$
declare pid text; st text; nome text; v text;
begin
  if new.colecao not in ('parceiros','valores') then return new; end if;
  pid := new.id;
  select dados->>'status', dados->>'nome' into st, nome from public.itens where colecao = 'parceiros' and id = pid;
  select dados->>'valor' into v from public.itens where colecao = 'valores' and id = pid;
  if st = 'Fechado' and coalesce(v,'') ~ '^[0-9]+(\.[0-9]+)?$' and v::numeric > 0 then
    insert into public.itens (colecao, id, dados) values (
      'financeiro', 'p-' || pid,
      jsonb_build_object('desc', 'Patrocínio · ' || coalesce(nome,''),
        'tipo','Receita','cat','Patrocínio','valor', v::numeric,
        'status','Confirmado','data','','notas','Criado ao fechar o parceiro'))
    on conflict (colecao, id) do nothing;
  end if;
  return new;
end $$;

-- Notas que falam de dinheiro vão para "Observações financeiras" (só admin)
update public.itens v set dados = v.dados || jsonb_build_object('notasfin', p.dados->>'notas')
from public.itens p
where v.colecao = 'valores' and p.colecao = 'parceiros' and p.id = v.id
  and p.id in ('nobel','crepaldi','biorecicla') and coalesce(p.dados->>'notas','') <> '';
update public.itens set dados = dados || '{"notas": ""}'::jsonb
where colecao = 'parceiros' and id in ('nobel','crepaldi','biorecicla');
update public.itens set dados = dados || '{"notasfin": "20 cotas de R$ 500"}'::jsonb
where colecao = 'valores' and id = 'pequenos-negocios';
update public.itens set dados = dados || '{"contra": "Cotas para pequenos negócios"}'::jsonb
where colecao = 'parceiros' and id = 'pequenos-negocios' and dados->>'contra' = '20 cotas de R$ 500';

select colecao, count(*) from public.itens group by colecao order by colecao;
