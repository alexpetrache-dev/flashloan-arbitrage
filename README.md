# Flash Loan Arbitrage — Aave V3

Contrato de arbitraje con flash loan sobre **Aave V3**. Detecta una diferencia de
precio de un par entre dos DEXs y la captura sin capital propio, en una sola
transaccion atomica.

## Como funciona

1. Pide un **flash loan** de Aave (tokenA), sin poner capital propio.
2. Compra tokenB con tokenA en el primer DEX (`routerComprar`).
3. Vende tokenB por tokenA en el segundo DEX (`routerVender`), a mejor precio.
4. Devuelve el flash loan + comision y se queda con el beneficio.
5. Si no hay beneficio (`tokenAOut < totalDebt`), la transaccion revierte:
   nunca se ejecuta una operacion en perdida.

## Caracteristicas

- **Sin capital propio**: toda la liquidez viene del flash loan.
- **Generico y configurable**: tokens, fees y routers se pasan por parametro,
  asi sirve para cualquier par y cualquier DEX compatible con la interfaz.
- **Atomico**: compra, venta y repago ocurren en una sola transaccion; si algo
  falla, todo se revierte.
- **Proteccion de beneficio**: `require` que garantiza que solo se ejecuta si es rentable.
- Funciones de administracion: `withdraw`, `withdrawToken`.

## Constructor

| Parametro   | Tipo    | Descripcion                    |
|-------------|---------|--------------------------------|
| `_aavePool` | address | Direccion del Pool de Aave V3  |

## Red

- Solidity `^0.8.10`
- Compatible con cualquier red con Aave V3 (Base, Arbitrum, Polygon, etc.).

## Aviso

Codigo de portfolio con fines demostrativos. El arbitraje en produccion compite
con bots de alta frecuencia; este contrato muestra el diseno y la logica.

## Licencia

MIT
