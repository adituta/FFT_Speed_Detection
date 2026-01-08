
%
%Exercitiu: Implementarea unui radar auto de tip Continuous Wave (CW) ce 
%opereaza la frecventa de 24GHz ce foloseste efectul Doppler pentru
%detectarea vitezei autovehiculelor si declansarea unui avertisment in
%cazul depasirii limitei legale. Acest proiect are ca tinta punerea in
%valoare a cunostintelor acumulate din capitolul Analiza in Frecventa a
%Semnalelor.
%Cerinte care se impun exercitiului:
% - Sa simuleze semnalul receptionat de la o masina care se deplaseaza cu o 
%    viteza constanta, luand in calcul efectul Doppler si zgomotul de canal.
% - Sa analizeze continutul spectral al semnalului folosind FFT (Fast Fourier Transform).
% - Sa detecteze frecventa Doppler (f_d) si sa calculeze viteza pe baza formulei:
%    v = (f_d * c) / (2 * f0)
% - Sa afiseze grafic semnalul in timp si spectrul in frecventa, indicand clar
%    viteza masurata si daca aceasta depaseste limita legala.

% Acest proiect reprezinta pentru mine un bun exercitiu de gandire pentru
% un sistem de culegere de date de telemetrie care are la baza un sistem de
% operare in timp real (RTOS) dezvoltat pe o platforma embedded, detectarea
% vitezei si semnalarea depasirii limitei legale fiind o aplicatie care
% necesita procesare in timp real.

% Radarul va trimite un semnal de 24GHz (standard) catre autoturismele 
% aflate pe carosabil, iar semnalul care se intoarce are o frecventa ceva
% mai mare decat cea a semnalului trimis.
% Astfel, semnalul util, cel care se intoarce este dat de formula:          semnal_util = 1.0 * sin(2 * pi * f_doppler * t);

% Detectarea vitezei se face prim compararea frecventei semnalului care se
% intoarce (obtinut aplicand FFT) si frecventa semnalului emis (cel de 24
% GHz). Formula de calcul pentru viteza este:                               viteza_detectata_ms = (frecventa_detectata * c) / (2 * f0);



clc; 
clearvars;
close all;

%% 1. Configurare Parametri (Aici modific manual viteza)

viteza_reala_kmh = 78;      % Viteza masinii [km/h]
limita_legala_kmh = 100;    % Limita de viteza pe sectorul de drum

% Parametrii fizici ai radarului
f0 = 24* 10^9;                  % Frecventa radarului (24 GHz - Banda K standard)
c = 3* 10^8;                    % Viteza luminii [m/s]

%% 2. Calculul Frecventei Doppler si Generarea Semnalului

% Convertesc viteza din km/h in m/s
viteza_ms = viteza_reala_kmh *1000/3600;

% Aflu Frecventa Doppler teoretica
% Formula: fd = (2 * v * f0) / c
f_doppler = (2 * viteza_ms * f0) / c;               % frecventa semnalului itors de autovehicul (semnalul pare mai dens, frecventa e mai mare)
% ATENTIE, semnalul intors catre radar este cel de 24GHz plus semnalul
% Doppler,  dar este scump de analizat acest semnal cu frecventa foarte
% mare. Pentru a rezolva problema,  in radar este implementata o componenta
% analogica numita MIXER care va scadea semnalul trimis (24GHz) si
% vom ramane cu un semnal cu frecventa Doppler agerabil si usor de analizat
% (Convertorul Analogic-Digital (ADC) poate cuantiza semnalul cu o rata de
% esantionare de 20kHz)
%frecventa Doppler reprezinta diferenta dintre semalu receptionat si
%semnalul trimis (Ex;  masina se deplaseaza cu 60km/h: semnalul emis de
%radar este de 24GHz si se intoarce un semnal cu frecventa de
%24.00.002.665Hz, diferenta de 2665 Hz este frecventa Doppler

% Setez Parametrii de esantionare
% Alegem o frecventa de esantionare suficient de mare astfel incat sa pot
%'vedea' frecvente pana la jumate din aceasta frecventa de esantionare
%(teorema Nyquist-Shanon)
% - aceasta frecventa de esantionare reprezinta range-ul de frecvente pe
% care le poate percepe radarul (si implicit viteze)
% O frecventa de 20kHz, dupa formmula v = 20.000*
% 300.000.000/(2*24.000.000.000) = 125m/s --> 450km/h       ---> pot
% detecta cu radarul maxim 450km/h

fs = 40000;                 % 40 kHz (pot reprezenta pana la 20kHz pe grafic)
T = 0.2;                    % Durata semnalului (0.2 secunde)
t = 0:1/fs:T-1/fs;          % Vectorul de timp
L = length(t);              % Numarul de esantioane

% Generez semnalul receptionat
% Semnalul util este o sinusoida la frecventa Doppler
semnal_util = 1.0 * sin(2 * pi * f_doppler * t);

% Adaugam zgomot (simulam conditii reale: vant, alte reflexii)
zgomot = 0.5 * randn(size(t));
semnal_receptionat = semnal_util + zgomot;                          %Semnalul receptionat de radar

%% 3. Analiza in Frecventa (FFT)

% Calculul FFT (Transformata Fourier Rapida)
Y = fft(semnal_receptionat);

% Calculul spectrului de amplitudine (Standard MATLAB)
P2 = abs(Y/L);                  % Spectrul bilateral
P1 = P2(1:floor(L/2)+1);        % Spectrul unilateral (doar frecvente pozitive)
P1(2:end-1) = 2*P1(2:end-1);    % Corectia de energie

% Axa frecventelor
f = fs * (0:(floor(L/2)))/L;        

%% 4. Detectia Vitezei si Afisare Rezultate

% Gasesc varful din spectru, care corespunde frecventei Doppler
[amplitudine_max, index_max] = max(P1);
frecventa_detectata = f(index_max);

% Calculez viteza detectata pe baza frecventei gasite (formula inversa)
viteza_detectata_ms = (frecventa_detectata * c) / (2 * f0);
viteza_detectata_kmh = viteza_detectata_ms * 3.6;

% Verificam daca a depasit viteza
if viteza_detectata_kmh > limita_legala_kmh
    mesaj = 'DEPASIRE VITEZA!';
else
    mesaj = 'Viteza Legala.';
end

% Afisare in Command Window
fprintf('----------------------------------------\n');
fprintf('Viteza Reala (Setata):     %.2f km/h\n', viteza_reala_kmh);
fprintf('Frecventa Doppler Reala:   %.2f Hz\n', f_doppler);
fprintf('----------------------------------------\n');
fprintf('Frecventa Detectata (FFT): %.2f Hz\n', frecventa_detectata);
fprintf('Viteza Calculata:          %.2f km/h\n', viteza_detectata_kmh);
fprintf('CONCLUZIE:                 %s\n', mesaj);
fprintf('----------------------------------------\n');

%% 5. Reprezentare Grafica

figure('Name', 'Analiza Doppler Radar', 'NumberTitle', 'off');

% Grafic 1: Semnalul in timp
subplot(2,1,1);
plot(t, semnal_receptionat); % Afisez tot semnalul receptionat
grid on;
title('Semnalul Receptionat (Timp)');
xlabel('Timp [s]');
ylabel('Amplitudine');
legend('Semnal Radar + Zgomot');

% Grafic 2: Spectrul de frecventa
subplot(2,1,2);
plot(f, P1, 'LineWidth', 1.5);
grid on;
title(['Spectrul Semnalului (FFT) - Viteza detectata: ' num2str(viteza_detectata_kmh, '%.1f') ' km/h']);
xlabel('Frecventa [Hz]');
ylabel('Magnitudine');
xlim([0 20000]); % Limitez axa X pentru vizibilitate clara (pun range-ul 0-20kHz)

% Adaug o eticheta pe varful graficului
text(frecventa_detectata, amplitudine_max, ...
     ['  \leftarrow ' num2str(frecventa_detectata, '%.0f') ' Hz'], ...
     'FontSize', 10, 'FontWeight', 'bold');

legend(['Semnal (Status: ' mesaj ')']);