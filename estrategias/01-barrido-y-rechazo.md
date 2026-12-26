# Estrategia 1: Barrido y rechazo (XAUUSD) — v0.1, sin probar

Horario (Ecuador, mientras Londres y Nueva York están en horario de invierno): 03:00–05:00 y 08:00–11:00.

## Antes de la sesión
- Marcar máximo y mínimo del día anterior y del rango asiático (19:00–02:00).
- Definir dirección en H1: máximos y mínimos crecientes (solo compras), decrecientes (solo ventas), rango (ambos extremos).

## Señal y confirmaciones (las 3, en orden)
1. Barrido: el precio perfora un nivel marcado y una vela M15 cierra de vuelta dentro.
2. Cambio de estructura: una vela M5 cierra más allá del último swing contrario.
3. Entrada en el retroceso a la zona que originó ese movimiento.

## Gestión
- Stop detrás de la mecha del barrido, sumando el spread.
- Objetivo 2R. Si no hay espacio para 2R hasta el siguiente nivel, no se entra.
- Al llegar a +1,5R, stop a la entrada. Antes no se toca. El stop nunca se aleja.
- Riesgo 1 % por operación.
- Máximo 2 operaciones al día; con 2 pérdidas se termina el día.
- Sin entradas 15 minutos antes ni después de noticias fuertes del USD.
