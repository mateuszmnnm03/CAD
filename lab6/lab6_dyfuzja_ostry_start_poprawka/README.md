# Zadanie 5 — poprawiona dyfuzja, ostry stan początkowy

## Uruchomienie

1. Skopiuj własne zdjęcie do folderu i w `heat_time.m` ustaw `INPUT = 'twoje_zdjecie.jpg';`.
2. Uruchom `heat_time.m` w MATLAB-ie (R2017b lub nowszy). Nie wymaga Image Processing Toolbox.
3. Wyniki: `wyniki_lab5_poprawione/` z `bitmapa_wejsciowa.png`, `oryginal_wycentrowany.png`, `stan_poczatkowy_000.png`, 100 plikami `klatki/frame_001.png` ... `frame_100.png`, `dyfuzja.mp4` (awaryjnie `.avi`), `dyfuzja.gif`, 5 wykresami w `wykresy_3d`.

Najpierw porównaj `oryginal_wycentrowany.png` (prawdziwy obraz przed projekcją) z `stan_poczatkowy_000.png` (aproksymacja za pomocą B-splajnów). Jeżeli stan 0 jest za mało szczegółowy, zwiększ `N_ELEMENTS` na 80 albo 96; przy `THETA = 0` nie zwiększaj bezmyślnie kroku `DT`.

## Najważniejsze poprawki

- Siatka **64×64 zamiast 16×16** — więcej współczynników B-spline i znacznie wyraźniejszy obraz przed dyfuzją.
- Margines **4% zamiast 15%** — bitmapa zajmuje więcej obszaru, ale krawędzie pozostają czarne.
- Domyślnie `COLOR_MODE = 'rgb'`: projekcja i symulacja osobno w **trzech kanałach RGB**, przez co obraz pozostaje kolorowy. Każdy kanał spełnia to samo równanie dyfuzji. Dla ściśle skalarnego modelu temperatury z PDF ustaw `COLOR_MODE = 'gray'` (jedna luminancja powielona na trzy kanały). Wykres 3D przedstawia luminancję jako temperaturę.
- Krok **`DT = 0.000006`** zamiast 0.0001, nadal **`THETA = 0`** i 100 kroków. Mały dt odpowiada gęstszej siatce i stabilności schematu jawnego.
- Macierze 2D składane szybko z **iloczynów Kroneckera** macierzy jednowymiarowych; to ten sam dyskretyzowany operator masy/sztywności co w oryginalnym solverze B-spline.
- Większe klatki (384×384). Sama rozdzielczość zapisanych PNG nie zwiększa szczegółowości — za nią odpowiada liczba elementów siatki.
- GIF korzysta ze stałej palety 256 kolorów, a MP4 z pełnych klatek RGB.

## Dlaczego pierwotny wynik był rozmyty?

Przy 16 elementach w osi, zdjęcie umieszczone w środku z marginesem 15% było przybliżane na około 11 elementach na szerokość. Ta niskowymiarowa projekcja L2 wygładza drobne szczegóły jeszcze przed dyfuzją. Nie da się tego odzyskać przez zwiększenie `FRAME_SIZE`.

## Co raportować

Bitmapa wejściowa, parametry `N_ELEMENTS`, `P`, `DT`, `THETA`, `K`, `MARGIN`; krótki opis zmian; porównanie `oryginal_wycentrowany` vs `stan_poczatkowy_000`; klatki z symulacji (1,25,50,75,100) i film osobno.

**Uwaga:** kod poprawiono i sprawdzono statycznie, lecz nie uruchamiano go w MATLAB-ie w tym środowisku.
