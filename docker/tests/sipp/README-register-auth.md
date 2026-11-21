# Registro PJSIP con auth (escenarios pendientes de validar)

`reg_bad.xml` (password wrongpass) y `reg_ok.xml` (goodpass) contra el trio
pjsip `700` (endpoint/auth/aor) creado en `pjsip_custom.conf`.

## Método probado (2026-11-16)
1. `module reload res_pjsip.so` tras crear el trio (el `pjsip reload` de
   Asterisk 24 no existe; el identify por IP del sipp debe acotarse a /32
   temporal para que el REGISTER llegue al endpoint 700 y no al anónimo
   `sipp`, que hace match por red).
2. `sipp -sf reg_X.xml <ip:5060> -timeout 12s -m 1`.
3. Restaurar el identify a 172.30.0.0/25 y recargar.

## Estado
Ambos escenarios terminan en timeout sin contacto registrado — el
intercambio SIP no completa. **Siguiente paso de depuración**: correr con
`-trace_msg` para ver el intercambio (¿llega el 401? ¿el Authorization
generado por `[authentication ...]` es válido?). Guardar los escenarios
que funcionen en `docker/tests/sipp/` y sumarlos al smoke.

## Resultado esperado
- reg_ok → 200 + contacto en `pjsip show contacts` (escenario "Registro
  PJSIP" de la misión §11.4).
- reg_bad → rechazo por auth (escenario "fallos de autenticación").
