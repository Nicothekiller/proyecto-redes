# Pruebas: casos de M5 y prueba de cifrado

Todo se reproduce sobre el banco de `bench/`: 1 servidor y N clientes con WireGuard de kernel, y dependencias tomadas del flake.

```bash
CLIENTS=3 docker compose -f bench/compose.yaml up -d --build --wait
bench/mesh.sh       # malla completa
bench/cases.sh      # casos requeridos
bench/capture.sh    # tráfico cifrado frente a tráfico en claro
```

## Casos requeridos

Resultado de `bench/cases.sh` con 3 clientes:

| Caso | Resultado | Detalle |
|---|---|---|
| Join: un nodo nuevo es alcanzable | PASS | client-1 → client-3 en 2 s |
| HTTP por el overlay | PASS | `curl` a un `http.server` ligado a la IP de overlay de client-2: 200 |
| HTTP: el mismo servicio no responde por la LAN | PASS | El mismo `curl` a la IP de LAN no conecta |
| Kill: el tráfico se detiene | PASS | El ping al nodo matado falla |
| Kill: aparece offline tras ~30 s | PASS | `heartbeat_recent=false` |
| Kill: sigue registrado | PASS | La fila sigue en `/nodes`; offline no es borrado |
| Restart: el mismo `node_id` recibe la misma IP | PASS | Misma IP de overlay |
| Restart: el tráfico vuelve sin pasos manuales | PASS | En 1 s |
| Reinicio del servidor: los túneles siguen | PASS | Ping correcto durante el reinicio |
| Reinicio del servidor: IPs y nodos sobreviven | PASS | 3 nodos con sus IPs |
| Dashboard: se distingue "online con túnel caído" | PASS | Heartbeat reciente y ningún par demostrado |
| Cambio forzado de IP o puerto | Ver `docs/reconvergencia.md` | 1 s si se mueve un nodo; 11 s de mediana y 17 s de máximo si se mueven dos |

El kill se hace con `docker kill`, que equivale a apagar el equipo: desaparece la interfaz y el agente. Un `SIGTERM` (`docker stop`) también baja el túnel, porque el cliente lo baja al salir.

Otros casos cubiertos en las PRs del cliente (#25 a #29): `DELETE /nodes/{id}` quita el peer de los demás en un poll y el nodo borrado se detiene; una pubkey o endpoint malformado en `/peers` nunca llega a `wg0.conf`.

## Prueba de cifrado

`bench/capture.sh` hace que client-1 envíe 5 pings a client-2 con un payload reconocible (`overlay-proof`). Lo hace una vez por la LAN y otra por el overlay, mientras `tcpdump` escucha en `eth0` de client-2.

| Captura | ICMP visibles | UDP visibles | Payload legible |
|---|---|---|---|
| Por la LAN | 10 | 4 (probes del agente por el túnel, en paralelo) | En 10 paquetes |
| Por el overlay | 0 | 10 | En ninguno |

LAN: el ICMP se ve completo y el payload aparece en texto plano.

```text
IP 172.30.0.130 > 172.30.0.131: ICMP echo request, id 1805, seq 1, length 64
IP 172.30.0.131 > 172.30.0.130: ICMP echo reply, id 1805, seq 1, length 64
..........rlay-proofoverlay-proofoverlay-pr
```

Overlay: en el cable solo hay UDP al puerto 51820 de WireGuard. Los 64 bytes del ICMP viajan dentro de paquetes de 128 bytes cifrados, y el payload no aparece.

```text
IP 172.30.0.130.51820 > 172.30.0.131.51820: UDP, length 128
IP 172.30.0.131.51820 > 172.30.0.130.51820: UDP, length 128
```

Los 128 bytes vienen de 64 de ICMP, 20 de cabecera IP interna, 16 de cabecera de WireGuard, 16 del tag de autenticación de ChaCha20-Poly1305 y 12 de relleno a múltiplo de 16.

El script deja `bench/captures/lan.pcap` y `bench/captures/overlay.pcap` (fuera de git) para abrirlos en Wireshark y sacar las capturas de pantalla de la presentación. Wireshark los muestra como ICMP y como "WireGuard Transport Data", respectivamente.

## Prueba en máquinas físicas

Hecha el 1 y el 2 de diciembre de 2026 en dos equipos sobre el hotspot de un celular, siguiendo `docs/pruebas-fisicas.md`. Las capturas y los pcap están en `docs/capturas/`.

| Equipo | Rol | Red |
|---|---|---|
| PC-A (Nico, NixOS) | Servidor, dashboard y cliente | Hotspot `172.29.5.207`, overlay `10.100.0.2` |
| PC-B (Felipe, Windows 11 con WSL2 Ubuntu 24.04) | Cliente | Hotspot `172.29.5.65`, overlay `10.100.0.3` |

**La Wi-Fi de la universidad no sirve.** Aísla a los clientes entre sí: el ping entre los dos equipos lo contesta `10.128.128.128` con "Packet filtered", así que WireGuard no puede formar el túnel. Por eso se usó un hotspot propio, como dice la propuesta.

**En PC-B, WireGuard corre en espacio de usuario (wireguard-go).** WSL está en modo de red mirrored para tener la IP del hotspot. En ese modo Windows solo entrega a Linux el UDP de los sockets abiertos por procesos, no el del socket que abre el módulo de kernel: Nico recibía los handshakes y respondía, pero las respuestas nunca llegaban a WSL. Con wireguard-go, el cliente funcionó sin cambios: se crea `wg0` antes del join y el cliente le aplica llaves y peers con `wg syncconf`. PC-B también necesitó reglas de firewall de Windows para el UDP 51820 de entrada.

### Casos

| Caso | Resultado | Evidencia |
|---|---|---|
| Join | OK: handshake y ping por el overlay en ambos sentidos | |
| HTTP por el overlay | OK: `http://10.100.0.2:3000/` y `:8000/health` responden por el túnel; en la Wi-Fi solo se ve UDP 51820 | |
| Estado normal | OK: 2 nodos, heartbeat 2/2, 2 de 2 pares con conectividad probada | `01-dashboard-normal-pares-probados.png` |
| Online con túnel caído (`ip link set wg0 down` en PC-B) | OK: heartbeat 2/2 pero ningún par probado; ambos nodos "sin probar" | `02-dashboard-online-tunel-caido-resumen.png`, `-nodos.png` |
| Kill (SIGKILL al cliente) | OK: el tráfico se corta al instante; a los ~37 s PC-B sale "vencido" y sigue registrado | `03-dashboard-registrado-offline.png` |
| Regreso | OK: mismo `node_id`, misma IP y ping al primer intento | |
| Reinicio del servidor (`docker compose restart backend`) | OK: la API cae ~3-4 s; el ping por el overlay sigue (115/120, sin corte continuo; las 5 pérdidas son sueltas y coinciden con RTT del hotspot de hasta 1,6 s); nodos e IPs intactos | |

### Mediciones

| Métrica (5 corridas) | Sin túnel: media | mín | máx | Con túnel: media | mín | máx |
|---|---|---|---|---|---|---|
| RTT, 50 pings cada 0,2 s (ms) | 78,6 | 53,7 | 103,7 | 66,9 | 51,0 | 85,2 |
| Throughput, iperf3 TCP 10 s (Mbit/s) | 33,0 | 26,6 | 36,6 | 31,3 | 21,6 | 34,6 |
| CPU de WSL durante iperf3 | ~0,3 % | | | ~1,8 % | | |
| Tiempo de join de un nodo nuevo hasta alcanzar a otro (s) | | | | 7,38 | 3,69 | 8,58 |

- **Latencia:** el costo del túnel (~0,5 ms en el banco) queda tapado por la variación del hotspot, de 50 a 100 ms entre corridas. Que el overlay salga menor no es una mejora: su ping corría justo después del de LAN, con la radio Wi-Fi ya despierta.
- **Throughput:** el límite es el hotspot (~33 Mbit/s), no WireGuard. El túnel cuesta ~5 % de throughput y más CPU, sobre todo porque PC-B cifra en espacio de usuario.
- **Join:** incluye esperar a que el nodo existente agregue la llave nueva en su siguiente poll (10 s), porque WireGuard rechaza handshakes de llaves desconocidas. Coincide con el banco Docker (~7 s). Cuatro corridas caen cerca de 8,2 s porque se lanzaron a intervalos regulares de duración parecida al poll.

### Reconvergencia ante cambio de puerto

Nico cambió 4 veces el puerto de `wg0` en PC-A (51820 → 52001 → 52002 → 52001 → 51820) con ping de PC-B por el overlay cada 0,2 s durante 240 s.

| Cambio | Hueco en el ping |
|---|---|
| → 52001 | 0,20 s |
| → 52002 | 0,27 s |
| → 52001 | 0,21 s |
| → 51820 | 0,27 s |

No hubo corte medible: el hueco es el intervalo normal entre pings. PC-B aprendió el puerto nuevo por roaming de WireGuard con el primer paquete autenticado de Nico, antes del poll del servidor. Aparte, cada ~34 s hubo un hueco de ~1,7 s que siguió apareciendo después del último cambio, así que no viene de la prueba; probablemente es el ahorro de energía del Wi-Fi o de WSL.

### Cifrado

PC-B le hizo ping a PC-A con el payload `overlay-proof`, primero por la IP del hotspot y después por la del overlay, capturando con tcpdump en la interfaz del hotspot.

| Captura | ICMP | UDP 51820 | Payload legible |
|---|---|---|---|
| `04-sin-tunel-icmp-en-claro.pcap` | 10 | 2 | Sí, en los 10 ICMP |
| `05-con-tunel-wireguard-cifrado.pcap` | 0 | 12 | No |

En Wireshark (`04-wireshark-sin-tunel-icmp-en-claro.png`), el ICMP muestra su campo de datos con `…726c61792d70726f6f66…` (`rlay-proof` en hexadecimal). Con el túnel (`05-wireshark-con-tunel-wireguard-cifrado.png`), solo aparece "WireGuard Protocol, Transport Data" con un "Encrypted Packet" de 128 bytes por cada ping.

### Hallazgo

Al reutilizar un equipo con varias identidades, si ya existe un `wg0` de otra configuración y el nodo recibe otra IP, el cliente intenta `wg-quick down` con un `wg0.conf` que todavía no escribió y termina con error. En uso normal no aparece: cada equipo tiene una sola identidad. Queda para una PR de fix.

## Límites

- La prueba física usó dos equipos, no tres: el servidor compartió equipo con un cliente.
- En PC-B, WireGuard corrió en espacio de usuario y no con el módulo de kernel, por la limitación de WSL descrita arriba.
- Las mediciones del hotspot tienen mucha variación entre corridas; sirven para mostrar que el túnel funciona en una red real, no para cuantificar su costo con precisión. Para eso están los números del banco (`docs/overhead.md`).
