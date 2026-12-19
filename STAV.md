# Kulička přes telefony — stav projektu

Založeno: 19. 12. 2026. **Předloha:** `Desktop/Slozka/Arena` (červenec 2026),
zkopírovaná bez `.git` a `.build`. Původní stav Areny je v
`predloha/ARENA-STAV.md` — číst kvůli nálezům z testů a podpisu buildu.

Několik iPhonů vedle sebe tvoří jedno hrací pole, kulička přejíždí z displeje
na displej. Hra sama řekne, kam kdo položí telefon. Hostitel má placenou verzi,
ostatní se připojí zdarma (App Clip přes QR nebo plná appka → „Připojit“).

## Co je převzaté z Areny a platí dál

| Věc | Kde | Stav |
|---|---|---|
| Svět v **milimetrech**, každý telefon kreslí svůj výřez | `World/Seat.swift` | hotové, testované |
| Tabulka modelů (34 iPhonů 8 → 17 Pro Max), rámeček se dopočítá z PPI | `Devices/PhoneCatalog.swift`, `PhoneModel.swift` | 17/Air/17 Pro jsou **odhad**, ověřit |
| Rozpoznání modelu `hw.machine` | `ArenaApp/Devices/DeviceDetector.swift` | nepřeloženo od července? viz Arena git |
| Deterministický RNG ze seedu (geometrie se neposílá po síti) | `Physics/Random.swift` | hotové |
| Kreslení čáry, inkoust, dočasnost čáry, rovná = odraz / zahnutá = svod | `Physics/Stroke.swift` | hotové — návrh chce jednu čáru najednou, Arena jich povoluje víc |
| Fyzika, slow-mo u branky, **životy** (`GameState.lives`, výchozí 3) | `Physics/Simulation.swift` | hotové, ale **jen 1 kulička** |
| Branka jako díra ve zdi, ochranné pásmo kreslení | `Physics/Arena.swift` | hotové |
| Host počítá, klienti kreslí | architektura | jen rozhodnuto, síť nenapsaná |
| Ortografické 3D (nikdy perspektiva — rozbije švy) | rozhodnutí | platí |
| Vizuál „tekuté sklo, ne neon“ | `ArenaScene.swift` | platí |
| Build bez Macu: XcodeGen + Codemagic, `sign.sh`/`build.sh` | kořen | funguje pro Arenu |
| Testy na Windows: `.\tools\swift-env.ps1 test` | | **59/59 prošlo 19. 12. v této kopii** |

Z Areny je navíc převzato (zatím neřazeno, možná vyhodit): zlatonka, škodicí
karty, kaňky, prak, pálky, aréna dne, tutoriál, God View. Nový návrh je nezmiňuje.

## Kde se nový návrh s Arenou rozchází — rozhodnout

1. **Férovost rozložení — ROZHODNUTO 19. 12.: nevadí, je to prototyp.** Arena měla pravidlo: rozložení je férové, jen když
   ho symetrie stolu umí protočit; řada telefonů proto vyřazena. Nový návrh
   bere pevné formace, které férové nejsou (C pro 3, had pro 6, řady).
   Konkrétně v céčku a módu **Branky**: hráč 2 sousedí s oběma, hráči 1 a 3
   útočí jen na něj → hráč 2 je terč dvou lidí. Návrh to řeší měnícími se
   stěnami / jezdícími brankami — **neověřeno**. Bomba tím trpí méně.
   *Co by ukázalo, že to nevadí:* v testu s 3 telefony vypadává hráč 2 zhruba
   stejně často jako ostatní.
2. **Duel pro 2.** Arena: dva telefony na šířku **dlouhými hranami k sobě**
   (141 × 136 mm, hráči proti sobě). Návrh: „dva na šířku vedle sebe“, branka
   na vnější hraně → pás ~300 × 70 mm. Je to jiná hra (dlouhý úzký pás).
   Arena verze je odladěná.
3. **Céčko a různé modely.** Telefon 2 na výšku má krýt dva telefony na šířku
   nad sebou. Stejné modely sedí skoro přesně (iPhone 15: 2 × 71,6 = 143,2 mm
   vs. 147,6 mm, přesah 4,4 mm). S různými modely ne: dva Pro Max na šířku
   (153,4 mm) + mini na výšku (131,5 mm) = 22 mm bez souseda → zeď navíc.
4. **„Čtverec 2 × 2“ pro 4** není čtverec: 4 × iPhone 15 na šířku = ~295 × 143 mm.
   Arena měla pro 4 větrník (férový) a kříž.
5. **Víc kuliček (Bomba).** Jádro má `GameState.ball` — jednu. Bomba potřebuje
   pole kuliček, skrytý odpočet a díru, která jezdí po stěně. Největší zásah
   do jádra.
6. **Vypadlý hráč** zůstává se zdí místo telefonu a nemá co dělat. Může to
   být v pořádku (krátká kola), ale je to otázka pro test.

## Neověřené technické předpoklady (App Clip)

- **Limit velikosti App Clipu:** pamatuju si 15 MB pro fyzické vyvolání
  (QR kód je fyzické) a víc jen pro digitální — **neověřeno**, zjistit
  v Apple docs „App Clip size limits“. SpriteKit je v systému, takže hra
  by se do 15 MB měla vejít; hudba a zvuk se syntetizují, žádné assety.
- **MultipeerConnectivity v App Clipu:** nevím, jestli je povolená. Zjistit
  v seznamu omezení App Clipů. Když ne, padá celé „připojení bez instalace“.
- App Clip potřebuje odkaz (vlastní doména s AASA souborem, nebo výchozí
  odkaz od Applu) — ověřit, co jde bez vlastního webu.
- Nearby Interaction (U1, iPhone 11+) pro automatickou kontrolu rozložení —
  až později, návrh to tak má.

## Plán první verze (podle návrhu: 2 a 3 hráči, 1 normální svět)

1. ~~Kopie Areny jako předloha, testy běží.~~ (19. 12.)
2. Rozhodnout body 1–2 výš (duel: Arena, nebo pás?).
3. ~~`TableLayout`: **céčko pro 3**~~ (19. 12.) — `TableLayout.cee`, 6 testů,
   celkem **65/65**. Spoj 1↔3 je zazděný ostrovem (mrtvý pás rámečků až
   k displeji hráče 2), start kuličky `Table.servePoint` = střed hráče 2.
   Opravena chyba `playBounds`: dva hráči na jedné straně ukrajovali pás
   s kartami dvakrát. V God View se céčko objeví samo (iteruje `allCases`).
   **Známá díra:** hráči 1 a 3 mají `seatDirection` vlevo (tam je branka),
   takže čísla a karty jsou otočené k levé hraně stolu — kdyby seděli nahoře
   a dole, je potřeba oddělit směr branky od směru sezení. iOS vrstva je
   nepřeložená, ověří až build.
4. Párování: hostitel → schéma s čísly → šipky na hranách → **tah prstem přes
   spoj** jako kontrola (nová věc, v Areně není).
5. Síť: MultipeerConnectivity, host autorita. Do té doby jen God View.
6. Mód Branky s životy. Bomba až po vícekuličkovém jádru.
7. Placení (StoreKit, jednorázově) a App Clip až nakonec.

## Build (19. 12. 2026)

Kód žije jako větev **`kulicka`** v repu `github.com/Your-MoM-Jean-Claude/Arena`
(main = původní Arena, nedotčená). Build jde **do stejné aplikace v App Store
Connect jako Arena** (bundle ID `com.jirifilipec.arena`, signing skupina
`arena`) — vlastní App ID až bude jasné jméno. Na telefonu se jmenuje
„Kulička“, v menu nápis KULIČKA.

Codemagic: push build **nespouští**. Ručně: codemagic.io → Arena →
Start new build → větev `kulicka` → workflow „Arena TestFlight“.
Po zpracování: App Store Connect → TestFlight → interní testeři.

### Pravidla a vzhled — 2. kolo (19. 12. 2026, build 20)

**Pravidla (jádro, testy `KulickaRulesTests`, celkem 70):**
- **Bez oblouků:** `StrokeRules.allowsRails = false` → každý tah = rovná
  spojnice začátku a konce (`StrokeRules.shape`). Svod v jádru zůstal kvůli
  testům Areny.
- **Jeden tah za 5 s** skutečného času (`StrokeRules.cooldown`,
  `GameState.strokeReadyAt`, `GameState.commit`). Nová čára smaže hráčovu
  předchozí (`oneStrokeAtATime`, podle návrhu). Odmítnutý tah nestojí inkoust.
- **Kreslit jen v půlce u své hrany** (`Table.drawZone`,
  `ArenaRules.mayDraw(at:player:table:)`). Půlka u soupeře je zakázaná,
  tah, který do ní přejede, se na hranici ukončí.

**Vypnuto při startu apky** (`ArenaApp.init`, jádro to umí dál):
pás karet (`CardRules.bandDepth = 0`), zlatonka, zubaté zdi (rovné).

**Vzhled — moderní, plochý:** žádná záře, sklo ani aditivní míchání. Plochá
deska, vlasové hrany zdí, branka = mezera se dvěma sloupky a linkou v barvě
hráče, kulička bílá se stínem, čáry v barvě hráče. Pásmo kreslení jemně
podbarvené; jeho hranice je zároveň **ukazatel pauzy** (roste od středu,
plná = můžeš). Vinětky, červené záblesky přes celou scénu a totemy pryč.
Tutoriál přepsán na 3 stránky (branka, 5 s, kresli u sebe).
Naslepo — na displeji jsem to neviděl.

### 3. kolo (19. 12. 2026) — délka podle čekání + Pong odraz

- **Inkoust vypnutý** (`StrokeRules.usesInk = false`). Délku čáry určuje
  čekání od minulé: hned po pauze 20 mm, lineárně až 50 mm po 15 s
  (`lengthAtCooldown/lengthMax/lengthFullAfter`). Delší tah se zkrátí od
  začátku (`StrokeRules.clamp`). Linka u branky teď ukazuje povolenou délku.
- **Odraz jako Pong** (`StrokeRules.pongBounce`, max 55°): směr určuje místo
  zásahu, ne úhel příletu. Střed = kolmo od čáry, konce = šikmo ke konci.
- Testy 74/74.

## Otevřené (z návrhu)

- Životy, nebo body? Kolik inkoustu na kolo? Které světy v první verzi?
- Cena 99 Kč / 4,99 USD je odhad.
- Formace 4–8 hráčů: návrh je má, MultipeerConnectivity strop 8.
