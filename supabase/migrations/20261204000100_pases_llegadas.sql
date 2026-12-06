begin;
create table velada_privada.pases (
 hash text primary key,
 familia_id uuid unique references public.familias(id) on delete cascade,
 mostrar boolean not null default false,
 demo boolean not null default false,
 usado_en timestamptz,
 check (familia_id is not null or demo)
);
alter table velada_privada.pases enable row level security;
revoke all on velada_privada.pases from public,anon,authenticated;
create table public.llegadas (
 id bigint generated always as identity primary key,
 familia_id uuid unique references public.familias(id) on delete cascade,
 apellidos text not null check(length(apellidos)<=120),
 demo boolean not null default false,
 creado_en timestamptz not null default clock_timestamp()
);
alter table public.llegadas enable row level security;
revoke all on public.llegadas from public,anon,authenticated;
grant select on public.llegadas to authenticated;
create policy coordinador_lee_llegadas on public.llegadas for select to authenticated using ((select velada_privada.es_coordinador()));
create function velada_privada.registrar_con_pase(p_apellidos text,p_representante text,p_hijos jsonb,p_web text,p_token text,p_mostrar boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare h text; v_firma text; nombres jsonb; fid uuid; r jsonb;
begin
 if coalesce(p_web,'')<>'' then return '{"registrado":true,"pase":false}'::jsonb;end if;
 if p_token is null or p_token !~ '^[a-f0-9]{64}$' then raise exception 'Pase inválido';end if;
 h:=encode(sha256(convert_to(p_token,'UTF8')),'hex');
 perform pg_advisory_xact_lock(hashtextextended(h,0));
 if exists(select 1 from velada_privada.pases where hash=h) then return '{"registrado":true,"pase":true}'::jsonb;end if;
 -- Existing registration validates all lengths and performs the atomic insert.
 if jsonb_typeof(p_hijos) is distinct from 'array' then raise exception 'Hijos inválidos';end if;
 select jsonb_agg(n order by n) into nombres from (select lower(regexp_replace(btrim(value->>'nombre'),'\s+',' ','g')) n from jsonb_array_elements(p_hijos)) t;
 v_firma:=md5(jsonb_build_array(lower(regexp_replace(btrim(p_apellidos),'\s+',' ','g')),nombres)::text);
 perform pg_advisory_xact_lock(hashtextextended(v_firma,0));
 if exists(select 1 from public.familias f where f.firma=v_firma and creado_en>clock_timestamp()-interval '10 minutes') then
  return '{"registrado":true,"pase":false}'::jsonb;
 end if;
 r:=velada_privada.registrar_familia(p_apellidos,p_representante,p_hijos,p_web);
 select id into strict fid from public.familias f where f.firma=v_firma order by creado_en desc limit 1;
 insert into velada_privada.pases(hash,familia_id,mostrar) values(h,fid,coalesce(p_mostrar,false));
 return '{"registrado":true,"pase":true}'::jsonb;
end $$;
create function public.registrar_con_pase(p_apellidos text,p_representante text,p_hijos jsonb,p_web text,p_token text,p_mostrar boolean) returns jsonb language sql security invoker set search_path='' as $$ select velada_privada.registrar_con_pase(p_apellidos,p_representante,p_hijos,p_web,p_token,p_mostrar) $$;
revoke all on function velada_privada.registrar_con_pase(text,text,jsonb,text,text,boolean),public.registrar_con_pase(text,text,jsonb,text,text,boolean) from public;
grant execute on function velada_privada.registrar_con_pase(text,text,jsonb,text,text,boolean),public.registrar_con_pase(text,text,jsonb,text,text,boolean) to anon,authenticated;
create function velada_privada.escanear_pase(p_token text) returns jsonb language plpgsql security definer set search_path='' as $$
declare p velada_privada.pases; apellido text;
begin
 if not velada_privada.es_coordinador() then raise exception 'Acceso no autorizado' using errcode='42501';end if;
 if p_token is null or p_token !~ '^[a-f0-9]{64}$' then raise exception 'Pase inválido';end if;
 select * into p from velada_privada.pases where hash=encode(sha256(convert_to(p_token,'UTF8')),'hex') for update;
 if not found then return '{"estado":"invalido"}'::jsonb;end if;
 if p.usado_en is not null then return jsonb_build_object('estado','repetido','demo',p.demo);end if;
 select apellidos into apellido from public.familias where id=p.familia_id;
 update velada_privada.pases set usado_en=clock_timestamp() where hash=p.hash;
 -- Serializes event IDs so polling cannot skip a later-committing lower ID.
 perform pg_advisory_xact_lock(741258963);
 insert into public.llegadas(familia_id,apellidos,demo) values(p.familia_id,case when p.demo then 'Familia de prueba' when p.mostrar then apellido else '' end,p.demo);
 return jsonb_build_object('estado','registrado','demo',p.demo,'apellidos',coalesce(apellido,'Familia de prueba'));
end $$;
create function public.escanear_pase(p_token text) returns jsonb language sql security invoker set search_path='' as $$select velada_privada.escanear_pase(p_token)$$;
create function velada_privada.emitir_pase(p_token text,p_familia uuid default null) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not velada_privada.es_coordinador() then raise exception 'Acceso no autorizado' using errcode='42501';end if;
 if p_token is null or p_token !~ '^[a-f0-9]{64}$' then raise exception 'Pase inválido';end if;
 if p_familia is not null and exists(select 1 from velada_privada.pases where familia_id=p_familia and usado_en is not null) then raise exception 'La familia ya ingresó';end if;
 delete from velada_privada.pases where familia_id=p_familia;
 insert into velada_privada.pases(hash,familia_id,demo) values(encode(sha256(convert_to(p_token,'UTF8')),'hex'),p_familia,p_familia is null);
 return true;
end $$;
create function public.emitir_pase(p_token text,p_familia uuid default null) returns boolean language sql security invoker set search_path='' as $$select velada_privada.emitir_pase(p_token,p_familia)$$;
revoke all on function velada_privada.escanear_pase(text),public.escanear_pase(text),velada_privada.emitir_pase(text,uuid),public.emitir_pase(text,uuid) from public,anon;
grant execute on function velada_privada.escanear_pase(text),public.escanear_pase(text),velada_privada.emitir_pase(text,uuid),public.emitir_pase(text,uuid) to authenticated;
do $$begin if exists(select 1 from pg_publication where pubname='supabase_realtime') then alter publication supabase_realtime add table public.llegadas;end if;end$$;
commit;
