% Script for procesing the data of a specific experiment, namely:
% Michaelis Menten experiment characterising optimised Cas12a-assisted assay with CMV UL100 synthetic target

close all
clear

% Load in plate data
plateDataPath = "0503025_CMVOPTMM_rep.txt";

% Parse Data
[wellNames, wellData, durationData] = readPlateData(plateDataPath);

% Cleanup data - Some wells stopped measuring after some time - cut off after that
tStep = 3;
tCutoff = 90;
stepCutoff = floor(tCutoff/tStep);
wellData = wellData(1:stepCutoff, :);
durationData = durationData(1:stepCutoff);

durationData = durationData(~isnat(durationData));

wellData = wellData(1:length(durationData),:);

% Convert cell array to numeric matrix
numericWellData = cell2mat(wellData);

% Visualise plate data
yMax = max(numericWellData, [], 'all');
plotPlateData(wellNames, wellData, durationData, 'yMax', yMax./2);

%Define groups of condition replicates
setNames = {
    {'B2', 'C2', 'D2', 'F2', 'G2', 'H2'};
    {'B3', 'C3', 'D3', 'F3', 'G3', 'H3'};
    {'B4', 'C4', 'D4', 'F4', 'G4', 'H4'};
    {'B5', 'C5', 'D5', 'F5', 'G5', 'H5'};
    {'B6', 'C6', 'D6', 'F6'}; % recorded pipetting error: 'G6' into 'H6' 
    {'B7', 'C7', 'D7', 'F7', 'G7', 'H7'};
    {'B8', 'C8', 'D8', 'F8', 'G8', 'H8'};
    {'B9', 'C9', 'D9', 'F9', 'G9', 'H9'};
};

% Define colours (Similar to GraphPad colours)
colors = 1./255.*[...
        8, 77, 159;... % Blue
        255, 0, 0;... % red
        0, 192, 0;... % green
        173, 7, 227;... % Purple
        255, 128, 0;... % Orange
        0, 0, 0, ;... % Black
        148, 100, 31;... % Gold
        0, 0, 128];   % Dark Blue

figure;

concentrationData = 1e9*[2000e-9 1000e-9 500e-9 100e-9 50e-9 25e-9 10e-9 0];

%% Michaelis Menten Indivisual curves

% Plot the underlying curves for the michaelis menten curve from which the slopes are determined
for i = 1:length(setNames)
    % Based on AFU to Ccl Conversion parameters from characterisation
    Fucl = concentrationData(i)*854;
    Kdcl = 41552-854;

    % Plot the curve
    dashLast = i == length(setNames);
    plotPlateReplicates(wellNames, wellData, durationData, setNames(i), 'Fucl', Fucl, 'Kdcl', Kdcl, 'Colors', colors(i,:), 'DashLast', dashLast);
    hold on;
end

% Save handle for later use in plotting slopes
axes = gca;

% Set up title
title('Optimized Assay Michaelis Menten Individual Curves');

% Set up legend
lines = findobj(gcf, 'Type', 'line');
concentrations = {'2 uM', '1 uM', '500 nM', '100 nM', '50 nM', '25 nM', '10 nM', 'NTC'};
legend(flip(lines), concentrations, 'Location', 'northwest');

% Format plotfurther
formatPlotGraphpad()

%% Michaelis menten curve

% AFU to Ccl conversion parameters from characterisation
Kdcl = 41552-854;

% Similar to GraphPad colours
colors = 1./255.*[...
        8, 77, 159;...
        8, 77, 159;...
        8, 77, 159;...
        8, 77, 159;...
        8, 77, 159;...
        8, 77, 159;... 
        8, 77, 159;... 
        8, 77, 159];   % Dark Blue


% Compensate for 0.5 nM CRISPR concentration
wellData = cellfun(@(x) x./0.5, wellData, 'UniformOutput',false);

% Draw michaelis menten curve and save output
outData = plotMichaelisMentenGraphpadStyle(wellNames, wellData, durationData, setNames, concentrationData, 'Kdcl', Kdcl, 'WindowSize', 5, 'StatisticsBoxPosition', 'southeast', 'UseInitialSlope', false, 'Colors', colors, 'Weighted', false, 'plotSetNames', false);

% AFU to Ccl conversion parameters from characterisation
Fucl = concentrationData.*854; % 100 nm reporter (??)
Kdcl = 41552-854;

% Compensate for 0.5 nM CRISPR concentration
outData.slopeFluorescences = outData.slopeFluorescences*0.5;

% Add slopes to plot using previous data
plotMichaelisMentenSlopes(durationData, outData, axes, 'Fucl', Fucl, 'Kdcl', Kdcl, 'Color', 'k');

% Format plot
title('Optimized Assay Michaelis Menten');
xlabel('Substrate reporter concentration [nM]');
ylabel('Enzymatic activity [nM/s]');

formatPlotGraphpad();   

%% Export plots to figure

execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

% Set the size of the figure
width = 550;  % Width of the figure in pixels
height = 450; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = append('Writing Figures/', 'Michaelis Menten optimised ' + execTimeLabel);
 
exportgraphics(gcf, filename, 'ContentType', 'Vector');

close

% Set the size of the figure
width = 850;  % Width of the figure in pixels
height = 600; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = append('Writing Figures/', 'Michaelis Menten Curves' + execTimeLabel);
 
exportgraphics(gcf, filename, 'ContentType', 'Vector');
