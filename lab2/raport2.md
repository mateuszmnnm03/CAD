# Raport z ćwiczenia 2

## Opis ćwiczenia i wprowadzenie

Ćwiczenie polegało na napisaniu funkcji `bspline_curve3D` - przerobieniu funkcji `bspline_curve` na wariant z 3D.
Następnie należało za jej pomocą narysować inicjały (M.N.).

## Realizacja

### Modyfikacja funkcji

Do danej funkcji `bspline_curve` dodałem nastepujące linijki kodu:

Sprawdzenie, czy punkty mają 3 wymiary:

```matlab
if (n ~= nr || m ~= 3)
    disp("Poorly constructed points array")
    return
end
```

\
Dodanie osi z:

```matlab
res_x = zeros(1, numel(x));
res_y = zeros(1, numel(x));
res_z = zeros(1, numel(x));

for ind = 1:nr
    spline = compute_spline(knot_vector, p, ind, x);
    fprintf('\n');
    res_x = res_x + (spline .* points(ind, 1));
    res_y = res_y + (spline .* points(ind, 2));
    res_z = res_z + (spline .* points(ind, 3));
end
```

### Dobór punktów

Następnie, wykorzystałem poniższy knot vector:

```matlab
[0 0 0 1 1 2 2 3 3 4 4 4]
```

oraz zestawy punktów:

```matlab
[ 0 0 0; 1 0 1; 1 0 1; 2 0 0; 2 0 0; 3 0 1; 3 0 1; 4 0 0; 4 0 0] % M
[ 0 0 0; 0 0 0; 0 0 0; 0 0 1; 0 0 1; 2 0 0; 2 0 0; 2 0 1; 2 0 1] % N
```

## Wynik

Litery wyszły nastepująco:

![M](m.png)
![N](n.png)
