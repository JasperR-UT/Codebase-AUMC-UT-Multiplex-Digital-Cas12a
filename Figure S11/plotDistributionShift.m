
load("distributionData 2025-02-27_15-55-52.mat");

distributionData([1 2]) = distributionData([2 1]);

scaleFac = 0.79;

% Similar to GraphPad colours
colors = 1./255.*[...
        0, 0, 255;... % Blue
        255, 0, 0;... % red
        0, 192, 0;... % green
        173, 7, 227;... % Purple
        255, 128, 0;... % Orange
        0, 0, 0, ;... % Black
        148, 100, 31;... % Gold
        0, 0, 128];   % Dark Blue

binWidth = 0.25;
minRadius = 5;
maxRadius = 25;

%% Plot metric distribution
figure;

histAx = gca;
binEdges = minRadius:binWidth:(maxRadius + binWidth * eps);

histogram(histAx, 2*scaleFac*distributionData(1).Droplets.Radii, 'FaceColor', colors(3,:), 'EdgeColor', 'none', 'BinEdges',binEdges);
% histogram(histAx, metric(metric > threshold), metricBinCount, 'FaceColor', colors(3,:), 'EdgeColor', 'none');
% 
% xlim(histAx, [0.5, ceil(max(metric))]);

hold on;
histogram(histAx, 2*scaleFac*distributionData(2).Droplets.Radii, 'FaceColor', colors(1,:), 'EdgeColor', 'none', 'BinEdges',binEdges);

% Format title, stylise

title(histAx, 'Droplet shrinking distribution shift', 'FontWeight', 'bold');
xlabel(histAx, 'Droplet Diameter [µm]', 'FontWeight', 'bold');
ylabel(histAx, 'Frequency', 'FontWeight', 'bold');

set(histAx, 'Color', 'none', ...                % Transparent background
    'GridLineStyle', 'none', ...               % No gridlines
    'Box', 'off', ...                          % No box around the plot
    'TickDir', 'out', ...                      % Ticks outside
    'LineWidth', 1.5, ...                      % Bold axes
    'FontWeight', 'bold');                     % Bold font for tick labels

legend('before heating', 'after heating')

formatPlotGraphpad();

% 
% % Format the inset histogram
% xlabel(insetAx, 'Metric');
% ylabel(insetAx, 'Freq.');
% set(insetAx, 'Color', 'none', ...                % Transparent background
%     'GridLineStyle', 'none', ...               % No gridlines
%     'Box', 'off', ...                          % No box around the plot
%     'TickDir', 'out', ...                      % Ticks outside
%     'LineWidth', 1, ...                        % Slightly thinner axes
%     'FontSize', 9, ...                         % Smaller font size for inset
%     'FontWeight', 'bold');                     % Bold font for tick labels
% 
% % Make sure the inset is above the main histogram
% uistack(insetAx, 'top');

%% print metrics

chipHeight = 15;

dropletHeightBefore = 2*scaleFac*distributionData(1).Droplets.Radii;

volumesBefore_fL = zeros(length(dropletHeightBefore));
if dropletHeightBefore <= chipHeight
    volumesBefore_fL = (4/3) * pi * (dropletHeightBefore ./ 2).^3; % Spherical volume
else
    volumesBefore_fL = (pi / 12) * (16 * (dropletHeightBefore ./ 2).^3 - ...
        (2 * (dropletHeightBefore ./ 2) - chipHeight).^2 .* ...
        (4 * (dropletHeightBefore ./ 2) + chipHeight)); % Modified volume
end

fprintf('Before:\n')
fprintf('Radius: %.2f +- %.2f (n=%d)\n', mean(dropletHeightBefore), std(dropletHeightBefore), length(dropletHeightBefore));
fprintf('Volume: %.2f +- %.2f (n=%d)\n', mean(volumesBefore_fL), std(volumesBefore_fL), length(volumesBefore_fL));

dropletHeightAfter = 2*scaleFac*distributionData(2).Droplets.Radii;

volumesAfter_fL = zeros(length(dropletHeightAfter));
if dropletHeightAfter <= chipHeight
    volumesAfter_fL = (4/3) * pi * (dropletHeightAfter ./ 2).^3; % Spherical volume
else
    volumesAfter_fL = (pi / 12) * (16 * (dropletHeightAfter ./ 2).^3 - ...
        (2 * (dropletHeightAfter ./ 2) - chipHeight).^2 .* ...
        (4 * (dropletHeightAfter ./ 2) + chipHeight)); % Modified volume
end

fprintf('After:\n')
fprintf('Radius: %.2f +- %.2f (n=%d)\n', mean(dropletHeightAfter), std(dropletHeightAfter), length(dropletHeightAfter));
fprintf('Volume: %.2f +- %.2f (n=%d)\n', mean(volumesAfter_fL), std(volumesAfter_fL), length(volumesAfter_fL));

%% Export

execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

% Set the size of the figure
width = 700;  % Width of the figure in pixels
height = 450; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

foldername = fullfile(fileparts(pwd), '\Writing Figures');
filename = append(foldername, '\Droplet Distribution Shift ' + execTimeLabel);
 % export_fig(filename, '-png', '-transparent', '-r300');

exportgraphics(gcf, filename, 'ContentType', 'Vector');
