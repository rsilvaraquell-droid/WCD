-- Financeiro só para administradores (quem tem admin = true na tabela equipe)
alter table public.equipe add column if not exists admin boolean not null default false;

create or replace function public.e_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.equipe where email = lower(auth.email()) and admin);
$$;

drop policy if exists "equipe le" on public.itens;
drop policy if exists "equipe cria" on public.itens;
drop policy if exists "equipe altera" on public.itens;
drop policy if exists "equipe apaga" on public.itens;
create policy "equipe le" on public.itens for select to authenticated
  using (public.na_equipe() and (colecao <> 'financeiro' or public.e_admin()));
create policy "equipe cria" on public.itens for insert to authenticated
  with check (public.na_equipe() and (colecao <> 'financeiro' or public.e_admin()));
create policy "equipe altera" on public.itens for update to authenticated
  using (public.na_equipe() and (colecao <> 'financeiro' or public.e_admin()))
  with check (public.na_equipe() and (colecao <> 'financeiro' or public.e_admin()));
create policy "equipe apaga" on public.itens for delete to authenticated
  using (public.na_equipe() and (colecao <> 'financeiro' or public.e_admin()));

-- Parceiro marcado como Fechado com valor vira receita no Financeiro (feito pelo banco,
-- assim funciona mesmo quando quem fecha o parceiro não vê o Financeiro)
create or replace function public.receita_parceiro() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.colecao = 'parceiros'
     and new.dados->>'status' = 'Fechado'
     and coalesce(new.dados->>'valor','') ~ '^[0-9]+(\.[0-9]+)?$'
     and (new.dados->>'valor')::numeric > 0 then
    insert into public.itens (colecao, id, dados) values (
      'financeiro', 'p-' || new.id,
      jsonb_build_object('desc', 'Patrocínio · ' || coalesce(new.dados->>'nome',''),
        'tipo','Receita','cat','Patrocínio','valor',(new.dados->>'valor')::numeric,
        'status','Confirmado','data','','notas','Criado ao fechar o parceiro'))
    on conflict (colecao, id) do nothing;
  end if;
  return new;
end $$;
drop trigger if exists itens_receita_parceiro on public.itens;
create trigger itens_receita_parceiro after insert or update on public.itens
for each row execute function public.receita_parceiro();
