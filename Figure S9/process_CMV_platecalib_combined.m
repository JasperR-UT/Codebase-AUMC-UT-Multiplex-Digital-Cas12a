% Script to process the plate reader data for the 6C FAM fluorophore calibration.
% Combines the data of two replicates performed on different dates.

close all
clear

%% Calibration 04/09

plateDataPath = "UL54_6CFAM_MM_04092024_platecalib.txt";

[wellNames, wellData, durationData] = readPlateData(plateDataPath);

durationData = durationData(~isnat(durationData));

wellData = wellData(1:length(durationData),:);

numericWellData = cell2mat(wellData); % Convert cell array to numeric matrix

setNamesCleaved = {
    {'G2', 'H2'}; 
    {'G3', 'H3'}; 
    {'G4', 'H4'}; 
    {'G5', 'H5'}; 
    {'G6', 'H6'}; 
    {'G7', 'H7'}; 
    {'G8', 'H8'}; 
    {'G9', 'H9'};
};

setNamesUncleaved = {
    {'G11', 'H11'}; 
    {'G12', 'H12'}; 
    {'G13', 'H13'}; 
    {'G14', 'H14'}; 
    {'G15', 'H15'}; 
    {'G16', 'H16'}; 
    {'G17', 'H17'}; 
    {'G18', 'H18'};
};


combinedWellNames = wellNames;
combinedWellData = wellData;
combinedDurationData = durationData;
combinedNumericWellData = numericWellData;

%% Calibration 17/09

plateDataPath = "17092024_CMVUL54_6CFAM_PlateCali columns.txt";

[wellNames, wellData, durationData] = readPlateData(plateDataPath);


% Data cleanup
durationData = durationData(~isnat(durationData));
durationData = durationData(1:11); % Missing data in final cells

wellData = wellData(1:length(durationData),:);

numericWellData = cell2mat(wellData); % Convert cell array to numeric matrix

setNamesCleaved = {
    {{'B2', 'C2'}, {'E2', 'F2'}};
    {{'B3', 'C3'}, { 'E3', 'F3'}};
    {{'B4', 'C4'}, { 'E4', 'F4'}};
    {{'B5', 'C5'}, { 'E5', 'F5'}};
    {{'B6', 'C6'}, { 'E6', 'F6'}};
    {{'B7', 'C7'}, { 'E7', 'F7'}};
    {{'B8', 'C8'}, { 'E8', 'F8'}};
    {{'B9', 'C9'}, { 'E9', 'F9'}};
};

setNamesUncleaved = {
    {{'B11', 'C11'}, { 'E11', 'F11'}};
    {{'B12', 'C12'}, { 'E12', 'F12'}};
    {{'B13', 'C13'}}; %, 'E13', 'F13'}};
    {{'B14', 'C14'}, { 'E14', 'F14'}};
    {{'B15', 'C15'}, { 'E15', 'F15'}};
    {{'B16', 'C16'}, { 'E16', 'F16'}};
    {{'B17', 'C17'}, { 'E17', 'F17'}};
    {{'B18', 'C18'}, { 'E18', 'F18'}};
};

%% Combined

%% Fit fluorescence

% Similar to GraphPad colours
colors = 1./255.*[...
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
        0, 0, 255;... % Blue
    ];

concentrationData = 1e9*[1000e-9 500e-9 100e-9 50e-9 25e-9 10e-9 5e-9 0];

% Fit fluorescence to the data
fitFluorescence(wellNames, wellData, durationData, setNamesCleaved, concentrationData, 'StatisticsBoxPosition', 'southeast', 'UseInitialFluorescence', false, 'Colors', colors, 'PlotSetNames', false);

% Format picture
title('6CFAM Cleaved Fit');

formatPlotGraphpad();   

%% Export
execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

% Set the size of the figure
width = 550;  % Width of the figure in pixels
height = 450; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = append('', '6CFAM Cleaved Fit ' + execTimeLabel);
 % export_fig(filename, '-png', '-transparent', '-r300');

exportgraphics(gcf, filename, 'ContentType', 'Vector');

%% Fit fluorescence
concentrationData = 1e9*[2000e-9 1000e-9 500e-9 100e-9 50e-9 25e-9 10e-9 0];

fitFluorescence(wellNames, wellData, durationData, setNamesUncleaved, concentrationData, 'StatisticsBoxPosition', 'southeast', 'UseInitialFluorescence', false, 'Colors', colors, 'PlotSetNames', false);

title('6CFAM Uncleaved Fit');

formatPlotGraphpad();   

%% Export
execTimeLabel = datestr(datetime("now"), 'yyyy-mm-dd_HH-MM-SS') + ".pdf";

% Set the size of the figure
width = 550;  % Width of the figure in pixels
height = 450; % Height of the figure in pixels

% Set renderer to painters for transparent background
set(gcf, 'Renderer', 'painters');

% Export the plot as a PNG with transparent background
set(gcf, 'Position', [100, 100, width, height]);  % Set position and size

filename = append('', '6CFAM Uncleaved Fit  ' + execTimeLabel);
 % export_fig(filename, '-png', '-transparent', '-r300');

exportgraphics(gcf, filename, 'ContentType', 'Vector');
