% Script for procesing the data of a specific experiment, namely:
% Cas12a + CMV UL100 in droplets

% Use metric to distinguish droplets that are bright relative to their neighbours 

close all

%% Load results of previous analyses GUIS
load('distributionData 2025-01-24_13-46-24.mat')
load('droplet Data 2025-01-22_17-07-09.mat')

allFluorescence = distributionData.fluorescenceData;
relativeFluorescence = distributionData.meanSubtractedFluorescenceData;
imageIndices = distributionData.imageIndices;
imageMeans = distributionData.imageMeans;

% Define colors similar to GraphPad colours for later plotting
colors = 1./255.*[...
        0, 0, 255;... % Blue
        255, 0, 0;... % red
        0, 192, 0;... % green
        173, 7, 227;... % Purple
        255, 128, 0;... % Orange
        0, 0, 0, ;... % Black
        148, 100, 31;... % Gold
        0, 0, 128];   % Dark Blue

% Metric parameters
metricBinCount = 100;               % Used for plotting histogram
binCount = 50;                      % Used for plotting histogram
neighbourRadius = 60*3;             % Initial radius to look for neighbours
minNeighbourCount = 4;              % Minimal neighbour count
neighbourRadiusStepIncrease = 60;   % Radius increase if neighbour count is not met
threshold = 1.5;                    % Threshold from which we consider a droplet positive

% Note: The neighbour count found should be large enough to ensure primarily empty droplets (against false negatives)
% In addition, it should not be too large so that spatial variation (i.e. vignette) does not cause issues
% These conditions have been verified using the image feedback 

execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

%% Determine metric for each droplet

% Prepare neighbour data
neighbourcounts = [];
neighbourdistances = [];

% Initialise metric for each droplet
metric = zeros(1, length(allFluorescence));

% Droplet images in the figure
paddedImageIndices = [imageIndices length(allFluorescence)+1];

% loop over images 
for i = 1:length(imageIndices)
    % Load centers of images in image
    centers = dropletData(i).Droplets.Centers;

    imageIndexRange = paddedImageIndices(i):paddedImageIndices(i+1)-1;

    % For each droplet in the image
    for j = imageIndexRange
        k = j - paddedImageIndices(i) + 1;

        % Find neighbouring droplets
        distances = sum((centers - centers(k,:)).^2, 2);     
        
        % Initial search parameters
        neighbourCount = 0;
        currentNeighbourRadius = neighbourRadius;

        % Ensure neighbour count is met
        while(neighbourCount < minNeighbourCount)
            % Find neighbours in range and count
            neighbourIndices = find(distances <= currentNeighbourRadius^2) + paddedImageIndices(i) - 1; 
            neighbourIndices(neighbourIndices == j) = []; % Exclude self
            neighbourCount = length(neighbourIndices);
    
            % Apply metric
            metric(j) = allFluorescence(j)./median(allFluorescence(neighbourIndices));
            
            % Bump radius for case where not enough neighbours are found
            currentNeighbourRadius = currentNeighbourRadius + neighbourRadiusStepIncrease;
        end

        % Notify user if increase of search radius was necessary for this droplet
        if(currentNeighbourRadius > neighbourRadius)
            warning(['Image ' num2str(i) ' includes droplet without neighbours, bumped radius to ' num2str(currentNeighbourRadius)]);
        end

        % Store neighbour data
        neighbourcounts = [neighbourcounts neighbourCount];
        neighbourdistances = [neighbourdistances currentNeighbourRadius];
    end
end


%% Plot metric distribution in histogran

% adjust histogram bounds
edges = min(neighbourcounts)-0.5 : 1 : max(neighbourcounts)+0.5;
histogram(neighbourcounts, 'BinEdges', edges);

edges = 175 : 60 : max(neighbourdistances) + 5;
histogram(neighbourdistances, 'BinEdges', edges);

positives = allFluorescence(metric > threshold);

% Create figure and draw histogramm
figure;

histAx = gca;

histogram(histAx, metric, metricBinCount, 'FaceColor', colors(3,:), 'EdgeColor', 'none');

% Scale
xlim(histAx, [0.5, ceil(max(metric))]);

% Format title, stylise
title(histAx, 'Relative Fluorescence Metric Distribution', 'FontWeight', 'bold');
xlabel(histAx, 'Relative Fluorescence Metric', 'FontWeight', 'bold');
ylabel(histAx, 'Frequency', 'FontWeight', 'bold');

set(histAx, 'Color', 'none', ...                % Transparent background
    'GridLineStyle', 'none', ...               % No gridlines
    'Box', 'off', ...                          % No box around the plot
    'TickDir', 'out', ...                      % Ticks outside
    'LineWidth', 2, ...                      % Bold axes
    'FontWeight', 'bold');                     % Bold font for tick labels

formatPlotGraphpad();


% Add vertical lines to indicate target fractions 
 
% Calculate expected statistics for our measured distribution and known concentration
targetPercentages = getTargetPercentages(22, 15, 0.000405948177663818, 5); 

% Sort the metric data
sortedMetric = sort(metric, 'descend');
numDroplets = length(sortedMetric);

% Add vertical lines for the metric
for k = 1:length(targetPercentages)
    metricThreshold = sortedMetric(round(targetPercentages(k) * numDroplets));
    xline(histAx, metricThreshold, '--k', num2str(k) + "+ Targets", 'LineWidth', 1.5, 'LabelHorizontalAlignment','center');            
end

% Inset axes for zoomed histogram
insetAx = axes('Parent', histAx.Parent, ...  % Place the inset in the same figure
                'Position', [0.55, 0.5, 0.35, 0.35]); % Position of the inset [x, y, width, height]
hold(insetAx, 'on');
histogram(insetAx, metric(metric >= threshold & metric <= ceil(max(metric))), metricBinCount, ...
          'FaceColor', colors(3,:), 'EdgeColor', 'none');
xlim(insetAx, [threshold, ceil(max(metric))]);

% Format the inset histogram
xlabel(insetAx, 'Metric');
ylabel(insetAx, 'Freq.');
set(insetAx, 'Color', 'none', ...                % Transparent background
    'GridLineStyle', 'none', ...               % No gridlines
    'Box', 'off', ...                          % No box around the plot
    'TickDir', 'out', ...                      % Ticks outside
    'LineWidth', 2, ...                        % Slightly thinner axes
    'FontSize', 9, ...                         % Smaller font size for inset
    'FontWeight', 'bold');                     % Bold font for tick labels

% Make sure the inset is above the main histogram
uistack(insetAx, 'top');

%% Export Metric figure

% Set the size of the figure
width = 600;  % Width of the figure in pixels
height = 450; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = 'metric distribution ' + execTimeLabel;

%% visualise example of detection
figure

% load the image and process
idx = 23;
exampleData = dropletData(idx);
image = imread(exampleData.image);
% image = double(rgb2gray(image))./255;
image = imlocalbrighten(image, 0.8);
imshow(image);

% Add metric scores as text within the red circles
for i = 1:length(exampleData.Droplets.Radii)
    % Get the center of the current droplet
    center = exampleData.Droplets.Centers(i, :);
    
    % Get the corresponding metric score
    score = metric(paddedImageIndices(idx) + i - 1);
    
    % Add the text at the droplet's center
    text(center(1), center(2), sprintf('%.2f', score), ...
        'Color', 'b', 'FontSize', 10, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'FontWeight', 'bold');
end

% find indices of positive metrics
positiveIdx = find(metric(paddedImageIndices(idx):paddedImageIndices(idx+1)-1) > threshold);

% Add metric scores as text within the red circles
for i = 1:length(positiveIdx)
    % Get the center of the current droplet
    center = exampleData.Droplets.Centers(positiveIdx(i), :);
    
    % Get the corresponding metric score
    score = metric(paddedImageIndices(idx) + positiveIdx(i) - 1);
    
    % Add the text at the droplet's center
    text(center(1), center(2), sprintf('%.2f', score), ...
        'Color', 'r', 'FontSize', 10, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'FontWeight', 'bold');
end

%% Export example image

% Set the size of the figure
width = 0.4*size(image, 2);  % Width of the figure in pixels
height = 0.4*size(image, 1); % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = ' Metric on droplets ' + execTimeLabel;

%% Helper function to model the statistics of poisson distributed target over droplet
function percentages = getTargetPercentages(dropletHeight, chipHeight, concentration, maxTargets)
    % Calculate cumulative target percentages for a range of target counts in droplets.
    %
    % Parameters:
    %   dropletHeight - Height of the droplet in micrometers (scalar)
    %   chipHeight - Height of the chip in micrometers (scalar)
    %   concentration - Concentration in nM (scalar)
    %   maxTargets - Maximum number of targets to calculate (integer)
    %
    % Returns:
    %   percentages - Array of cumulative probabilities for [1+, 2+, ..., maxTargets+]
        
        % Constants
        NA = 6.022e23; % Avogadro's number
        
        % Calculate droplet volume
        if dropletHeight <= chipHeight
            volume_fL = (4/3) * pi * (dropletHeight / 2)^3; % Spherical volume
        else
            volume_fL = (pi / 12) * (16 * (dropletHeight / 2)^3 - ...
                (2 * (dropletHeight / 2) - chipHeight)^2 * ...
                (4 * (dropletHeight / 2) + chipHeight)); % Modified volume
        end
        
        % Calculate lambda (average number of targets per droplet)
        lambda = volume_fL/1e15*concentration*1e-9*NA;
        
        % Initialize percentages array
        percentages = zeros(1, maxTargets);
        
        % Calculate cumulative probabilities
        for k = 1:maxTargets
            percentages(k) = 1 - poisscdf(k - 1, lambda); % k+ targets
        end
end

