# Raport z ćwiczenia 5

## Opis ćwiczenia i wprowadzenie

Wybrałem mapę wysokości Nepalu:

![Mapa wysokości terenu](wyniki_teren2dobre/wyniki_teren2dobre/oryginalna_mapa.png)

## Realizacja

### Obrót i zapis animacji

Po obliczeniu powierzchni zmieniałem azymut kamery co 5°, przy stałym kącie elewacji 28°. Wygenerowałem 72 klatki obejmujące pełny obrót. Widoki zapisywałem jako JPG i przekazywałem do filmu AVI z prędkością 12 klatek na sekundę:

```matlab
angles = 0:5:355;
video = VideoWriter(aviPath, 'Motion JPEG AVI');
video.FrameRate = 12;
open(video);
for k = 1:numel(angles)
    view(ax, 45 + angles(k), 28);
    drawnow;
    frame = getframe(fig);
    imwrite(frame.cdata, fullfile(framesDir, ...
        sprintf('klatka_%03d.jpg', k-1)), 'Quality', 88);
    writeVideo(video, frame);
end
close(video);
```

Klatki łączyłem za pomocą `VideoWriter`, dodając je kolejno funkcją `writeVideo` i kończąc zapis przez `close`. Animację GIF utworzyłem przez konwersję klatek funkcją `rgb2ind` i dopisywanie ich funkcją `imwrite` z opcją `'WriteMode', 'append'`.

## Wynik

Otrzymany model w perspektywie, po obrocie kamery o 0°, 90°, 180° i 270°:

![Widok po obrocie o 0°](wyniki_teren2dobre/wyniki_teren2dobre/widok_000.png)

![Widok po obrocie o 90°](wyniki_teren2dobre/wyniki_teren2dobre/widok_090.png)

![Widok po obrocie o 180°](wyniki_teren2dobre/wyniki_teren2dobre/widok_180.png)

![Widok po obrocie o 270°](wyniki_teren2dobre/wyniki_teren2dobre/widok_270.png)
