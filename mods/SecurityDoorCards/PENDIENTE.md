# Simple Lockpicking - Security Door Cards (pendiente)

Mod nuevo que amplía Simple Lockpicking (2991923398, id simpleLockpicking) sin tocarlo.

- Puertas de seguridad (bases militares, prisiones, hospitales): «Forzar con ganzúa» pide una tarjeta
  (Base.CreditCard, Base.CreditCard_Stolen o Base.Badge) en vez de un clip. Busca también en el llavero.
- El resto de puertas, igual que Simple Lockpicking (clip).
- Multijugador: el servidor comprueba y quita la tarjeta.

## Opciones de sandbox (página propia "Security Door Cards")
| Opción | Por defecto |
|---|---|
| Activar | sí |
| Aceptar tarjeta de crédito | sí |
| Aceptar tarjeta de crédito robada | sí |
| Aceptar placa (DNI) | sí |
| Perder la tarjeta al fallar | sí |
| Permitir también el clip en puertas de seguridad | no |
| Multiplicador de probabilidad de éxito en puertas de seguridad | 1.0 |
| Multiplicador de tiempo en puertas de seguridad | 1.0 |

Falta (con el PC conectado): leer el código de Simple Lockpicking y cómo identifica el juego las
puertas de seguridad (propiedades del sprite de la puerta).

Hecho ya: Key Ring Plus - Reborn acepta CreditCard, CreditCard_Stolen y Badge (en el repo, falta copiar al PC).
