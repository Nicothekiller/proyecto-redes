#set page(
  width: 16in,
  height: 9in,
  margin: (x: 0.85in, y: 0.65in),
  fill: rgb("#101a2b"),
  footer: context align(right)[#text(
    size: 10pt,
    fill: rgb("#899bb3"),
  )[CMP 4005 · REDES + LAB  /  #counter(page).display()]],
)
#set text(font: "DejaVu Sans", size: 20pt, fill: rgb("#e8eef7"))
#set par(leading: 0.65em)
#let accent = rgb("#52ddc0")
#let muted = rgb("#aebed0")
#let slide(title, body) = {
  pagebreak(weak: true)
  text(size: 13pt, fill: accent, weight: "bold")[PROYECTO DE REDES]
  v(0.12in)
  text(size: 32pt, weight: "bold")[#title]
  v(0.27in)
  body
}
#let note(body) = text(size: 12pt, fill: muted, body)
#let card(title, body) = block(
  width: 100%,
  fill: rgb("#1b2c42"),
  inset: 16pt,
  radius: 7pt,
)[#text(fill: accent, weight: "bold")[#title] #v(8pt) #body]

#v(0.7in)
#text(
  size: 16pt,
  fill: accent,
  weight: "bold",
)[UNIVERSIDAD SAN FRANCISCO DE QUITO]
#v(0.3in)
#text(size: 46pt, weight: "bold")[Una red overlay\ con WireGuard]
#v(0.25in)
#text(
  size: 23pt,
  fill: muted,
)[Coordinación automática, reconvergencia y observabilidad]
#v(0.6in)
Nicolás Naranjo · Felipe Bohórquez \
#note[CMP 4005: Redes + Lab · Jorge Ricardo Flores Moyano]

#slide[El problema y la propuesta][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    card[Configuración manual][Cada nodo necesita llaves públicas, IPs, endpoints y reglas de peers. Cada cambio exige actualizar a los demás.],
    card[Propuesta][Un servidor coordina una malla WireGuard en una LAN. Los clientes se configuran y actualizan automáticamente.],
  )
  #v(0.4in)
  #text(fill: accent, weight: "bold")[Objetivo] Reducir la operación manual y mostrar evidencia del estado real de los túneles.
]

#slide[Arquitectura: dos planos][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    card[Control · HTTP][Cliente ↔ servidor FastAPI\ Registro, heartbeat, peers y estadísticas. SQLite conserva el estado.],
    card[Datos · WireGuard][Cliente ↔ cliente\ Paquetes UDP cifrados viajan directamente entre nodos, sin pasar por el servidor.],
  )
  #v(0.4in)
  La red virtual usa #text(fill: accent)[10.100.0.0/24]. El servidor asigna IPs y distribuye llaves públicas y endpoints.
  #v(0.18in)
  #note[Si el servidor cae, los túneles existentes pueden seguir funcionando, pero los cambios no se coordinan.]
]

#slide[Topología de la infraestructura][
  #set text(size: 17pt)
  #grid(
    columns: (1fr, 2.2fr, 1fr),
    gutter: 10pt,
    [],
    card[Servidor de coordinación][FastAPI · SQLite\ Registro, IPs y lista de peers],
    [],

    [], align(center)[#text(fill: accent)[↙ HTTP · control ↘]], [],
    card[Cliente A · Linux][Agente + wg0\ IP overlay A],
    align(center + horizon)[#text(fill: accent, size: 22pt)[← UDP cifrado →] \
      #text(size: 14pt, fill: muted)[WireGuard directo entre peers]],
    card[Cliente B · Linux][Agente + wg0\ IP overlay B],
  )
  #v(0.28in)
  #note[El servidor distribuye información de control. Los paquetes de datos no pasan por él. La malla puede incluir más clientes.]
]

#slide[Infraestructura de observabilidad][
  #set text(size: 17pt)
  #grid(
    columns: (1fr, 0.35fr, 1fr, 0.35fr, 1fr),
    gutter: 9pt,
    card[Clientes][Heartbeat, estadísticas y pruebas activas],
    align(center + horizon)[#text(fill: accent, size: 25pt)[→]],
    card[API + SQLite][Almacena reportes y expone nodos y estado],
    align(center + horizon)[#text(fill: accent, size: 25pt)[←]],
    card[Dashboard][SvelteKit consulta la API desde el servidor],
  )
  #v(0.35in)
  #grid(
    columns: (1fr, 0.35fr, 1fr, 0.35fr, 1fr),
    gutter: 9pt,
    [],
    [],
    [],
    [],
    align(center)[#text(fill: accent, size: 25pt)[↑] \
      #text(size: 14pt, fill: muted)[Navegador\ Cookie HttpOnly]],
  )
  #v(0.25in)
  #note[El navegador no consulta FastAPI directamente. Las pruebas activas son una señal independiente del heartbeat. Fuentes: README.md y AGENTS.md.]
]

#slide[Ingreso y configuración del cliente][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card[01 · Identidad][Genera la llave privada y el identificador del nodo localmente.],
    card[02 · Registro][Envía la llave pública y el endpoint. Recibe una IP del overlay y la lista de peers.],
    card[03 · Malla][Configura wg0 y aplica cambios de peers sin reconstruir los túneles sanos.],
  )
  #v(0.45in)
  La llave privada permanece en el cliente. El estado local permite reutilizar la identidad al reiniciar.
  #v(0.2in)
  #note[Fuentes: client/state.py, client/loop.py y issues \#7–\#10.]
]

#slide[Reconvergencia automática][
  - Heartbeat y consulta de peers cada 10 s.
  - Detección local de cambios de endpoint cada 1 s, con actualización inmediata.
  - Si cambia un nodo, WireGuard puede aprender su nueva dirección de un paquete autenticado.
  - Si cambian ambos, la recuperación depende de obtener endpoints nuevos del servidor.
  #v(0.3in)
  #card[Medición en el banco Docker][10 repeticiones por caso: cambio de IP de un nodo, media 0,95 s; cambio simultáneo de dos nodos, media 11,47 s y máximo 17,06 s.]
  #v(0.1in)
  #note[Fuente: docs/reconvergencia.md. Son resultados del banco, no una garantía para otras redes.]
]

#slide[Observabilidad: tres señales distintas][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card[Registrado][El servidor conoce la identidad y la IP virtual del nodo.],
    card[Heartbeat reciente][El agente se comunica con el servidor. Esto no prueba que el túnel funcione.],
    card[Conectividad probada][Una prueba activa reciente confirma comunicación overlay con un peer.],
  )
  #v(0.4in)
  El dashboard también muestra handshake, tráfico y resultados por par. Los datos tienen una marca de tiempo.
  #v(0.15in)
  #note[Fuentes: docs/pruebas.md e issues \#14–\#15.]
]

#slide[Pruebas y evidencia][
  - Banco reproducible: un servidor y varios clientes Docker con WireGuard del kernel.
  - Casos: ingreso, caída y regreso de nodos, reinicio del servidor y cambio de endpoint.
  - Capturas comparan ICMP en claro en la LAN con tráfico WireGuard cifrado.
  - El dashboard distingue un nodo accesible por control de un túnel que falla.
  #v(0.25in)
  #card[Qué demuestra la captura][El tráfico observado del túnel aparece como UDP cifrado. La captura complementa las pruebas de conectividad.]
  #v(0.1in)
  #note[Fuentes: bench/README.md, docs/pruebas.md y docs/capturas/.]
]

#slide[Resultados: costo del túnel][
  #text(
    fill: muted,
  )[Banco Docker · mismo par y carga · 5 repeticiones por condición]
  #v(0.2in)
  #table(
    columns: (2.5fr, 1.5fr, 1.5fr),
    inset: 12pt,
    stroke: 0.5pt + rgb("#42566d"),
    [*Métrica*], [*LAN*], [*Overlay*],
    [RTT medio], [0,095 ms], [0,598 ms],
    [TCP medio · iperf3], [30 285 Mbit/s], [594 Mbit/s],
    [CPU total media], [23,1%], [42,3%],
  )
  #v(0.24in)
  #note[La LAN del banco usa un par veth en una misma máquina virtual. Su throughput no representa una LAN física. CPU corresponde al sistema completo. Fuente: docs/overhead.md.]
]

#slide[Alcance y límites][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    card[Alcance actual][Una LAN, un servidor y pocos clientes Linux. Conexiones directas entre peers.],
    card[Fuera de alcance][NAT traversal, ACLs y multiusuario. El relay es un experimento opcional abierto en el issue \#18.],
  )
  #v(0.35in)
  La API de control usa una clave Bearer compartida. En el despliegue HTTP descrito, se necesita TLS para proteger esa clave en tránsito.
  #v(0.15in)
  #note[Fuentes: README.md, docs/despliegue.md y GitHub issue \#18.]
]

#slide[Estado y demostración][
  - Los issues de M0 a M5 están cerrados: servidor, cliente, reconvergencia, dashboard y mediciones.
  - El issue \#18, relay opcional, sigue abierto. Estado consultado con GitHub CLI.
  - Demostración: iniciar servidor y clientes, verificar ping overlay, cambiar un endpoint y observar la recuperación.
  - Comparar estados del dashboard y mostrar una captura de tráfico.
  #v(0.3in)
  #text(fill: accent, weight: "bold")[Conclusión] La coordinación automatiza la malla; las pruebas separan la disponibilidad del servidor de la conectividad real entre peers.
]

#slide[Fuentes][
  #set text(size: 17pt)
  - Propuesta original: #raw("Prpuesto Proyecto Redes.pdf"), pp. 3–4.
  - Implementación y alcance: #raw("README.md"), #raw("server/"), #raw("client/") y #raw("frontend/").
  - Métodos y resultados: #raw("docs/pruebas.md"), #raw("docs/overhead.md") y #raw("docs/reconvergencia.md").
  - Reproducción: #raw("bench/README.md") y #raw("docs/pruebas-fisicas.md").
  - Seguimiento: #link("https://github.com/Nicothekiller/proyecto-redes/issues")[GitHub Issues], consultados con #raw("gh issue list --state all").
  #v(0.3in)
  #note[Para compilar: typst compile presentacion.typ presentacion.pdf]
]
