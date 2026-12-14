# raypostmortem

Un postmortem de una ventana de tiempo, escrito por un agente a partir de lo que vieron los logs,
las métricas, las trazas y los checks, en [raylang](https://github.com/ray-language/raylang). Se
conecta por [MCP](https://modelcontextprotocol.io) a `rayobs mcp`, `raywatch mcp` o cualquier otro
servidor, usa **solo sus herramientas de lectura**, y cada dato del informe cita la respuesta de la
que sale.

```
$ raypostmortem write --since 2h --about "checkout devolvía 500" --out incidente.md
raypostmortem: 2026-12-14T12:58:13Z → 2026-12-14T14:58:13Z; model claude-opus-5-5; 6 read-only tool(s)
  → raywatch__check_history {"since":"2h"}
  ← [E1] ⏎ From … backend: 7 samples, 7 failed, uptime 0% …
  → rayobs__search_logs {"level":"error","since":"2h"}
  ← [E2] ⏎ 1 log(s), oldest first: ⏎ … ERROR payments: db connection refused
raypostmortem: wrote incidente.md
raypostmortem: 1 draft(s), 2 piece(s) of evidence
```

`incidente.md` tiene un título y las secciones **Resumen, Línea de tiempo, Impacto, Detección,
Causa raíz y Acciones** (o en inglés con `--lang en`), cada hecho con su cita (`[E1]`). Al final va
el apéndice **Evidencia**, que escribe el programa y no el modelo: cada respuesta de cada
herramienta, numerada, con sus argumentos.

## Cómo

- **Solo lectura, por construcción.** De cada servidor se registran solo las herramientas que
  declaran `readOnlyHint`; las demás ni se ofrecen al modelo (`raypostmortem tools` las lista como
  «left out»).
- **Evidencia numerada.** Cada herramienta va envuelta: su respuesta llega al modelo como
  `[E3]\n…` y queda apuntada en una fibra libro para el apéndice.
- **Un borrador se comprueba.** Si falta una sección, si no cita nada o si cita una `[E7]` que no
  existe, se le devuelve al modelo con lo que está mal, hasta `--fixes` veces (2). Si sigue mal, el
  informe se escribe igual y la salida es 3.
- El prompt pide empezar por lo amplio (qué estuvo caído, qué falló) y no afirmar nada que la
  evidencia no muestre: si la causa no se confirma, hipótesis y qué las confirmaría.

```
raypostmortem write (--since 2h | --from T [--to T]) [--about TEXT] [opciones]
raypostmortem tools [--config F]       lo que se ofrece, y lo que queda fuera
raypostmortem fake-model SCRIPT        el modelo con guion, compatible con OpenAI
```

| Opción | |
|---|---|
| `--config F` | los servidores (`raypostmortem.toml`; ejemplo en `examples/`) |
| `--out F` | el informe a un archivo (por defecto, la salida estándar) |
| `--lang es\|en` | el idioma del informe |
| `--model M` / `--endpoint URL` / `--key-env VAR` | Anthropic (`ANTHROPIC_API_KEY`) o un servidor compatible con OpenAI |
| `--fake SCRIPT` | el modelo con guion, sin clave |
| `--steps N` / `--fixes N` | llamadas al modelo (40) y rondas de corrección (2) |

```toml
[report]
lang = "es"

[servers.rayobs]
command = ["rayobs", "mcp", "--api", "http://127.0.0.1:9400"]

[servers.raywatch]
command = ["raywatch", "mcp", "--api", "http://127.0.0.1:8090"]

# o por HTTP: url = "http://…/mcp", token_env = "VAR"
```

```
src/settings.ray    raypostmortem.toml
src/report.ray      secciones, citas, comprobaciones y el apéndice
src/postmortem.ray  el agente: servidores MCP, herramientas envueltas, libro de evidencia, borradores
src/fakemodel.ray   el modelo con guion (copia del de raymcp, #602)
src/main.ray        la línea de órdenes
```

## Estado

| Qué | Estado |
|---|---|
| Config, citas, comprobaciones, apéndice, ventana | 5 tests en VM y nativo (raylang 1.27.134; llm y agent 0.2.2, mcp 0.3.2, net 0.18.3) |
| De punta a punta | modelo con guion → agente → servidor MCP por HTTP con dos herramientas de lectura y una que escribe (no se ofrece) → borrador con una sección de menos y una cita inventada → corrección → informe con apéndice; y un borrador que sigue mal |
| Con rayobs y raywatch de verdad | probado a mano: los dos servidores en marcha, sus `mcp` por stdio, `examples/demo.json` |
| Un modelo de verdad | **sin probar**: en esta máquina no hay clave ni modelo local |

Necesita `rayobs mcp` (rayobs#1) y `raywatch mcp` (raywatch#6).

## Hallazgos de dogfood

`findings/open/raypostmortem-1.27.134.md` de las ray-apps:

1. **#603 [E]** `agent.connect` no filtra por riesgo ni deja envolver lo que devuelve una
   herramienta: raypostmortem registra a mano cada herramienta de lectura.

Y el quinto modelo falso de las ray-apps (#602).
