
%% Zadanie 4 - mapa wysokosci i obrot 360 stopni
clear; clc; close all;

INPUT = 'teren.png';
ELEMENTS = 60;         % liczba elementow siatki w obu kierunkach
P = 2;                 % stopien B-spline
MAX_SIDE = 700;        % maksymalny wymiar bitmapy
FPS = 12;              % klatki na sekunde
STEP_DEGREES = 5;      % 360/5 = 72 klatki
SAVE_GIF = true;

OUT = 'wyniki_teren2dobre';

if ~isfolder(OUT)
    mkdir(OUT);
end

framesDir = fullfile(OUT, 'klatki_jpg');

if ~isfolder(framesDir)
    mkdir(framesDir);
end

%% 1. Przygotowanie mapy wysokosci

if ~isfile(INPUT)
    error('Nie znaleziono pliku %s.', INPUT);
end

copyfile(INPUT, fullfile(OUT, 'oryginalna_mapa.png'));

map = imread(INPUT);
[h, w, ~] = size(map);

if max(h,w) > MAX_SIDE
    factor = MAX_SIDE / max(h,w);
    map = imresize(map, factor);

    fprintf('Zmniejszono mape z %dx%d do %dx%d.\n', ...
        w, h, size(map,2), size(map,1));
end

workingMap = fullfile(OUT, 'mapa_do_obliczen.png');
imwrite(map, workingMap);

%% 2. Generowanie modelu terenu B-spline

fig = figure( ...
    'Color', 'w', ...
    'Position', [100 100 1000 720], ...
    'Name', 'Teren - animacja 360 stopni');

bitmap_terrain(workingMap, ELEMENTS, P);

ax = gca;
surfObj = findobj(ax, 'Type', 'surface');

if isempty(surfObj)
    error('bitmap_terrain nie wygenerowal powierzchni 3D.');
end

set(surfObj, 'EdgeColor', 'none');

shading(ax, 'interp');
colormap(ax, parula);
colorbar(ax);

axis(ax, 'tight');
axis(ax, 'vis3d');
daspect(ax, [1 1 200]);

camproj(ax, 'perspective');

xlabel(ax, 'X');
ylabel(ax, 'Y');
zlabel(ax, 'Wysokosc');

title(ax, sprintf( ...
    'Model 3D terenu - B-spline p=%d, siatka %dx%d', ...
    P, ELEMENTS, ELEMENTS));

%% 3. Przygotowanie filmu AVI

aviPath = fullfile(OUT, 'teren_obrot_360.avi');

try
    video = VideoWriter(aviPath, 'Motion JPEG AVI');
    video.Quality = 85;
catch
    warning('Motion JPEG AVI niedostepny. Proba Uncompressed AVI.');
    video = VideoWriter(aviPath, 'Uncompressed AVI');
end

video.FrameRate = FPS;
open(video);

%% 4. Przygotowanie animacji GIF

gifPath = fullfile(OUT, 'teren_obrot_360.gif');
gifEnabled = SAVE_GIF;

%% 5. Generowanie sekwencji bitmap i filmu

angles = 0:STEP_DEGREES:(360-STEP_DEGREES);

for k = 1:numel(angles)

    azimuth = 45 + angles(k);
    elevation = 28;

    % Obracanie kamery
    view(ax, azimuth, elevation);
    drawnow;

    % Pobranie aktualnej klatki
    frame = getframe(fig);

    % Zapis klatki do filmu AVI
    writeVideo(video, frame);

    % Zapis kazdej klatki jako JPG
    framePath = fullfile(framesDir, ...
        sprintf('klatka_%03d.jpg', k-1));

    imwrite(frame.cdata, framePath, 'Quality', 88);

    % Cztery widoki do raportu
    if mod(angles(k), 90) == 0
        imwrite(frame.cdata, fullfile(OUT, ...
            sprintf('widok_%03d.png', angles(k))));
    end

    % Tworzenie animowanego GIF
    if gifEnabled
        try
            [A, cm] = rgb2ind(frame.cdata, 256);

            if k == 1
                imwrite(A, cm, gifPath, 'gif', ...
                    'LoopCount', Inf, ...
                    'DelayTime', 1/FPS);
            else
                imwrite(A, cm, gifPath, 'gif', ...
                    'WriteMode', 'append', ...
                    'DelayTime', 1/FPS);
            end

        catch ME
            warning('Nie udalo sie zapisac GIF: %s', ME.message);
            gifEnabled = false;
        end
    end

    fprintf('Klatka %d/%d, kat %d stopni\n', ...
        k, numel(angles), angles(k));
end

%% 6. Zakonczenie

close(video);

view(ax, 45, 28);
drawnow;

fprintf('\nGotowe!\n');
fprintf('Film AVI: %s\n', aviPath);
fprintf('Klatki JPG: %s\n', framesDir);

if gifEnabled
    fprintf('Animacja GIF: %s\n', gifPath);
end

fprintf('Liczba wygenerowanych klatek: %d\n', numel(angles));
