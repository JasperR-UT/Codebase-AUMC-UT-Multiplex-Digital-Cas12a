% Script for procesing the data of a specific experiment, namely:
% Optimized Cas12a-assisted assay on samples with varying concentrations of CMV UL100 synthetic target  

close all
clear

% Load data
plateDataPath = "20012025_CMVOPTTG.txt";

% Parse plate data
[wellNames, wellData, durationData] = readPlateData(plateDataPath);

% Convert cell array to numeric matrix
numericWellData = cell2mat(wellData); 

durationData = durationData(~isnat(durationData));

% Visualise plate data
yMax = max(numericWellData, [], 'all');
plotPlateData(wellNames, wellData, durationData, 'yMax', yMax);
sgtitle('Assay response optimised conditions');

% Define groups of condition replicates
setNames = {
    {'G2', 'H2', 'I2'};
    {'G3', 'H3', 'I3'};
    {'G4', 'H4', 'I4'};
    {'G5', 'H5', 'I5'};
    {'G6', 'H6', 'I6'};
    {'G7', 'H7', 'I7'};
    {'G8', 'H8', 'I8'};
    {'G9', 'H9', 'I9'};
};

% Define colours and markers (Similar to GraphPad colours)
colors = 1./255.*[...
        0, 0, 255;... % Blue
        255, 0, 0;... % red
        0, 192, 0;... % green
        173, 7, 227;... % Purple
        255, 128, 0;... % Orange
        0, 0, 0, ;... % Black
        148, 100, 31;... % Gold
        0, 0, 128];   % Dark Blue

markers = {'o', 'square', '^', 'v', 'diamond', 'o', 'square','^'};

figure;

% AFU to Ccl Conversion parameters from characterisation
Fucl = 150*846 + 13558;
Kdcl = 41269-846;

% Plot conditions with their replicates
plotPlateReplicates(wellNames, wellData, durationData, setNames, 'Fucl', Fucl, 'Kdcl', Kdcl, 'Colors', colors, 'DashLast', true, 'MinMax', true); 

axes = gca;

% Set up title
title('Assay Response Optimized Conditions');

% Set up legend
lines = findobj(gcf, 'Type', 'line');
concentrations = {'100 pM', '50 pM', '10 pM', '5 pM', '1 pM', '500 fM', '100 fM', 'NTC'};
legend(flip(lines), concentrations, 'Location', 'northwest');

% Format plot
formatPlotGraphpad()

%% Export to PDF 

execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

% Set the size of the figure
width = 600;  % Width of the figure in pixels
height = 450; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = append('', 'Assay response optimised ' + execTimeLabel);
 
exportgraphics(gcf, filename, 'ContentType', 'Vector');
