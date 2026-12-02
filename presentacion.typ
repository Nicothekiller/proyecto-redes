#let C = (
  bg: rgb("#282c34"),
  card: rgb("#353b45"),
  fg: rgb("#d7dae0"),
  muted: rgb("#abb2bf"),
  line: rgb("#5c6370"),
  blue: rgb("#61afef"),
  orange: rgb("#d19a66"),
  green: rgb("#98c379"),
  red: rgb("#e06c75"),
  purple: rgb("#c678dd"),
  cyan: rgb("#56b6c2"),
  yellow: rgb("#e5c07b"),
)

#set page(
  width: 16in,
  height: 9in,
  margin: (x: 0.85in, top: 0.6in, bottom: 0.75in),
  fill: C.bg,
  footer: context grid(
    columns: (1fr, 1fr),
    align(left, text(size: 14pt, fill: C.fg, weight: "bold")[
      #counter(page).display() #text(fill: C.muted, weight: "regular")[\/ #counter(page).final().first()]
    ]),
    align(right, text(size: 10pt, fill: C.muted)[CMP 4005 · REDES + LAB]),
  ),
)
#set text(font: ("DejaVu Sans", "Segoe UI"), size: 20pt, fill: C.fg, lang: "es")
#show raw: set text(font: ("DejaVu Sans Mono", "Consolas"))
#set par(leading: 0.65em)
#let accent = C.blue
#let muted = C.muted

#let slide(title, body) = {
  pagebreak(weak: true)
  text(size: 13pt, fill: accent, weight: "bold")[PROYECTO DE REDES]
  v(0.08in)
  text(size: 30pt, weight: "bold")[#title]
  v(0.22in)
  set text(size: 17pt)
  body
}
#let note(body) = text(size: 12pt, fill: muted, body)
#let card(title, body, color: accent) = block(
  width: 100%,
  fill: C.card,
  inset: 14pt,
  radius: 7pt,
  stroke: (left: 4pt + color),
)[#text(fill: color, weight: "bold")[#title] #v(6pt) #body]

// ---------- primitivas de diagrama ----------
#let at(x, y, body) = place(top + left, dx: x, dy: y, body)
#let node(x, y, w, h, color, title, sub: none, size: 15pt) = at(x, y, rect(
  width: w,
  height: h,
  radius: 8pt,
  fill: color.transparentize(82%),
  stroke: 2pt + color,
  inset: 6pt,
  align(center + horizon, stack(
    spacing: 5pt,
    text(size: size, weight: "bold", fill: C.fg, title),
    ..if sub != none { (text(size: size - 3pt, fill: C.muted, sub),) } else { () },
  )),
))
#let lbl(x, y, body, color: C.muted, size: 13pt, w: 3in) = at(
  x - w / 2,
  y,
  box(width: w, align(center, text(size: size, fill: color, body))),
)
#let arrow(x1, y1, x2, y2, color: C.blue, thick: 2.5pt, dash: none, both: false) = {
  let ang = calc.atan2((x2 - x1) / 1pt, (y2 - y1) / 1pt)
  let L = 13pt
  let head(px, py, a) = place(top + left, polygon(
    fill: color,
    (px, py),
    (px - L * calc.cos(a - 25deg), py - L * calc.sin(a - 25deg)),
    (px - L * calc.cos(a + 25deg), py - L * calc.sin(a + 25deg)),
  ))
  let sx = if both { x1 + L * 0.8 * calc.cos(ang) } else { x1 }
  let sy = if both { y1 + L * 0.8 * calc.sin(ang) } else { y1 }
  place(top + left, line(
    start: (sx, sy),
    end: (x2 - L * 0.8 * calc.cos(ang), y2 - L * 0.8 * calc.sin(ang)),
    stroke: (paint: color, thickness: thick, dash: dash),
  ))
  head(x2, y2, ang)
  if both { head(x1, y1, ang + 180deg) }
}
#let canvas(w, h, body) = box(width: w, height: h, body)
#let hbars(rows, max: 1.0, width: 7in, label-w: 3.2in, size: 15pt) = grid(
  columns: (label-w, width, auto),
  row-gutter: 9pt,
  column-gutter: 14pt,
  align: horizon,
  ..rows
    .map(r => (
      text(size: size, r.at(0)),
      box(width: width * calc.max(r.at(1) / max, 0.004), height: 22pt, fill: r.at(2), radius: 4pt),
      text(size: size, weight: "bold", r.at(3)),
    ))
    .flatten(),
)
#let ok = text(fill: C.green, weight: "bold")[✓]
#let no = text(fill: C.red, weight: "bold")[✗]
#let pill(color, body) = box(
  fill: color.transparentize(80%),
  stroke: 1pt + color,
  inset: (x: 7pt, y: 3pt),
  radius: 10pt,
  text(size: 12pt, fill: color, weight: "bold", body),
)

// ================= 1 · Portada =================
#v(0.7in)
#text(size: 16pt, fill: accent, weight: "bold")[UNIVERSIDAD SAN FRANCISCO DE QUITO]
#v(0.3in)
#text(size: 46pt, weight: "bold")[Una red overlay\ con WireGuard]
#v(0.25in)
#text(size: 23pt, fill: muted)[Coordinación automática, reconvergencia y observabilidad]
#v(0.6in)
Nicolás Naranjo · Felipe Bohórquez \
#note[CMP 4005: Redes + Lab · Jorge Ricardo Flores Moyano]

// ================= 2 · Problema =================
#slide[El problema: configurar una malla a mano][
  #grid(
    columns: (1.15fr, 1fr),
    gutter: 30pt,
    [
      #card(color: C.red)[Sin coordinación][Cada nodo necesita la llave pública, la IP y el endpoint de *todos* los demás. Con $n$ nodos hay $n(n-1)\/2$ pares que mantener, y cada cambio obliga a editar a todos.]
      #v(12pt)
      #card(color: C.green)[Con nuestro servidor][Cada nodo habla solo con el servidor. El servidor reparte IPs y peers, y los túneles se arman y actualizan solos.]
      #v(12pt)
      #text(fill: accent, weight: "bold")[Objetivo:] automatizar la malla y mostrar el estado *real* de cada túnel.
    ],
    canvas(6.4in, 5in, {
      let pts = ((1.6in, 0.5in), (4.6in, 0.5in), (5.6in, 2.4in), (3.1in, 3.9in), (0.6in, 2.4in))
      for i in range(5) {
        for j in range(i + 1, 5) {
          place(top + left, line(
            start: (pts.at(i).at(0) + 0.3in, pts.at(i).at(1) + 0.3in),
            end: (pts.at(j).at(0) + 0.3in, pts.at(j).at(1) + 0.3in),
            stroke: 1.5pt + C.red.transparentize(30%),
          ))
        }
      }
      for p in pts {
        at(p.at(0), p.at(1), circle(radius: 0.3in, fill: C.card, stroke: 2pt + C.red))
      }
      lbl(3.4in, 4.5in, w: 6in, size: 15pt, color: C.red)[5 nodos = 10 pares configurados a mano en ambos lados]
    }),
  )
]

// ================= 3 · Objetivos =================
#slide[Objetivos de la propuesta y su cumplimiento][
  #set text(size: 15pt)
  #table(
    columns: (3.4fr, 4.6fr, 0.6fr),
    inset: 9pt,
    stroke: 0.5pt + C.line,
    fill: (_, y) => if y == 0 { C.card },
    [*Objetivo específico (propuesta, p. 4)*], [*Cómo se cumplió*], [],
    [Registro con API key, IP automática en 10.100.0.0/24 y persistencia], [`POST /register` con Bearer, IP desde `.2`, SQLite WAL. El mismo nodo recupera su IP tras reiniciar el servidor.], ok,
    [Distribución dinámica de peers por API REST con polling], [`GET /peers` y heartbeat cada 10 s. El cliente aplica solo la diferencia con `wg set`.], ok,
    [Cliente: llaves locales, un comando, túneles P2P y reporte de endpoint], [`client join`. La llave privada nunca sale del equipo. Cambios de endpoint reportados en menos de 1 s.], ok,
    [Web UI con nodos, estado, IP, handshake y tráfico], [Dashboard SvelteKit con tres señales separadas y detalle por par.], ok,
    [Banco reproducible con Docker Compose y N nodos], [`bench/`: un servidor y N clientes con WireGuard de kernel. Probado con 3 y 5.], ok,
    [Validar conectividad y cifrado, medir overhead, join y reconvergencia], [11 casos en el banco, prueba en 2 equipos físicos, capturas de Wireshark y mediciones.], ok,
  )
]

// ================= 4 · Metodología =================
#slide[Metodología: hitos pequeños, verificados en cada paso][
  #canvas(14.3in, 2.5in, {
    place(top + left, line(start: (0.2in, 1.0in), end: (14.1in, 1.0in), stroke: 3pt + C.line))
    let hitos = (
      (0.4in, "Propuesta", "4 oct", C.muted),
      (2.3in, "M0 · entorno", "12 oct", C.purple),
      (4.2in, "M1 · servidor", "13 a 17 oct", C.blue),
      (6.1in, "M2/M3 · cliente", "1 y 2 nov", C.orange),
      (8.0in, "M5 · banco y medidas", "10 y 11 nov", C.cyan),
      (9.9in, "M4 · dashboard", "12 nov", C.green),
      (11.8in, "Prueba física", "1 y 2 dic", C.yellow),
    )
    for h in hitos {
      at(h.at(0) + 0.75in, 0.82in, circle(radius: 0.18in, fill: h.at(3)))
      lbl(h.at(0) + 0.93in, 0.0in, w: 1.9in, size: 14pt, color: C.fg)[*#h.at(1)*]
      lbl(h.at(0) + 0.93in, 1.4in, w: 1.9in, size: 13pt, color: C.muted)[#h.at(2)]
    }
  })
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card(color: C.blue)[Un issue por hito][El `PLAN.md` divide el trabajo en M0 a M6. Cada issue define el alcance y el criterio de "hecho". Servidor: Nico. Cliente y pruebas: Felipe.],
    card(color: C.green)[Una PR por cambio][Rama por issue, PR revisada por el otro integrante y CI con ruff, ty y pytest dentro de `nix develop`. Al final: 20 PRs (\#19 a \#38) y 100 tests.],
    card(color: C.orange)[De lo controlado a lo real][Primero curl y pruebas unitarias, luego el banco Docker con WireGuard de kernel y por último dos equipos físicos en un hotspot.],
  )
]

// ================= 5 · Arquitectura =================
#slide[Arquitectura: plano de control y plano de datos][
  #grid(
    columns: (1.55fr, 1fr),
    gutter: 24pt,
    canvas(8.6in, 5.6in, {
      node(2.9in, 0.1in, 2.8in, 1.1in, C.blue, [Servidor de coordinación], sub: [FastAPI + SQLite · :8000])
      node(0.0in, 3.4in, 2.6in, 1.3in, C.orange, [Cliente A], sub: [wg0 · 10.100.0.2])
      node(6.0in, 3.4in, 2.6in, 1.3in, C.orange, [Cliente B], sub: [wg0 · 10.100.0.3])
      arrow(1.3in, 3.35in, 3.3in, 1.25in, color: C.blue, both: true)
      arrow(7.3in, 3.35in, 5.3in, 1.25in, color: C.blue, both: true)
      lbl(0.75in, 1.75in, w: 2.4in, color: C.blue, size: 13pt)[HTTP + Bearer\ registro · heartbeat · peers]
      lbl(7.85in, 1.75in, w: 2.4in, color: C.blue, size: 13pt)[HTTP + Bearer\ registro · heartbeat · peers]
      arrow(2.65in, 4.05in, 5.95in, 4.05in, color: C.orange, thick: 4pt, dash: "dashed", both: true)
      lbl(4.3in, 4.25in, w: 3.4in, color: C.orange, size: 15pt)[*UDP 51820 cifrado*\ directo entre peers]
      lbl(4.3in, 5.1in, w: 8in, color: C.muted, size: 13pt)[Red overlay 10.100.0.0/24 montada sobre la LAN física]
    }),
    [
      #card(color: C.blue)[Control · quién está y dónde][Registro, asignación de IP, lista de peers, heartbeats y estadísticas. Viaja por HTTP al servidor.]
      #v(10pt)
      #card(color: C.orange)[Datos · el tráfico real][Los paquetes van cifrados de cliente a cliente. El servidor nunca los ve ni los reenvía.]
      #v(10pt)
      #note[Consecuencia medida: si el servidor cae, los túneles siguen. En la prueba física la API estuvo caída 3 a 4 s y el ping entre equipos no se cortó.]
    ],
  )
]

// ================= 6 · Conceptos del curso =================
#slide[Conceptos del curso aplicados en el proyecto][
  #set text(size: 15pt)
  #table(
    columns: (2.2fr, 5fr),
    inset: 9pt,
    stroke: 0.5pt + C.line,
    fill: (_, y) => if y == 0 { C.card },
    [*Tema del curso*], [*Dónde aparece*],
    [Encapsulamiento por capas], [Un paquete IP completo viaja dentro de un datagrama UDP de WireGuard (diapositiva 7).],
    [Transporte UDP y TCP], [Datos por UDP 51820, sin conexión. Control por HTTP sobre TCP 8000.],
    [Direccionamiento y subredes], [Overlay privado 10.100.0.0/24, un `/32` por peer, `.1` reservada, pool de 253 IPs.],
    [Enrutamiento], [La ruta 10.100.0.0/24 sale por `wg0` y WireGuard elige el peer por su `AllowedIPs` (diapositiva 8).],
    [NAT y alcanzabilidad], [Keepalive de 25 s para mantener NATs. Aislamiento de clientes en la Wi-Fi de la universidad.],
    [Seguridad y criptografía], [Curve25519 para identidad y handshake, ChaCha20-Poly1305 para los datos, tag de autenticación de 16 bytes.],
    [Arquitecturas cliente-servidor y P2P], [Control centralizado en el servidor y datos en malla P2P entre clientes.],
    [Desempeño y medición], [RTT con ping, throughput con iperf3, costo de CPU y tiempos de convergencia.],
    [Captura y análisis de tráfico], [tcpdump y Wireshark para comparar ICMP en claro contra WireGuard cifrado.],
  )
]

// ================= 7 · Encapsulamiento =================
#slide[WireGuard por dentro: qué viaja por la red][
  #canvas(14.3in, 3.05in, {
    let y = 0.45in
    let seg(x, w, color, t, s) = node(x, y, w, 1.1in, color, t, sub: s, size: 14pt)
    lbl(1.9in, 0in, w: 3.8in, color: C.green, size: 14pt)[*Paquete original (dentro de wg0)*]
    seg(0.0in, 1.5in, C.green, [IP], [20 B])
    seg(1.5in, 2.3in, C.green, [ICMP echo], [64 B · "overlay-proof"])
    arrow(3.95in, 1.0in, 4.75in, 1.0in, color: C.fg)
    lbl(4.35in, 1.25in, w: 1.4in, size: 12pt)[cifra]
    lbl(9.5in, 0in, w: 9.4in, color: C.orange, size: 14pt)[*Lo que sale por la Wi-Fi (170 bytes en Wireshark)*]
    seg(4.85in, 1.05in, C.muted, [Ethernet], [14 B])
    seg(5.9in, 1.05in, C.blue, [IP], [20 B])
    seg(6.95in, 1.05in, C.blue, [UDP], [8 B · 51820])
    seg(8.0in, 1.6in, C.purple, [Cabecera WG], [16 B · receptor · contador])
    seg(9.6in, 3.2in, C.orange, [Datos cifrados], [84 B + 12 B de relleno a múltiplo de 16])
    seg(12.8in, 1.5in, C.red, [Tag], [16 B · Poly1305])
    place(top + left, line(start: (8.0in, 1.75in), end: (14.3in, 1.75in), stroke: 2pt + C.yellow))
    lbl(11.15in, 1.85in, w: 6.3in, color: C.yellow, size: 14pt)[mensaje WireGuard = 128 bytes = "UDP, length 128" en tcpdump]
    lbl(7.1in, 2.55in, w: 14in, size: 14pt, color: C.fg)[Quien mira la red ve *quién* habla con quién y *cuánto*, pero no *qué*: ni las IPs internas, ni el protocolo, ni el contenido.]
  })
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card(color: C.purple)[Identidad: asimétrica][Cada nodo tiene un par Curve25519. La pública se reparte por el servidor y la privada nunca sale del equipo.],
    card(color: C.orange)[Datos: simétrica][El handshake acuerda llaves de sesión. Los datos se cifran con ChaCha20 y se autentican con Poly1305.],
    card(color: C.red)[Integridad][Si alguien altera un solo byte, el tag no coincide y el paquete se descarta sin respuesta.],
  )
]

// ================= 8 · Enrutamiento por llave =================
#slide[Enrutamiento por llave: AllowedIPs][
  #grid(
    columns: (1.5fr, 1fr),
    gutter: 24pt,
    [
      #set text(size: 15pt)
      #text(fill: muted)[Tabla de peers en la laptop (`wg0`, prueba física):]
      #v(6pt)
      #table(
        columns: (1.6fr, 1.6fr, 2fr),
        inset: 9pt,
        stroke: 0.5pt + C.line,
        fill: (_, y) => if y == 0 { C.card },
        [*AllowedIPs*], [*Llave pública*], [*Endpoint*],
        [`10.100.0.2/32`], [`ylkH…wVs=`], [`172.29.5.207:51820`],
        [`10.100.0.5/32`], [llave del nodo nuevo], [`172.29.5.207:51820`],
      )
      #v(16pt)
      #canvas(8.2in, 2.5in, {
        node(0in, 0.1in, 2.2in, 0.9in, C.green, [ping 10.100.0.2], size: 14pt)
        arrow(2.25in, 0.55in, 3.05in, 0.55in, color: C.fg)
        node(3.1in, 0.1in, 2.2in, 0.9in, C.purple, [busca el /32], sub: [→ llave de Nico], size: 14pt)
        arrow(5.35in, 0.55in, 6.05in, 0.55in, color: C.fg)
        node(6.1in, 0.1in, 2.1in, 0.9in, C.orange, [cifra y envía], sub: [a su endpoint], size: 14pt)
        node(0in, 1.55in, 2.2in, 0.9in, C.orange, [llega cifrado], sub: [llave de Nico], size: 14pt)
        arrow(2.25in, 2.0in, 3.05in, 2.0in, color: C.fg)
        node(3.1in, 1.55in, 2.2in, 0.9in, C.purple, [descifra], sub: [¿origen 10.100.0.2?], size: 14pt)
        arrow(5.35in, 2.0in, 6.05in, 2.0in, color: C.fg)
        node(6.1in, 1.55in, 2.1in, 0.9in, C.green, [acepta], sub: [otro origen: descarta], size: 14pt)
      })
    ],
    [
      #card(color: C.purple)[Salida][La IP de destino elige el peer y, con él, la llave para cifrar.]
      #v(10pt)
      #card(color: C.green)[Entrada][La llave con que llegó el paquete define qué IPs de origen son válidas. Nadie puede hacerse pasar por otro nodo.]
      #v(10pt)
      #card(color: C.orange)[Por qué /32][Una IP por llave. Con rangos, dos peers podrían reclamar la misma dirección.]
    ],
  )
]

// ================= 9 · Join =================
#slide[Ingreso de un nodo, paso a paso][
  #canvas(14.3in, 5.5in, {
    let lanes = ((1.3in, [Nodo nuevo], C.green), (7.15in, [Servidor], C.blue), (13.0in, [Tu laptop], C.orange))
    for l in lanes {
      node(l.at(0) - 1.1in, 0in, 2.2in, 0.6in, l.at(2), l.at(1), size: 15pt)
      place(top + left, line(start: (l.at(0), 0.62in), end: (l.at(0), 5.4in), stroke: (paint: C.line, thickness: 1.5pt, dash: "dotted")))
    }
    let msg(y, x1, x2, color, t, dash: none) = {
      arrow(x1, y, x2, y, color: color, dash: dash)
      lbl((x1 + x2) / 2, y - 0.3in, w: 5.4in, color: color, size: 13pt, t)
    }
    lbl(1.3in, 0.75in, w: 2.6in, size: 13pt, color: C.fg)[① genera llaves y node_id]
    msg(1.45in, 1.3in, 7.15in, C.blue)[② POST /register (llave pública, endpoint)]
    msg(1.95in, 7.15in, 1.3in, C.blue)[③ IP 10.100.0.5 + lista de peers]
    lbl(1.6in, 2.1in, w: 3.4in, size: 13pt, color: C.fg)[④ escribe wg0.conf y wg-quick up]
    msg(2.85in, 1.3in, 13.0in, C.red, dash: "dashed")[⑤ handshake: llave desconocida, se descarta]
    msg(3.6in, 13.0in, 7.15in, C.blue)[⑥ en su poll: GET /peers (hasta 10 s)]
    lbl(13.0in, 3.75in, w: 2.6in, size: 13pt, color: C.fg)[⑦ wg set: agrega la llave]
    msg(4.6in, 1.3in, 13.0in, C.orange)[⑧ handshake aceptado y ping cifrado]
    msg(5.15in, 13.0in, 1.3in, C.orange)[respuesta]
  })
  #note[Medido: 7,08 s de media en el banco y 7,38 s en físico (3,69 a 8,58 s). La espera dominante es el paso ⑥: el nodo existente aprende la llave nueva en su siguiente poll.]
]

// ================= 10 · Observabilidad =================
#slide[Observabilidad: tres señales que no se mezclan][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card(color: C.muted)[① Registrado][Existe la fila en el servidor. No dice nada de si el nodo vive.],
    card(color: C.blue)[② Heartbeat reciente][Último heartbeat de hace menos de *30 s*. Prueba que el agente habla con el servidor, no que el túnel funcione.],
    card(color: C.green)[③ Conectividad probada][Un ping real por el túnel, exitoso hace menos de *15 s*. Handshake viejo o bytes acumulados no cuentan.],
  )
  #v(14pt)
  #set text(size: 16pt)
  #table(
    columns: (3.2fr, 1fr, 1fr, 1fr, 2.6fr),
    inset: 9pt,
    stroke: 0.5pt + C.line,
    align: (left, center, center, center, left),
    fill: (_, y) => if y == 0 { C.card },
    [*Escenario de la prueba física*], [*①*], [*②*], [*③*], [*Lo que distingue*],
    [Ambos nodos funcionando], ok, ok, ok, [conectado de verdad],
    [`ip link set wg0 down` en la laptop], ok, ok, no, [en línea, túnel caído],
    [`kill -9` al cliente de la laptop], ok, no, no, [registrado, fuera de línea],
  )
  #v(6pt)
  #note[Cada fila tiene su captura del dashboard (diapositiva 15). El detalle por par muestra handshake, rx/tx, RTT de la prueba y la hora del reporte.]
]

// ================= 11 · Infraestructura de observabilidad =================
#slide[Cómo llega la información al dashboard][
  #canvas(14.3in, 3.9in, {
    node(0in, 0.6in, 3in, 1.5in, C.orange, [Clientes], sub: [heartbeat cada 10 s\ stats + ping de prueba])
    arrow(3.05in, 1.35in, 4.55in, 1.35in, color: C.blue)
    lbl(3.8in, 0.95in, w: 1.6in, color: C.blue, size: 12pt)[POST /heartbeat]
    node(4.6in, 0.6in, 3in, 1.5in, C.blue, [API FastAPI], sub: [/nodes · /status\ calcula las 3 señales])
    arrow(6.1in, 2.15in, 6.1in, 2.85in, color: C.blue, both: true)
    node(4.6in, 2.9in, 3in, 0.9in, C.muted, [SQLite (WAL)], sub: [nodos y reportes por par], size: 14pt)
    arrow(9.15in, 1.35in, 7.65in, 1.35in, color: C.green)
    lbl(8.4in, 0.95in, w: 1.6in, color: C.green, size: 12pt)[consulta con la key]
    node(9.2in, 0.6in, 2.6in, 1.5in, C.green, [SvelteKit], sub: [render en el servidor\ refresco cada 5 s])
    arrow(13.0in, 1.35in, 11.85in, 1.35in, color: C.purple, both: true)
    node(13.05in, 0.6in, 1.25in, 1.5in, C.purple, [Navegador], size: 12pt)
    lbl(12.4in, 2.25in, w: 2.6in, color: C.purple, size: 12pt)[cookie HttpOnly,\ nunca ve la API key]
  })
  #grid(
    columns: (1fr, 1fr),
    gutter: 16pt,
    card(color: C.green)[Dos claves][`DASHBOARD_API_KEY` solo lee. `API_KEY` es admin y además puede borrar nodos sin heartbeat reciente.],
    card(color: C.blue)[Sin CORS ni key en el navegador][El navegador solo habla con SvelteKit, que consulta a FastAPI del lado del servidor.],
  )
]

// ================= 12 · Reconvergencia =================
#slide[Reconvergencia cuando un nodo cambia de dirección][
  #grid(
    columns: (1fr, 1fr),
    gutter: 26pt,
    [
      #text(fill: C.green, weight: "bold")[Se mueve un nodo: roaming]
      #canvas(6.6in, 2.3in, {
        node(0in, 0.2in, 2.2in, 0.9in, C.orange, [A], sub: [puerto nuevo 52001])
        node(4.4in, 0.2in, 2.2in, 0.9in, C.orange, [B], sub: [sin cambios])
        arrow(2.25in, 0.65in, 4.35in, 0.65in, color: C.green, thick: 3pt)
        lbl(3.3in, 1.15in, w: 4in, color: C.green, size: 13pt)[el primer paquete cifrado de A\ le enseña a B la dirección nueva]
        lbl(3.3in, 1.85in, w: 6.4in, color: C.fg, size: 14pt)[*No espera al servidor:* menos de 1 s]
      })
      #v(4pt)
      #text(fill: C.yellow, weight: "bold")[Se mueven los dos: depende del servidor]
      #canvas(6.6in, 2.5in, {
        node(0in, 0.2in, 2.2in, 0.9in, C.orange, [A], sub: [IP nueva])
        node(4.4in, 0.2in, 2.2in, 0.9in, C.orange, [B], sub: [IP nueva])
        arrow(2.25in, 0.65in, 4.35in, 0.65in, color: C.red, dash: "dashed", both: true)
        lbl(3.3in, 1.15in, w: 4.4in, color: C.red, size: 13pt)[cada uno escribe a la dirección vieja del otro]
        lbl(3.3in, 1.75in, w: 6.4in, color: C.fg, size: 14pt)[ambos reportan en menos de 1 s, pero cada uno\ espera el *poll* del otro: hasta 10 s más]
      })
    ],
    [
      #text(fill: muted, size: 15pt)[Tiempo hasta 5 pings seguidos (banco, 10 repeticiones)]
      #v(10pt)
      #hbars(
        (
          ([Un nodo cambia de IP], 0.95, C.green, [0,95 s]),
          ([Un nodo cambia de puerto], 1.06, C.green, [1,06 s]),
          ([Los dos cambian de IP], 11.47, C.yellow, [11,47 s]),
          ([… peor caso], 17.06, C.red, [17,06 s]),
        ),
        max: 20,
        width: 2.6in,
        label-w: 2.8in,
        size: 14pt,
      )
      #v(14pt)
      #card(color: C.green)[En físico (2 dic)][Nico cambió 4 veces el puerto de su `wg0`. Huecos de 0,20 a 0,27 s con un ping cada 0,2 s: *sin corte medible*.]
    ],
  )
]

// ================= 13 · Banco y escenarios =================
#slide[Banco de pruebas y escenarios][
  #grid(
    columns: (1fr, 1.2fr),
    gutter: 24pt,
    [
      #canvas(6.4in, 3.6in, {
        rect(width: 6.4in, height: 3.5in, radius: 10pt, stroke: 1.5pt + C.line, fill: none)
        lbl(3.2in, 0.12in, w: 6in, size: 13pt)[Docker Compose · LAN 172.30.0.0/24 · deps del flake]
        node(2.1in, 0.5in, 2.2in, 0.8in, C.blue, [servidor], sub: [172.30.0.10], size: 14pt)
        for i in range(3) {
          node(0.25in + i * 2.05in, 2.3in, 1.85in, 0.85in, C.orange, [cliente #(i + 1)], sub: [10.100.0.#(i + 2)], size: 14pt)
          arrow(1.17in + i * 2.05in, 2.25in, 3.2in, 1.35in, color: C.blue, thick: 1.5pt)
        }
        arrow(2.15in, 2.75in, 2.25in, 2.75in, color: C.orange)
        lbl(3.2in, 3.2in, w: 6in, size: 12pt, color: C.orange)[CLIENTS=N · cada cliente hace join al arrancar]
      })
      #v(8pt)
      #note[`docker compose -f bench/compose.yaml up` arma la malla sin pasos manuales. Probado con 3 y 5 clientes (20 de 20 pares).]
    ],
    [
      #set text(size: 14.5pt)
      #table(
        columns: (4fr, 1fr),
        inset: 7pt,
        stroke: 0.5pt + C.line,
        fill: (_, y) => if y == 0 { C.card },
        [*Escenario (`bench/cases.sh`)*], [*Resultado*],
        [Join de un nodo y alcance por overlay], pill(C.green)[PASS],
        [HTTP por el overlay, no por la LAN], pill(C.green)[PASS],
        [Kill: el tráfico se corta], pill(C.green)[PASS],
        [Kill: fuera de línea a los \~30 s y sigue registrado], pill(C.green)[PASS],
        [Regreso con el mismo node_id y la misma IP], pill(C.green)[PASS],
        [Tráfico vuelve sin pasos manuales], pill(C.green)[PASS],
        [Reinicio del servidor: túneles intactos], pill(C.green)[PASS],
        [Reinicio del servidor: IPs y nodos se conservan], pill(C.green)[PASS],
        [Dashboard detecta "en línea con túnel caído"], pill(C.green)[PASS],
        [Cambio forzado de IP y puerto (reconvergencia)], pill(C.green)[medido],
      )
    ],
  )
]

// ================= 14 · Prueba física =================
#slide[Prueba en dos equipos físicos][
  #grid(
    columns: (1.5fr, 1fr),
    gutter: 24pt,
    canvas(8.6in, 5.6in, {
      rect(width: 3.9in, height: 4.3in, radius: 10pt, stroke: 1.5pt + C.line)
      lbl(1.95in, 0.12in, w: 3.7in, size: 13pt)[PC-A · Nico · NixOS · 172.29.5.207]
      node(0.3in, 0.6in, 3.3in, 0.85in, C.blue, [servidor + dashboard], sub: [:8000 · :3000], size: 14pt)
      node(0.3in, 2.5in, 3.3in, 1.2in, C.orange, [cliente · 10.100.0.2], sub: [WireGuard de kernel], size: 14pt)
      at(4.7in, 0in, rect(width: 3.9in, height: 4.3in, radius: 10pt, stroke: 1.5pt + C.line))
      lbl(6.65in, 0.12in, w: 3.7in, size: 13pt)[PC-B · Felipe · WSL2 · 172.29.5.65]
      node(5.0in, 2.5in, 3.3in, 1.2in, C.orange, [cliente · 10.100.0.3], sub: [wireguard-go · red mirrored], size: 14pt)
      arrow(3.65in, 3.1in, 4.95in, 3.1in, color: C.orange, thick: 4pt, dash: "dashed", both: true)
      arrow(5.6in, 2.45in, 3.65in, 1.1in, color: C.blue)
      node(2.6in, 4.6in, 3.4in, 0.8in, C.muted, [hotspot del celular], sub: [172.29.5.0/24], size: 14pt)
    }),
    [
      #card(color: C.red)[La Wi-Fi de la universidad no sirve][El ping entre los dos equipos lo contesta `10.128.128.128` con "Packet filtered": la red aísla a sus clientes. Solución: un hotspot propio.]
      #v(10pt)
      #card(color: C.purple)[Lo que hubo que investigar][En WSL con red mirrored, Windows no entrega a Linux el UDP del socket del kernel. Nico recibía los handshakes, pero sus respuestas no llegaban. Con wireguard-go el cliente funcionó sin cambios.]
    ],
  )
]

// ================= 15 · Evidencia dashboard =================
#slide[Evidencia: los tres estados en el dashboard][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 14pt,
    [
      #image("docs/capturas/01-dashboard-normal-pares-probados.png", width: 100%)
      #text(size: 14pt, fill: C.green, weight: "bold")[Conectado] #text(size: 13pt, fill: muted)[\ Heartbeat 2/2 y 2 de 2 pares con conectividad probada.]
    ],
    [
      #image("docs/capturas/02-dashboard-online-tunel-caido-nodos.png", width: 100%)
      #text(size: 14pt, fill: C.yellow, weight: "bold")[En línea, túnel caído] #text(size: 13pt, fill: muted)[\ `wg0` abajo en la laptop: ambos nodos "reciente", pero "sin probar".]
    ],
    [
      #image("docs/capturas/03-dashboard-registrado-offline.png", width: 100%)
      #text(size: 14pt, fill: C.red, weight: "bold")[Registrado, fuera de línea] #text(size: 13pt, fill: muted)[\ Tras `kill -9`: la laptop sale "vencido" a los 37 s y sigue en el registro.]
    ],
  )
]

// ================= 16 · Evidencia cifrado =================
#slide[Evidencia: el tráfico del túnel va cifrado][
  #grid(
    columns: (1fr, 1fr),
    gutter: 18pt,
    [
      #image("docs/capturas/04-wireshark-sin-tunel-icmp-en-claro.png", width: 100%)
      #text(size: 15pt, fill: C.red, weight: "bold")[Sin túnel (IP del hotspot)]
      #text(size: 14pt)[\ 10 ICMP visibles. El campo de datos contiene `…726c61792d70726f6f66…`, "rlay-proof" en hexadecimal.]
    ],
    [
      #image("docs/capturas/05-wireshark-con-tunel-wireguard-cifrado.png", width: 100%)
      #text(size: 15pt, fill: C.green, weight: "bold")[Con túnel (IP del overlay)]
      #text(size: 14pt)[\ 0 ICMP. Solo "WireGuard Transport Data", un "Encrypted Packet" de 128 bytes por ping, sin texto legible.]
    ],
  )
  #v(6pt)
  #note[Mismo ping con payload `overlay-proof`, capturado con tcpdump en la interfaz del hotspot de la laptop. Archivos: `docs/capturas/04-*.pcap` y `05-*.pcap`.]
]

// ================= 17 · Resultados overhead =================
#slide[Resultados: costo del túnel][
  #grid(
    columns: (1fr, 1fr),
    gutter: 30pt,
    [
      #text(fill: C.blue, weight: "bold")[Banco Docker] #text(size: 14pt, fill: muted)[· mismo par, 5 repeticiones]
      #v(10pt)
      #text(size: 15pt, fill: muted)[RTT medio]
      #hbars(((([Sin túnel]), 0.095, C.muted, [0,095 ms]), ([Con túnel], 0.598, C.orange, [0,598 ms])), max: 0.7, width: 3.2in, label-w: 1.8in, size: 14pt)
      #v(10pt)
      #text(size: 15pt, fill: muted)[CPU en softirq (cifrado en el kernel)]
      #hbars((([Sin túnel], 8.7, C.muted, [8,7 %]), ([Con túnel], 23.2, C.orange, [23,2 %])), max: 30, width: 3.2in, label-w: 1.8in, size: 14pt)
      #v(10pt)
      #note[Throughput: 30 285 Mbit/s sin túnel frente a 594 con túnel, pero la "LAN" del banco es memoria (par veth), no una red real.]
    ],
    [
      #text(fill: C.green, weight: "bold")[Prueba física] #text(size: 14pt, fill: muted)[· hotspot, 5 repeticiones]
      #v(10pt)
      #text(size: 15pt, fill: muted)[Throughput iperf3 (TCP, 10 s)]
      #hbars((([Sin túnel], 33.0, C.muted, [33,0 Mbit/s]), ([Con túnel], 31.3, C.orange, [31,3 Mbit/s])), max: 40, width: 3.2in, label-w: 1.8in, size: 14pt)
      #v(10pt)
      #text(size: 15pt, fill: muted)[RTT medio]
      #hbars((([Sin túnel], 78.6, C.muted, [78,6 ms]), ([Con túnel], 66.9, C.orange, [66,9 ms])), max: 110, width: 3.2in, label-w: 1.8in, size: 14pt)
      #v(10pt)
      #card(color: C.yellow)[Cómo leerlo][En una red real el límite es el enlace (\~33 Mbit/s), no WireGuard: el túnel cuesta \~5 %. El RTT del hotspot varía de 50 a 100 ms y tapa el \~0,5 ms del cifrado.]
    ],
  )
]

// ================= 18 · Join y robustez =================
#slide[Resultados: tiempo de join y robustez][
  #grid(
    columns: (1fr, 1fr),
    gutter: 30pt,
    [
      #text(fill: C.blue, weight: "bold")[Join hasta alcanzar a otro nodo]
      #v(10pt)
      #hbars(
        (
          ([Banco (media)], 7.08, C.blue, [7,08 s]),
          ([Físico (media)], 7.38, C.green, [7,38 s]),
          ([Físico (mínimo)], 3.69, C.green.transparentize(40%), [3,69 s]),
          ([Físico (máximo)], 8.58, C.green.transparentize(40%), [8,58 s]),
          ([Límite teórico], 10, C.line, [arranque + 10 s]),
        ),
        max: 11,
        width: 3.0in,
        label-w: 2.2in,
        size: 14pt,
      )
      #v(10pt)
      #note[WireGuard rechaza handshakes de llaves desconocidas: el nodo existente debe agregar la llave nueva en su siguiente poll.]
    ],
    [
      #text(fill: C.green, weight: "bold")[Robustez medida]
      #v(10pt)
      #card(color: C.blue)[Reinicio del servidor][API caída \~3 a 4 s. Ping por el overlay: 115 de 120, sin corte continuo. Nodos e IPs intactos.]
      #v(10pt)
      #card(color: C.green)[Joins concurrentes][16 registros simultáneos: 16 IPs únicas, gracias al candado, la transacción y el `UNIQUE` en la base.]
      #v(10pt)
      #card(color: C.purple)[Secretos][45 heartbeats capturados: 0 apariciones de llaves privadas en el tráfico y en los logs del servidor.]
    ],
  )
]

// ================= 19 · Situaciones anormales =================
#slide[Situaciones anormales encontradas y cómo se resolvieron][
  #set text(size: 14pt)
  #table(
    columns: (2.3fr, 2.6fr, 2.6fr, 2.2fr),
    inset: 8pt,
    stroke: 0.5pt + C.line,
    fill: (_, y) => if y == 0 { C.card },
    [*Situación*], [*Síntoma*], [*Causa*], [*Solución*],
    [Wi-Fi de la universidad], [Ping filtrado por `10.128.128.128`], [Aislamiento de clientes en la red], [Hotspot propio],
    [Cliente en WSL], [Nico recibía handshakes, la laptop no recibía nada], [Windows no entrega UDP del socket de kernel en modo mirrored], [wireguard-go en la laptop],
    [Endpoint con salto de línea], [El servidor lo aceptaba y lo redistribuía], [Sin validación: inyección de `PostUp` en `wg0.conf`], [Validar en servidor y cliente (\#30)],
    [Peer borrado entre dos polls], [Heartbeat de un nodo sano rechazado con 404], [Validación "todo o nada" con rollback], [Ignorar peers desconocidos (\#31)],
    [Equipo reutilizado con otra identidad], [El cliente moría al bajar el `wg0` viejo], [`wg-quick down` con un archivo aún no escrito], [`ip link del` si falta el archivo (\#38)],
    [RTT "más rápido" con túnel], [Overlay 66,9 ms frente a 78,6 ms], [Variación del hotspot y radio ya despierta], [Reportar con contexto, no como mejora],
  )
  #v(4pt)
  #note[Las tres primeras se descubrieron en pruebas reales, no en el código. Por eso el proyecto se validó en tres niveles: unitario, banco y físico.]
]

// ================= 20 · Tecnologías =================
#slide[Frameworks y herramientas][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card(color: C.orange)[Red y seguridad][WireGuard (`wg`, `wg-quick`, wireguard-go) · Curve25519 y ChaCha20-Poly1305 · iproute2],
    card(color: C.blue)[Servidor][Python 3.13 · FastAPI · Pydantic · SQLAlchemy · SQLite (WAL) · uvicorn],
    card(color: C.green)[Dashboard][SvelteKit · Bun · render del lado del servidor · cookie HttpOnly],
    card(color: C.cyan)[Entorno y despliegue][Nix flakes (mismo entorno en NixOS y Ubuntu) · Docker Compose para el banco y el despliegue],
    card(color: C.purple)[Calidad][pytest (100 tests, con servidor real) · ruff · ty · GitHub Actions · una PR por cambio],
    card(color: C.yellow)[Medición][ping · iperf3 · tcpdump · Wireshark · `/proc/stat` para la CPU del kernel],
  )
]

// ================= 21 · Reproducibilidad =================
#slide[Cómo reproducirlo][
  #set text(size: 15pt)
  #grid(
    columns: (1fr, 1fr),
    gutter: 20pt,
    card(color: C.blue)[Red real (Linux)][
      ```
      nix develop
      API_KEY=<key> uvicorn server.main:app \
        --host 0.0.0.0 --port 8000
      sudo env "PATH=$PATH" python3 -m client \
        join --server <IP> --key <key>
      docker compose up   # dashboard en :3000
      ```
    ],
    card(color: C.orange)[Banco Docker][
      ```
      CLIENTS=3 docker compose \
        -f bench/compose.yaml up -d --build --wait
      bench/mesh.sh            # malla completa
      bench/cases.sh           # 11 escenarios
      bench/overhead.sh        # RTT, iperf3, CPU, join
      bench/reconvergence.sh   # cambio de IP y puerto
      ```
    ],
  )
  #v(10pt)
  #note[Guías: `README.md`, `bench/README.md` y `docs/pruebas-fisicas.md`. Resultados: `docs/pruebas.md`, `docs/overhead.md` y `docs/reconvergencia.md`.]
]

// ================= 22 · Alcance =================
#slide[Alcance, límites y seguridad][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    card(color: C.green)[Alcance cumplido][Una red, una LAN, un servidor y clientes Linux. Conexiones directas entre peers, alcanzables por UDP.],
    card(color: C.muted)[Fuera de alcance][NAT traversal, ACLs, multiusuario, rotación de llaves y clientes no Linux. El relay estilo TURN (\#18) quedó como extensión opcional.],
  )
  #v(14pt)
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    card(color: C.red)[Seguridad del plano de control][Clave Bearer compartida y comparada en tiempo constante, pero viaja sin TLS por la LAN. Quien tenga la clave admin puede borrar nodos.],
    card(color: C.yellow)[Límites de las mediciones][La prueba física usó dos equipos y wireguard-go en la laptop. Los números del hotspot muestran que funciona en una red real, no cuantifican el costo con precisión.],
  )
]

// ================= 23 · Conclusiones =================
#slide[Conclusiones y recomendaciones][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    [
      #text(fill: C.green, weight: "bold")[Conclusiones]
      #v(8pt)
      #set text(size: 17pt)
      - Separar control y datos funciona: si el servidor cae, los túneles siguen.
      - El cifrado cuesta CPU, pero en una red real el límite es el enlace.
      - El polling explica los tiempos: join de \~7 s y hasta 17 s cuando se mueven dos nodos.
      - Un túnel "configurado" no es un túnel que funciona: hace falta una prueba activa.
    ],
    [
      #text(fill: C.yellow, weight: "bold")[Recomendaciones]
      #v(8pt)
      #set text(size: 17pt)
      - TLS en la API y claves por nodo en lugar de una compartida.
      - Notificaciones push o long polling para bajar el join a menos de 1 s.
      - Rechazar el cambio de llave de un nodo existente.
      - Relay o NAT traversal para nodos en redes distintas (\#18).
      - Repetir las mediciones en una LAN cableada.
    ],
  )
]

// ================= 24 · Demostración =================
#slide[Demostración][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    [
      + Levantar el servidor y el dashboard.
      + Unir dos clientes con `client join`.
      + Ping por el overlay entre los dos.
      + Bajar `wg0` en uno: el dashboard lo marca en línea pero sin probar.
      + Cambiar el puerto de uno: el ping no se corta.
      + Mostrar las capturas de Wireshark.
    ],
    card(color: C.blue)[Si la red no coopera][El banco Docker reproduce los mismos pasos en un solo equipo: `bench/mesh.sh` y `bench/cases.sh`.],
  )
]

// ================= 25 · Fuentes =================
#slide[Fuentes][
  #set text(size: 17pt)
  - Propuesta original: #raw("Prpuesto Proyecto Redes.pdf"), pp. 3 y 4.
  - Implementación: #raw("server/"), #raw("client/"), #raw("frontend/") y #raw("README.md").
  - Métodos y resultados: #raw("docs/pruebas.md"), #raw("docs/overhead.md"), #raw("docs/reconvergencia.md") y #raw("docs/capturas/").
  - Reproducción: #raw("bench/README.md") y #raw("docs/pruebas-fisicas.md").
  - Auditoría servidor y cliente: #raw("docs/auditoria-integracion.md").
  - Seguimiento: #link("https://github.com/Nicothekiller/proyecto-redes")[github.com/Nicothekiller/proyecto-redes], issues \#1 a \#18 y PRs \#19 a \#38.
  #v(0.3in)
  #note[Para compilar: typst compile presentacion.typ presentacion.pdf]
]
