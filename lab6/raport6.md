# Raport z ćwiczenia 6

Mateusz Nowak

## Opis ćwiczenia i wprowadzenie

Ćwiczenie polegało na zastąpieniu stanu początkowego w kodzie `heat_time.m` własną bitmapą i wykonaniu symulacji dyfuzji za pomocą funkcji B-spline. Wybrałem zdjęcie tarczy do darta.

![Tarcza po projekcji na B-splajny i pierwszym kroku symulacji](wyniki_lab6_poprawione/wyniki_lab5_poprawione/klatki/frame_001.png)

## Realizacja

### Modyfikacja kodu

Zamiast funkcji init_state_ball zastosowałem projekcję L2 bitmapy na bazę funkcji B-spline. Obraz został wyśrodkowany z zachowaniem proporcji i czarnego marginesu, a na brzegach obszaru narzucono zerową temperaturę (warunek Dirichleta). Symulację dyfuzji przeprowadziłem niezależnie dla kanałów RGB, zachowując kolorystykę obrazu.

Dodałem automatyczny zapis bitmap po każdej iteracji oraz generowanie filmu AVI i animacji GIF z wykorzystaniem VideoWriter, writeVideo i imwrite.

### Parametry symulacji

```matlab
N_ELEMENTS = 64; P = 2;        % siatka 64x64, stopien B-spline 2
DT = 0.000006; THETA = 0;      % krok czasowy, Euler jawny
K = 400;                     % liczba krokow czasowych
MARGIN = 0.04;               % czarny margines 4%
COLOR_MODE = 'rgb';           % trzy kanaly koloru
FRAME_SIZE = 384; FPS = 20;   % bitmapy 384x384, film 20 kl./s
```

## Wynik

Przykładowe klatki po 100, 200 i 400 krokach symulacji:

![Krok 100, t = 0,0006](wyniki_lab6_poprawione/wyniki_lab5_poprawione/klatki/frame_100.png)
Krok 100/400, t=0.000600, srednia jasnosc=0.459

![Krok 200, t = 0,0012](wyniki_lab6_poprawione/wyniki_lab5_poprawione/klatki/frame_200.png)
Krok 200/400, t=0.001200, srednia jasnosc=0.436

![Krok 400, t = 0,0024](wyniki_lab6_poprawione/wyniki_lab5_poprawione/klatki/frame_400.png)
Krok 400/400, t=0.002400, srednia jasnosc=0.397

Wraz z upływem czasu obraz rozmywa się, a szczegóły tarczy zanikają. Czarne krawędzie pozostają zerowe, co umożliwia odpływ ciepła przez brzeg.
