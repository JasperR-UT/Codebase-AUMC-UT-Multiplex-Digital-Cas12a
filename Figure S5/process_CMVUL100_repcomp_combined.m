% processing of the plate reader results for the platereader calibration using the 6C FAM reporter. 
%
% The clean NAC of the control has been combined with the NTC, 5pM, and 500pM concentrations for different reporters

close all;

%% Redo plate
plateDataPath = "29102024_CMVUL54_repcomp_redo.txt";

[redoWellNames, redoWellData, durationData] = readPlateData(plateDataPath);

durationData = durationData(~isnat(durationData));

redoWellData = redoWellData(1:length(durationData),:);

redoNumericWellData = cell2mat(redoWellData); % Convert cell array to numeric matrix


%% Control plate

plateDataPath = "30102024_CMVUL54_repcomp_ctrl.txt";

[ctrlWellNames, ctrlWellData, durationData] = readPlateData(plateDataPath);

durationData = durationData(~isnat(durationData));

ctrlWellData = ctrlWellData(1:length(durationData),:);

ctrlNumericWellData = cell2mat(ctrlWellData); % Convert cell array to numeric matrix

%% Copy NAC wells from control plate to redo plate

setNamesRedoTTATT5C = {
    {'B15', 'C15', 'D15', 'F15', 'G15', 'H15'}; 
    {'B16', 'C16', 'D16', 'F16', 'G16', 'H16'};
    {'B17', 'C17', 'D17', 'F17', 'G17', 'H17'};
}; % {'5 pM', '500 fM', 'NTC'};

setNamesRedoStem10 = {
    {'B18', 'C18', 'D18', 'F18', 'G18', 'H18'};
    {'B19', 'C19', 'D19', 'F19', 'G19', 'H19'};
    {'B20', 'C20', 'D20', 'F20', 'G20', 'H20'};
}; % {'5 pM', '500 fM', 'NTC'};

setNamesCtrlTTATT5C = {
    {'B5', 'E5'};
    {'B6', 'E6'};
    {'B7', 'E7'};
}; % {'50 pM', 'NTC', 'NAC'};

setNamesCtrlStem10 = {
    {'B8'};
    {'B9'};
    {'B10', 'E10'};
}; % {'50 pM', 'NTC', 'NAC'};

% Plot combined plate

numericWellData = [redoNumericWellData, ctrlNumericWellData./2]; % /2 - ctrl used 200 nM reporter instead of 100 nM
wellNames = [redoWellNames, ctrlWellNames];
wellData = [redoWellData, cellfun(@(x) x./2, ctrlWellData, 'UniformOutput',false)];

%% Analyze and plot

%% stem-loop #10T

setNames = {
    {'B18', 'C18', 'D18', 'F18', 'G18', 'H18'};
    {'B19', 'C19', 'D19', 'F19', 'G19', 'H19'};
    {'B20', 'C20', 'D20', 'F20', 'G20', 'H20'};
    {'B10', 'C10', 'D10', 'E10','F10','G10'};
    % {'D10', 'G10'};
};

% Define colours similar to GraphPad colours
colors = 1./255.*[...
        0, 0, 255;... % Blue
        255, 0, 0;... % red
        0, 192, 0;... % green
        173, 7, 227;... % Purple
        255, 128, 0;... % Orange
        0, 0, 0, ;... % Black
        148, 100, 31;... % Gold
        0, 0, 128];   % Dark Blue

figure;

% Set up legend

concentrations = {'5 pM', '500 fM', 'NTC', 'NAC'};
plotPlateReplicates(wellNames, wellData, durationData, setNames, 'Colors', colors, 'MinMax', false);

% Set up title
title('Stem-loop #10T Assay Response');
lines = findobj(gcf, 'Type', 'line');
legend(flip(lines), concentrations, 'Location', 'northeastoutside');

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

filename = 'Assay response Stem Loop  ' + execTimeLabel;
 % export_fig(filename, '-png', '-transparent', '-r300');

exportgraphics(gcf, filename, 'ContentType', 'Vector');

%% TTATT-5C

setNames = {
    {'B15', 'C15', 'D15', 'F15', 'G15', 'H15'};
    {'B16', 'C16', 'D16', 'F16', 'G16', 'H16'};
    {'B17', 'C17', 'D17', 'F17', 'G17', 'H17'};
    {'B7', 'C7', 'D7', 'E7','F7','G7'};
    % {'D7', 'G7'};
};

% Define colours similar to GraphPad colours
colors = 1./255.*[...
        0, 0, 255;... % Blue
        255, 0, 0;... % red
        0, 192, 0;... % green
        173, 7, 227;... % Purple
        255, 128, 0;... % Orange
        0, 0, 0, ;... % Black
        148, 100, 31;... % Gold
        0, 0, 128];   % Dark Blue

figure;

% Set up legend

concentrations = {'5 pM', '500 fM', 'NTC', 'NAC'};
plotPlateReplicates(wellNames, wellData, durationData, setNames, 'Colors', colors, 'MinMax', false);

% Set up title
title('TTATT-5C Assay Response');
lines = findobj(gcf, 'Type', 'line');
legend(flip(lines), concentrations, 'Location', 'northeastoutside');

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

filename = 'Assay response TTATT-5C  ' + execTimeLabel;
 % export_fig(filename, '-png', '-transparent', '-r300');

exportgraphics(gcf, filename, 'ContentType', 'Vector');