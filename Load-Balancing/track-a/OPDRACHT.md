# Track A: zelf uitzoeken

Je krijgt geen starterpakket. Je bouwt zelf een site op drie webservers met HAProxy ervoor, en je zorgt dat hij een crash overleeft. Hoe het moet zoek je zelf op. Loop je vast, dan zijn er hints.

**Klaar als:** je zet een server uit en de bewaker blijft `200` geven.

Tijd: ongeveer 15 minuten. Werk in tweetallen.

## Spelregels

- Bouw alles in deze map (`track-a`). Alleen `bewaker.sh` staat er al, dat is je testtool.
- Gebruik de images `nginx:alpine` en `haproxy:3.2-alpine`.
- De hints hebben niveaus. Open eerst hint 1 (een zoekterm of link). Pas als dat niet helpt de volgende.
- Je werkt op dezelfde Killercoda-machine als Track B. Draait die nog niet: <https://killercoda.com/playgrounds/scenario/ubuntu>.

```bash
git clone https://github.com/JOUW-ORG/overleef-de-crash.git
cd overleef-de-crash/track-a
```

## Missie 1: drie webservers

- [ ] Drie containers, `web1`, `web2` en `web3`, die je met een enkele `docker compose up -d` start.
- [ ] Elke server laat een eigen pagina zien met de tekst `Server 1`, `Server 2` of `Server 3`. De bewaker zoekt op die tekst.
- [ ] De webservers hoeven niet van buiten bereikbaar te zijn. Dat wordt straks alleen de load balancer.

Check: `docker compose exec web1 wget -qO- localhost` geeft jouw pagina terug.

<details>
<summary>Hint 1</summary>

Zoek op: `docker compose nginx static html volume`. Op de pagina van het [nginx-image](https://hub.docker.com/_/nginx) staat in welke map nginx zijn bestanden zoekt.

</details>

<details>
<summary>Hint 2</summary>

nginx serveert alles uit `/usr/share/nginx/html`. Maak per server een map met een `index.html` en koppel die map met `volumes:` aan de container. Pagina's maken gaat in een regel:

```bash
for i in 1 2 3; do mkdir -p web$i; echo "<h1>Server $i</h1>" > web$i/index.html; done
```

</details>

## Missie 2: HAProxy ervoor

- [ ] Een vierde container, `haproxy`, met jouw eigen `haproxy.cfg`.
- [ ] De site is bereikbaar op poort 80 van de machine, en de verzoeken gaan om de beurt naar web1, web2 en web3.
- [ ] Een statspagina op poort 8404 die zichzelf elke paar seconden ververst.
- [ ] HAProxy vindt de servers op containernaam, niet op IP-adres.

Check:

```bash
for i in 1 2 3 4 5 6; do curl -s localhost | grep -o 'Server [0-9]' | head -1; done
```

Dat moet steeds 1, 2, 3 geven (hij hoeft niet bij 1 te beginnen). In Killercoda open je de site en de statspagina via het menu rechtsboven, **Traffic / Ports**.

<details>
<summary>Hint 1</summary>

- Op de pagina van het [HAProxy-image](https://hub.docker.com/_/haproxy) staat waar de config in de container moet staan.
- Zoek op: `haproxy frontend backend roundrobin` en `haproxy stats page`.
- Alles over elk keyword staat in de [HAProxy 3.2 configuration manual](https://docs.haproxy.org/3.2/configuration.html).

</details>

<details>
<summary>Hint 2: HAProxy start niet</summary>

Kijk altijd eerst in `docker logs haproxy`. De klassiekers:

- `cannot bind socket [0.0.0.0:80]`: het image draait niet als root en mag poort 80 niet openen. Laat HAProxy in de container op 8080 luisteren en map `80:8080` in je compose file.
- `could not resolve address 'web1'`: HAProxy start voordat hij de webservers kan vinden. Gebruik de interne DNS van Docker: een `resolvers`-blok met `nameserver dns1 127.0.0.11:53`, en zet `resolvers <naam> init-addr libc,none` achter elke server-regel.
- Waarschuwingen over timeouts of mode: zet `mode http` en `timeout connect`, `timeout client` en `timeout server` in een `defaults`-blok.

</details>

<details>
<summary>Hint 3: de statspagina</summary>

Een `listen`-blok met `bind *:8404`, `stats enable`, `stats uri /` en `stats refresh 2s`. Vergeet de poort niet in je compose file.

</details>

## Missie 3: sloop hem

Open een tweede terminal (het **+** tabje bovenaan) en start de bewaker:

```bash
cd overleef-de-crash/track-a
bash bewaker.sh
```

Stop in de eerste terminal een server:

```bash
docker stop web2
```

Wat ziet de bewaker, en waarom? Zeg het in een zin tegen je teamgenoot voordat je verdergaat. Zet web2 daarna weer aan met `docker start web2`.

## Missie 4: overleef de crash

- [ ] Met web2 uit geeft de bewaker binnen een paar seconden alleen nog `200`.
- [ ] Op de statspagina staat web2 rood (DOWN).
- [ ] Komt web2 terug, dan doet hij vanzelf weer mee, zonder dat jij HAProxy herstart.

<details>
<summary>Hint 1</summary>

Zoek op: `haproxy health check httpchk`. Goede uitleg: [HAProxy health checks](https://www.haproxy.com/documentation/haproxy-configuration-tutorials/reliability/health-checks/).

</details>

<details>
<summary>Hint 2</summary>

Je hebt drie dingen nodig: `option httpchk` in de backend, `http-check expect status 200`, en het woord `check` op elke server-regel. Met `inter`, `fall` en `rise` (op de server-regel, of een keer voor allemaal met `default-server`) bepaal je hoe snel hij reageert.

</details>

## Klaar? Kies een extra

- **Vierde server zonder downtime.** Laat de bewaker draaien en voeg web4 toe. De bewaker mag geen enkele keer iets anders dan `200` geven. Zoek op: `haproxy docker reload config`.
- **Sticky sessions.** Zorg dat jouw browser steeds dezelfde kleur houdt, terwijl de curl-regel nog steeds 1, 2, 3 geeft. Zoek op: `haproxy cookie insert`. Waarom blijft curl wisselen?
- **Ander algoritme.** Probeer `balance leastconn` en `balance source`. Wat zie je met curl, en wanneer kies je welke?
- **Sabotagekaartjes.** Vraag een kaartje aan de begeleider en laat een ander tweetal jouw setup slopen.
- **De grote vraag.** Wat gebeurt er bij `docker stop haproxy`, en hoe los je dat op? Zoek op: `keepalived vrrp haproxy`.

## Bronnen

- [HAProxy 3.2 configuration manual](https://docs.haproxy.org/3.2/configuration.html)
- [HAProxy health checks](https://www.haproxy.com/documentation/haproxy-configuration-tutorials/reliability/health-checks/)
- [HAProxy-image op Docker Hub](https://hub.docker.com/_/haproxy)
- [nginx-image op Docker Hub](https://hub.docker.com/_/nginx)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
