# Aréna — stav projektu

*(pracovní název, jméno hry vymyslíme později)*

Kulička putuje přes několik iPhonů položených na stole. Každý hráč brání svou
branku tím, že prstem kreslí odrazové plochy. Bez serveru, bez internetu.

**Poslední aktualizace: 2026-07-19 (po prvním živém testu) — zpomaleno,
kaňky, tekuté sklo místo neonu, opravená čísla v God View. 55 testů.**

## ŽELEZNÉ PRAVIDLO — každý hraje jen na svém telefonu

**God View je pouze ladicí nástroj.** V ostré hře má každý hráč vlastní telefon
a na soupeřův **nedosáhne**. Každá herní akce proto musí jít udělat na vlastním
displeji a k soupeři smí doputovat jen **přes sdílený svět — prakticky s kuličkou**.

Na tomhle jsem už jednou naletěl: škodicí kaňka se házela **dvojklepem na
soupeřovu polovinu**, což funguje jedině na sdíleném telefonu v prototypu.
V produktu je to nesmysl. Nahrazeno kartou, viz níž.

## Škodicí karty (19. 7.)

Před každým hráčem je na **jeho** displeji pruh (`Table.cardBand`), ve kterém
leží pět karet. O ten pruh se **zmenší hrací plocha** (`Table.playBounds`) —
zdi i branky se staví po ní, ne po celém stole.

- **Nabíjení jen z přebytku inkoustu:** `InkTank.refill` teď vrací, co se do
  nádrže nevešlo, a teprve z toho rostou karty. Kdo hodně kreslí, kartu si
  nenabije — to je celá volba. 120 mm přebytku ≈ 34 s spořivé hry.
- **Nabité můžou být všechny, vybraná jen jedna.** Klepnutí do pásu vybírá.
- **Spouští se odchodem kuličky z hráčova displeje** a míří na toho, komu
  kulička letí. Platí, dokud je kulička u něj.
- Karty: `reversedAim` (obrácený odpal, strop 5 s), `inkedBall` (tmavá
  kulička), `slungBlot` (vystřelí se ze svého displeje, drží do gólu),
  `heavyBall` (hůř se s ní hne), `frozenInk` (soupeř 3 s nekreslí).

### Nález: stropy karet musí běžet na SKUTEČNÉM čase
`GameState.time` se u branky zpomaluje (slow-mo), takže pětisekundová karta
by se u branky protáhla na osmnáct — přesně to, co hráč vnímá jako nefér.
Proto přibyl **`GameState.realTime`**, který slow-mo neovlivňuje, a stropy
karet se měří podle něj.

## Nálezy z živého testu 19. 7.

- **Odpaly i prak byly příliš rychlé.** Prst se po skle pohybuje řádově
  rychleji, než má kulička letět — proto je `paddlePower` jen 0,22.
  `maxSpeed` je nově **190 mm/s a platí na všechno** (odpal, prak, svod).
  Rozsahy: odpal 32–110, prak 28–130, svod max 120.
- **Kulička zmenšena** na 1,5 mm.
- **Čísla v pozadí neseděla na telefonech.** Sázela se na
  `bounds.center + outward * (výška × 0,22)`, což je s displejem zarovnané jen
  náhodou — v God View to bylo vidět. Teď je kotvou **střed sedadla**
  (`seat.screenRect.center`) a písmo se škáluje podle displeje, takže to sedí
  i pro větrník a kříž.

## Vizuální směr: tekuté sklo, ne neon

Neon svítí **sám ze sebe**, a proto vypadá lacině, jakmile ho je víc než pár
čar. Sklo jen **odráží a láme světlo, které dopadá odjinud**. Prakticky:
- materiál je **bílý s nízkou průhledností**, ne barevný a svítící,
- hranu dělá **světlý lem nahoře a tmavý stín pod ním** (posun o půl milimetru
  je celý trik — oko z něj přečte tloušťku),
- barva je **akcent na dvou místech**: branka a kulička,
- `blendMode = .add` jen tam, kde má něco opravdu zářit.

## Kaňky — jak škodit soupeři

**Dvojklep na soupeřovu polovinu** mu šplíchne přes displej inkoust
(`ArenaCore/Physics/Blot.swift`). Zásadní pravidlo: **kaňka nesahá na fyziku.**
Kulička jí proletí, jako by tam nebyla — jen se přes ni nevidí. Kdyby odrážela
nebo brzdila, byla by z ní druhá čára a hra by se zvrhla v hádku, komu co kde
překáží. Vlastní kaňky se házejícímu nekreslí.
Cena 55 mm inkoustu + prodleva 2,5 s, život 4,5 s → je to volba mezi obranou
a schválností, ne zadarmo. Dvojklep schválně: jedno klepnutí patří kreslení
a praku.

## 3D — rozhodnutí, které se nesmí ztratit

**Perspektivní 3D tuhle hru rozbije.** Spojitost švů mezi telefony stojí na
**ortografické projekci shora**. Perspektivní projekce závisí na poloze oka
diváka — a každý hráč sedí u stolu jinde. Ve chvíli, kdy nasadíš perspektivní
kameru, přestane kulička na sousedním displeji navazovat a iluze jednoho stolu
je pryč. Není to otázka nastavení kamery, je to matematika projekce.

**Správná odpověď je ortografické 3D s výškou** (kamera pořád kolmo shora):
- Švy zůstanou přesné, protože projekce nezávisí na divákovi.
- Přibude skutečná herní vrstva: **kulička může letět vzduchem**.
- Výšku v pohledu shora prozradí **stín** (odsazení + rozostření) a velikost
  kuličky. Nic jiného to neumí sdělit.

### Co už je hotové (v jádře, otestované)
- `Ball.z` / `Ball.vz`, tíže 120 mm/s² (slabá — hřiště je velké jako dlaň).
- **Hráčovy čáry jsou nízké** (`strokeHeight` 9 mm): kulička nad nimi je
  přeletí. Obvodové zdi jsou vysoké, takže ani letící kulička neuteče.
- **Svod se stal rampou**: konec zahnuté čáry kuličku vynese do vzduchu,
  tím výš, čím rychlejší byla jízda. Existující mechanika dostala nový smysl
  místo dalšího ovládacího prvku.
- Dopad na desku se odrazí (restituce 0,45) a pod prahem dosedne.

### Další krok, až na to bude nálada
Renderer přes **SceneKit s ortografickou kamerou** (`SCNView.overlaySKScene`
pro UI, aby se nemuselo přepisovat všechno naráz): skutečná světla, měkké
stíny, totemy jako 3D geometrie. Jádro se nezmění — už teď počítá výšku.

## Novinky — pátá dávka (18. 7. v noci)

- **Zlatonka** (`ArenaCore/Physics/Snitch.swift`): po 12 s výměny přilétne
  poletující bod. Kdo ji trefí kuličkou, dostane odměnu **do nejbližšího gólu**.
  Dráha se počítá **přímo z herního času** součtem sinusovek — ne integrací —
  takže vyjde všem zařízením stejně i při rozhozené síti.
  Odměnu bere `lastTouchedBy` (kdo se kuličky naposledy dotkl); když se nikdo
  nedotkl, propadne.
- **Odměny hýbou brankami** — a to si vyžádalo přestavbu branky:
  `Goal` má teď **`hole`** (otvor ve zdi, 2× šířka branky) a **`mouth`**
  (vrata, která v otvoru jezdí). Zbytek otvoru dozdívají **zástěny**, které
  simulace počítá každý krok. Bez toho by širší branka ústila do zdi
  a posunutá by pustila kuličku ven. Odměny: rozjeté branky soupeřů,
  dvojnásobná šířka soupeřům, poloviční branka pro sebe.
- **Branka jako TOTEM**, ne dvě čárky: dva vytesané sloupy s rytinami,
  hlavice s okem, mezi nimi světelná brána, na zemi obětní kruh (= ochranné
  pásmo kreslení). Totem se hýbe a rozšiřuje podle odměn.
- **Oslava gólu:** kulička se v místě průletu roztříští na střepy, vyletí
  rázová vlna, hra na 0,55 s **zamrzne** a teprve pak přijde nápis. Pořadí je
  celý vtip — všechno naráz by splynulo v blik.
- **Série:** dva góly po sobě → kulička hoří (ohnivý ohon) a zrychluje
  (`ArenaRules.streakScale`, strop 1,4×). Inkasovaný gól sérii zabije.
- **Kombinovaný režim** (`ControlMode.combined`): čáry brání, prak útočí.
  Rozliší se podle toho, kde prst začne — do 18 mm od kuličky prak, jinde čára.
  Ostatní prsty můžou kreslit i během míření.
- **Tutoriál** (`TutorialScreen`): čtyři stránky s **živými animacemi**
  kreslenými přes `Canvas` (branka, odraz, svod, zlatonka+prak). Naskočí sám
  při prvním spuštění, pak je v menu pod „Jak se to hraje".
- **Délka zápasu** na výběr: 2 / 3 / 5 gólů.

## Vizuální směr — proč to dřív vypadalo lacině

Aréna byla **soustava svítících čar ve tmě**: nic nemělo plochu, tělo ani
materiál. Přesně takhle vypadá první pokus v tutoriálu, a proto to působilo
jako od dítěte. Neonovější/tlustší čáry to nespraví — je potřeba **hmota**.

Nový model: aréna je **vyfrézovaná do desky**.
- **Rám má tělo** (`buildWallBody`) — každý úsek zdi se vytáhne ven na plochu,
  ne jen obrys. Na vnitřní hraně tenká světlá linka (lom světla).
- **Hrací plocha je zapuštěná** — nasvícení od středu, vnitřní stín u hran,
  vlasová linka na hraně zapuštění.
- **Kulička je jediný zdroj světla** ve scéně (jediný teplý prvek).
- **Vinětace** drží oko uprostřed.
- Barvy z jedné rodiny (studená břidlice) + jeden teplý akcent. Žádná duha.

**Nesahat zpět k „čárám ve tmě".** Když se něco nezdá, přidej hmotu a stín,
ne další záři.

---

## Rozhodnutá architektura

| Vrstva | Volba | Proč |
|---|---|---|
| Lokální hra | `MultipeerConnectivity` | Stejná technologie jako AirDrop (peer-to-peer Wi-Fi). Nepotřebuje router ani internet. Latence 10–30 ms. Strop 8 zařízení. |
| Online hra | `GameKit` / `GKMatch` | Matchmaking i přenos hostuje Apple. Zdarma, až 16 hráčů. Stačí placený dev účet (máme, team `4SK4LT94PV`). |
| Fyzika + pravidla | `ArenaCore` — čistý Swift | Žádné UIKit/SpriteKit/CoreGraphics. Deterministické, testovatelné na Windows. |
| Vykreslování | SpriteKit | Na 2D fyziku a čáry stačí, je v systému. |
| Autorita | **Host počítá, klienti kreslí** | Jeden telefon vlastní pravdu o kuličce. Ostatní posílají tahy prstem a dostávají snímky stavu. |

Transport je schovaný za protokol. Přechod z MultipeerConnectivity (strop 8 hráčů)
na `Network.framework` + Bonjour (bez stropu) = výměna jednoho souboru.

## Dvě nosné myšlenky

**1. Svět se měří v milimetrech, ne v pixelech.**
Kulička nemůže žít v pixelech — mini a Pro Max mají jinou hustotu i velikost.
Svět je fyzický a ukotvený ke stolu; každý telefon vykresluje ten výřez, který
skutečně zabírá. Proto má kulička všude stejnou fyzickou velikost, proto vyjede
na sousedním displeji přesně tam, kde má, a proto je rámeček součástí hry:
mezi telefony je mrtvý pás, kterým kulička proletí neviditelná.

**2. Rozložení je férové, jen když ho symetrie umí protočit.**
Rozložení je spravedlivé, právě když existuje symetrie stolu převádějící každého
hráče na kteréhokoli jiného. Řada telefonů vedle sebe to nesplňuje (prostřední
hráč nemá za zády roh) — proto v projektu není. Větrník to splňuje dokonale.

## Hotovo — `ArenaCore/`

- `Math/Vec2.swift` — vektory, úsečky, obdélníky. Bez CoreGraphics.
- `Devices/PhoneModel.swift` — aktivní plocha a rámeček se **dopočítají**
  z rozlišení a PPI; tabulkově je jen velikost těla.
- `Devices/PhoneCatalog.swift` — 34 modelů (iPhone 8 → 17 Pro Max) + fallback.
- `World/Seat.swift` — místo u stolu, převod svět ↔ displej.
- `World/TableLayout.swift` — **Souboj** (2), **Větrník** (4, férový, s ostrovem
  uprostřed), **Kříž** (4, souvislý, ale ne úplně férový).
- `Physics/Random.swift` — deterministický RNG. Host pošle seed, všem vyjde
  identická aréna. Geometrie se po síti neposílá.
- `Physics/Arena.swift` — zubaté zdi, ostrov, branky. Branka je **22 mm** —
  fyzicky, ne procentem hrany, jinak by měl větší telefon větší branku.
- `Physics/Stroke.swift` — čáry hráče. Typ se **pozná z tvaru tahu**, ne z tlačítka:
  rovný → odraz, zahnutý → svod. Inkoust 220 mm, dobíjí 3,5 mm/s (plná zásoba
  přes minutu). Čára vydrží 7 s a vybledne.
- `Physics/Simulation.swift` — krok fyziky, slow-mo u branky, góly.

## Novinky 18. 7. noc — čtvrtá dávka

- **GÓL SE KONEČNĚ DÁ DÁT.** Branka byla průchozí v ostrém zápase, ale
  testovalo se v **God View**, kde `sandbox: true` dělalo z ústí branky
  neviditelnou zeď — díra byla vidět, kulička se od ní odrážela. God View teď
  hraje naostro (`sandbox: false`, 99 životů, ať běží pořád dokola).
  Testy `testBallAimedAtGoalActuallyScores` a `testEveryGoalCanBeScored`
  hlídají, že se do každé branky dá skórovat.
- **Po gólu nový začátek:** velké „GÓL" čitelné z obou stran stolu a výkop
  ze středu **náhodným směrem** (dřív pevně pryč od inkasujícího).
- **Prak (režim Angry Birds):** přidrž → natáhni → pusť. Kulička letí proti
  směru natažení, síla roste s délkou tahu (45–300 mm/s, strop na 45 mm tahu).
  Náhled dráhy **včetně odrazů** počítá jádro (`Simulation.predictPath`),
  kreslí se tečkovaně a barva se s natažením mění z teplé na horkou.
  **Pravidlo:** jeden výstřel, dokud kulička neopustí hráčův displej
  (`GameState.slingUsed` + `Simulation.zones` z `table.seats.screenRect`).

## Novinky 18. 7. noc — třetí dávka

- **Branka je konečně díra.** Dvě chyby najednou: renderer kreslil **čáru přes
  ústí** (branka pak vypadala jako další zeď) a `jaggedEdge` končil zeď tam,
  kam padl náhodný krok, takže k brance nedobíhala. Teď jsou okraje branek
  povinné vrcholy zdi (depth 0, přesně na hraně stolu) a kreslí se jen dva
  sloupky + světlo vytékající z otvoru. Test `testGoalIsAGapWithWallsRunningUpToIt`
  hlídá obojí: v ústí není zeď a ke sloupkům dobíhá na < 0,5 mm.
- **Ochranné pásmo před brankou** (`ArenaRules.noDrawRadius`, 15 mm): tam se
  nesmí kreslit, jinak by šlo branku prostě zalepit. Vidět jako tečkovaný
  kruh; při pokusu zajet dovnitř krátce červeně blikne a tah se ukončí.
- **Obří čísla v pozadí desky:** skóre (alfa 0,05) a inkoust v procentech
  (alfa 0,16), každé otočené ke svému hráči. Typografie jako součást hřiště.
- **Pálkovací režim** (`ControlMode.paddle`): místo kreslení se kulička
  odpaluje prstem. Pod prstem kroužek (dosah 11 mm), směr odpalu míchá švih
  prstu a stranu, ze které kulička přiletěla, takže neproletí prstem skrz.
  Prodleva 0,25 s brání „nesení" kuličky. Vlastní karta v menu.
- **Rychlost 40 → 28 mm/s** (přelet arény ~5 s).

## Novinky 18. 7. večer — druhá dávka

- **Svod stojí 1,5× délky** (`Stroke.inkCost`) — silnější nástroj, vyšší cena.
- **Comeback:** po obdrženém gólu +30 % zásoby inkoustu hned (`InkTank.grant`).
- **Přetahování o kuličku:** odrazová čára postavená do cesty jízdě kuličku
  ze svodu **vyrazí** — obě čáry se spotřebují. Jízda už není nepřerušitelná.
- **Aréna dne** (`DailySeed`): jeden den = jeden seed pro všechny. Přepínač
  (kalendář) na pravé hraně duelu + tlačítko v God View.
- **Zvuk bez assetů** (`SoundKit`): efekty i hudba se syntetizují za běhu.
  Tik zdi s výškou dle razance, odraz, chycení svodu, stoupavý výstřel, gól.
  Hudba = pomalé arpeggio v a moll pentatonice, hlasitost dýchá s napětím hry
  (rychlost + blízkost gólu). **Plán multi-phone hudby je v hlavičce SoundKit:**
  jedno API `setPresence` → hudba jde za kuličkou / stereo stůl / vtípek
  (hraje u toho, kdo kuličku nemá). Implementace až se sítí.
- **Kulička s osobností:** 10 s bez doteku čáry → lehké deterministické vlnění
  (±2°/s, ze stavu — síť se nerozejde). Rozbíjí nekonečné ping-pongy mezi zdmi.

## Novinky 18. 7.

- **Svod = skutečná jízda po nakreslené křivce.** Dřív kuličku jen jednorázově
  vystřelil podél trefené úsečky. Teď se kulička čáry **chytne** (`RidingState`
  ve stavu), jede po lomené čáře (vzorkování `Stroke.sample(atArclength:)`),
  během jízdy zrychluje (+45 mm/s za s, strop 220), a z konce vystřelí po tečně
  s boostem 1,25×. Svod se spotřebuje až vystřelením; když mezitím vyprší,
  jízda prostě skončí. Čára vedená ven z hřiště kuličku pustí (chytí ji obvod).
  Ridden čára v rendereru svítí naplno. Testy: L-křivka otočí kuličku o 180°.
- **Extrémní zpomalení:** základ 90 → **40 mm/s** (přelet duelu ~3,5 s),
  `maxSpeed` 500. Hra je o kreslení, ne o reflexech.
- **Vizuální kázeň — pryč od „poutě":** tři barvy (led / jantar / korál),
  zdi ~×0,7 tenčí a bloom na polovinu, mřížka 0,035 alfa, jiskry 3 střepiny
  místo 5, menší záře kuličky, tenčí čáry hráče (1,3 mm) i ukazatele inkoustu.

## Novinky 16.–17. 7.

**Fyzika a pravidla (ArenaCore):**
- **Rozpis rychlosti místo lineárního rampu:** základní rychlost 90 mm/s po celou
  pomalou fázi (90 s), pak +25 % základu každých 120 s, strop 3×. Vše v ladicím
  panelu. `speedScale` ve stavu = háček pro budoucí power-upy.
- **Záchytná zeď (`geometry.boundary`):** neviditelný rovný obvod přesně na hraně
  stolu (s dírami jen v brankách). Zubaté zdi jsou zatlačené dovnitř a v ostrém
  rohu se malá kulička uměla protlačit — teď ji vždy chytí obvod.
- **Výhoz (`serveUntil`):** po gólu i na startu zápasu kulička 1,2 s stojí,
  prstenec odpočítává, kulička tepe. Inkoust se mezitím dobíjí a čáry stárnou —
  předkreslit obranu je legální. Rozpis rychlosti se během výhozu nerozjíždí.
- Kulička 2,1 mm, branka 22 mm, zuby zdí 1–3 mm (vše menší a čitelnější).

**Hratelnost duelu (ArenaApp):**
- **Multitouch kreslení:** každý prst = vlastní tah (slovník podle `UITouch`).
  Dřív bral jen první prst — na sdíleném telefonu kreslí oba hráči naráz a druhý
  tah se ztrácel. K tomu zapnuté `isMultipleTouchEnabled` (bez něj iOS druhý
  prst vůbec nepošle).
- **Ukazatel inkoustu:** zářivá linka před brankou každého hráče, ubývá ke středu,
  pod 25 % zoranžoví, při odmítnutém tahu červeně blikne (spolu s tahem).
- Na sdíleném telefonu jsou „moje" **obě** branky (obě jasné, obě dýchají).
- Náhodný směr prvního rozehrání (pevný směr zvýhodňoval stejného hráče).
- Nápis vítěze čitelný z obou stran stolu.
- Haptika: lehký tik při odrazu od čáry, střední při svodu, těžký při gólu.
- Otřes hřiště při gólu (posuny se sčítají na nulu); jiskry a efekty žijí
  ve `worldNode`, viněta a HUD se netřesou.
- Guard proti dělení nulou v `alarm` (slow-mo posuvník na 1,0 dával NaN).

**Vizuál (ze 16. 7., dotaženo):** neonové zdi ve 3 vrstvách bloomu, gradientová
podlaha s jemnou mřížkou a zářivým rimem, lesklá kulička s kometím ohonem
zužujícím se do špičky, rudá viněta „nebezpečí" u branky, sloupky branek.

## Testy — 28, všechny procházejí

```
.\tools\swift-env.ps1 test
```

**Ne `swift test`** — Swift na Windows si nenese vlastní linker a potřebuje
MSVC + Windows SDK. Oficiální `vcvarsall.bat` na téhle mašině selhává (nenajde
`vswhere.exe`), takže si prostředí nastavuje `tools\swift-env.ps1` sám. Nastavuje
i `SDKROOT`, bez kterého toolchain nenajde vlastní standardní knihovnu.

Prostředí (jednorázově nainstalováno 13. 7.):
- `winget install Swift.Toolchain` — Swift 6.3.3, **nativní ARM64** (stroj je Snapdragon)
- `winget install Microsoft.VisualStudio.2022.BuildTools` — MSVC + Windows SDK

Antivirus bude při každém `swift test` protestovat: SwiftPM kompiluje nepodepsané
`.exe` do `%TEMP%` a hned je spouští. False positive, dělá to každý kompilátor.

Testy hlídají mimo jiné: kulička nikdy neuteče zdí, větrník má rotační symetrii
(= je férový), aréna je ze seedu deterministická, rovný tah je odraz a oblouk svod,
a **uprostřed hřiště běží čas naplno** (viz nález níže).

## Nález z prvního běhu testů — měřítko

Fyzika byla naškálovaná, jako by hřiště byl monitor. Není: **dva telefony na stole
měří dohromady zhruba jako dlaň** (duelová aréna je 141 × 136 mm).

- Zpomalení u branky mělo pevný dosah 95 mm → pokrylo i střed duelové arény
  a hra by běžela v **trvalém slow-motion**. Dosah se teď počítá z velikosti
  arény (`ArenaGeometry.slowMotionRadius`), ne z konstanty.
- Kulička letěla 620 mm/s → přes celou arénu za 0,2 s. Nikdo by nestihl nic
  nakreslit. Sníženo na 260 mm/s (přelet ~0,5 s), strop z 2600 na 900 mm/s.

Obojí hlídá regresní test. Přesná čísla se doladí až v God View, na živé hře.

## Hotovo — `ArenaApp/` (iOS, zatím nepřeložené)

- `Devices/DeviceDetector.swift` — `hw.machine` → model. Hráč model nevybírá,
  jen potvrzuje.
- `Game/Viewport.swift` — jediný rozdíl mezi God View a ostrou hrou. Fyzika ani
  renderer o něm nevědí, takže **co se odladí v God View, platí i na čtyřech telefonech**.
- `Game/ArenaScene.swift` — SpriteKit: zdi, ostrov, branky, kulička, jiskry,
  kreslení prstem, vyblednutí čar, inkoust.
- `Screens/GodViewScreen.swift` — celý stůl na jedné obrazovce + tlačítko na novou arénu.

## Build pipeline — zprovozněno 15. 7. 2026

Repo: **github.com/Your-MoM-Jean-Claude/Arena** (privátní). Buildí přes Codemagic,
workflow `Arena TestFlight`. Cesta k prvnímu TestFlight buildu překonala v pořadí:
konflikt skupin → podpis → kolize jmen `Table` → 401 (klíč) → chybějící ikona.

### Podpis — DŮLEŽITÉ
- Aréna má **vlastní** proměnnou `ARENA_PROVISIONING_PROFILE` (ne `PROVISIONING_PROFILE`
  — ta patří Mnemo). Všech 6 proměnných je v Codemagic skupině **`arena`**, ne `app-store`.
- K certifikátu do 24. 5. 2027 **nemáme privátní klíč** (je zamčený v `certificate.p12`
  neznámým heslem). Proto se podepisuje certifikátem do **27. 5. 2027**, ke kterému
  klíč máme (`Downloads/private.key` + `distribution.pem`).
- Z nich složený `arena_signing.p12`, heslo **`Arena404Signing`** (nastavené námi).
  Profil musí obsahovat týž (27. 5.) certifikát — jinak „profile doesn't include
  signing certificate". Ověřeno: SHA1 certu v p12 == SHA1 v profilu.
- App Store Connect: key `ZJQKB9B23N`, issuer `8fb5f9fc-84cd-490f-b4d0-93dde323ffca`.
  `.p8` klíč se do Codemagicu musí vložit **celý včetně BEGIN/END a zalomení** —
  jinak 401. Trojici lze otestovat lokálně: `Downloads/asc_test.py <issuer> <keyid>`
  (staví JWT přes openssl, volá API přes `curl --ssl-no-revoke`; 200 = OK).

### Prostředí (Windows ARM64)
- `swift test` přes `tools\swift-env.ps1` (viz níž). Ne holé `swift test`.
- `gh` (GitHub CLI) je přenosně v `~/.local/bin/gh.exe`, přihlášeno.
- Git↔gh napojeno (`gh auth setup-git`), push funguje bez hesla.

## Build — připraveno, čeká na Apple

Repo je založené (`git`), první commit hotový. Xcode projekt **není v repu** —
generuje ho XcodeGen z `project.yml` až na Codemagicu (`.pbxproj` se bez Macu
udržovat nedá). `.gitattributes` drží shell skripty na LF, jinak by `bash`
na macOS spadl na `$'\r'`.

Bundle ID: `com.jirifilipec.arena`

**Než půjde první build, musí se ručně udělat:**
1. Push repa na GitHub.
2. developer.apple.com → App ID `com.jirifilipec.arena`.
3. → App Store distribution provisioning profile pro to App ID, stáhnout.
4. App Store Connect → nová aplikace s tím bundle ID.
5. Codemagic → přidat repo → **nová env group `arena`** s proměnnou
   `ARENA_PROVISIONING_PROFILE` = base64 toho profilu.
   (Base64 na Windows: `certutil -encode profil.mobileprovision out.txt`,
   pak z výstupu smazat hlavičku a patičku.)

Proč vlastní proměnná a ne `PROVISIONING_PROFILE`: ta je v groupě `app-store`
obsazená profilem **Mnemo**. Kdyby ji Aréna použila, podepsala by se cizím
profilem. Certifikát (`CM_CERTIFICATE`) sdílený být může — je per-team.

## Další na řadě

1. První build na Codemagicu → God View na telefonu. **Do té doby je iOS vrstva
   nepřeložená, a tedy neověřená** — očekávej pár překlepů při prvním překladu.
2. Doladit čísla fyziky na živé hře (rychlost, inkoust, životnost čar).
3. Úvodní obrazovky: počet hráčů → rozložení → párování.
4. Teprve pak síť: MultipeerConnectivity, host jako autorita.

## Otevřené

- Rozměry těla iPhonu 17 / Air / 17 Pro / 17 Pro Max jsou **odhadnuté**
  (`confidence: .estimated`). Ověřit proti Apple tech specs.
- Ruční kalibrace spáry (posuvník) jako pojistka — nenapsaná.
- Rozložení pro 6, 8, 10 hráčů. V obdélníku férové neexistuje; bude potřeba
  prstenec kolem prázdného středu. Neřešit, dokud nefunguje 2 a 4.
- Jméno hry.

## Vývoj bez Macu

- Build přes Codemagic, stejně jako Mnemo/LexiDrill (paměť `codemagic_deployment.md`).
  Xcode projekt generovat XcodeGenem z `project.yml`, ne udržovat `.pbxproj` ručně.
- Fyzika se ladí lokálně přes `swift test`. Cloud build stojí čas jen u UI.
- Zařízení: 1 iPhone teď, 4 od ~3. 8. 2026.
