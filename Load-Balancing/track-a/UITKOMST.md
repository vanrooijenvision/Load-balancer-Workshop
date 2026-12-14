# Track A: de uitkomst

Hier staat hoe alles eruit moet zien als het af is, per missie. Gebruik het als je vastzit of kwijt bent waar je was: zoek de missie waar je bent, vergelijk je bestanden met wat hier staat, neem over wat ontbreekt en ga verder in [OPDRACHT.md](OPDRACHT.md).

| Na missie | Wat er dan moet staan | Zo check je het |
| --- | --- | --- |
| [1: drie webservers](#na-missie-1-drie-webservers) | `web1/`, `web2/` en `web3/` met een `index.html`, en `docker-compose.yml` met drie webservers | `docker compose exec web1 wget -qO- localhost` geeft jouw pagina |
| [2: HAProxy ervoor](#na-missie-2-haproxy-ervoor) | `haproxy/haproxy.cfg`, en een vierde service `haproxy` in `docker-compose.yml` | <http://localhost> wisselt tussen Server 1, 2 en 3 |
| [3: sloop hem](#na-missie-3-sloop-hem) | Niks nieuws, je hebt alleen gesloopt | Bij refreshen soms een `503`-foutpagina |
| [4: overleef de crash](#na-missie-4-overleef-de-crash) | Health checks in het `backend`-blok | web2 uit: alleen Server 1 en 3, web2 rood op de statspagina |

Alles in een keer overnemen? Ga naar de [eindversie met alle bestanden](#eindversie-alle-bestanden). Werkt iets niet? Ga naar [Werkt het niet?](#werkt-het-niet).

## De map als hij af is

```
track-a/
├── docker-compose.yml
├── haproxy/
│   └── haproxy.cfg
├── web1/
│   └── index.html
├── web2/
│   └── index.html
└── web3/
    └── index.html
```

## Na missie 1: drie webservers

### web1/index.html

```html
<!DOCTYPE html>
<html lang="nl">
<head><meta charset="utf-8"><title>Server 1</title></head>
<body style="background:#d62828; color:white; font-family:sans-serif; text-align:center">
  <h1>Server 1</h1>
</body>
</html>
```

`web2/index.html` en `web3/index.html` zijn hetzelfde, met een ander nummer en een andere kleur:

| Bestand | Tekst in `<title>` en `<h1>` | Kleur bij `background:` |
| --- | --- | --- |
| `web2/index.html` | `Server 2` | `#1d4ed8` (blauw) |
| `web3/index.html` | `Server 3` | `#15803d` (groen) |

Alleen `<h1>Server 1</h1>` in het bestand is ook goed. Dan zie je geen kleuren, alleen de tekst.

### docker-compose.yml

```yaml
services:
  web1:
    image: nginx:alpine
    container_name: web1
    volumes:
      - ./web1:/usr/share/nginx/html:ro

  web2:
    image: nginx:alpine
    container_name: web2
    volumes:
      - ./web2:/usr/share/nginx/html:ro

  web3:
    image: nginx:alpine
    container_name: web3
    volumes:
      - ./web3:/usr/share/nginx/html:ro
```

Wat het betekent:

- `image: nginx:alpine` is een kleine webserver.
- `container_name` geeft de container een vaste naam, zodat je later `docker stop web2` kunt typen.
- `volumes` koppelt jouw map (links) aan de map waar nginx zijn pagina's zoekt (rechts). `:ro` betekent alleen lezen.
- Geen `ports:`. De webservers zijn alleen binnen Docker bereikbaar, zodat niemand om de load balancer heen kan.

### Check

```bash
docker compose up -d
docker compose ps
docker compose exec web1 wget -qO- localhost
```

> **Dit moet je zien:** `web1`, `web2` en `web3` met status `Up`. Het laatste commando geeft de HTML van jouw pagina, met `Server 1` erin.

## Na missie 2: HAProxy ervoor

### haproxy/haproxy.cfg

```
global
    log stdout format raw local0

defaults
    mode http
    log global
    option httplog
    timeout connect 2s
    timeout client  30s
    timeout server  30s

resolvers docker
    nameserver dns1 127.0.0.11:53
    hold valid 5s

frontend website
    bind *:8080
    http-response set-header Cache-Control no-store
    default_backend webservers

backend webservers
    balance roundrobin
    server web1 web1:80 resolvers docker init-addr libc,none
    server web2 web2:80 resolvers docker init-addr libc,none
    server web3 web3:80 resolvers docker init-addr libc,none

listen stats
    bind *:8404
    stats enable
    stats uri /
    stats refresh 2s
```

| Blok | Wat het doet |
| --- | --- |
| `global` | Logs naar het scherm van de container, zodat `docker compose logs haproxy` ze laat zien. |
| `defaults` | Geldt voor alle blokken eronder. `mode http` betekent dat HAProxy het HTTP-verzoek leest (laag 7). De timeouts zeggen hoe lang hij wacht op verbinden, op de browser en op de server. |
| `resolvers docker` | `127.0.0.11` is de DNS-server die Docker in elke container zet. Zo vindt HAProxy `web1` op naam. |
| `frontend website` | Waar het verkeer binnenkomt. HAProxy luistert in de container op 8080, want het image draait niet als root en mag poort 80 niet openen. De `Cache-Control`-regel zorgt dat je browser niks bewaart, anders zie je de wissel niet. |
| `backend webservers` | De groep servers. `balance roundrobin` betekent om de beurt. Een server-regel is `server <naam> <adres>:<poort>`. Met `init-addr libc,none` crasht HAProxy niet als een naam bij het opstarten nog niet bestaat. |
| `listen stats` | De statspagina op poort 8404, die zichzelf elke 2 seconden ververst. |

### docker-compose.yml: de vierde service

Onderaan, onder de drie webservers:

```yaml
  haproxy:
    image: haproxy:3.2-alpine
    container_name: haproxy
    ports:
      - "80:8080"     # de site: poort 80 op je laptop, 8080 in de container
      - "8404:8404"   # de statspagina
    volumes:
      - ./haproxy:/usr/local/etc/haproxy:ro
    depends_on:
      - web1
      - web2
      - web3
```

Het volume koppelt de hele map `haproxy`. Daardoor staat jouw bestand in de container op `/usr/local/etc/haproxy/haproxy.cfg`, precies waar HAProxy zoekt.

### Check

```bash
docker compose up -d
docker compose ps
```

> **Dit moet je zien:** vier containers met status `Up`. Op <http://localhost> wisselt de pagina bij elke refresh tussen Server 1, 2 en 3. Op <http://localhost:8404> staan web1, web2 en web3 in het blok `webservers`.

## Na missie 3: sloop hem

Hier maak je geen bestanden. Na `docker stop web2` en een paar keer refreshen moet je dit hebben gezien:

- Af en toe blijft de pagina een paar seconden laden, en dan krijg je `503 Service Unavailable` in plaats van Server 2.
- Op de statspagina staat bij elke server `no check`.

Waarom? HAProxy stuurt om de beurt door en kijkt nooit of een server nog leeft. Dat zegt `no check` ook. Elke derde bezoeker komt bij web2 uit. HAProxy probeert het een paar keer, geeft het op en stuurt een 503 terug.

Houden de errors na een halve minuut vanzelf op? Dan heeft HAProxy via de DNS van Docker gemerkt dat de naam web2 niet meer bestaat. Maar een server die er nog wel is en alleen niet antwoordt, ziet hij op die manier nooit. Daarvoor is missie 4.

Zet web2 weer aan met `docker start web2`.

## Na missie 4: overleef de crash

### Het backend-blok in haproxy/haproxy.cfg

```
backend webservers
    balance roundrobin

    option httpchk GET /
    http-check expect status 200
    default-server inter 2s fall 2 rise 2

    server web1 web1:80 check resolvers docker init-addr libc,none
    server web2 web2:80 check resolvers docker init-addr libc,none
    server web3 web3:80 check resolvers docker init-addr libc,none
```

Wat er bij is gekomen:

- `option httpchk GET /`: de health check vraagt de homepage op.
- `http-check expect status 200`: alleen een 200 telt als goed.
- `inter 2s`: elke 2 seconden checken. `fall 2`: 2 keer fout is DOWN. `rise 2`: 2 keer goed is weer UP. Met `default-server` geldt dat voor alle servers tegelijk.
- `check` op elke server-regel zet de health check voor die server echt aan. Zonder dat woord gebeurt er niks.

### Check

HAProxy leest zijn config alleen bij het starten:

```bash
docker compose restart haproxy
docker stop web2
```

> **Dit moet je zien:**
> - Bij refreshen hooguit een keer even laden, daarna alleen nog Server 1 en 3. Geen foutpagina meer.
> - Op de statspagina wordt web2 rood (DOWN). In de kolom LastChk staat waarom.
> - In `docker compose logs haproxy` staat een regel dat web2 DOWN is.

Na `docker start web2` wordt hij binnen een paar seconden weer groen en doet hij weer mee, zonder dat je HAProxy herstart. **Dan ben je klaar.**

## Eindversie: alle bestanden

De pagina's staan bij [missie 1](#na-missie-1-drie-webservers). Dit zijn de andere twee bestanden zoals ze er aan het eind uitzien.

### docker-compose.yml

```yaml
services:
  web1:
    image: nginx:alpine
    container_name: web1
    volumes:
      - ./web1:/usr/share/nginx/html:ro

  web2:
    image: nginx:alpine
    container_name: web2
    volumes:
      - ./web2:/usr/share/nginx/html:ro

  web3:
    image: nginx:alpine
    container_name: web3
    volumes:
      - ./web3:/usr/share/nginx/html:ro

  haproxy:
    image: haproxy:3.2-alpine
    container_name: haproxy
    ports:
      - "80:8080"     # de site: poort 80 op je laptop, 8080 in de container
      - "8404:8404"   # de statspagina
    volumes:
      - ./haproxy:/usr/local/etc/haproxy:ro
    depends_on:
      - web1
      - web2
      - web3
```

### haproxy/haproxy.cfg

```
global
    log stdout format raw local0

defaults
    mode http
    log global
    option httplog
    timeout connect 2s
    timeout client  30s
    timeout server  30s

resolvers docker
    nameserver dns1 127.0.0.11:53
    hold valid 5s

frontend website
    bind *:8080
    http-response set-header Cache-Control no-store
    default_backend webservers

backend webservers
    balance roundrobin

    option httpchk GET /
    http-check expect status 200
    default-server inter 2s fall 2 rise 2

    server web1 web1:80 check resolvers docker init-addr libc,none
    server web2 web2:80 check resolvers docker init-addr libc,none
    server web3 web3:80 check resolvers docker init-addr libc,none

listen stats
    bind *:8404
    stats enable
    stats uri /
    stats refresh 2s
```

## Uitkomst van de extra's

### Vierde server zonder downtime

1. Maak `web4/index.html`, net als de andere pagina's, met `Server 4` en de kleur `#7c3aed` (paars).
2. Zet in `docker-compose.yml` een vierde webserver bij:

   ```yaml
     web4:
       image: nginx:alpine
       container_name: web4
       volumes:
         - ./web4:/usr/share/nginx/html:ro
   ```

3. Start alleen die container: `docker compose up -d web4`.
4. Zet in het `backend`-blok een server-regel erbij:

   ```
       server web4 web4:80 check resolvers docker init-addr libc,none
   ```

5. Herlaad HAProxy zonder herstart: `docker kill -s HUP haproxy`.

Uitkomst: Server 4 komt voorbij en je hebt tussendoor nooit een foutpagina gehad. Bij een herstart is HAProxy heel even weg. Met HUP start hij een nieuw proces met de nieuwe config, en het oude proces maakt eerst zijn lopende verzoeken af.

### Sticky sessions

In het `backend`-blok, onder `balance roundrobin`:

```
    cookie SERVERID insert indirect nocache
```

En op elke server-regel een eigen naam voor het cookie:

```
    server web1 web1:80 check cookie w1 resolvers docker init-addr libc,none
    server web2 web2:80 check cookie w2 resolvers docker init-addr libc,none
    server web3 web3:80 check cookie w3 resolvers docker init-addr libc,none
```

Uitkomst, na `docker compose restart haproxy`: je browser blijft steeds op dezelfde server, een privévenster krijgt misschien een andere. HAProxy geeft je browser een cookie met de naam van jouw server mee. Een privévenster heeft nog geen cookie en wordt gewoon om de beurt verdeeld. Stop je jouw server, dan stuurt HAProxy je naar een andere en krijg je een nieuw cookie.

### Ander algoritme

- `balance leastconn`: bij refreshen wissel je nog steeds om de beurt. Elke refresh is klaar voordat de volgende begint, dus alle servers hebben 0 open verbindingen, en dan kiest HAProxy om de beurt. leastconn is pas beter bij lange verbindingen, zoals uploads, downloads of websockets.
- `balance source`: je blijft steeds op dezelfde server, ook in een privévenster. HAProxy kiest op basis van je IP-adres, en vanaf je eigen laptop is dat altijd hetzelfde. Iedereen achter hetzelfde IP-adres, zoals een hele school op een wifi, komt dan op dezelfde server.

### De grote vraag

Na `docker stop haproxy` is de hele site weg, en de statspagina ook. De load balancer is zelf een *single point of failure*. Oplossingen:

- **Twee load balancers met een gedeeld IP-adres.** Met keepalived (het protocol heet VRRP) houdt de actieve HAProxy het adres vast. Valt hij uit, dan neemt de tweede het adres binnen een paar seconden over.
- **In de cloud** gebruik je een managed load balancer, zoals Azure Load Balancer of AWS Elastic Load Balancing. Die is zelf al dubbel uitgevoerd.

Zet hem terug met `docker start haproxy`.

## Werkt het niet?

Werk van boven naar beneden:

1. `docker compose config`: klopt je compose file? Een fout krijg je met regelnummer.
2. `docker compose ps -a`: draaien alle vier? `Exited` of `Restarting` betekent gecrasht.
3. `docker compose logs haproxy`: de echte foutmelding staat bijna altijd hier.
4. `docker compose exec haproxy wget -qO- http://web1`: kan HAProxy de webserver bereiken?

Na een wijziging in `docker-compose.yml`: `docker compose up -d`. Na een wijziging in `haproxy.cfg`: `docker compose restart haproxy`.

### Docker werkt niet

- `docker` wordt niet herkend (`command not found` of `is not recognized`): Docker Desktop is niet geïnstalleerd, of je terminal was al open voordat je hem installeerde. Open een nieuwe terminal.
- `Cannot connect to the Docker daemon` of iets met `pipe/docker_engine`: Docker Desktop draait niet. Start hem en wacht op **Engine running**.
- Windows meldt iets over WSL: typ in PowerShell `wsl --update` en herstart Docker Desktop.
- Linux met losse Docker Engine en `unknown shorthand flag: 'd' in -d`: de Compose-plugin ontbreekt. Installeer hem met `sudo apt install docker-compose-plugin`.

### Bekende foutmeldingen

| Je ziet | Oorzaak | Wat je doet |
| --- | --- | --- |
| `no configuration file provided: not found` | Je terminal staat niet in de map met je `docker-compose.yml` | Ga met `cd` naar `track-a` |
| `yaml: line N: ...` | Inspringen klopt niet | Spaties in plaats van tabs, vergelijk met de [eindversie](#eindversie-alle-bestanden) |
| `The container name "/web1" is already in use` | Containers van Track B of een eerdere poging draaien nog | `docker rm -f web1 web2 web3 haproxy`, dan `docker compose up -d` |
| `port is already allocated` | Iets anders gebruikt poort 80 al | In die map `docker compose down`. Lukt dat niet, map `"8080:8080"` en gebruik <http://localhost:8080> |
| `cannot bind socket [0.0.0.0:80]` | Het HAProxy-image mag poort 80 niet openen | `bind *:8080` in de frontend, en `"80:8080"` in compose |
| `could not resolve address 'web1'` | HAProxy kan de naam nog niet vinden | Het `resolvers docker`-blok, en `resolvers docker init-addr libc,none` op elke server-regel |
| `Cannot open configuration file` | HAProxy vindt zijn config niet | Het bestand moet precies `haproxy/haproxy.cfg` heten, check het volume |
| `Welcome to nginx!` in plaats van jouw pagina | Je map is niet goed gekoppeld | Rechts in je volume moet `/usr/share/nginx/html` staan |
| `403 Forbidden` | nginx vindt geen `index.html` | Heet het bestand echt `index.html` (niet `index.html.txt`)? Op Linux ook `chmod -R a+rX .` |
| `503 Service Unavailable` | HAProxy heeft geen werkende server | Statspagina: staan er servers in, en zijn ze groen? |
| Alle servers rood na missie 4 | De health check vindt elke server slecht | Kijk in LastChk. Bij `Layer7 wrong status`: check `GET /` en `status 200` |
| Config aangepast, er verandert niks | HAProxy leest zijn config alleen bij het starten | `docker compose restart haproxy` |

Klaar met de workshop? Ruim op met `docker compose down` in de map `track-a`. Je bestanden blijven staan.
