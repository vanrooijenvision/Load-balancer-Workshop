# Track A: how-to voor als je vastloopt

Deze gids geeft je geen kant-en-klare oplossing. Je krijgt wel een kaart (hoe het in elkaar zit), een methode (hoe je zelf een fout vindt) en een lijst met foutmeldingen die bijna iedereen tegenkomt. Lees alleen het stuk dat je nodig hebt.

De opdracht zelf staat in [OPDRACHT.md](OPDRACHT.md).

## 1. Het plaatje

![De stack van Track A: de browser gaat naar poort 80 en 8404 van je laptop, HAProxy verdeelt over web1, web2 en web3](stack.png)

Vier dingen die je uit dit plaatje moet halen:

- **Poorten hebben twee kanten.** In `"80:8080"` is het linkergetal de poort op je laptop, het rechtergetal de poort in de container. Verkeer op poort 80 van je laptop (<http://localhost>) komt dus binnen op 8080 in de HAProxy-container.
- **Alleen HAProxy krijgt `ports:`.** De webservers zijn alleen bereikbaar binnen het Docker-netwerk. Zo kan niemand om de load balancer heen.
- **Containers vinden elkaar op naam.** Compose stopt alle services in een eigen netwerk. De naam van de service is daar ook de hostnaam. HAProxy praat dus met `web1:80`, niet met een IP-adres.
- **Volumes koppelen een map.** Een map op je laptop verschijnt in de container op een vaste plek. nginx zoekt zijn pagina's in `/usr/share/nginx/html`, HAProxy zoekt zijn config in `/usr/local/etc/haproxy/haproxy.cfg`.

## 2. Zo ziet je map eruit als hij af is

```
track-a/
├── docker-compose.yml    maak jij: vier services
├── haproxy/
│   └── haproxy.cfg       maak jij: de load balancer
├── web1/
│   └── index.html        met de tekst "Server 1"
├── web2/
│   └── index.html        met de tekst "Server 2"
└── web3/
    └── index.html        met de tekst "Server 3"
```

Maak je de bestanden op Windows? Zet in de Verkenner **Bestandsnaamextensies** aan, zodat je ziet of een bestand echt `index.html` heet en niet `index.html.txt`.

## 3. De bouwstenen

Hieronder staat de vorm van beide bestanden. Op de plekken met `...` of `<...>` vul jij het zelf in. Wat er moet staan, zoek je op met de hints in de opdracht.

### docker-compose.yml

Een compose file is een lijst `services:`. Elke service is een container. Per service gebruik je deze sleutels:

| Sleutel | Wat het doet | Nodig voor |
| --- | --- | --- |
| `image:` | welk image de container gebruikt | alle vier |
| `container_name:` | vaste naam, handig bij `docker stop web2` | alle vier |
| `volumes:` | map van je laptop koppelen, als `<laptop>:<container>:ro` | alle vier |
| `ports:` | poort op je laptop openzetten, als `"<laptop>:<container>"` | alleen haproxy |
| `depends_on:` | eerst deze services starten | alleen haproxy |

```yaml
services:
  web1:
    image: ...
    container_name: web1
    volumes:
      - ./<map>:<map in de container>:ro

  # web2 en web3: zelfde patroon

  haproxy:
    image: ...
    container_name: haproxy
    ports:
      - "<laptop>:<container>"   # de site
      - "<laptop>:<container>"   # de statspagina
    volumes:
      - ./<map>:<map in de container>:ro
    depends_on:
      - ...
```

Let op: in YAML telt het inspringen. Gebruik spaties, geen tabs.

### haproxy.cfg

Een HAProxy-config bestaat uit blokken. Elk blok begint met een woord aan het begin van de regel, de regels eronder springen in.

| Blok | Wat het doet |
| --- | --- |
| `global` | instellingen voor het hele proces, zoals waar de logs heen gaan |
| `defaults` | standaardwaarden voor alle blokken eronder: `mode http` en de timeouts |
| `resolvers` | welke DNS-server HAProxy gebruikt om namen als `web1` op te zoeken |
| `frontend` | waar het verkeer binnenkomt (`bind`) en naar welke backend het gaat |
| `backend` | de groep servers, en hoe het verkeer verdeeld wordt (`balance`) |
| `listen` | frontend en backend in een, hier gebruikt voor de statspagina |

```
global
    log stdout format raw local0      # dan zie je de logs met docker compose logs

defaults
    mode http
    log global
    timeout connect ...
    timeout client  ...
    timeout server  ...

resolvers docker
    nameserver dns1 <ip van de DNS van Docker>:53

frontend website
    bind *:<poort in de container>
    default_backend webservers

backend webservers
    balance ...
    server <naam> <adres>:<poort> <opties>
    # nog twee server-regels

listen stats
    bind *:<poort>
    stats enable
    stats uri /
    stats refresh 2s
```

Opties op een server-regel die je nodig gaat hebben: `check` (missie 4), `resolvers <naam>` en `init-addr libc,none`. Zoek ze op in de [configuration manual](https://docs.haproxy.org/3.2/configuration.html).

## 4. Zo zoek je zelf een fout

Werk van boven naar beneden. Ga pas naar de volgende stap als deze goed is.

1. **Klopt de compose file?** `docker compose config` geeft je file terug zoals Docker hem leest. Een fout krijg je met regelnummer.
2. **Klopt de HAProxy-config?** Laat HAProxy hem testen zonder iets te starten (werkt in PowerShell, Mac en Linux):
   `docker run --rm -v "${PWD}/haproxy:/usr/local/etc/haproxy:ro" haproxy:3.2-alpine haproxy -c -f /usr/local/etc/haproxy/haproxy.cfg`
   Goed als je `Configuration file is valid` ziet.
3. **Draait alles?** `docker compose ps -a`, of kijk in Docker Desktop onder **Containers**. Alle vier moeten `Up` zijn. Staat er `Exited` of `Restarting`, dan is die container gecrasht.
4. **Wat zegt de container zelf?** `docker compose logs haproxy` (of `web1`), of in Docker Desktop de tab **Logs** van die container. De echte foutmelding staat bijna altijd hier.
5. **Werkt een webserver van binnen?** `docker compose exec web1 wget -qO- localhost` moet jouw pagina geven.
6. **Kan HAProxy de webserver bereiken?** `docker compose exec haproxy wget -qO- http://web1` moet ook jouw pagina geven. Lukt dit niet, dan zit het probleem in het netwerk of de naam.
7. **Werkt HAProxy van buiten?** Open <http://localhost> en <http://localhost:8404> in je browser.

Iets aangepast? Na een wijziging in `docker-compose.yml` doe je `docker compose up -d`. Na een wijziging in `haproxy.cfg` doe je `docker compose restart haproxy`, want HAProxy leest zijn config alleen bij het starten.

## 5. Foutmeldingen en wat ze betekenen

### Docker werkt niet

- `docker` wordt niet herkend (`command not found` of `is not recognized`): Docker Desktop is niet geïnstalleerd, of je terminal was al open voordat je hem installeerde. Open een nieuwe terminal.
- `Cannot connect to the Docker daemon` of iets met `pipe/docker_engine`: Docker Desktop draait niet. Start hem en wacht op **Engine running**.
- Windows meldt iets over WSL: typ in PowerShell `wsl --update` en herstart Docker Desktop.
- Linux met losse Docker Engine en `unknown shorthand flag: 'd' in -d`: de Compose-plugin ontbreekt, Docker denkt dan dat `-d` een optie voor zichzelf is. Installeer hem met `sudo apt install docker-compose-plugin`.

### Overzicht

| Je ziet | Waarschijnlijke oorzaak | Wat je doet |
| --- | --- | --- |
| `no configuration file provided: not found` | Je terminal staat niet in de map met je `docker-compose.yml` | `pwd` laat zien waar je bent, ga met `cd` naar `track-a` |
| `yaml: line N: ...` of `additional properties ... not allowed` | Inspringen klopt niet of een sleutel heeft een typfout | Spaties in plaats van tabs, vergelijk met de tabel in deel 3 |
| `Conflict. The container name "/web1" is already in use` | De containers van Track B of een eerdere poging draaien nog met dezelfde naam | `docker ps -a`, dan `docker rm -f web1 web2 web3 haproxy` |
| `Bind for 0.0.0.0:80 failed: port is already allocated` | Iets anders gebruikt poort 80 al: Track B, een ander project, of een programma als IIS of Skype | In die map `docker compose down`. Lukt dat niet, map dan `"8080:8080"` en gebruik <http://localhost:8080> |
| `Cannot open configuration file ... No such file or directory` | HAProxy vindt zijn config niet | Check het volume van haproxy en de bestandsnaam: precies `haproxy.cfg` |
| `Cannot open configuration file ... Permission denied` | De container mag het bestand niet lezen (komt vooral op Linux voor) | `chmod -R a+rX .` in `track-a`, dan `docker compose up -d` |
| `cannot bind socket [0.0.0.0:80]` | Het HAProxy-image draait niet als root en mag poort 80 niet openen | Laat HAProxy in de container op een hogere poort luisteren en map die in compose |
| `could not resolve address 'web1'` | HAProxy start en kan de naam nog niet vinden | Een `resolvers`-blok met de DNS van Docker, en `init-addr libc,none` op de server-regel |
| `missing timeouts` (waarschuwing) | Geen timeouts ingesteld | `timeout connect`, `client` en `server` in `defaults` |
| `Welcome to nginx!` in plaats van jouw pagina | Je map is niet goed gekoppeld | Check het pad rechts in je volume: `/usr/share/nginx/html` |
| `403 Forbidden` | nginx vindt geen `index.html` in de map, of mag hem niet lezen | Check of het bestand echt `index.html` heet (niet `index.html.txt`). Op Linux ook `chmod -R a+rX .` |
| `503 Service Unavailable` | HAProxy draait, maar heeft geen werkende server | Statspagina: staan er servers in, en zijn ze groen? Klopt de poort `:80`? |
| Browser: **site niet bereikbaar** of `ERR_CONNECTION_REFUSED` | Op die poort antwoordt niks: HAProxy is gecrasht of de poort klopt niet | `docker compose ps -a` en `docker compose logs haproxy` |
| Browser blijft steeds dezelfde kleur | Er werkt maar een server, of je browser toont een oude pagina | Statspagina checken, harde refresh met Ctrl+F5 |
| Config aangepast, maar er verandert niks | HAProxy leest zijn config alleen bij het starten | `docker compose restart haproxy` |

## 6. Per missie: waar loop je meestal vast?

**Missie 1, drie webservers.** Bijna altijd het volume: links jouw map (`./web1`), rechts de map waar nginx zoekt. Geef de webservers geen `ports:`, dat is niet nodig en botst straks met HAProxy op poort 80.

**Missie 2, HAProxy ervoor.** Begin klein: eerst alleen `frontend` en `backend` met een server, en kijk of <http://localhost> werkt. Daarna de andere twee servers, daarna de statspagina. Zo weet je bij een fout welk stuk het was.

**Missie 3, sloop hem.** Hier hoort het mis te gaan. Bij refreshen blijft de pagina soms een paar seconden laden en krijg je dan `503`. HAProxy kijkt niet of een server leeft, dus hij blijft verkeer naar web2 sturen. Gaat het na een halve minuut vanzelf beter? Dan heeft HAProxy via de DNS gemerkt dat de naam web2 weg is. Een server die wel bestaat maar niet antwoordt, ziet hij zo nooit.

**Missie 4, overleef de crash.** Je hebt drie dingen nodig: een health check in de backend, wat voor antwoord goed is, en het woord `check` op elke server-regel. Vergeet niet HAProxy te herstarten. Wordt web2 niet rood op de statspagina? Kijk dan in de kolom LastChk en in `docker compose logs haproxy`, daar staat waarom.

## 7. Handige commando's

| Commando | Wat het doet |
| --- | --- |
| `docker compose up -d` | alles starten, of bijwerken na een wijziging in de compose file |
| `docker compose ps -a` | welke containers er zijn en of ze draaien |
| `docker compose logs haproxy` | de logs van een container, voeg `-f` toe om mee te kijken |
| `docker compose restart haproxy` | HAProxy herstarten na een wijziging in `haproxy.cfg` |
| `docker kill -s HUP haproxy` | config herladen zonder dat de site even weg is |
| `docker compose exec web1 sh` | een shell in een container, `exit` om eruit te gaan (in Docker Desktop: tab **Exec**) |
| `docker stop web2` / `docker start web2` | een server slopen en weer aanzetten (of de knoppen in Docker Desktop) |
| `docker compose down` | alles stoppen en opruimen |

## 8. Nog steeds vast?

1. Kijk hoe het starterpakket van Track B is opgebouwd: open `../track-b/docker-compose.yml` en `../track-b/haproxy/haproxy.cfg` in je editor. Dat is niet af, maar je ziet wel de vorm.
2. Steek je hand op. Zeg dan wat je al geprobeerd hebt en welke foutmelding je ziet.
3. Aan het eind van de workshop komt de werkende versie online in `../oplossing`.

## Bronnen

- [HAProxy 3.2 configuration manual](https://docs.haproxy.org/3.2/configuration.html)
- [HAProxy health checks](https://www.haproxy.com/documentation/haproxy-configuration-tutorials/reliability/health-checks/)
- [HAProxy-image op Docker Hub](https://hub.docker.com/_/haproxy)
- [nginx-image op Docker Hub](https://hub.docker.com/_/nginx)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
