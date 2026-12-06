begin;
create or replace function velada_privada.registrar_familia(p_apellidos text,p_representante text,p_hijos jsonb,p_web text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_id uuid;v_firma text;v_apellidos text;v_hijo jsonb;v_nombres jsonb;
begin
 if coalesce(p_web,'')<>'' then return '{"registrado":true}'::jsonb;end if;
 v_apellidos:=regexp_replace(btrim(p_apellidos),'\s+',' ','g');
 if v_apellidos is null or char_length(v_apellidos) not between 1 and 120
 or char_length(coalesce(p_representante,''))>120
 or jsonb_typeof(p_hijos) is distinct from 'array' then raise exception 'Revisa los datos de la familia.' using errcode='22023';end if;
 if jsonb_array_length(p_hijos) not between 1 and 12 or octet_length(p_hijos::text)>20000 then raise exception 'Registra entre 1 y 12 hijos.' using errcode='22023';end if;
 for v_hijo in select value from jsonb_array_elements(p_hijos) loop
  if jsonb_typeof(v_hijo) is distinct from 'object' or jsonb_typeof(v_hijo->'nombre') is distinct from 'string'
   or char_length(btrim(v_hijo->>'nombre')) not between 1 and 100
   or (v_hijo ? 'grado' and jsonb_typeof(v_hijo->'grado') not in ('string','null'))
   or char_length(coalesce(v_hijo->>'grado',''))>60 then raise exception 'Revisa el nombre y curso de cada hijo.' using errcode='22023';end if;
 end loop;
 select jsonb_agg(n order by n) into v_nombres from (select lower(regexp_replace(btrim(value->>'nombre'),'\s+',' ','g')) n from jsonb_array_elements(p_hijos)) t;
 -- Orden de hijos, mayúsculas y espacios no generan un registro nuevo. Grado y representante no forman parte de la identidad.
 v_firma:=md5(jsonb_build_array(lower(v_apellidos),v_nombres)::text);
 perform pg_advisory_xact_lock(hashtextextended(v_firma,0));
 if exists(select 1 from public.familias where firma=v_firma) then return '{"registrado":true}'::jsonb;end if;
 insert into public.familias(apellidos,representante,firma) values(v_apellidos,nullif(btrim(p_representante),''),v_firma) returning id into v_id;
 insert into public.hijos(familia_id,nombre,grado) select v_id,btrim(value->>'nombre'),nullif(btrim(value->>'grado'),'') from jsonb_array_elements(p_hijos);
 return '{"registrado":true}'::jsonb;
end $$;
create or replace function velada_privada.registrar_con_pase(p_apellidos text,p_representante text,p_hijos jsonb,p_web text,p_token text,p_mostrar boolean) returns jsonb language plpgsql security definer set search_path='' as $$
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
 if exists(select 1 from public.familias f where f.firma=v_firma) then
  return '{"registrado":true,"pase":false,"duplicado":true}'::jsonb;
 end if;
 r:=velada_privada.registrar_familia(p_apellidos,p_representante,p_hijos,p_web);
 select id into strict fid from public.familias f where f.firma=v_firma order by creado_en desc limit 1;
 insert into velada_privada.pases(hash,familia_id,mostrar) values(h,fid,true);
 return '{"registrado":true,"pase":true}'::jsonb;
end $$;
create or replace function velada_privada.escanear_pase(p_token text) returns jsonb language plpgsql security definer set search_path='' as $$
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
 insert into public.llegadas(familia_id,apellidos,demo) values(p.familia_id,case when p.demo then 'Familia de prueba' else apellido end,p.demo);
 return jsonb_build_object('estado','registrado','demo',p.demo,'apellidos',coalesce(apellido,'Familia de prueba'));
end $$;
create or replace function velada_privada.emitir_pase(p_token text,p_familia uuid default null) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not velada_privada.es_coordinador() then raise exception 'Acceso no autorizado' using errcode='42501';end if;
 if p_token is null or p_token !~ '^[a-f0-9]{64}$' then raise exception 'Pase inválido';end if;
 if p_familia is null then raise exception 'Selecciona una familia registrada';end if;
 perform 1 from velada_privada.pases where familia_id=p_familia for update;
 if exists(select 1 from velada_privada.pases where familia_id=p_familia and usado_en is not null) then raise exception 'La familia ya ingresó';end if;
 delete from velada_privada.pases where familia_id=p_familia;
 insert into velada_privada.pases(hash,familia_id,demo) values(encode(sha256(convert_to(p_token,'UTF8')),'hex'),p_familia,p_familia is null);
 return true;
end $$;
-- Secret and throttle are accessible only to the login Edge Function.
create table velada_privada.acceso_evento (
 unico boolean primary key default true check(unico),
 salt text not null,
 hash text not null
);
create table velada_privada.intentos_acceso (
 bucket text primary key,
 inicio timestamptz not null,
 intentos integer not null
);
alter table velada_privada.acceso_evento enable row level security;
alter table velada_privada.intentos_acceso enable row level security;
revoke all on velada_privada.acceso_evento,velada_privada.intentos_acceso from public,anon,authenticated;
create function velada_privada.validar_acceso_evento(p_clave text,p_origen text) returns text language plpgsql security definer set search_path='' as $$
declare secret velada_privada.acceso_evento; k text; n integer; mail text;
begin
 if auth.role() is distinct from 'service_role' then raise exception 'No autorizado' using errcode='42501';end if;
 if length(coalesce(p_clave,''))>128 or length(coalesce(p_origen,''))>128 then return null;end if;
 foreach k in array array['global', 'ip:'||coalesce(p_origen,'unknown')] loop
  insert into velada_privada.intentos_acceso as t(bucket,inicio,intentos) values(k,clock_timestamp(),1)
  on conflict(bucket) do update set inicio=case when t.inicio<clock_timestamp()-interval '1 minute' then clock_timestamp() else t.inicio end,
  intentos=case when t.inicio<clock_timestamp()-interval '1 minute' then 1 else t.intentos+1 end returning intentos into n;
  if n>(case when k='global' then 120 else 12 end) then return null;end if;
 end loop;
 delete from velada_privada.intentos_acceso where inicio<clock_timestamp()-interval '1 day';
 select * into secret from velada_privada.acceso_evento where unico;
 if secret.hash is null or secret.hash<>encode(sha256(convert_to(secret.salt||coalesce(p_clave,''),'UTF8')),'hex') then return null;end if;
 select u.email into mail from auth.users u join velada_privada.coordinador c on c.usuario_id=u.id where u.email_confirmed_at is not null;
 return mail;
end $$;
create function public.validar_acceso_evento(p_clave text,p_origen text) returns text language sql security invoker set search_path='' as $$select velada_privada.validar_acceso_evento(p_clave,p_origen)$$;
revoke all on function public.validar_acceso_evento(text,text),velada_privada.validar_acceso_evento(text,text) from public,anon,authenticated;
grant usage on schema velada_privada to service_role;
grant execute on function public.validar_acceso_evento(text,text),velada_privada.validar_acceso_evento(text,text) to service_role;
commit;
