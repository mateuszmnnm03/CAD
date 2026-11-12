# Laboratorium 5 — dyfuzja bitmapy (MATLAB)

## Jak uruchomić

1. Rozpakuj pliki do jednego folderu. Otwórz folder jako **Current Folder** w MATLAB-ie.
2. W pliku `heat_time.m` zmień **tylko** linię `INPUT = 'bitmapa_testowa.png';` na nazwę własnego pliku, np. `INPUT = 'zdj.jpg';`. Jeśli najpierw chcesz sprawdzić działanie, zostaw załączony obraz testowy.
3. Uruchom **`heat_time`** w Command Window (lub przyciskiem Run).
4. Po ukończeniu sprawdź folder `wyniki_lab5/`.

**Wyniki**: `klatki/frame_001.png`…`frame_100.png`, `dyfuzja.mp4` (albo AVI, jeśli MPEG-4 jest niedostępny), `dyfuzja.gif`, `stan_poczatkowy_000.png`, `bitmapa_wejsciowa_gray.png` i widoki 3D w `wykresy_3d/` (0,25,50,75,100).

Uwaga: rzeczywistą, dowolną własną bitmapę trzeba samodzielnie wskazać w `INPUT`; dołączony plik `bitmapa_testowa.png` jest wyłącznie przykładem do uruchomienia. Nie przeprowadzono rzeczywistego uruchomienia MATLAB w tym środowisku.

## Parametry

- `N_ELEMENTS = 16`, `P = 2` — 16×16 elementów i kwadratowe funkcje B-spline.
- `DT = 0.0001` — krok czasowy; przy gęstszej siatce i `THETA = 0` może być konieczny mniejszy krok dla stabilności. Przykład: dla 32×32 spróbuj `DT = 0.00002`.
- `THETA = 0` — Euler jawny (zgodnie z poleceniem). Dodatkowo kod obsługuje `0.5` — Crank–Nicolson i `1` — Euler niejawny.
- `K = 100` — 100 kroków i 100 zapisanych bitmap.
- `MARGIN = 0.15` — czarny margines: umieszczenie całego zdjęcia w środku, zachowanie proporcji.
- `FRAME_SIZE = 256`, `FPS = 20` — wielkość wynikowych bitmap i klatki/sekundę filmu (5 sekund przy 100 klatkach).

## Co zmieniono w oryginalnym kodzie

1. Zamiast `init_state_ball` zastosowano `bitmap_initial`, wczytując plik JPG/PNG oraz konwertując RGB do skali szarości (model temperatury ma jedną składową).
2. Pełny obraz umieszczono pośrodku kwadratu [0,1]×[0,1] z czarnym marginesem, bez rozciągania proporcji. Na wszystkich czterech krawędziach narzucono u=0, także w stanie początkowym.
3. Zachowano metodę projekcji L2 na B-splajny i ten sam schemat czasowy, ale stałe macierze **masy** i **sztywności** obliczane są raz. Schemat: `(M + dt*theta*S) u_(m+1) = (M - dt*(1-theta)*S) u_m`.
4. Zamiast tylko wykresów 3D zapisujemy **każdy** obraz w skali szarości, 100 klatek animacji MP4/AVI i GIF oraz kilka widoków 3D.
5. Wartości B-splajnów na siatce obrazowej są prekomputowane; nie trzeba wywoływać rekurencyjnej ewaluacji osobno dla każdego piksela każdego kroku.

## Co dzieje się fizycznie?

Jasne piksele stanowią obszary o większej początkowej temperaturze, czarne — o temperaturze zero. Równanie dyfuzji wygładza i rozprasza ciepło w czasie. Ponieważ temperatura na krawędzi jest zawsze zerowa, ciepło może odpływać przez brzeg. Obraz więc stopniowo staje się mniej kontrastowy i zanika. Każda klatka przedstawia temperaturę w kolejnej chwili.

Dopisek: na pierwszej stronie PDF w równaniu da się odczytać znak minus przed pochodną po `y`, natomiast następny wzór iteracyjny ma znak plus, podobnie jak dostarczony kod. Implementacja zachowuje standardowe równanie dyfuzji `u_t = u_xx + u_yy`.

## Jak sprawdzić kompletność wyników

Uruchom po symulacji `sprawdz_wyniki` — skrypt sprawdza obecność 100 klatek oraz czarne krawędzie.

**Do raportu PDF** wystarczą: własna bitmapa, opis zmian w kodzie, parametry oraz kilka klatek np. `001`, `025`, `050`, `075`, `100` i osobny plik filmowy. Nie umieszczaj w raporcie obrazka testowego, jeśli używasz własnego.
