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

// ================= Problema =================
#slide[El problema: configurar una malla a mano][
  #grid(
    columns: (1.15fr, 1fr),
    gutter: 30pt,
    [
      #card(color: C.red)[Sin coordinación][Cada nodo necesita la llave, la IP y el endpoint de *todos* los demás: $n(n-1)\/2$ pares, y cada cambio obliga a editar a todos.]
      #v(12pt)
      #card(color: C.green)[Con nuestro servidor][Cada nodo habla solo con el servidor, que reparte IPs y peers. Los túneles se arman y actualizan solos.]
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
      lbl(3.4in, 4.5in, w: 6in, size: 15pt, color: C.red)[5 nodos = 10 pares configurados a mano]
    }),
  )
]

// ================= Objetivos =================
#slide[Objetivos de la propuesta: todos cumplidos][
  #set text(size: 16pt)
  #table(
    columns: (3.6fr, 4.4fr, 0.5fr),
    inset: 10pt,
    stroke: 0.5pt + C.line,
    fill: (_, y) => if y == 0 { C.card },
    [*Objetivo específico (propuesta, p. 4)*], [*Cómo se cumplió*], [],
    [Registro con API key, IP automática y persistencia], [`POST /register`, IPs desde `.2`, SQLite. Misma IP tras reiniciar.], ok,
    [Peers distribuidos por REST con polling], [`GET /peers` cada 10 s, se aplica solo la diferencia.], ok,
    [Cliente de un comando, llaves locales, reporte de endpoint], [`client join`. Cambios de endpoint reportados en menos de 1 s.], ok,
    [Web UI con estado real de cada túnel], [Dashboard con tres señales separadas y detalle por par.], ok,
    [Banco reproducible con Docker Compose], [`bench/` con N clientes, probado con 3 y 5.], ok,
    [Validar cifrado y medir overhead, join y reconvergencia], [11 escenarios, 2 equipos físicos, Wireshark y mediciones.], ok,
  )
]

// ================= Metodología =================
#slide[Metodología: hitos pequeños, verificados en cada paso][
  #canvas(14.3in, 2.4in, {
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
    card(color: C.blue)[Un issue por hito][Alcance y criterio de "hecho" definidos. Servidor: Nico. Cliente y pruebas: Felipe.],
    card(color: C.green)[Una PR por cambio][Revisión cruzada y CI con ruff, ty y pytest. 20 PRs y 100 tests.],
    card(color: C.orange)[De lo controlado a lo real][Pruebas unitarias, luego banco Docker y al final dos equipos físicos.],
  )
]

// ================= Arquitectura =================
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
      lbl(4.3in, 5.1in, w: 8in, color: C.muted, size: 13pt)[Red overlay 10.100.0.0/24 sobre la LAN física]
    }),
    [
      #card(color: C.blue)[Control][Quién está y dónde: registro, IPs, peers y heartbeats por HTTP.]
      #v(10pt)
      #card(color: C.orange)[Datos][El tráfico va cifrado de cliente a cliente. El servidor nunca lo ve.]
      #v(10pt)
      #note[Medido: con la API caída 3 a 4 s, el ping entre equipos no se cortó.]
    ],
  )
]

// ================= Conceptos =================
#slide[Conceptos del curso aplicados][
  #set text(size: 16pt)
  #table(
    columns: (2.2fr, 5fr),
    inset: 10pt,
    stroke: 0.5pt + C.line,
    fill: (_, y) => if y == 0 { C.card },
    [*Tema del curso*], [*Dónde aparece*],
    [Encapsulamiento por capas], [Un paquete IP completo viaja dentro de un datagrama UDP.],
    [UDP, TCP y puertos], [Datos por UDP 51820. Control por HTTP sobre TCP 8000.],
    [Direccionamiento y enrutamiento], [Overlay 10.100.0.0/24, un `/32` por peer, ruta por `wg0` y peer elegido por llave.],
    [NAT y alcanzabilidad], [Keepalive de 25 s. Aislamiento de clientes en la Wi-Fi de la universidad.],
    [Seguridad], [Curve25519 para identidad, ChaCha20-Poly1305 para datos, autenticación por paquete.],
    [Cliente-servidor y P2P], [Control centralizado, datos en malla P2P.],
    [Medición y análisis de tráfico], [ping, iperf3, CPU del kernel, tcpdump y Wireshark.],
  )
]

// ================= Encapsulamiento =================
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
    seg(9.6in, 3.2in, C.orange, [Datos cifrados], [84 B + 12 B de relleno])
    seg(12.8in, 1.5in, C.red, [Tag], [16 B · Poly1305])
    place(top + left, line(start: (8.0in, 1.75in), end: (14.3in, 1.75in), stroke: 2pt + C.yellow))
    lbl(11.15in, 1.85in, w: 6.3in, color: C.yellow, size: 14pt)[mensaje WireGuard = 128 bytes = "UDP, length 128" en tcpdump]
  })
  #v(6pt)
  #card(color: C.orange)[Qué ve un observador][*Quién* habla con quién y *cuánto*, pero no *qué*: ni las IPs internas, ni el protocolo, ni el contenido. Si se altera un byte, el tag no coincide y el paquete se descarta.]
]

// ================= AllowedIPs =================
#slide[Enrutamiento por llave: AllowedIPs][
  #grid(
    columns: (1.5fr, 1fr),
    gutter: 24pt,
    [
      #set text(size: 15pt)
      #table(
        columns: (1.6fr, 1.6fr, 2fr),
        inset: 9pt,
        stroke: 0.5pt + C.line,
        fill: (_, y) => if y == 0 { C.card },
        [*AllowedIPs*], [*Llave pública*], [*Endpoint*],
        [`10.100.0.2/32`], [`ylkH…wVs=`], [`172.29.5.207:51820`],
      )
      #v(14pt)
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
      #card(color: C.purple)[Salida][El destino elige el peer y su llave.]
      #v(10pt)
      #card(color: C.green)[Entrada][La llave define qué origen es válido. Nadie suplanta a otro nodo.]
      #v(10pt)
      #card(color: C.orange)[Por qué /32][Una IP por llave, sin rangos que se pisen.]
    ],
  )
]

// ================= Join =================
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
  #note[Medido: 7,08 s de media en el banco y 7,38 s en físico. La espera dominante es el paso ⑥.]
]

// ================= Observabilidad =================
#slide[Observabilidad: tres señales que no se mezclan][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 16pt,
    card(color: C.muted)[① Registrado][Existe la fila en el servidor.],
    card(color: C.blue)[② Heartbeat reciente][Menos de *30 s*. El agente vive, pero eso no prueba el túnel.],
    card(color: C.green)[③ Conectividad probada][Ping real por el túnel de menos de *15 s*.],
  )
  #v(12pt)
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
  #note[Flujo: los clientes reportan por heartbeat, FastAPI calcula las señales y SvelteKit las muestra cada 5 s. El navegador nunca ve la API key (cookie HttpOnly) y hay clave de solo lectura y de admin.]
]

// ================= Reconvergencia =================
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
        lbl(3.3in, 1.75in, w: 6.4in, color: C.fg, size: 14pt)[esperan el *poll* del otro: hasta 10 s más]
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
      #card(color: C.green)[En físico][4 cambios de puerto: huecos de 0,20 a 0,27 s con un ping cada 0,2 s. *Sin corte medible*.]
    ],
  )
]

// ================= Banco =================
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
        lbl(3.2in, 3.2in, w: 6in, size: 12pt, color: C.orange)[CLIENTS=N · cada cliente hace join al arrancar]
      })
      #v(8pt)
      #note[Malla completa sin pasos manuales. Probado con 3 y 5 clientes (20 de 20 pares).]
    ],
    [
      #set text(size: 14.5pt)
      #table(
        columns: (4fr, 1fr),
        inset: 7pt,
        stroke: 0.5pt + C.line,
        fill: (_, y) => if y == 0 { C.card },
        [*Escenario (`bench/cases.sh`)*], [*Resultado*],
        [Join y alcance por overlay], pill(C.green)[PASS],
        [HTTP por el overlay, no por la LAN], pill(C.green)[PASS],
        [Kill: el tráfico se corta], pill(C.green)[PASS],
        [Kill: fuera de línea a los \~30 s, sigue registrado], pill(C.green)[PASS],
        [Regreso con la misma IP, sin pasos manuales], pill(C.green)[PASS],
        [Reinicio del servidor: túneles, IPs y nodos intactos], pill(C.green)[PASS],
        [Dashboard detecta "en línea con túnel caído"], pill(C.green)[PASS],
        [Cambio forzado de IP y puerto], pill(C.green)[medido],
      )
    ],
  )
]

// ================= Prueba física =================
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
      #card(color: C.red)[Wi-Fi de la universidad][Aísla a sus clientes: el ping lo contesta `10.128.128.128` con "Packet filtered". Usamos un hotspot propio.]
      #v(10pt)
      #card(color: C.purple)[Lo que investigamos][En WSL con red mirrored, Windows no entrega a Linux el UDP del socket del kernel. Con wireguard-go el cliente funcionó sin cambios.]
    ],
  )
]

// ================= Evidencia dashboard =================
#slide[Evidencia: los tres estados en el dashboard][
  #let row(color, t, s, img) = (
    align(horizon)[#text(size: 17pt, fill: color, weight: "bold")[#t] \ #text(size: 14pt, fill: muted)[#s]],
    box(stroke: 2pt + color, radius: 6pt, clip: true, image(img, width: 100%)),
  )
  #grid(
    columns: (2.7in, 1fr),
    column-gutter: 18pt,
    row-gutter: 12pt,
    ..row(C.green, [Conectado], [Ambos nodos funcionando.], "docs/capturas/recortes/01-dashboard-normal-pares-probados.png"),
    ..row(C.yellow, [En línea, túnel caído], [`ip link set wg0 down` en la laptop.], "docs/capturas/recortes/02-dashboard-online-tunel-caido-nodos.png"),
    ..row(C.red, [Registrado, fuera de línea], [`kill -9` al cliente de la laptop.], "docs/capturas/recortes/03-dashboard-registrado-offline.png"),
  )
]

// ================= Evidencia cifrado =================
#slide[Evidencia: sin túnel, el ping viaja en claro][
  #grid(
    columns: (2.8fr, 1fr),
    gutter: 20pt,
    box(stroke: 2pt + C.red, radius: 6pt, clip: true, image("docs/capturas/recortes/04-wireshark-sin-tunel-icmp-en-claro.png", width: 100%)),
    [
      #card(color: C.red)[Ping a la IP del hotspot][10 paquetes ICMP visibles: origen, destino, tipo y secuencia.]
      #v(10pt)
      #card(color: C.yellow)[El contenido se lee][En `ICMP Data` aparece `…726c61792d70726f6f66…`: "rlay-proof" en hexadecimal.]
    ],
  )
]

#slide[Evidencia: con túnel, solo se ve WireGuard cifrado][
  #grid(
    columns: (2.8fr, 1fr),
    gutter: 20pt,
    box(stroke: 2pt + C.green, radius: 6pt, clip: true, image("docs/capturas/recortes/05-wireshark-con-tunel-wireguard-cifrado.png", width: 100%)),
    [
      #card(color: C.green)[El mismo ping, por el overlay][0 ICMP. Solo UDP 51820 entre las IPs del hotspot.]
      #v(10pt)
      #card(color: C.orange)[El contenido no se ve]["WireGuard Transport Data" y un "Encrypted Packet" de 128 bytes por ping.]
    ],
  )
]

// ================= Resultados =================
#slide[Resultados: costo del túnel y tiempo de join][
  #grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 26pt,
    [
      #text(fill: C.blue, weight: "bold")[Banco Docker]
      #v(8pt)
      #text(size: 14pt, fill: muted)[RTT medio]
      #hbars((([Sin túnel], 0.095, C.muted, [0,095 ms]), ([Con túnel], 0.598, C.orange, [0,598 ms])), max: 0.7, width: 1.7in, label-w: 1.3in, size: 13pt)
      #v(10pt)
      #text(size: 14pt, fill: muted)[CPU en softirq (cifrado)]
      #hbars((([Sin túnel], 8.7, C.muted, [8,7 %]), ([Con túnel], 23.2, C.orange, [23,2 %])), max: 30, width: 1.7in, label-w: 1.3in, size: 13pt)
    ],
    [
      #text(fill: C.green, weight: "bold")[Prueba física (hotspot)]
      #v(8pt)
      #text(size: 14pt, fill: muted)[Throughput iperf3]
      #hbars((([Sin túnel], 33.0, C.muted, [33,0 Mbit/s]), ([Con túnel], 31.3, C.orange, [31,3 Mbit/s])), max: 40, width: 1.5in, label-w: 1.3in, size: 13pt)
      #v(10pt)
      #text(size: 14pt, fill: muted)[RTT medio]
      #hbars((([Sin túnel], 78.6, C.muted, [78,6 ms]), ([Con túnel], 66.9, C.orange, [66,9 ms])), max: 110, width: 1.5in, label-w: 1.3in, size: 13pt)
    ],
    [
      #text(fill: C.purple, weight: "bold")[Join hasta alcanzar a otro]
      #v(8pt)
      #hbars(
        (
          ([Banco], 7.08, C.blue, [7,08 s]),
          ([Físico], 7.38, C.green, [7,38 s]),
          ([Límite], 10, C.line, [+10 s]),
        ),
        max: 11,
        width: 1.6in,
        label-w: 1.1in,
        size: 13pt,
      )
    ],
  )
  #v(14pt)
  #card(color: C.yellow)[Cómo leerlo][El cifrado cuesta CPU, pero en una red real el límite es el enlace: el túnel cuesta \~5 % de throughput. El RTT del hotspot varía de 50 a 100 ms y tapa el \~0,5 ms del cifrado. El join espera el poll del otro nodo.]
]

// ================= Anomalías =================
#slide[Situaciones anormales y cómo se resolvieron][
  #set text(size: 15pt)
  #table(
    columns: (2.2fr, 3.2fr, 2.4fr),
    inset: 9pt,
    stroke: 0.5pt + C.line,
    fill: (_, y) => if y == 0 { C.card },
    [*Situación*], [*Causa*], [*Solución*],
    [Wi-Fi de la universidad bloquea el túnel], [Aislamiento de clientes en la red], [Hotspot propio],
    [La laptop no recibía respuestas en WSL], [Windows no entrega UDP del socket de kernel], [wireguard-go],
    [Endpoint con salto de línea aceptado], [Inyección de `PostUp` en `wg0.conf`], [Validar en servidor y cliente (\#30)],
    [Heartbeat sano rechazado con 404], [Peer borrado entre dos polls, rollback total], [Ignorar peers desconocidos (\#31)],
    [Cliente moría al cambiar de identidad], [`wg-quick down` de un archivo aún no escrito], [`ip link del` (\#38)],
    [RTT "más rápido" con túnel en el hotspot], [Variación de la red y radio ya despierta], [Reportarlo con contexto],
  )
  #v(4pt)
  #note[Las tres primeras solo aparecieron en pruebas reales. Por eso validamos en tres niveles: unitario, banco y físico.]
]

// ================= Herramientas y reproducibilidad =================
#slide[Herramientas y cómo reproducirlo][
  #grid(
    columns: (1fr, 1fr),
    gutter: 22pt,
    [
      #set text(size: 15pt)
      #card(color: C.orange)[Red][WireGuard, wireguard-go, iproute2]
      #v(8pt)
      #card(color: C.blue)[Servidor y dashboard][Python 3.13, FastAPI, SQLAlchemy, SQLite · SvelteKit, Bun]
      #v(8pt)
      #card(color: C.cyan)[Entorno y calidad][Nix flakes, Docker Compose · pytest (100 tests), ruff, ty, GitHub Actions]
      #v(8pt)
      #card(color: C.yellow)[Medición][ping, iperf3, tcpdump, Wireshark]
    ],
    card(color: C.green)[Banco Docker en una sola máquina][
      #set text(size: 15pt)
      ```
      CLIENTS=3 docker compose \
        -f bench/compose.yaml up -d --build --wait
      bench/mesh.sh            # malla completa
      bench/cases.sh           # escenarios
      bench/overhead.sh        # RTT, iperf3, CPU, join
      bench/reconvergence.sh   # cambio de IP y puerto
      ```
      #v(6pt)
      #note[Red real: `nix develop`, el servidor con uvicorn y `client join` en cada equipo. Guías en `README.md` y `docs/pruebas-fisicas.md`.]
    ],
  )
]

// ================= Conclusiones =================
#slide[Conclusiones y recomendaciones][
  #grid(
    columns: (1fr, 1fr),
    gutter: 24pt,
    [
      #text(fill: C.green, weight: "bold")[Conclusiones]
      #v(8pt)
      - Separar control y datos funciona: si el servidor cae, los túneles siguen.
      - En una red real el límite es el enlace, no el cifrado.
      - El polling explica los tiempos: join de \~7 s y hasta 17 s si se mueven dos nodos.
      - Un túnel configurado no es un túnel que funciona: hace falta una prueba activa.
    ],
    [
      #text(fill: C.yellow, weight: "bold")[Recomendaciones y límites]
      #v(8pt)
      - TLS en la API y claves por nodo: hoy la clave Bearer es compartida y viaja en claro.
      - Notificaciones push para bajar el join a menos de 1 s.
      - Relay o NAT traversal para redes distintas, fuera del alcance actual (\#18).
      - Repetir las mediciones en una LAN cableada.
    ],
  )
]

// ================= Demostración =================
#pagebreak(weak: true)
#align(center + horizon, text(size: 72pt, weight: "bold", fill: accent)[Demostración corta])

// ================= Fuentes =================
#slide[Fuentes][
  - Propuesta original: #raw("Prpuesto Proyecto Redes.pdf"), pp. 3 y 4.
  - Implementación: #raw("server/"), #raw("client/"), #raw("frontend/") y #raw("README.md").
  - Resultados: #raw("docs/pruebas.md"), #raw("docs/overhead.md"), #raw("docs/reconvergencia.md") y #raw("docs/capturas/").
  - Reproducción: #raw("bench/README.md") y #raw("docs/pruebas-fisicas.md").
  - Seguimiento: #link("https://github.com/Nicothekiller/proyecto-redes")[github.com/Nicothekiller/proyecto-redes], issues \#1 a \#18 y PRs \#19 a \#38.
]
