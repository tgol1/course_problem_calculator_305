%% shaft_constraint_check.m
% ME305: Circular shaft under axial tension and torsion
% A is fixed, torque is applied at B, and tension is applied at C.
% Internal calculation units: N, mm, MPa, rad.

clearvars;
clc;

fprintf('ME305 SHAFT DESIGN CHECK\n');
fprintf('Press Enter to accept the default in brackets.\n\n');

%% 1. Geometry

fprintf('GEOMETRY\n');

D = askNumber('Outside diameter (mm)', 160, ...
    @(v) v > 0, 'Diameter must be positive.');

t = askNumber('Radial wall thickness (mm)', min(1.2, D/2), ...
    @(v) v > 0 && v <= D/2, ...
    'Wall thickness must be positive and at most half the diameter.');

d = D - 2*t;
fprintf('Calculated bore diameter = %.4g mm\n', d);

LAB = askNumber('Distance from A to B (mm)', 180, ...
    @(v) v > 0, 'Length must be positive.');

LBC = askNumber('Distance from B to C (mm)', 120, ...
    @(v) v > 0, 'Length must be positive.');

L = LAB + LBC;
ro = D/2;
ri = d/2;

%% 2. Loads and material

fprintf('\nAPPLIED LOADS\n');

torque_kNm = askNumber('Torque magnitude at B (kN*m)', 2.5, ...
    @(v) v >= 0, 'Enter a nonnegative torque magnitude.');

force_kN = askNumber('Tensile force at C (kN)', 30, ...
    @(v) v >= 0, 'Enter a nonnegative tensile force.');

fprintf('\nMATERIAL PROPERTIES\n');
fprintf('Default values are for the proposed 6061-T6 aluminum shaft.\n');

E_GPa = askNumber('Young''s modulus E (GPa)', 68.9, ...
    @(v) v > 0, 'Young''s modulus must be positive.');

G_GPa = askNumber('Shear modulus G (GPa)', 26.0, ...
    @(v) v > 0, 'Shear modulus must be positive.');

Sy = askNumber('Tensile yield strength (MPa)', 240, ...
    @(v) v > 0, 'Yield strength must be positive.');

T = torque_kNm * 1e6;     % kN*m to N*mm
P = force_kN * 1e3;       % kN to N
E = E_GPa * 1e3;          % GPa to MPa
G = G_GPa * 1e3;

%% 3. Requirements

fprintf('\nDESIGN REQUIREMENTS\n');

nMin = askNumber('Minimum yield safety factor', 2, ...
    @(v) v > 0, 'Minimum safety factor must be positive.');

phiMax = askNumber('Maximum rotation at C (rad)', 0.05, ...
    @(v) v > 0, 'Rotation limit must be positive.');

deltaMax = askNumber('Maximum total axial extension (mm)', 2, ...
    @(v) v > 0, 'Extension limit must be positive.');

%% 4. Shaft calculations

A = pi * (ro^2 - ri^2);          % cross-sectional area, mm^2
J = (pi/2) * (ro^4 - ri^4);      % polar moment of area, mm^4

% Both segments carry axial tension. Only AB transmits torque.
sigma = P/A;                     % axial normal stress, MPa
tauAB = T*ro/J;                  % outer-wall shear stress in AB, MPa
sigmaVM = hypot(sigma, sqrt(3)*tauAB);

if sigmaVM == 0
    nActual = Inf;
else
    nActual = Sy/sigmaVM;
end

% C rotates with B because BC has no additional twist.
phiC = T*LAB/(G*J);              % rad

% Both segments contribute to the total axial extension.
deltaC = P*L/(E*A);              % mm

actual = [nActual, phiC, deltaC];
limits = [nMin, phiMax, deltaMax];
passed = [nActual >= nMin, phiC <= phiMax, deltaC <= deltaMax];

metric = {'Yield safety factor', 'Rotation at C', 'Total axial extension'};
units = {'', 'rad', 'mm'};
rule = {'Minimum', 'Maximum', 'Maximum'};

status = strings(1, 3);
status(passed) = "PASS";
status(~passed) = "FAIL";

if all(passed)
    overall = 'PASS | All three requirements met';
else
    overall = sprintf('FAIL | %d of 3 requirements met', nnz(passed));
end

%% 5. Command Window results

fprintf('\nSHAFT RESULTS\n');
fprintf('Length = %.4g mm | OD = %.4g mm | Bore = %.4g mm | Wall = %.4g mm\n', ...
    L, D, d, t);
fprintf('Area = %.4f mm^2 | Polar moment = %.5e mm^4\n', A, J);
fprintf('Axial stress = %.3f MPa | Peak shear stress = %.3f MPa\n', ...
    sigma, tauAB);
fprintf('Peak nominal von Mises stress = %.3f MPa\n\n', sigmaVM);

for k = 1:3
    fprintf('%-22s %10.5g %-3s | %s %.5g %-3s | %s\n', ...
        metric{k}, actual(k), units{k}, rule{k}, limits(k), ...
        units{k}, char(status(k)));
end
fprintf('\n%s\n', overall);

%% 6. Create one figure for the shaft and the three checks

fig = figure('Name', 'ME305 | Shaft geometry and design checks', ...
    'NumberTitle', 'off', 'Color', 'white', ...
    'Position', [80 60 1150 760]);

% The shaft occupies the first two rows. The charts share the last row.
layout = tiledlayout(fig, 3, 3, ...
    'TileSpacing', 'compact', 'Padding', 'compact');

title(layout, ['Shaft design check    |    ' overall], ...
    'FontSize', 16, 'FontWeight', 'bold');

%% 7. Top panel: 3D shaft

shaftAx = nexttile(layout, 1, [2 3]);
hold(shaftAx, 'on');

theta = linspace(0, 2*pi, 181);
[thetaGrid, xGrid] = meshgrid(theta, [0 L]);

outerColor = [0.65 0.75 0.83];
innerColor = [0.32 0.41 0.48];
rimColor   = [0.87 0.91 0.94];
edgeColor  = [0.22 0.29 0.34];
torqueColor = [0.00 0.46 0.42];
forceColor  = [0.77 0.24 0.12];

% Outer cylindrical surface
surf(shaftAx, xGrid, ro*cos(thetaGrid), ro*sin(thetaGrid), ...
    'FaceColor', outerColor, 'EdgeColor', 'none');

% Inner cylindrical surface
if ri > 0
    surf(shaftAx, xGrid, ri*cos(thetaGrid), ri*sin(thetaGrid), ...
        'FaceColor', innerColor, 'EdgeColor', 'none');
end

% End faces. Setting ri = 0 produces a solid shaft.
[faceTheta, faceRadius] = meshgrid(theta, [ri ro]);
faceY = faceRadius .* cos(faceTheta);
faceZ = faceRadius .* sin(faceTheta);

for xEnd = [0 L]
    surf(shaftAx, xEnd*ones(size(faceY)), faceY, faceZ, ...
        'FaceColor', rimColor, 'EdgeColor', 'none');

    plot3(shaftAx, xEnd*ones(size(theta)), ...
        ro*cos(theta), ro*sin(theta), ...
        'Color', edgeColor, 'LineWidth', 0.8);

    if ri > 0
        plot3(shaftAx, xEnd*ones(size(theta)), ...
            ri*cos(theta), ri*sin(theta), ...
            'Color', edgeColor, 'LineWidth', 0.8);
    end
end

% Station B is a load location on the continuous shaft.
plot3(shaftAx, LAB*ones(size(theta)), ro*cos(theta), ro*sin(theta), ...
    '--', 'Color', torqueColor, 'LineWidth', 1);

% Curved torque arrow about the shaft axis
if T > 0
    arrowRadius = 1.20*ro;
    angle = linspace(-pi/3, 1.05*pi, 120);

    plot3(shaftAx, LAB*ones(size(angle)), ...
        arrowRadius*cos(angle), arrowRadius*sin(angle), ...
        'Color', torqueColor, 'LineWidth', 2.4);

    aEnd = angle(end);
    headLength = 0.25*ro;
    quiver3(shaftAx, LAB, arrowRadius*cos(aEnd), arrowRadius*sin(aEnd), ...
        0, -headLength*sin(aEnd), headLength*cos(aEnd), 0, ...
        'Color', torqueColor, 'LineWidth', 2.4, 'MaxHeadSize', 1);
end

% Axial tension arrow at C
forceArrowLength = max(0.20*L, 0.8*ro);

if P > 0
    quiver3(shaftAx, L, 0, 0, forceArrowLength, 0, 0, 0, ...
        'Color', forceColor, 'LineWidth', 2.5, 'MaxHeadSize', 0.45);
end

text(shaftAx, 0, 0, 1.18*ro, 'A | fixed', ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center');

text(shaftAx, LAB, 0, 1.48*ro, ...
    sprintf('B | %.4g kN·m', torque_kNm), ...
    'Color', torqueColor, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center');

text(shaftAx, L, 0, 1.18*ro, 'C | free', ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center');

text(shaftAx, L + 0.65*forceArrowLength, 0, 0.28*ro, ...
    sprintf('%.4g kN', force_kN), ...
    'Color', forceColor, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center');

axis(shaftAx, 'equal');
axis(shaftAx, 'vis3d');
grid(shaftAx, 'on');
xlabel(shaftAx, 'Axial position x (mm)');
ylabel(shaftAx, 'y (mm)');
zlabel(shaftAx, 'z (mm)');

% View from the free-end side so the bore is visible.
view(shaftAx, [1.3 -2.2 1.1]);
camlight(shaftAx, 'headlight');
lighting(shaftAx, 'gouraud');

title(shaftAx, { ...
    sprintf('OD %.4g mm   |   Bore %.4g mm   |   Wall %.4g mm', D, d, t), ...
    sprintf('AB %.4g mm   |   BC %.4g mm   |   Overall %.4g mm', LAB, LBC, L) ...
    }, 'FontSize', 11, 'FontWeight', 'normal');

%% 8. Bottom row: calculated values versus design requirements

passColor = [0.12 0.53 0.32];
failColor = [0.77 0.19 0.15];

for k = 1:3
    chartAx = nexttile(layout, 6 + k);
    hold(chartAx, 'on');

    if passed(k)
        resultColor = passColor;
    else
        resultColor = failColor;
    end

    if isfinite(actual(k))
        chartTop = 1.35 * max(actual(k), limits(k));

        bar(chartAx, 1, actual(k), 0.44, ...
            'FaceColor', resultColor, 'EdgeColor', 'none');

        valueLabel = strtrim(sprintf('Calculated: %.5g %s', ...
            actual(k), units{k}));
    else
        % With zero load, the yield safety factor has no finite bar height.
        chartTop = 1.8 * limits(k);
        valueLabel = 'Calculated: infinite (zero load)';
    end

    limitLabel = strtrim(sprintf('%s: %.4g %s', ...
        rule{k}, limits(k), units{k}));

    yline(chartAx, limits(k), '--k', limitLabel, ...
        'LineWidth', 1.3, 'LabelHorizontalAlignment', 'left');

    xlim(chartAx, [0.25 1.75]);
    ylim(chartAx, [0 chartTop]);
    set(chartAx, 'XTick', []);
    grid(chartAx, 'on');

    if isempty(units{k})
        ylabel(chartAx, 'Safety factor');
    else
        ylabel(chartAx, units{k});
    end

    title(chartAx, { ...
        sprintf('%s | %s', metric{k}, char(status(k))), ...
        valueLabel ...
        }, 'Color', resultColor, 'FontSize', 11);
end

%% Local input function

function value = askNumber(prompt, defaultValue, isValid, errorMessage)
    while true
        entry = strtrim(input( ...
            sprintf('%s [%.6g]: ', prompt, defaultValue), 's'));

        if isempty(entry)
            value = defaultValue;
        else
            value = str2double(entry);
        end

        if isscalar(value) && isreal(value) && ...
                isfinite(value) && isValid(value)
            return
        end

        fprintf('Invalid input. %s\n', errorMessage);
    end
end
