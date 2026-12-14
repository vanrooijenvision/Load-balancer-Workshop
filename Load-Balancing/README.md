# Overleef de crash

Workshop load balancing: een website op drie webservers met HAProxy ervoor, in Docker Compose. Je bouwt hem, je sloopt hem, en je zorgt dat hij blijft draaien. Alles draait lokaal op je eigen laptop.

## Kies je track

| Track | Voor wie | Start hier |
| --- | --- | --- |
| **A: zelf uitzoeken** | Je hebt Docker al eens gebruikt en zoekt dingen graag zelf op. Je krijgt eisen en hints. | [track-a/OPDRACHT.md](track-a/OPDRACHT.md), kwijt? [track-a/UITKOMST.md](track-a/UITKOMST.md) |
| **B: stap voor stap** | Je wilt een duidelijk stappenplan. Het meeste staat klaar, jij vult de gaten in. Met spiekbriefje. | [track-b/HANDLEIDING.md](track-b/HANDLEIDING.md) |

Twijfel je? Kies B. Werk in tweetallen.

## Wat heb je nodig?

- **Docker Desktop** (Windows, Mac of Linux), gestart en op **Engine running**. Installeer hem het liefst voor de workshop, zie [Docker Desktop installeren](track-b/HANDLEIDING.md#docker-desktop-installeren).
- Een terminal: PowerShell op Windows, Terminal op Mac, of de terminal in VS Code.
- Een editor. VS Code is het makkelijkst, maar alles waarmee je platte tekst opslaat werkt.

Check of het werkt:

```bash
docker compose version
```

Haal de images alvast op, dan hoeft dat niet op de wifi van de workshop:

```bash
docker pull nginx:alpine
docker pull haproxy:3.2-alpine
```

## Bestanden ophalen

Met git:

```bash
git clone https://github.com/vanrooijenvision/Load-balancer-Workshop.git
cd Load-balancer-Workshop/Load-Balancing
```

Zonder git: klik op GitHub op de groene knop **Code**, dan **Download ZIP**, en pak hem uit. Je map heet dan `Load-balancer-Workshop-main`.

Ga daarna naar de map van je track (`cd track-a` of `cd track-b`) en volg de handleiding.

## Wat zit er in de repo

```
track-a/      de opdracht, en de uitkomst voor als je vastloopt
track-b/      starterpakket met TODO's en de stap-voor-stap handleiding
oplossing/    werkende versie (komt aan het eind van de workshop online)
```

De site draait op <http://localhost>, de statspagina van HAProxy op <http://localhost:8404>.

Klaar? Ruim op met `docker compose down` in de map van je track.
