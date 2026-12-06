begin;
drop function public.validar_acceso_evento(text,text);
drop function velada_privada.validar_acceso_evento(text,text);
drop table velada_privada.intentos_acceso;
drop table velada_privada.acceso_evento;
commit;
