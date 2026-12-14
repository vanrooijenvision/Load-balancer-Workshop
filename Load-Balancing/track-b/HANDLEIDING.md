# Track B: stap voor stap

Je bouwt een website die op drie servers draait, met een load balancer ervoor. Daarna sloop je een server, en de site moet gewoon blijven werken. Het meeste staat al klaar: jij vult de gaten in (de TODO's).

Alles draait op je eigen laptop, in Docker.

**Klaar als:** je zet een server uit, refresht de site en krijgt nooit een foutpagina.

Tijd: ongeveer 15 minuten. Werk in tweetallen: een typt, de ander leest mee en denkt na.

Onderaan staat een [spiekbriefje](#spiekbriefje) met per TODO wat er moet staan, en hoe je bestanden er aan het eind precies uit moeten zien.

## Wat je bouwt

```
         jouw browser: http://localhost
                    |
               [ HAProxy ]        statspagina: http://localhost:8404
              /     |     \
         [web1]  [web2]  [web3]
          rood    blauw   groen
```

Alle vier zijn het Docker-containers. `docker-compose.yml` zegt welke containers er zijn, `haproxy/haproxy.cfg` zegt hoe HAProxy het verkeer verdeelt.

## Handig om te weten

- **Bestanden bewerken** doe je in een editor. Het makkelijkst is VS Code: **File, Open Folder** en kies de map `track-b`. Kladblok of TextEdit kan ook, maar let op dat je als platte tekst opslaat.
- **Terminal:** in VS Code via **Terminal, New Terminal**. Die opent meteen in de goede map. Op Windows werkt PowerShell, op Mac de app Terminal.
- **Docker Desktop** laat ook alles zien: tab **Containers** voor wat er draait, met per container de logs en een stop- en startknop.
- Vast? Kijk eerst bij "Lukt het niet?" onder de stap, dan in het [spiekbriefje](#spiekbriefje), en steek anders je hand op.

## Stap 0: Klaarzetten (3 min)

Start **Docker Desktop** en wacht tot hij linksonder **Engine running** laat zien. Nog niet geïnstalleerd? Zie [Docker Desktop installeren](#docker-desktop-installeren) onderaan.

Open een terminal en check of Docker werkt:

```bash
docker compose version
```

> **Dit moet je zien:** `Docker Compose version v2...` (of hoger).

Haal de bestanden op. Met git:

```bash
git clone https://github.com/vanrooijenvision/Load-balancer-Workshop.git
cd Load-balancer-Workshop/Load-Balancing/track-b
```

Geen git? Ga naar <https://github.com/vanrooijenvision/Load-balancer-Workshop>, klik op de groene knop **Code** en dan **Download ZIP**. Pak hem uit en open de map `Load-balancer-Workshop-main/Load-Balancing/track-b` in VS Code.

> **Dit moet je zien:** in de map `track-b` staan `HANDLEIDING.md`, `docker-compose.yml` en de mappen `extra`, `haproxy`, `web1`, `web2` en `web3`.

<details>
<summary>Lukt het niet?</summary>

- `docker` wordt niet herkend (`command not found` of `is not recognized`)? Docker Desktop is niet geïnstalleerd, of je terminal was al open voordat je hem installeerde. Sluit de terminal en open een nieuwe.
- `Cannot connect to the Docker daemon` of iets met `pipe/docker_engine`? Docker Desktop draait niet. Start hem en wacht op **Engine running**.
- Windows meldt iets over WSL? Typ in PowerShell `wsl --update`, herstart Docker Desktop en probeer opnieuw.
- Linux met losse Docker Engine en `unknown shorthand flag: 'd'`? Dan mist de Compose-plugin: `sudo apt install docker-compose-plugin`.

</details>

## Stap 1: De derde webserver (2 min)

In `docker-compose.yml` staan de containers (services). Elke webserver is een nginx-container die de pagina uit zijn eigen map laat zien. web1 en web2 staan er al, web3 nog niet.

Open `docker-compose.yml` in je editor.

- **TODO A:** kopieer het blok van `web2` en verander overal `2` in `3`.
- **TODO B:** zet `- web3` onder `depends_on`, net als web1 en web2.

Sla op en check je werk:

```bash
docker compose config --services
```

> **Dit moet je zien:** `web1`, `web2`, `web3` en `haproxy`. De volgorde maakt niet uit.

<details>
<summary>Lukt het niet?</summary>

- In YAML telt het inspringen. Gebruik spaties, geen tabs. `web3:` moet precies even ver inspringen als `web2:`.
- `docker compose config` vertelt op welke regel het misgaat.
- `no configuration file provided`? Je terminal staat niet in de map `track-b`. Ga er met `cd` naartoe.

</details>

## Stap 2: De load balancer (3 min)

Open `haproxy/haproxy.cfg` in je editor.

Je ziet drie blokken: **frontend** (waar het verkeer binnenkomt), **backend** (naar welke servers het gaat, nog leeg) en **listen stats** (de statspagina).

- **TODO 1:** zet onder `backend webservers` de regel `balance roundrobin`. Dat betekent: om de beurt.
- **TODO 2:** haal het `#` weg voor de server-regel van web1 en maak er zelf twee bij voor web2 en web3.
- **TODO 3:** nog niet doen. Dat is stap 5.

Een server-regel ziet er zo uit: `server <naam> <adres>:<poort>`. Containers vinden elkaar op naam, dus het adres van web2 is gewoon `web2`. Het stuk `resolvers docker init-addr libc,none` zorgt dat HAProxy niet crasht als een server even weg is. Inspringen is in dit bestand alleen voor de leesbaarheid.

## Stap 3: Starten en testen (3 min)

```bash
docker compose up -d
docker compose ps
```

> **Dit moet je zien:** vier containers met status `Up`: web1, web2, web3 en haproxy. De eerste keer duurt het even, omdat de images gedownload worden. In Docker Desktop staan ze ook, onder **Containers**.

Open in je browser:

- de site: <http://localhost>
- de statspagina: <http://localhost:8404>

Refresh de site een paar keer.

> **Dit moet je zien:** de kleur wisselt: rood, blauw, groen. Op de statspagina staan web1, web2 en web3 in het blok `webservers`.

<details>
<summary>Lukt het niet?</summary>

- haproxy staat niet in `docker compose ps`, of de browser zegt dat de site niet bereikbaar is? Dan is HAProxy gecrasht. Typ `docker compose logs haproxy` (of kijk in Docker Desktop bij haproxy, tab **Logs**). Bij `parsing [...haproxy.cfg:NN]` staat de typfout op regel NN. Fix hem en doe `docker compose up -d`.
- `port is already allocated` bij poort 80? Er draait al iets anders op poort 80. Verander in `docker-compose.yml` de regel `"80:8080"` in `"8080:8080"`, doe `docker compose up -d` en gebruik voortaan <http://localhost:8080>.
- `The container name "/web1" is already in use`? Er draaien nog containers van een eerdere poging of van Track A. Ruim ze op met `docker rm -f web1 web2 web3 haproxy` en doe `docker compose up -d`.
- Config aangepast terwijl alles al draaide? HAProxy leest zijn config alleen bij het starten: `docker compose restart haproxy`.
- Steeds dezelfde kleur? Kijk op de statspagina of alle drie de servers erin staan. Doe anders een harde refresh: **Ctrl+F5** (Windows) of **Cmd+Shift+R** (Mac).

</details>

## Stap 4: Sloop een server (2 min)

Houd de site open in je browser. Sloop een server, in de terminal:

```bash
docker stop web2
```

(Of in Docker Desktop: de stopknop bij web2.)

Refresh de site nu een paar keer achter elkaar.

> **Dit moet je zien:** af en toe blijft de pagina een paar seconden laden en krijg je daarna een foutpagina (`503 Service Unavailable`) in plaats van blauw. Elke bezoeker die bij web2 uitkomt, krijgt een foutmelding.

> **Bespreek samen:** waarom stuurt HAProxy nog steeds verkeer naar web2, terwijl die dood is? Wat zou dit betekenen voor een echte webshop?

Zet web2 weer aan met `docker start web2`.

<details>
<summary>Opvallend: de errors houden na een halve minuut vanzelf op?</summary>

Klopt. HAProxy merkt via de DNS van Docker dat de naam web2 niet meer bestaat en zet hem dan in onderhoud (MAINT). Maar een server die er nog wel is en alleen niet antwoordt, ziet hij op die manier nooit. Daarom stap 5.

</details>

## Stap 5: Health checks (3 min)

HAProxy weet niet dat web2 dood is, want hij kijkt nooit even of een server nog leeft. Dat fix je met een **health check**.

Open `haproxy/haproxy.cfg` weer.

**TODO 3:** zet deze drie regels onder `backend webservers`:

```
option httpchk GET /
http-check expect status 200
default-server inter 2s fall 2 rise 2
```

Zet daarna het woord `check` op elke server-regel, direct na de poort. Bijvoorbeeld:

```
server web1 web1:80 check resolvers docker init-addr libc,none
```

Wat het betekent: elke 2 seconden (`inter 2s`) vraagt HAProxy de homepage op. Gaat dat 2 keer fout (`fall 2`), dan is de server DOWN. Gaat het daarna 2 keer goed (`rise 2`), dan doet hij weer mee.

Herstart HAProxy en sloop opnieuw:

```bash
docker compose restart haproxy
docker stop web2
```

> **Dit moet je zien:**
> - Blijf refreshen: hooguit een enkele keer even laden, daarna alleen nog rood en groen. Geen foutpagina meer.
> - Op de statspagina wordt web2 rood (DOWN).
> - In `docker compose logs haproxy` staat een regel dat web2 DOWN is, met de reden erbij.

Zet web2 weer aan met `docker start web2` en kijk naar de statspagina en refresh de site. Hoe lang duurt het voordat hij weer meedoet?

**Gelukt? Dan heb je een site die een crash overleeft.**

## Klaar? Extra

**Sabotagekaartjes.** Vraag een kaartje aan de begeleider. Het andere tweetal voert het uit op jullie laptop terwijl jullie wegkijken. Daarna zoeken jullie uit wat er stuk is en fixen het. Waar kun je kijken?

- De statspagina: welke server is rood, en wat staat er in de kolom LastChk?
- `docker ps -a` of Docker Desktop: draait alles echt? Staat er iets raars achter de status?
- `docker compose logs haproxy`: waarom vindt HAProxy een server DOWN?
- `haproxy/haproxy.cfg` en de mappen `web1`, `web2` en `web3`: klopt alles nog?

> **Tip:** een container die draait is nog niet per se bereikbaar of gezond.

**Vierde server zonder downtime.** Houd de site open in je browser en blijf af en toe refreshen. Voeg `web4` toe aan `docker-compose.yml` (de pagina staat al klaar in `extra/web4`, gebruik dus `./extra/web4` als map). Start alleen die container met `docker compose up -d web4`. Voeg een server-regel voor web4 toe aan `haproxy.cfg` en herlaad HAProxy zonder herstart:

```bash
docker kill -s HUP haproxy
```

Krijg je tussendoor nooit een foutpagina? En zie je paars voorbijkomen?

**Ander algoritme.** Verander `balance roundrobin` in `balance leastconn` en herstart HAProxy. Wat zie je als je refresht? Wanneer is leastconn beter dan roundrobin?

**De grote vraag.** Wat gebeurt er als je `docker stop haproxy` doet? Hoe zou je dat oplossen?

## Opruimen

Klaar met de workshop? In de map `track-b`:

```bash
docker compose down
```

Dat stopt en verwijdert de vier containers. Je bestanden blijven gewoon staan.

## Spiekbriefje

Alleen openklappen als je echt vastzit.

<details>
<summary>TODO A en B (docker-compose.yml)</summary>

```yaml
  web3:
    image: nginx:alpine
    container_name: web3
    volumes:
      - ./web3:/usr/share/nginx/html:ro
```

En onderaan bij haproxy:

```yaml
    depends_on:
      - web1
      - web2
      - web3
```

</details>

<details>
<summary>TODO 1 en 2 (haproxy.cfg)</summary>

```
backend webservers
    balance roundrobin

    server web1 web1:80 resolvers docker init-addr libc,none
    server web2 web2:80 resolvers docker init-addr libc,none
    server web3 web3:80 resolvers docker init-addr libc,none
```

</details>

<details>
<summary>TODO 3 (haproxy.cfg, stap 5)</summary>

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

</details>

<details>
<summary>Complete docker-compose.yml (na stap 1)</summary>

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
      - "80:8080"     # de website
      - "8404:8404"   # statspagina
    volumes:
      - ./haproxy:/usr/local/etc/haproxy:ro
    depends_on:
      - web1
      - web2
      - web3
```

</details>

<details>
<summary>Complete haproxy/haproxy.cfg (na stap 5)</summary>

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

</details>

<details>
<summary>Alles opnieuw beginnen</summary>

```bash
docker compose down
docker compose up -d
```

</details>

## Docker Desktop installeren

Doe dit het liefst thuis, voor de workshop. Het downloaden en installeren duurt even, en op Windows moet je misschien herstarten.

1. Download Docker Desktop via <https://www.docker.com/products/docker-desktop/>. Op een Mac kies je de versie voor jouw chip (Apple of Intel).
2. Installeer hem en start hem. Een account aanmaken hoeft niet, dat kun je overslaan.
3. Windows: laat hem WSL 2 gebruiken als hij erom vraagt, en herstart als dat nodig is.
4. Linux: Docker Desktop kan, maar Docker Engine met de Compose-plugin werkt ook.
5. Check in een nieuwe terminal: `docker compose version`.
6. Haal de images alvast op, dan hoeft dat niet op de wifi van de workshop:

```bash
docker pull nginx:alpine
docker pull haproxy:3.2-alpine
```
