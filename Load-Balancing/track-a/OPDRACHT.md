# Track A: zelf uitzoeken

Je krijgt geen starterpakket. Je bouwt zelf een site op drie webservers met HAProxy ervoor, en je zorgt dat hij een crash overleeft. Hoe het moet zoek je zelf op. Loop je vast, dan zijn er hints.

**Klaar als:** je zet een server uit, refresht de site en krijgt nooit een foutpagina.

Tijd: ongeveer 15 minuten. Werk in tweetallen. Alles draait lokaal op je eigen laptop, met Docker Desktop.

**Vast?** Open [HOWTO.md](HOWTO.md). Daar staat hoe alles in elkaar zit, hoe je zelf een fout opspoort en een lijst met bekende foutmeldingen. Je krijgt er geen kant-en-klare oplossing, wel genoeg om het zelf te vinden.

## Wat je gaat bouwen

![De stack van Track A: de browser gaat naar poort 80 en 8404 van je laptop, HAProxy verdeelt over web1, web2 en web3](stack.png)

## Spelregels

- Bouw alles in deze map (`track-a`). Hij is nog leeg, op deze opdracht en de how-to na.
- Gebruik de images `nginx:alpine` en `haproxy:3.2-alpine`.
- De hints hebben niveaus. Open eerst hint 1 (een zoekterm of link). Pas als dat niet helpt de volgende.
- Start Docker Desktop en wacht op **Engine running**. Werk in een editor naar keuze (VS Code is het makkelijkst) en een terminal in de map `track-a`.

```bash
docker compose version
git clone https://github.com/vanrooijenvision/Load-balancer-Workshop.git
cd Load-balancer-Workshop/Load-Balancing/track-a
```

Geen git? Download de repo als ZIP via de groene knop **Code** op GitHub. Geeft `docker compose version` een fout? Kijk in [HOWTO.md](HOWTO.md#docker-werkt-niet).

## Missie 1: drie webservers

- [ ] Drie containers, `web1`, `web2` en `web3`, die je met een enkele `docker compose up -d` start.
- [ ] Elke server laat een eigen pagina zien met de tekst `Server 1`, `Server 2` of `Server 3`.
- [ ] De webservers hoeven niet van buiten bereikbaar te zijn. Dat wordt straks alleen de load balancer.

Check: `docker compose exec web1 wget -qO- localhost` geeft jouw pagina terug.

<details>
<summary>Hint 1</summary>

Zoek op: `docker compose nginx static html volume`. Op de pagina van het [nginx-image](https://hub.docker.com/_/nginx) staat in welke map nginx zijn bestanden zoekt.

</details>

<details>
<summary>Hint 2</summary>

nginx serveert alles uit `/usr/share/nginx/html`. Maak per server een map (`web1`, `web2`, `web3`) met daarin een bestand `index.html`, en koppel die map met `volumes:` aan de container. Een pagina mag heel simpel zijn:

```html
<h1>Server 1</h1>
```

Windows: let op dat het bestand echt `index.html` heet en niet stiekem `index.html.txt`.

</details>

## Missie 2: HAProxy ervoor

- [ ] Een vierde container, `haproxy`, met jouw eigen `haproxy.cfg`.
- [ ] De site is bereikbaar op <http://localhost> (poort 80 van je laptop), en de verzoeken gaan om de beurt naar web1, web2 en web3.
- [ ] Een statspagina op poort 8404 die zichzelf elke paar seconden ververst.
- [ ] HAProxy vindt de servers op containernaam, niet op IP-adres.

Check: open <http://localhost> in je browser en refresh een paar keer. Je ziet Server 1, 2 en 3 om de beurt (hij hoeft niet bij 1 te beginnen). De statspagina staat op <http://localhost:8404>.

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

Zet de site open in je browser en refresh een paar keer, zodat je de kleuren ziet wisselen. Stop dan een server:

```bash
docker stop web2
```

Refresh de site een paar keer achter elkaar. Wat zie je, en waarom? Zeg het in een zin tegen je teamgenoot voordat je verdergaat. Zet web2 daarna weer aan met `docker start web2`.

## Missie 4: overleef de crash

- [ ] Met web2 uit krijg je bij refreshen binnen een paar seconden alleen nog rood en groen, en geen foutpagina meer.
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

- **Vierde server zonder downtime.** Houd de site open, blijf refreshen en voeg web4 toe. Je mag geen enkele keer een foutpagina zien. Zoek op: `haproxy docker reload config`.
- **Sticky sessions.** Zorg dat jouw browser bij refreshen steeds dezelfde server houdt. Open daarna een privévenster: krijg je daar een andere? Zoek op: `haproxy cookie insert`. Waarom werkt dit per browser?
- **Ander algoritme.** Probeer `balance leastconn` en `balance source`. Wat zie je als je refresht, en wanneer kies je welke?
- **Sabotagekaartjes.** Vraag een kaartje aan de begeleider en laat een ander tweetal jouw setup slopen.
- **De grote vraag.** Wat gebeurt er bij `docker stop haproxy`, en hoe los je dat op? Zoek op: `keepalived vrrp haproxy`.

## Bronnen

- [HAProxy 3.2 configuration manual](https://docs.haproxy.org/3.2/configuration.html)
- [HAProxy health checks](https://www.haproxy.com/documentation/haproxy-configuration-tutorials/reliability/health-checks/)
- [HAProxy-image op Docker Hub](https://hub.docker.com/_/haproxy)
- [nginx-image op Docker Hub](https://hub.docker.com/_/nginx)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
