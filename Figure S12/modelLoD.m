% Model parameters
D_range = logspace(0, 2, 100); % Range of diameters in um (e.g., 5 um to 50 um)
A = 6; % Area in cm^2
m_circles = 0.9069; % Circle packing density
Na = 6.022e23; % Avogadro's number
CI = 0.9; % Confidence interval
P = 0.2; % precision requirement;
C_range = logspace(-18, -12, 100); % Range of target concentration

alpha = 1 - CI;
Z = norminv(1 - alpha / 2); % for 95% confidence interval

% Initialize variables to store results
C_limit = zeros(size(D_range)); % To store the lower concentration limit for each diameter

C_max = zeros(size(D_range)); 

V_assay = zeros(size(D_range)); 

C_local = zeros(size(D_range));

C_optimal = zeros(size(D_range));

% Evaluate the model for each droplet diameter
for i = 1:length(D_range)
    D = D_range(i); % Current droplet diameter
    R = D / 2; % Radius in um
    V_droplet = (4/3) * pi * R^3; % Droplet volume in um^3 = fl
    n = A * 1e8 * m_circles / (pi * R^2); % Number of droplets per area (convert area to um^2)

    C_local(i) = 1/Na/(V_droplet*1e-15);

    C_optimal(i) = 1.6/(V_droplet*1e-15); % C [#/l] = lambda/V
    C_optimal(i) = C_optimal(i)/Na; % conversion to 

    V_assay(i) = n*V_droplet*1e-15; % assay volume in l
    
    % Function to solve for C such that P = 0.1
    func = @(C) 2*calculatePrecision(C, V_droplet, n, Z) - P; % times two to get intervals
    
    % Max C for search (peak precision)
    C_max(i) = 1.59 / V_droplet / Na * 1e15; % cp/part -> cp/ul -> Mol/fl -> mol/l

    % loglog(C_range, 200*arrayfun(func, C_range)); % But why 200?!

    try
        % Find the root of the function (C where P = 0.1)
        [C_limit(i), fval, ~, output] = fzero(func, [1e-19, C_max(i)], optimset('TolX',1e-19)); % Search for C in the range of aM to pM
    catch
        C_limit(i) = NaN; % No zero crossing (i.e. LoD < aM)
    end
end

%% Plot results

% Adjust Limits
C_min = 1e-18;
C_max = 1e-9;
D_min = D_range(1);
D_max = D_range(end);
C_clinical = 10e-18;

% Plot LoD
figure;
loglog(D_range, C_limit, '-b', 'LineWidth', 2);
hold on;
loglog(D_range, C_limit/10, '--b', 'LineWidth', 2);

% Plot Concentration for optimal lambda
loglog(D_range, C_optimal, '-g', 'LineWidth', 2)

% Plot Local concentration
loglog(D_range, C_local, '-m', 'LineWidth', 2)

% Adjust Y axis and limits
ylabel('Concentration (M)', 'FontWeight', 'bold');
ylim([C_min C_max])

% Draw limit local concentration and radius 
D_limit = (1/5)^(1/3)*25;
xline(D_limit, ':k', 'LineWidth', 2)

C_local_limit = interp1(D_range, C_local, D_limit, 'linear');
yline(C_local_limit, ':m', 'LineWidth', 2);

text(D_min, C_local_limit*1.1, ' kinetic limit', HorizontalAlignment='left', VerticalAlignment='bottom', FontWeight='bold', Color='magenta');

yline(C_clinical, ':b', 'LineWidth', 2);

text(D_min, C_clinical*1.1, ' clinical C', HorizontalAlignment='left', VerticalAlignment='bottom', FontWeight='bold', Color='blue');

% Highlight region where detection is possible
xregion(D_min, D_limit, 'FaceColor', 'magenta', 'FaceAlpha', 0.04);

xlim([min(D_range) max(D_range)])
xlabel('Droplet Diameter (um)', 'FontWeight', 'bold');
title('LoD and Local Concentration for Different Droplet Sizes', 'FontWeight', 'bold');

legend('Statistical Limit of Detection', '', 'Concentration for lambda = 1.6', 'Local Concentration') 

% Format plot
formatPlotGraphpad();

%% Export

execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

% Set the size of the figure
width = 650;  % Width of the figure in pixels
height = 500; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = append('LoD model ' + execTimeLabel);
 % export_fig(filename, '-png', '-transparent', '-r300');

exportgraphics(gcf, filename, 'ContentType', 'Vector');

%% Helper Function to calculate precision P for a given C
function P = calculatePrecision(C, V_droplet, n, Z)
    Na = 6.022e23; % Avogadro's number
    cp = C * Na * 1e-15; % Convert concentration to cp/fl
    lambda = V_droplet * cp; % Expected targets per droplet
    sigma = sqrt(exp(lambda) - 1) ./ (lambda * sqrt(n)); % Standard deviation of lambda
    P = max([abs(1 - exp(Z * sigma)), abs(1 - exp(-Z * sigma))]);
end
