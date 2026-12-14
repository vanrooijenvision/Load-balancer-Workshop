# Track B: stap voor stap

Je bouwt een website die op drie servers draait, met een load balancer ervoor. Daarna sloop je een server, en de site moet gewoon blijven werken. Het meeste staat al klaar: jij vult de gaten in (de TODO's).

**Klaar als:** je zet een server uit en de bezoeker merkt er niks van.

Tijd: ongeveer 15 minuten. Werk in tweetallen: een typt, de ander leest mee en denkt na.

## Wat je bouwt

```
              jij (poort 80)
                    |
               [ HAProxy ]        statspagina op poort 8404
              /     |     \
         [web1]  [web2]  [web3]
          rood    blauw   groen
```

## Handig om te weten

- Bestanden bewerken: `nano bestandsnaam`. Opslaan met **Ctrl+O** en Enter, afsluiten met **Ctrl+X**.
- Plakken in de Killercoda-terminal: **Ctrl+Shift+V** of rechtermuisknop.
- Vast? Klap eerst "Lukt het niet?" onder de stap open, kijk dan in het [spiekbriefje](#spiekbriefje), en steek anders je hand op.

## Stap 0: Opstarten (2 min)

Als het goed is draait je Killercoda-machine al. Zo niet: ga naar <https://killercoda.com/playgrounds/scenario/ubuntu>, log in en wacht tot je rechts een zwarte terminal ziet.

Check of Docker werkt en haal de bestanden op:

```bash
docker compose version
git clone https://github.com/JOUW-ORG/overleef-de-crash.git
cd overleef-de-crash/track-b
ls
```

> **Dit moet je zien:** `Docker Compose version v2...` en daarna de bestanden `bewaker.sh`, `docker-compose.yml`, `HANDLEIDING.md` en de mappen `extra`, `haproxy`, `web1`, `web2` en `web3`.

<details>
<summary>Lukt het niet?</summary>

- `docker: command not found`? Installeer Docker even, dat duurt ongeveer een minuut: `curl -fsSL https://get.docker.com | sh`
- Killercoda blijft hangen op een captcha of wachtrij? Even wachten. Na 3 minuten nog niks: gebruik [plan B](#plan-b-github-codespaces).
- Sessie verlopen? Start een nieuwe en doe stap 0 opnieuw.

</details>

## Stap 1: De derde webserver (2 min)

In `docker-compose.yml` staan de containers (services). Elke webserver is een nginx-container die de pagina uit zijn eigen map laat zien. web1 en web2 staan er al, web3 nog niet.

```bash
nano docker-compose.yml
```

- **TODO A:** kopieer het blok van `web2` en verander overal `2` in `3`.
- **TODO B:** zet `- web3` onder `depends_on`, net als web1 en web2.

Check je werk:

```bash
docker compose config --services
```

> **Dit moet je zien:** `web1`, `web2`, `web3` en `haproxy`. De volgorde maakt niet uit.

<details>
<summary>Lukt het niet?</summary>

- In YAML telt het inspringen. Gebruik spaties, geen tabs. `web3:` moet precies even ver inspringen als `web2:`.
- `docker compose config` vertelt op welke regel het misgaat.

</details>

## Stap 2: De load balancer (3 min)

```bash
nano haproxy/haproxy.cfg
```

Je ziet drie blokken: **frontend** (waar het verkeer binnenkomt), **backend** (naar welke servers het gaat, nog leeg) en **listen stats** (de statspagina).

- **TODO 1:** zet onder `backend webservers` de regel `balance roundrobin`. Dat betekent: om de beurt.
- **TODO 2:** haal het `#` weg voor de server-regel van web1 en maak er zelf twee bij voor web2 en web3.
- **TODO 3:** nog niet doen. Dat is stap 5.

Een server-regel ziet er zo uit: `server <naam> <adres>:<poort>`. Containers vinden elkaar op naam, dus het adres van web2 is gewoon `web2`. Het stuk `resolvers docker init-addr libc,none` zorgt dat HAProxy niet crasht als een server even weg is. Inspringen is in dit bestand alleen voor de leesbaarheid.

## Stap 3: Starten en testen (3 min)

```bash
docker compose up -d
docker ps
```

> **Dit moet je zien:** vier containers met status `Up`: web1, web2, web3 en haproxy. De eerste keer duurt het even, omdat de images gedownload worden.

Test of het verkeer verdeeld wordt:

```bash
for i in 1 2 3 4 5 6; do curl -s localhost | grep -o 'Server [0-9]' | head -1; done
```

> **Dit moet je zien:** Server 1, Server 2, Server 3, Server 1, Server 2, Server 3. Hij hoeft niet bij 1 te beginnen.

Open nu ook de site en de statspagina in je browser. In Killercoda zit dat in het menu rechtsboven onder **Traffic / Ports**: vul poort **80** in voor de site en **8404** voor de statspagina.

<details>
<summary>Lukt het niet?</summary>

- haproxy staat niet in `docker ps`? Typ `docker logs haproxy`. Daar staat op welke regel de fout zit. Fix hem en doe `docker compose up -d` opnieuw.
- Config aangepast terwijl alles al draaide? HAProxy leest zijn config alleen bij het starten: `docker compose restart haproxy`.
- Steeds dezelfde kleur in de browser? De browser hergebruikt zijn verbinding en vraagt ook nog een icoontje op, dat telt ook als verzoek. De curl-regel hierboven laat de echte verdeling zien.
- `docker compose` bestaat niet? Probeer `docker-compose` (met streepje).

</details>

## Stap 4: Sloop een server (2 min)

Open een tweede terminal (het **+** tabje bovenaan) en start daar de bewaker. Die vraagt elke halve seconde de site op en laat zien wat er terugkomt:

```bash
cd overleef-de-crash/track-b
bash bewaker.sh
```

Typ in de **eerste** terminal:

```bash
docker stop web2
```

> **Dit moet je zien:** de bewaker blijft af en toe een paar seconden hangen en geeft dan `503` in plaats van `200`. Elke bezoeker die bij web2 uitkomt, krijgt een foutmelding.

**Bespreek samen:** waarom stuurt HAProxy nog steeds verkeer naar web2, terwijl die dood is? Wat zou dit betekenen voor een echte webshop?

Zet web2 weer aan met `docker start web2`. Laat de bewaker gewoon doorlopen.

<details>
<summary>Opvallend: de errors houden na een halve minuut vanzelf op?</summary>

Klopt. HAProxy merkt via de DNS van Docker dat de naam web2 niet meer bestaat en zet hem dan in onderhoud (MAINT). Maar een server die er nog wel is en alleen niet antwoordt, ziet hij op die manier nooit. Daarom stap 5.

</details>

## Stap 5: Health checks (3 min)

HAProxy weet niet dat web2 dood is, want hij kijkt nooit even of een server nog leeft. Dat fix je met een **health check**.

```bash
nano haproxy/haproxy.cfg
```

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
> - Hooguit een enkel hikje in de bewaker, daarna alleen nog `200` met Server 1 en Server 3.
> - Op de statspagina wordt web2 rood (DOWN).
> - In `docker logs haproxy` staat een regel dat web2 DOWN is, met de reden erbij.

Zet web2 weer aan met `docker start web2` en kijk naar de statspagina en de bewaker. Hoe lang duurt het voordat hij weer meedoet?

**Gelukt? Dan heb je een site die een crash overleeft.** Stop de bewaker met **Ctrl+C**.

## Klaar? Extra

**Sabotagekaartjes.** Vraag een kaartje aan de begeleider. Het andere tweetal voert het uit op jullie machine terwijl jullie wegkijken. Daarna zoeken jullie uit wat er stuk is en fixen het. Waar kun je kijken?

- De statspagina: welke server is rood, en wat staat er in de kolom LastChk?
- `docker ps -a`: draait alles echt? Staat er iets raars achter de status?
- `docker logs haproxy`: waarom vindt HAProxy een server DOWN?
- `cat haproxy/haproxy.cfg` en `ls web1 web2 web3`: klopt alles nog?
- Tip: een container die draait is nog niet per se bereikbaar of gezond.

**Vierde server zonder downtime.** Laat de bewaker draaien. Voeg `web4` toe aan `docker-compose.yml` (de pagina staat al klaar in `extra/web4`, gebruik dus `./extra/web4` als map). Start alleen die container met `docker compose up -d web4`. Voeg een server-regel voor web4 toe aan `haproxy.cfg` en herlaad HAProxy zonder herstart:

```bash
docker kill -s HUP haproxy
```

Blijft de bewaker de hele tijd op 200? En zie je paars voorbijkomen?

**Ander algoritme.** Verander `balance roundrobin` in `balance leastconn` en herstart HAProxy. Wat zie je met de curl-regel? Wanneer is leastconn beter dan roundrobin?

**De grote vraag.** Wat gebeurt er als je `docker stop haproxy` doet? Hoe zou je dat oplossen?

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
<summary>Alles opnieuw beginnen</summary>

```bash
docker compose down
docker compose up -d
```

</details>

## Plan B: GitHub Codespaces

Werkt Killercoda niet, dan kun je dezelfde opdracht doen in GitHub Codespaces. Je hebt een GitHub-account nodig, en het gaat van je gratis maandtegoed af (een workshop kost daar maar een klein stukje van).

1. Open de repo op GitHub, klik op de groene knop **Code**, tab **Codespaces**, en kies **Create codespace on main**.
2. Wacht tot VS Code in je browser opent. De eerste keer duurt dat een paar minuten. De terminal zit onderin.
3. Typ `cd track-b` en ga verder bij stap 1. Clonen hoeft niet, de bestanden staan er al.
4. Bestanden kun je ook links in de verkenner openen in plaats van met nano.
5. Site en statspagina: tab **Ports** (of **Poorten**) onderin, klik op het wereldbolletje bij poort 80 of 8404.
6. Klaar? Zet je codespace uit via de repo, knop **Code**, tab **Codespaces**. Hij stopt ook vanzelf als je een tijdje niks doet.
